// POST /v1/synthesize -> 1..6 cited bullets that answer a question from the top search results.
// Sonnet answers through a forced tool call; everything it returns is re-validated here.
import type { BedrockRuntimeClient } from '@aws-sdk/client-bedrock-runtime';
import { synthesizeRequest, type SynthesizeResponse } from '../contracts/api';
import { AgentError, runAgent } from '../crew/bedrock';
import {
  SYNTHESIS_AGENT,
  SYNTHESIS_MAX_THROTTLE_RETRIES,
  SYNTHESIS_MAX_TOKENS,
  SYNTHESIS_SYSTEM_PROMPT,
  SYNTHESIS_TOOL_SCHEMA,
  sanitizeBullets,
  synthesisContent,
  synthesisModelOutput,
} from '../crew/synthesis';
import { bedrock, config as getConfig, quotaDeps } from '../lib/aws';
import { requireConfig } from '../lib/config';
import { ApiException, guard, json, parseBody, type Handler } from '../lib/http';
import { enforceQuota, type QuotaDeps } from '../lib/quota';

export interface SynthesizeDeps {
  bedrock: Pick<BedrockRuntimeClient, 'send'>;
  modelId: string;
  quota: QuotaDeps;
  sleep?: (ms: number) => Promise<void>;
  random?: () => number;
}

export function createSynthesizeHandler(deps: SynthesizeDeps): Handler {
  return async (event) => {
    const request = parseBody(event, synthesizeRequest);
    await enforceQuota(deps.quota, event, 'synth');

    let run;
    try {
      run = await runAgent({
        client: deps.bedrock,
        agent: SYNTHESIS_AGENT,
        modelId: deps.modelId,
        system: SYNTHESIS_SYSTEM_PROMPT,
        content: synthesisContent(request),
        schema: synthesisModelOutput,
        toolSchema: SYNTHESIS_TOOL_SCHEMA,
        maxTokens: SYNTHESIS_MAX_TOKENS,
        maxThrottleRetries: SYNTHESIS_MAX_THROTTLE_RETRIES,
        ...(deps.sleep ? { sleep: deps.sleep } : {}),
        ...(deps.random ? { random: deps.random } : {}),
      });
    } catch (err) {
      const kind = err instanceof AgentError ? err.kind : 'unknown';
      console.error(`synthesize failed: ${kind}`);
      if (err instanceof AgentError && err.kind === 'invalid_output') {
        throw new ApiException('synthesis_unavailable', 'No answer could be written from these cards.');
      }
      throw new ApiException('upstream_unavailable', 'The answer service is unavailable. Please retry.');
    }

    const bullets = sanitizeBullets(run.output, new Set(request.cards.map((c) => c.ref)));
    if (bullets.length === 0) {
      console.error('synthesize failed: no valid bullet');
      throw new ApiException('synthesis_unavailable', 'No answer could be written from these cards.');
    }
    const body: SynthesizeResponse = { bullets };
    return json(200, body);
  };
}

let cached: Handler | undefined;
export const handler: Handler = guard((event) => {
  if (!cached) {
    const c = getConfig();
    requireConfig(c, 'jobsTable');
    cached = createSynthesizeHandler({ bedrock: bedrock(), modelId: c.sonnetModelId, quota: quotaDeps() });
  }
  return cached(event);
});
