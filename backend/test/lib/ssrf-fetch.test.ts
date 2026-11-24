import { createServer, type IncomingMessage, type Server, type ServerResponse } from 'node:http';
import type { AddressInfo } from 'node:net';
import { Readable } from 'node:stream';
import { gzipSync } from 'node:zlib';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import {
  SsrfError,
  createSafeFetch,
  type ResolvedAddress,
  type Transport,
  type TransportRequest,
} from '../../src/lib/ssrf-fetch';

const PUBLIC: ResolvedAddress = { address: '93.184.216.34', family: 4 };

function response(status: number, headers: Record<string, string>, body: string | Buffer = '') {
  return { status, headers, stream: Readable.from([Buffer.from(body)]) };
}

function fakeTransport(routes: Record<string, () => ReturnType<typeof response>>) {
  const requests: TransportRequest[] = [];
  const transport: Transport = async (req) => {
    requests.push(req);
    const route = routes[req.url.toString()];
    if (!route) throw new Error(`no route for ${req.url}`);
    return route();
  };
  return { transport, requests };
}

const html = (body: string) => response(200, { 'content-type': 'text/html; charset=utf-8' }, body);

async function codeOf(p: Promise<unknown>): Promise<string> {
  try {
    await p;
  } catch (e) {
    if (e instanceof SsrfError) return e.code;
    throw e;
  }
  return 'ok';
}

describe('URL and address policy', () => {
  const never = fakeTransport({});
  const safeFetch = createSafeFetch({ resolve: async () => [PUBLIC], transport: never.transport });

  it.each([
    ['file:///etc/passwd', 'bad_url'],
    ['ftp://example.com/x', 'bad_url'],
    ['javascript:alert(1)', 'bad_url'],
    ['not a url', 'bad_url'],
    ['http://user:pass@example.com/', 'bad_url'],
    ['http://localhost/', 'blocked_address'],
    ['http://metadata.internal/latest', 'blocked_address'],
    ['http://printer.local/', 'blocked_address'],
    ['http://example.com:8080/', 'blocked_address'],
    ['http://127.0.0.1/', 'blocked_address'],
    ['http://169.254.169.254/latest/meta-data/', 'blocked_address'],
    ['http://2130706433/', 'blocked_address'], // decimal 127.0.0.1 normalized by URL
    ['http://0x7f.1/', 'blocked_address'], // hex form normalized by URL
    ['http://[::1]/', 'blocked_address'],
    ['http://[::ffff:127.0.0.1]/', 'blocked_address'],
    ['http://[fd00:ec2::254]/', 'blocked_address'],
  ])('refuses %s before any connection', async (url, code) => {
    expect(await codeOf(safeFetch(url))).toBe(code);
    expect(never.requests).toHaveLength(0);
  });

  it('refuses a public-looking name that resolves to a private address', async () => {
    const t = fakeTransport({});
    const f = createSafeFetch({ resolve: async () => [{ address: '10.0.0.5', family: 4 }], transport: t.transport });
    expect(await codeOf(f('https://intranet.example.com/'))).toBe('blocked_address');
    expect(t.requests).toHaveLength(0);
  });

  it('refuses when ANY answer is private (mixed records)', async () => {
    const t = fakeTransport({});
    const f = createSafeFetch({
      resolve: async () => [PUBLIC, { address: '127.0.0.1', family: 4 }],
      transport: t.transport,
    });
    expect(await codeOf(f('https://mixed.example.com/'))).toBe('blocked_address');
  });

  it('reports an unresolvable host as a network error', async () => {
    const f = createSafeFetch({ resolve: async () => Promise.reject(new Error('ENOTFOUND')), transport: never.transport });
    expect(await codeOf(f('https://nope.example.com/'))).toBe('network');
  });
});

describe('redirects', () => {
  it('follows up to 3 redirects and re-vets each hop', async () => {
    const t = fakeTransport({
      'http://a.example.com/': () => response(301, { location: 'https://b.example.com/x' }),
      'https://b.example.com/x': () => response(302, { location: '/y' }),
      'https://b.example.com/y': () => html('<p>done</p>'),
    });
    const f = createSafeFetch({ resolve: async () => [PUBLIC], transport: t.transport });
    const page = await f('http://a.example.com/');
    expect(page.finalUrl).toBe('https://b.example.com/y');
    expect(page.redirects).toBe(2);
    expect(page.text).toContain('done');
  });

  it('blocks a redirect that points at a private address', async () => {
    const t = fakeTransport({
      'https://a.example.com/': () => response(302, { location: 'http://169.254.169.254/latest/meta-data/' }),
    });
    const f = createSafeFetch({ resolve: async () => [PUBLIC], transport: t.transport });
    expect(await codeOf(f('https://a.example.com/'))).toBe('blocked_address');
    expect(t.requests).toHaveLength(1);
  });

  it('blocks DNS rebinding: a second hop whose name now resolves privately', async () => {
    let calls = 0;
    const t = fakeTransport({
      'https://a.example.com/': () => response(302, { location: 'https://rebind.example.com/' }),
    });
    const f = createSafeFetch({
      resolve: async (host) => (host === 'rebind.example.com' && ++calls ? [{ address: '192.168.0.10', family: 4 }] : [PUBLIC]),
      transport: t.transport,
    });
    expect(await codeOf(f('https://a.example.com/'))).toBe('blocked_address');
  });

  it('stops after more than 3 redirects', async () => {
    const t = fakeTransport({
      'https://a.example.com/': () => response(302, { location: '/1' }),
      'https://a.example.com/1': () => response(302, { location: '/2' }),
      'https://a.example.com/2': () => response(302, { location: '/3' }),
      'https://a.example.com/3': () => response(302, { location: '/4' }),
    });
    const f = createSafeFetch({ resolve: async () => [PUBLIC], transport: t.transport });
    expect(await codeOf(f('https://a.example.com/'))).toBe('too_many_redirects');
  });

  it('refuses a redirect to a non-http scheme', async () => {
    const t = fakeTransport({ 'https://a.example.com/': () => response(302, { location: 'file:///etc/passwd' }) });
    const f = createSafeFetch({ resolve: async () => [PUBLIC], transport: t.transport });
    expect(await codeOf(f('https://a.example.com/'))).toBe('bad_url');
  });
});

describe('connection pinning', () => {
  it('hands the transport the vetted address for every hop', async () => {
    const t = fakeTransport({ 'https://a.example.com/': () => html('<p>x</p>') });
    const f = createSafeFetch({ resolve: async () => [PUBLIC, { address: '93.184.216.35', family: 4 }], transport: t.transport });
    await f('https://a.example.com/');
    expect(t.requests[0]?.address).toEqual(PUBLIC);
  });

  it('uses an IP literal as is, without a DNS lookup', async () => {
    let lookups = 0;
    const t = fakeTransport({ 'http://93.184.216.34/': () => html('<p>x</p>') });
    const f = createSafeFetch({
      resolve: async () => (lookups++, [PUBLIC]),
      transport: t.transport,
    });
    await f('http://93.184.216.34/');
    expect(lookups).toBe(0);
  });
});

describe('content rules', () => {
  const run = (res: () => ReturnType<typeof response>, opts = {}) =>
    createSafeFetch({ resolve: async () => [PUBLIC], transport: fakeTransport({ 'https://a.example.com/': res }).transport, ...opts })(
      'https://a.example.com/',
    );

  it('accepts text/plain and decodes the declared charset', async () => {
    const page = await run(() => response(200, { 'content-type': 'text/plain; charset=iso-8859-1' }, Buffer.from([0x63, 0x61, 0x66, 0xe9])));
    expect(page.text).toBe('café');
  });

  it('returns PDFs as metadata only, without reading the body', async () => {
    const page = await run(() => response(200, { 'content-type': 'application/pdf' }, '%PDF-1.7'));
    expect(page.contentType).toBe('application/pdf');
    expect(page.text).toBeUndefined();
  });

  it.each(['application/octet-stream', 'image/png', 'application/json', 'video/mp4'])('rejects %s', async (type) => {
    expect(await codeOf(run(() => response(200, { 'content-type': type }, 'x')))).toBe('unsupported_type');
  });

  it('reports non-2xx answers', async () => {
    expect(await codeOf(run(() => response(404, { 'content-type': 'text/html' }, 'nope')))).toBe('http_error');
    expect(await codeOf(run(() => response(500, {}, '')))).toBe('http_error');
  });

  it('caps the body at 2 MB and flags truncation', async () => {
    const big = 'a'.repeat(3 * 1024 * 1024);
    const page = await run(() => response(200, { 'content-type': 'text/plain' }, big));
    expect(page.truncated).toBe(true);
    expect(page.text?.length).toBe(2 * 1024 * 1024);
  });

  it('applies the cap AFTER decompression (zip bombs)', async () => {
    const bomb = gzipSync(Buffer.alloc(8 * 1024 * 1024, 0x61));
    expect(bomb.length).toBeLessThan(100_000);
    const page = await run(() => response(200, { 'content-type': 'text/plain', 'content-encoding': 'gzip' }, bomb));
    expect(page.truncated).toBe(true);
    expect(page.text?.length).toBe(2 * 1024 * 1024);
  });

  it('sniffs <meta charset> when the header has none', async () => {
    const body = Buffer.concat([Buffer.from('<html><head><meta charset="iso-8859-1"></head><body><p>caf'), Buffer.from([0xe9]), Buffer.from('</p></body></html>')]);
    const page = await run(() => response(200, { 'content-type': 'text/html' }, body));
    expect(page.text).toContain('café');
  });
});

describe('real transport against a local server', () => {
  let server: Server;
  let port = 0;
  const seen: Array<{ host?: string | undefined; ua?: string | undefined; url?: string | undefined }> = [];

  beforeAll(async () => {
    server = createServer((req: IncomingMessage, res: ServerResponse) => {
      seen.push({ host: req.headers.host, ua: req.headers['user-agent'], url: req.url });
      if (req.url === '/slow') return; // never answers
      if (req.url === '/redirect') {
        res.writeHead(302, { Location: '/final?x=1' }).end();
        return;
      }
      res.writeHead(200, { 'Content-Type': 'text/html' }).end('<html><body><p>Hello from the pinned address.</p></body></html>');
    });
    await new Promise<void>((r) => server.listen(0, '127.0.0.1', r));
    port = (server.address() as AddressInfo).port;
  });
  afterAll(async () => {
    server.closeAllConnections();
    await new Promise((r) => server.close(r));
  });

  // These tests relax ONLY the address policy and port list, so a loopback server can be reached.
  const local = (extra = {}) =>
    createSafeFetch({
      resolve: async () => [{ address: '127.0.0.1', family: 4 }],
      isPublic: () => true,
      allowedPorts: [port],
      ...extra,
    });

  it('connects to the pinned address while keeping the original Host header', async () => {
    const page = await local()(`http://pinned.invalid:${port}/page`);
    expect(page.text).toContain('Hello from the pinned address.');
    const hit = seen.at(-1);
    expect(hit?.host).toBe(`pinned.invalid:${port}`); // the name never touched DNS
    expect(hit?.ua).toContain('VesperArchivist');
  });

  it('follows a redirect with the real transport', async () => {
    const page = await local()(`http://pinned.invalid:${port}/redirect`);
    expect(page.finalUrl).toBe(`http://pinned.invalid:${port}/final?x=1`);
    expect(page.redirects).toBe(1);
  });

  it('times out a server that never answers', async () => {
    const started = Date.now();
    expect(await codeOf(local({ timeoutMs: 300 })(`http://pinned.invalid:${port}/slow`))).toBe('timeout');
    expect(Date.now() - started).toBeLessThan(3000);
  });
});
