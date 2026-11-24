import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';
import type { ConductorEvent } from '../../src/conductor/types';
import { apiError, digestAccepted } from '../../src/contracts/api';
import { digestResult, type DigestRequest } from '../../src/contracts/digest';
import { createDigestStartHandler } from '../../src/handlers/digest-start';
import { createDigestStatusHandler } from '../../src/handlers/digest-status';
import { guard } from '../../src/lib/http';
import { idempotencyKey } from '../../src/lib/jobs';
import { bodyOf, makeEvent, makeQuota, MemoryJobStore } from '../support/fakes';

const fixture = JSON.parse(
  readFileSync(join(__dirname, '..', '..', '..', 'contracts', 'fixtures', 'valid', 'digest_request.voice_brain_dump.json'), 'utf8'),
) as DigestRequest;

function setup(opts: { digestLimit?: number; failStart?: boolean } = {}) {
  const jobs = new MemoryJobStore();
  const started: ConductorEvent[] = [];
  const { deps } = makeQuota(opts.digestLimit === undefined ? {} : { digest: opts.digestLimit });
  let n = 0;
  const start = guard(
    createDigestStartHandler({
      jobs,
      quota: deps,
      newJobId: () => `job_${++n}`,
      now: () => new Date('2026-11-24T12:00:00Z'),
      start: async (e) => {
        if (opts.failStart) throw new Error('lambda down');
        started.push(e);
      },
    }),
    () => {},
  );
  const status = guard(createDigestStatusHandler({ jobs }), () => {});
  return { jobs, started, start, status };
}

const post = (body: unknown, ip?: string) => makeEvent({ body, path: '/v1/digest', ...(ip ? { ip } : {}) });

describe('POST /v1/digest', () => {
  it('creates a queued job, returns 202 and starts the Conductor with the request', async () => {
    const { start, started, jobs } = setup();
    const res = await start(post(fixture));
    expect(res.statusCode).toBe(202);
    expect(digestAccepted.parse(bodyOf(res))).toEqual({ jobId: 'job_1', status: 'queued', deduplicated: false });
    expect(started).toHaveLength(1);
    expect(started[0]?.jobId).toBe('job_1');
    expect(started[0]?.request.cardId).toBe(fixture.cardId);
    const job = jobs.jobs.get('job_1');
    expect(job?.steps).toEqual(Object.fromEntries(fixture.steps.map((s) => [s, 'pending'])));
    expect(job?.ttl).toBe(Math.floor(Date.parse('2026-11-24T12:00:00Z') / 1000) + 24 * 3600);
  });

  it('is idempotent on cardId + contentHash + steps and does not spend quota twice', async () => {
    const { start, started } = setup({ digestLimit: 1 });
    const first = await start(post(fixture));
    const second = await start(post(fixture));
    expect(second.statusCode).toBe(202);
    expect(digestAccepted.parse(bodyOf(second))).toEqual({ jobId: 'job_1', status: 'queued', deduplicated: true });
    expect(digestAccepted.parse(bodyOf(first)).deduplicated).toBe(false);
    expect(started).toHaveLength(1);
  });

  it('treats a different step set (retry of failed steps) as a new job', async () => {
    const { start, started } = setup();
    await start(post(fixture));
    const retry = await start(post({ ...fixture, steps: ['oracle'] }));
    expect(digestAccepted.parse(bodyOf(retry))).toMatchObject({ jobId: 'job_2', deduplicated: false });
    expect(started).toHaveLength(2);
  });

  it('allows starting again after a job failed on our side', async () => {
    const { start, jobs } = setup();
    await start(post(fixture));
    await jobs.updateJob('job_1', { status: 'failed' });
    const again = await start(post(fixture));
    expect(digestAccepted.parse(bodyOf(again))).toEqual({ jobId: 'job_2', status: 'queued', deduplicated: false });
  });

  it('returns 429 quota_exhausted once the daily digest quota is used', async () => {
    const { start } = setup({ digestLimit: 1 });
    await start(post(fixture));
    const res = await start(post({ ...fixture, cardId: 'card_other' }));
    expect(res.statusCode).toBe(429);
    expect(apiError.parse(bodyOf(res)).code).toBe('quota_exhausted');
  });

  it('rejects an invalid request with a typed 400 listing the failing paths', async () => {
    const { start, started } = setup();
    const res = await start(post({ ...fixture, contentHash: 'nope' }));
    expect(res.statusCode).toBe(400);
    const err = apiError.parse(bodyOf(res));
    expect(err.code).toBe('invalid_request');
    expect(err.issues?.some((i) => i.path === 'contentHash')).toBe(true);
    expect(started).toHaveLength(0);
  });

  it('rejects media keys that were not issued by /v1/uploads', async () => {
    const { start } = setup();
    for (const key of ['transcripts/x/y.json', '../secret', 'uploads/../../x.webm', 'uploads/a/b/c.webm']) {
      const res = await start(post({ ...fixture, audio: { ...fixture.audio, key } }));
      expect(res.statusCode, key).toBe(400);
    }
    const media = await start(
      post({ ...fixture, cardId: 'c2', mediaKeys: [{ key: 'other/file.png', kind: 'image', mime: 'image/png' }] }),
    );
    expect(media.statusCode).toBe(400);
  });

  it('marks the job failed and returns 502 when the Conductor cannot be started', async () => {
    const { start, jobs } = setup({ failStart: true });
    const res = await start(post(fixture));
    expect(res.statusCode).toBe(502);
    expect(apiError.parse(bodyOf(res)).code).toBe('upstream_unavailable');
    expect(jobs.jobs.get('job_1')?.status).toBe('failed');
  });
});

describe('GET /v1/digest/{jobId}', () => {
  it('returns a contract-valid partial result while the job runs', async () => {
    const { start, status, jobs } = setup();
    await start(post(fixture));
    await jobs.updateJob('job_1', {
      status: 'running',
      steps: { medium: 'ok', archivist: 'pending' },
      result: { headline: 'Apartment hunting recap', transcriptSegments: [{ text: 'hi', startSec: 0, endSec: 1 }] },
    });
    const res = await status(makeEvent({ method: 'GET', pathParameters: { jobId: 'job_1' } }));
    expect(res.statusCode).toBe(200);
    const body = digestResult.parse(bodyOf(res));
    expect(body).toMatchObject({ jobId: 'job_1', cardId: fixture.cardId, status: 'running', headline: 'Apartment hunting recap' });
    expect(body.steps).toEqual({ medium: 'ok', archivist: 'pending' });
  });

  it('includes the typed error of a failed job', async () => {
    const { start, status, jobs } = setup();
    await start(post(fixture));
    await jobs.updateJob('job_1', { status: 'failed', error: { code: 'upstream_unavailable', message: 'Bedrock throttled' } });
    const body = digestResult.parse(bodyOf(await status(makeEvent({ method: 'GET', pathParameters: { jobId: 'job_1' } }))));
    expect(body.status).toBe('failed');
    expect(body.error?.code).toBe('upstream_unavailable');
  });

  it('returns 404 not_found for an unknown or expired job and 400 for a malformed id', async () => {
    const { status } = setup();
    const missing = await status(makeEvent({ method: 'GET', pathParameters: { jobId: 'job_missing' } }));
    expect(missing.statusCode).toBe(404);
    expect(apiError.parse(bodyOf(missing)).code).toBe('not_found');
    expect((await status(makeEvent({ method: 'GET', pathParameters: { jobId: 'a/../b' } }))).statusCode).toBe(400);
    expect((await status(makeEvent({ method: 'GET' }))).statusCode).toBe(400);
  });
});

describe('idempotencyKey', () => {
  it('is order independent over steps', () => {
    expect(idempotencyKey('c', 'h', ['oracle', 'archivist'])).toBe(idempotencyKey('c', 'h', ['archivist', 'oracle']));
  });
});
