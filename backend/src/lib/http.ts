// Small HTTP layer for API Gateway HTTP API (payload v2) handlers: typed errors, body
// validation against the zod mirrors of contracts/, and a wrapper that never leaks internals.
import type { APIGatewayProxyEventV2, APIGatewayProxyStructuredResultV2 } from 'aws-lambda';
import type { ZodType } from 'zod';
import type { ApiError, ApiErrorCode } from '../contracts/api';

export type HttpEvent = APIGatewayProxyEventV2;
export type HttpResult = APIGatewayProxyStructuredResultV2;

const STATUS: Record<ApiErrorCode, number> = {
  invalid_request: 400,
  not_found: 404,
  quota_exhausted: 429,
  upstream_unavailable: 502,
  synthesis_unavailable: 502,
  internal: 500,
};

export class ApiException extends Error {
  readonly body: ApiError;
  readonly status: number;
  readonly headers: Record<string, string>;

  constructor(code: ApiErrorCode, message: string, extra: Partial<Pick<ApiError, 'issues' | 'retryAfterSec'>> = {}) {
    super(message);
    this.status = STATUS[code];
    this.body = { code, message: message.slice(0, 500), ...extra };
    this.headers = extra.retryAfterSec === undefined ? {} : { 'Retry-After': String(extra.retryAfterSec) };
  }
}

export function json(statusCode: number, body: unknown, headers: Record<string, string> = {}): HttpResult {
  return {
    statusCode,
    headers: { 'Content-Type': 'application/json', 'Cache-Control': 'no-store', ...headers },
    body: JSON.stringify(body),
  };
}

const MAX_BODY_BYTES = 256 * 1024;

/** Parses and validates a JSON request body. Throws a typed 400 on any problem. */
export function parseBody<T>(event: HttpEvent, schema: ZodType<T>): T {
  const raw =
    event.body === undefined || event.body === null
      ? ''
      : event.isBase64Encoded
        ? Buffer.from(event.body, 'base64').toString('utf8')
        : event.body;
  if (Buffer.byteLength(raw, 'utf8') > MAX_BODY_BYTES) {
    throw new ApiException('invalid_request', 'Request body is too large.');
  }
  let parsed: unknown;
  try {
    parsed = JSON.parse(raw);
  } catch {
    throw new ApiException('invalid_request', 'Request body must be valid JSON.');
  }
  const result = schema.safeParse(parsed);
  if (!result.success) {
    const issues = result.error.issues.slice(0, 20).map((i) => ({
      path: i.path.map(String).join('.').slice(0, 200),
      message: i.message.slice(0, 300),
    }));
    throw new ApiException('invalid_request', 'Request body failed validation.', { issues });
  }
  return result.data;
}

export function clientIp(event: HttpEvent): string {
  return event.requestContext?.http?.sourceIp ?? 'unknown';
}

export type Handler = (event: HttpEvent) => Promise<HttpResult>;

/** Maps thrown ApiExceptions to typed responses. Unknown errors become a generic 500. */
export function guard(handler: Handler, log: (msg: string) => void = console.error): Handler {
  return async (event) => {
    try {
      return await handler(event);
    } catch (err) {
      if (err instanceof ApiException) return json(err.status, err.body, err.headers);
      // Never log request bodies, coordinates or IPs: only the error name and message.
      const name = err instanceof Error ? err.name : 'UnknownError';
      const message = err instanceof Error ? err.message : String(err);
      log(`unhandled ${name}: ${message}`);
      const body: ApiError = { code: 'internal', message: 'Something went wrong on our side.' };
      return json(500, body);
    }
  };
}
