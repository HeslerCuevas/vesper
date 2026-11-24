// Asynchronous entry point of the Seance Conductor. The DAG runner arrives with task 5.6;
// until then the job is failed explicitly so a deployed stack never leaves clients polling.
import type { ConductorEvent } from '../conductor/types';
import { config as getConfig, jobStore } from '../lib/aws';
import { requireConfig } from '../lib/config';

export async function handler(event: ConductorEvent): Promise<void> {
  requireConfig(getConfig(), 'jobsTable');
  await jobStore().updateJob(event.jobId, {
    status: 'failed',
    error: { code: 'internal', message: 'The Conductor is not deployed yet.' },
  });
}
