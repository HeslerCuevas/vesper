// POST /v1/digest -> create a job, record its idempotency pointer and start the Conductor
// asynchronously. The client polls GET /v1/digest/{jobId}.
import { randomUUID } from 'node:crypto';
import { InvokeCommand, type LambdaClient } from '@aws-sdk/client-lambda';
import { digestAccepted, type DigestAccepted } from '../contracts/api';
import { digestRequest, type DigestRequest } from '../contracts/digest';
import type { ConductorEvent } from '../conductor/types';
import { ApiException, guard, json, parseBody, type Handler } from '../lib/http';
import { JOB_TTL_SEC, idempotencyKey, type JobRecord, type JobStore } from '../lib/jobs';
import { enforceQuota, type QuotaDeps } from '../lib/quota';
import { config as getConfig, jobStore, lambda, quotaDeps } from '../lib/aws';
import { requireConfig } from '../lib/config';

/** Only objects this API presigned may be digested: no arbitrary bucket keys. */
const UPLOAD_KEY = /^uploads\/[A-Za-z0-9_-]{1,64}\/[A-Za-z0-9_-]{1,64}\.[a-z0-9]{1,5}$/;

function assertOwnKeys(request: DigestRequest): void {
  const keys = [...request.mediaKeys.map((m) => m.key), ...(request.audio ? [request.audio.key] : [])];
  const bad = keys.find((k) => !UPLOAD_KEY.test(k));
  if (bad !== undefined) {
    throw new ApiException('invalid_request', 'Media keys must come from POST /v1/uploads.', {
      issues: [{ path: 'mediaKeys', message: 'unrecognized object key' }],
    });
  }
}

export type StartConductor = (event: ConductorEvent) => Promise<void>;

export function createStartConductor(client: Pick<LambdaClient, 'send'>, functionName: string): StartConductor {
  return async (event) => {
    await client.send(
      new InvokeCommand({
        FunctionName: functionName,
        InvocationType: 'Event',
        Payload: Buffer.from(JSON.stringify(event)),
      }),
    );
  };
}

export interface DigestStartDeps {
  jobs: JobStore;
  quota: QuotaDeps;
  start: StartConductor;
  newJobId?: () => string;
  now?: () => Date;
}

function accepted(jobId: string, status: DigestAccepted['status'], deduplicated: boolean) {
  const body: DigestAccepted = digestAccepted.parse({ jobId, status, deduplicated });
  return json(202, body);
}

export function createDigestStartHandler(deps: DigestStartDeps): Handler {
  const newJobId = deps.newJobId ?? (() => `job_${randomUUID().replaceAll('-', '')}`);
  const now = deps.now ?? (() => new Date());

  return async (event) => {
    const request = parseBody(event, digestRequest);
    assertOwnKeys(request);

    // Idempotency: the same card, content and step set maps to one job. A repeat does not
    // spend quota. A job that failed on our side may be started again.
    const idemKey = idempotencyKey(request.cardId, request.contentHash, request.steps);
    const existingId = await deps.jobs.getIdempotentJobId(idemKey);
    let replaces: string | undefined;
    if (existingId) {
      const existing = await deps.jobs.getJob(existingId);
      if (existing && existing.status !== 'failed') return accepted(existing.jobId, existing.status, true);
      replaces = existingId;
    }

    await enforceQuota(deps.quota, event, 'digest');

    const jobId = newJobId();
    const claim = await deps.jobs.claimIdempotency(idemKey, jobId, replaces);
    if (!claim.claimed) {
      const winner = await deps.jobs.getJob(claim.jobId);
      return accepted(claim.jobId, winner?.status ?? 'queued', true);
    }

    const stamp = now();
    const job: JobRecord = {
      jobId,
      cardId: request.cardId,
      status: 'queued',
      steps: Object.fromEntries(request.steps.map((s) => [s, 'pending' as const])),
      result: {},
      createdAt: stamp.toISOString(),
      updatedAt: stamp.toISOString(),
      ttl: Math.floor(stamp.getTime() / 1000) + JOB_TTL_SEC,
    };
    await deps.jobs.createJob(job);

    try {
      await deps.start({ jobId, request });
    } catch (err) {
      await deps.jobs.updateJob(jobId, {
        status: 'failed',
        error: { code: 'upstream_unavailable', message: 'Could not start the digestion.' },
      });
      console.error(`conductor start failed: ${err instanceof Error ? err.name : 'unknown'}`);
      throw new ApiException('upstream_unavailable', 'Could not start the digestion. Please retry.');
    }
    return accepted(jobId, 'queued', false);
  };
}

let cached: Handler | undefined;
export const handler: Handler = guard((event) => {
  if (!cached) {
    const c = getConfig();
    requireConfig(c, 'jobsTable', 'conductorFunction');
    cached = createDigestStartHandler({
      jobs: jobStore(),
      quota: quotaDeps(),
      start: createStartConductor(lambda(), c.conductorFunction),
    });
  }
  return cached(event);
});
