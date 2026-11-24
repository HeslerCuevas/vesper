// POST /v1/embed -> 512-d Titan V2 embedding for non-blank text.
import type { BedrockRuntimeClient } from '@aws-sdk/client-bedrock-runtime';
import { embedRequest, type EmbedResponse } from '../contracts/api';
import { ApiException, guard, json, parseBody, type Handler } from '../lib/http';
import { embedText } from '../lib/embed';
import { enforceQuota, type QuotaDeps } from '../lib/quota';
import { bedrock, config as getConfig, quotaDeps } from '../lib/aws';
import { requireConfig } from '../lib/config';

export interface EmbedDeps {
  bedrock: Pick<BedrockRuntimeClient, 'send'>;
  modelId: string;
  quota: QuotaDeps;
}

export function createEmbedHandler(deps: EmbedDeps): Handler {
  return async (event) => {
    const { text } = parseBody(event, embedRequest);
    await enforceQuota(deps.quota, event, 'embed');
    try {
      const embedding = await embedText(deps.bedrock, deps.modelId, text);
      const body: EmbedResponse = { embedding };
      return json(200, body);
    } catch (err) {
      console.error(`embed failed: ${err instanceof Error ? err.name : 'unknown'}`);
      throw new ApiException('upstream_unavailable', 'The embedding service is unavailable. Please retry.');
    }
  };
}

let cached: Handler | undefined;
export const handler: Handler = guard((event) => {
  if (!cached) {
    const c = getConfig();
    requireConfig(c, 'jobsTable');
    cached = createEmbedHandler({ bedrock: bedrock(), modelId: c.embedModelId, quota: quotaDeps() });
  }
  return cached(event);
});
