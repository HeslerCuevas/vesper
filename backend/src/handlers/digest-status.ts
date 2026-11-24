// GET /v1/digest/{jobId} -> the job as a DigestResult (partial results while running).
import { id } from '../contracts/common';
import type { DigestResult } from '../contracts/digest';
import { ApiException, guard, json, type Handler } from '../lib/http';
import type { JobStore } from '../lib/jobs';
import { config as getConfig, jobStore } from '../lib/aws';
import { requireConfig } from '../lib/config';

export function createDigestStatusHandler(deps: { jobs: JobStore }): Handler {
  return async (event) => {
    const parsed = id.safeParse(event.pathParameters?.jobId);
    if (!parsed.success) {
      throw new ApiException('invalid_request', 'jobId is missing or malformed.', {
        issues: [{ path: 'jobId', message: 'expected 1 to 64 characters of A-Z a-z 0-9 _ -' }],
      });
    }
    const job = await deps.jobs.getJob(parsed.data);
    if (!job) throw new ApiException('not_found', 'No such digestion job (it may have expired).');

    const body: DigestResult = {
      ...job.result,
      jobId: job.jobId,
      cardId: job.cardId,
      status: job.status,
      steps: job.steps,
      ...(job.error ? { error: job.error } : {}),
    };
    return json(200, body);
  };
}

let cached: Handler | undefined;
export const handler: Handler = guard((event) => {
  if (!cached) {
    requireConfig(getConfig(), 'jobsTable');
    cached = createDigestStatusHandler({ jobs: jobStore() });
  }
  return cached(event);
});
