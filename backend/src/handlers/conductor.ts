// Asynchronous entry point of the Seance Conductor (invoked with InvocationType=Event by
// digest-start, up to 15 minutes, never retried automatically).
import { GetObjectCommand } from '@aws-sdk/client-s3';
import { runConductor, type ConductorDeps } from '../conductor/conductor';
import type { ConductorEvent } from '../conductor/types';
import { createAgentRunner } from '../crew/agents';
import { bedrock, config as getConfig, jobStore, s3, transcribe } from '../lib/aws';
import { requireConfig } from '../lib/config';
import { embedText } from '../lib/embed';
import { snapshotLinks } from '../lib/links';
import { createSafeFetch } from '../lib/ssrf-fetch';
import { transcribeAudio } from '../lib/transcribe';

const MAX_OBJECT_BYTES = 30 * 1024 * 1024;

function buildDeps(): ConductorDeps {
  const c = getConfig();
  requireConfig(c, 'mediaBucket', 'jobsTable');
  const safeFetch = createSafeFetch();
  return {
    jobs: jobStore(),
    runAgent: createAgentRunner({ client: bedrock(), config: c }),
    embed: (text) => embedText(bedrock(), c.embedModelId, text),
    fetchLinks: (urls) => snapshotLinks(safeFetch, urls),
    loadObject: async (key) => {
      const res = await s3().send(new GetObjectCommand({ Bucket: c.mediaBucket, Key: key }));
      if ((res.ContentLength ?? 0) > MAX_OBJECT_BYTES) throw new Error('object too large');
      if (!res.Body) throw new Error('empty object');
      return res.Body.transformToByteArray();
    },
    transcribe: (audio, jobId) =>
      transcribeAudio({ transcribe: transcribe(), s3: s3(), bucket: c.mediaBucket }, { jobId, ...audio }),
    log: (message) => console.log(message),
  };
}

export async function handler(event: ConductorEvent): Promise<void> {
  try {
    await runConductor(buildDeps(), event);
  } catch (err) {
    // runConductor reports step failures itself; this is a crash. Never leave the client polling.
    console.error(`conductor crashed: ${err instanceof Error ? `${err.name}: ${err.message}` : String(err)}`);
    await jobStore()
      .updateJob(event.jobId, { status: 'failed', error: { code: 'internal', message: 'The digestion crashed. Please retry.' } })
      .catch(() => undefined);
  }
}
