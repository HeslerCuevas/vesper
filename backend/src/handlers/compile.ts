// POST /v1/compile -> one Markdown document (outline, checklist or executive summary) built from 2..20
// selected cards, with [n] citations. Sonnet writes it through a forced tool call; everything it
// returns is checked here (no first person, no essays or emails, only citations that were sent).
import type { BedrockRuntimeClient } from '@aws-sdk/client-bedrock-runtime';
import { compileRequest, type CompileResponse } from '../contracts/api';
import { AgentError, runAgent } from '../crew/bedrock';
import {
  COMPILE_AGENT,
  COMPILE_MAX_THROTTLE_RETRIES,
  COMPILE_MAX_TOKENS,
  COMPILE_SYSTEM_PROMPT,
  COMPILE_TOOL_SCHEMA,
  checkCompiled,
  compileContent,
  compileModelOutput,
  finishCompiled,
} from '../crew/compile';
import { bedrock, config as getConfig, quotaDeps } from '../lib/aws';
import { requireConfig } from '../lib/config';
import { ApiException, guard, json, parseBody, type Handler } from '../lib/http';
import { enforceQuota, type QuotaDeps } from '../lib/quota';

export interface CompileDeps {
  bedrock: Pick<BedrockRuntimeClient, 'send'>;
  modelId: string;
  quota: QuotaDeps;
  sleep?: (ms: number) => Promise<void>;
  random?: () => number;
}

export function createCompileHandler(deps: CompileDeps): Handler {
  return async (event) => {
    const request = parseBody(event, compileRequest);
    // Compile spends Sonnet like an answer does, so it draws on the same per-client allowance.
    await enforceQuota(deps.quota, event, 'synth');

    const validRefs = new Set(request.cards.map((c) => c.ref));
    let run;
    try {
      run = await runAgent({
        client: deps.bedrock,
        agent: COMPILE_AGENT,
        modelId: deps.modelId,
        system: COMPILE_SYSTEM_PROMPT,
        content: compileContent(request),
        schema: compileModelOutput,
        toolSchema: COMPILE_TOOL_SCHEMA,
        semanticCheck: (output) => checkCompiled(finishCompiled(output.markdown, validRefs), request.mode, validRefs),
        maxTokens: COMPILE_MAX_TOKENS,
        maxThrottleRetries: COMPILE_MAX_THROTTLE_RETRIES,
        ...(deps.sleep ? { sleep: deps.sleep } : {}),
        ...(deps.random ? { random: deps.random } : {}),
      });
    } catch (err) {
      const kind = err instanceof AgentError ? err.kind : 'unknown';
      console.error(`compile failed: ${kind}`);
      if (err instanceof AgentError && err.kind === 'invalid_output') {
        throw new ApiException('synthesis_unavailable', 'These cards could not be compiled.');
      }
      throw new ApiException('upstream_unavailable', 'The compile service is unavailable. Please retry.');
    }

    const body: CompileResponse = { markdown: finishCompiled(run.output.markdown, validRefs) };
    return json(200, body);
  };
}

let cached: Handler | undefined;
export const handler: Handler = guard((event) => {
  if (!cached) {
    const c = getConfig();
    requireConfig(c, 'jobsTable');
    cached = createCompileHandler({ bedrock: bedrock(), modelId: c.sonnetModelId, quota: quotaDeps() });
  }
  return cached(event);
});
