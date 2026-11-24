import type { HttpEvent, HttpResult } from '../../src/lib/http';
import type { JobPatch, JobRecord, JobStore } from '../../src/lib/jobs';
import type { QuotaDeps, QuotaStore } from '../../src/lib/quota';
import { DEFAULT_QUOTA_LIMITS, type QuotaKind } from '../../src/lib/config';

export function makeEvent(opts: {
  body?: unknown;
  rawBody?: string;
  ip?: string;
  method?: string;
  path?: string;
  pathParameters?: Record<string, string>;
} = {}): HttpEvent {
  const body = opts.rawBody ?? (opts.body === undefined ? undefined : JSON.stringify(opts.body));
  return {
    version: '2.0',
    routeKey: `${opts.method ?? 'POST'} ${opts.path ?? '/'}`,
    rawPath: opts.path ?? '/',
    rawQueryString: '',
    headers: { 'content-type': 'application/json' },
    requestContext: {
      accountId: '123456789012',
      apiId: 'api',
      domainName: 'api.example.com',
      domainPrefix: 'api',
      http: {
        method: opts.method ?? 'POST',
        path: opts.path ?? '/',
        protocol: 'HTTP/1.1',
        sourceIp: opts.ip ?? '203.0.113.7',
        userAgent: 'vitest',
      },
      requestId: 'req',
      routeKey: '$default',
      stage: '$default',
      time: '01/Jan/2026:00:00:00 +0000',
      timeEpoch: 0,
    },
    pathParameters: opts.pathParameters,
    ...(body !== undefined ? { body } : {}),
    isBase64Encoded: false,
  } as HttpEvent;
}

export function bodyOf(result: HttpResult): Record<string, unknown> {
  return JSON.parse(result.body ?? 'null') as Record<string, unknown>;
}

/** Quota store that counts per (pk, kind) and honors the limit, like the DynamoDB version. */
export class MemoryQuotaStore implements QuotaStore {
  readonly counters = new Map<string, number>();
  readonly keys: string[] = [];

  async consume(pk: string, kind: QuotaKind, limit: number): Promise<boolean> {
    const k = `${pk}|${kind}`;
    this.keys.push(pk);
    const used = this.counters.get(k) ?? 0;
    if (used >= limit) return false;
    this.counters.set(k, used + 1);
    return true;
  }
}

export function makeQuota(overrides: Partial<Record<QuotaKind, number>> = {}, now?: () => Date) {
  const store = new MemoryQuotaStore();
  const deps: QuotaDeps = {
    store,
    salt: async () => 'test-salt',
    limits: { ...DEFAULT_QUOTA_LIMITS, ...overrides },
    ...(now ? { now } : {}),
  };
  return { store, deps };
}

export class MemoryJobStore implements JobStore {
  readonly jobs = new Map<string, JobRecord>();
  readonly idem = new Map<string, string>();

  async getJob(jobId: string) {
    return this.jobs.get(jobId);
  }
  async createJob(job: JobRecord) {
    if (this.jobs.has(job.jobId)) throw new Error('exists');
    this.jobs.set(job.jobId, structuredClone(job));
  }
  async updateJob(jobId: string, patch: JobPatch) {
    const job = this.jobs.get(jobId);
    if (!job) throw new Error('missing');
    this.jobs.set(jobId, { ...job, ...patch, updatedAt: new Date().toISOString() });
  }
  async getIdempotentJobId(key: string) {
    return this.idem.get(key);
  }
  async claimIdempotency(key: string, jobId: string, replaces?: string) {
    const current = this.idem.get(key);
    if (current === undefined || current === replaces) {
      this.idem.set(key, jobId);
      return { claimed: true, jobId };
    }
    return { claimed: false, jobId: current };
  }
}
