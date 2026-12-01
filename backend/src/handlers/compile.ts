// POST /v1/compile -> one Markdown document (outline, checklist or executive summary) built from 2..20
// selected cards, with [n] citations. Sonnet writes it through a forced tool call; everything it
// returns is checked here (no first person, no essays or emails, only citations that were sent).
import type { BedrockRuntimeClient } from '@aws-sdk/client-bedrock-runtime';
import { compileRequest, microStepsRequest, type CompileResponse, type MicroStepsResponse } from '../contracts/api';
import { AgentError, runAgent } from '../crew/bedrock';
import {
  MICROSTEPS_AGENT,
  MICROSTEPS_MAX_THROTTLE_RETRIES,
  MICROSTEPS_MAX_TOKENS,
  MICROSTEPS_SYSTEM_PROMPT,
  MICROSTEPS_TOOL_SCHEMA,
  checkMicroSteps,
  finishMicroSteps,
  microStepsContent,
  microStepsModelOutput,
} from '../crew/microsteps';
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
import { ApiException, guard, json, parseBody, type Handler, type HttpEvent } from '../lib/http';
import { enforceQuota, type QuotaDeps } from '../lib/quota';

export interface CompileDeps {
  bedrock: Pick<BedrockRuntimeClient, 'send'>;
  modelId: string;
  quota: QuotaDeps;
  sleep?: (ms: number) => Promise<void>;
  random?: () => number;
}

/** Peeks at the body's `mode` without validating it; the chosen schema does all the validation. */
function isMicroSteps(event: HttpEvent): boolean {
  try {
    const raw = event.isBase64Encoded && event.body ? Buffer.from(event.body, 'base64').toString('utf8') : event.body;
    const parsed: unknown = JSON.parse(raw ?? '');
    return typeof parsed === 'object' && parsed !== null && (parsed as { mode?: unknown }).mode === 'microsteps';
  } catch {
    return false; // parseBody reports the real problem
  }
}

async function microSteps(deps: CompileDeps, event: HttpEvent) {
  const request = parseBody(event, microStepsRequest);
  await enforceQuota(deps.quota, event, 'synth');
  let run;
  try {
    run = await runAgent({
      client: deps.bedrock,
      agent: MICROSTEPS_AGENT,
      modelId: deps.modelId,
      system: MICROSTEPS_SYSTEM_PROMPT,
      content: microStepsContent(request),
      schema: microStepsModelOutput,
      toolSchema: MICROSTEPS_TOOL_SCHEMA,
      semanticCheck: (output) => checkMicroSteps(finishMicroSteps(output.steps)),
      maxTokens: MICROSTEPS_MAX_TOKENS,
      maxThrottleRetries: MICROSTEPS_MAX_THROTTLE_RETRIES,
      ...(deps.sleep ? { sleep: deps.sleep } : {}),
      ...(deps.random ? { random: deps.random } : {}),
    });
  } catch (err) {
    const kind = err instanceof AgentError ? err.kind : 'unknown';
    console.error(`microsteps failed: ${kind}`);
    if (err instanceof AgentError && err.kind === 'invalid_output') {
      throw new ApiException('synthesis_unavailable', 'This goal could not be broken into steps.');
    }
    throw new ApiException('upstream_unavailable', 'The compile service is unavailable. Please retry.');
  }
  const body: MicroStepsResponse = { steps: finishMicroSteps(run.output.steps) };
  return json(200, body);
}

export function createCompileHandler(deps: CompileDeps): Handler {
  return async (event) => {
    if (isMicroSteps(event)) return microSteps(deps, event);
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
