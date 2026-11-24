// SSRF-safe page fetch for the Archivist (spec 02 task 5.3).
//
//  - http(s) only, no credentials in the URL, ports 80 and 443 only;
//  - DNS is resolved here, EVERY answer must be a public address, and the socket is pinned to the
//    vetted address (so a second lookup cannot rebind the name to an internal host);
//  - at most 3 redirects, each hop re-resolved and re-vetted;
//  - 8 s overall, 2 MB of (decompressed) body, text/html | text/plain | application/pdf only.
import { lookup } from 'node:dns/promises';
import { request as httpRequest, type IncomingHttpHeaders } from 'node:http';
import { request as httpsRequest } from 'node:https';
import { isIP } from 'node:net';
import type { Readable } from 'node:stream';
import { createBrotliDecompress, createGunzip, createInflate } from 'node:zlib';
import { isPublicAddress } from './ip';

export type SsrfErrorCode =
  | 'bad_url'
  | 'blocked_address'
  | 'too_many_redirects'
  | 'unsupported_type'
  | 'http_error'
  | 'timeout'
  | 'network';

export class SsrfError extends Error {
  constructor(
    readonly code: SsrfErrorCode,
    message: string,
  ) {
    super(message);
    this.name = 'SsrfError';
  }
}

export interface ResolvedAddress {
  address: string;
  family: 4 | 6;
}

export interface TransportRequest {
  url: URL;
  address: ResolvedAddress;
  headers: Record<string, string>;
  signal: AbortSignal;
}

export interface TransportResponse {
  status: number;
  headers: IncomingHttpHeaders;
  stream: Readable;
}

export type Transport = (req: TransportRequest) => Promise<TransportResponse>;

export interface FetchedPage {
  url: string;
  finalUrl: string;
  status: number;
  contentType: 'text/html' | 'text/plain' | 'application/pdf';
  /** Decoded body. Undefined for PDFs (stored as a link only). */
  text?: string;
  truncated: boolean;
  redirects: number;
}

export interface SafeFetchOptions {
  resolve?: (hostname: string) => Promise<ResolvedAddress[]>;
  transport?: Transport;
  /** Address policy. Only tests replace it. */
  isPublic?: (address: string) => boolean;
  allowedPorts?: number[];
  maxBytes?: number;
  timeoutMs?: number;
  maxRedirects?: number;
  userAgent?: string;
}

export const DEFAULT_MAX_BYTES = 2 * 1024 * 1024;
export const DEFAULT_TIMEOUT_MS = 8000;
export const DEFAULT_MAX_REDIRECTS = 3;
const USER_AGENT = 'Mozilla/5.0 (compatible; VesperArchivist/0.1; +https://github.com/HeslerCuevas/vesper)';

async function defaultResolve(hostname: string): Promise<ResolvedAddress[]> {
  const answers = await lookup(hostname, { all: true, verbatim: true });
  return answers.map((a) => ({ address: a.address, family: a.family === 6 ? 6 : 4 }));
}

/** Real transport: connects to the vetted address, keeps Host and TLS SNI as the hostname. */
export const nodeTransport: Transport = ({ url, address, headers, signal }) =>
  new Promise((resolve, reject) => {
    const secure = url.protocol === 'https:';
    const hostname = url.hostname.replace(/^\[|\]$/g, '');
    const req = (secure ? httpsRequest : httpRequest)(
      {
        protocol: url.protocol,
        hostname,
        port: url.port || (secure ? 443 : 80),
        path: `${url.pathname}${url.search}`,
        method: 'GET',
        headers,
        signal,
        agent: false,
        autoSelectFamily: false,
        ...(secure && !isIP(hostname) ? { servername: hostname } : {}),
        // The pin: whatever the stack asks for, the socket goes to the address we vetted.
        lookup: (_host: string, options: { all?: boolean }, cb: (...args: unknown[]) => void) => {
          if (options?.all) cb(null, [{ address: address.address, family: address.family }]);
          else cb(null, address.address, address.family);
        },
      } as never,
      (res) => resolve({ status: res.statusCode ?? 0, headers: res.headers, stream: res }),
    );
    req.on('error', reject);
    req.end();
  });

function assertUrl(raw: string, allowedPorts: number[]): URL {
  let url: URL;
  try {
    url = new URL(raw);
  } catch {
    throw new SsrfError('bad_url', 'Not a valid URL.');
  }
  if (url.protocol !== 'http:' && url.protocol !== 'https:') throw new SsrfError('bad_url', 'Only http and https URLs are allowed.');
  if (url.username || url.password) throw new SsrfError('bad_url', 'URLs with credentials are not allowed.');
  const port = url.port ? Number(url.port) : url.protocol === 'https:' ? 443 : 80;
  if (!allowedPorts.includes(port)) throw new SsrfError('blocked_address', `Port ${port} is not allowed.`);
  const host = url.hostname.toLowerCase();
  if (host === 'localhost' || host.endsWith('.localhost') || host.endsWith('.local') || host.endsWith('.internal')) {
    throw new SsrfError('blocked_address', 'Internal host names are not allowed.');
  }
  return url;
}

function charsetOf(contentType: string): string {
  const m = /charset\s*=\s*"?([\w-]+)"?/i.exec(contentType);
  return m?.[1]?.toLowerCase() ?? 'utf-8';
}

function decoderFor(encoding: string | undefined): (() => NodeJS.ReadWriteStream) | undefined {
  switch ((encoding ?? '').toLowerCase()) {
    case 'gzip':
    case 'x-gzip':
      return createGunzip;
    case 'deflate':
      return createInflate;
    case 'br':
      return createBrotliDecompress;
    default:
      return undefined;
  }
}

/** Reads at most `maxBytes` of the (decompressed) body, then stops. */
async function readLimited(stream: Readable, encoding: string | undefined, maxBytes: number) {
  const decode = decoderFor(encoding);
  const source: AsyncIterable<Buffer | string> = decode ? (stream.pipe(decode() as never) as unknown as AsyncIterable<Buffer>) : stream;
  const chunks: Buffer[] = [];
  let size = 0;
  let truncated = false;
  try {
    for await (const chunk of source) {
      const buf = typeof chunk === 'string' ? Buffer.from(chunk) : chunk;
      if (size + buf.length > maxBytes) {
        chunks.push(buf.subarray(0, maxBytes - size));
        size = maxBytes;
        truncated = true;
        break;
      }
      chunks.push(buf);
      size += buf.length;
    }
  } finally {
    stream.destroy();
  }
  return { body: Buffer.concat(chunks), truncated };
}

export function createSafeFetch(options: SafeFetchOptions = {}) {
  const resolve = options.resolve ?? defaultResolve;
  const transport = options.transport ?? nodeTransport;
  const isPublic = options.isPublic ?? isPublicAddress;
  const allowedPorts = options.allowedPorts ?? [80, 443];
  const maxBytes = options.maxBytes ?? DEFAULT_MAX_BYTES;
  const timeoutMs = options.timeoutMs ?? DEFAULT_TIMEOUT_MS;
  const maxRedirects = options.maxRedirects ?? DEFAULT_MAX_REDIRECTS;

  async function vetHost(url: URL): Promise<ResolvedAddress> {
    const hostname = url.hostname.replace(/^\[|\]$/g, '');
    const kind = isIP(hostname);
    const answers: ResolvedAddress[] = kind
      ? [{ address: hostname, family: kind === 6 ? 6 : 4 }]
      : await resolve(hostname).catch(() => {
          throw new SsrfError('network', 'Host name could not be resolved.');
        });
    if (answers.length === 0) throw new SsrfError('network', 'Host name could not be resolved.');
    // Every answer must be public: a name with one internal record is refused outright.
    if (answers.some((a) => !isPublic(a.address))) {
      throw new SsrfError('blocked_address', 'The address of this host is not public.');
    }
    return answers[0]!;
  }

  return async function safeFetch(rawUrl: string): Promise<FetchedPage> {
    const signal = AbortSignal.timeout(timeoutMs);
    const headers: Record<string, string> = {
      'User-Agent': options.userAgent ?? USER_AGENT,
      Accept: 'text/html,application/xhtml+xml,text/plain;q=0.9,application/pdf;q=0.8',
      'Accept-Encoding': 'gzip, deflate, br',
      'Accept-Language': 'en,es;q=0.8',
    };

    let current = assertUrl(rawUrl, allowedPorts);
    try {
      for (let hop = 0; ; hop++) {
        const address = await vetHost(current);
        const res = await transport({ url: current, address, headers, signal });

        if (res.status >= 300 && res.status < 400 && res.headers.location) {
          res.stream.destroy();
          if (hop >= maxRedirects) throw new SsrfError('too_many_redirects', `More than ${maxRedirects} redirects.`);
          let next: string;
          try {
            next = new URL(String(res.headers.location), current).toString();
          } catch {
            throw new SsrfError('bad_url', 'Redirect target is not a valid URL.');
          }
          current = assertUrl(next, allowedPorts);
          continue;
        }
        if (res.status < 200 || res.status >= 300) {
          res.stream.destroy();
          throw new SsrfError('http_error', `The server answered ${res.status}.`);
        }

        const contentType = String(res.headers['content-type'] ?? '');
        const main = contentType.split(';')[0]?.trim().toLowerCase() ?? '';
        const kind = main === 'application/xhtml+xml' ? 'text/html' : main;
        if (kind !== 'text/html' && kind !== 'text/plain' && kind !== 'application/pdf') {
          res.stream.destroy();
          throw new SsrfError('unsupported_type', `Content type ${main || 'unknown'} is not supported.`);
        }
        if (kind === 'application/pdf') {
          res.stream.destroy();
          return { url: rawUrl, finalUrl: current.toString(), status: res.status, contentType: kind, truncated: false, redirects: hop };
        }

        const { body, truncated } = await readLimited(res.stream, res.headers['content-encoding'] as string | undefined, maxBytes);
        let charset = charsetOf(contentType);
        if (charset === 'utf-8' && kind === 'text/html') {
          // Sniff <meta charset> from the first kilobytes when the header is silent.
          const head = body.subarray(0, 2048).toString('latin1');
          const m = /<meta[^>]+charset\s*=\s*["']?([\w-]+)/i.exec(head);
          if (m?.[1]) charset = m[1].toLowerCase();
        }
        let text: string;
        try {
          text = new TextDecoder(charset).decode(body);
        } catch {
          text = new TextDecoder('utf-8').decode(body);
        }
        return { url: rawUrl, finalUrl: current.toString(), status: res.status, contentType: kind, text, truncated, redirects: hop };
      }
    } catch (err) {
      if (err instanceof SsrfError) throw err;
      if (signal.aborted) throw new SsrfError('timeout', `No answer within ${timeoutMs} ms.`);
      throw new SsrfError('network', 'The request failed.');
    }
  };
}

export type SafeFetch = ReturnType<typeof createSafeFetch>;
