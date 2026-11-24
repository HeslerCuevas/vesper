// Bedrock Converse wrapper for the Seance Crew (spec 02 task 5.2).
//
//  - forced tool use: the model can only answer by calling `emit_<agent>`;
//  - zod validation of the tool input, plus an optional semantic check for rules JSON Schema
//    cannot express (startSec < endSec, table row widths);
//  - exactly ONE repair retry that shows the model its validation error;
//  - exponential backoff with jitter on throttling and transient service errors (3 retries).
import {
  ConverseCommand,
  type BedrockRuntimeClient,
  type ContentBlock,
  type Message,
  type ToolConfiguration,
} from '@aws-sdk/client-bedrock-runtime';
import type { ZodType } from 'zod';

export type AgentErrorKind = 'throttled' | 'invalid_output' | 'upstream';

export class AgentError extends Error {
  constructor(
    readonly kind: AgentErrorKind,
    message: string,
    readonly agent: string,
  ) {
    super(message);
    this.name = 'AgentError';
  }
}

export interface TokenUsage {
  inputTokens: number;
  outputTokens: number;
}

export interface AgentRun<T> {
  output: T;
  /** True when the first answer was invalid and the repair retry produced the result. */
  repaired: boolean;
  usage: TokenUsage;
  /** Number of Converse calls made, throttling retries excluded. */
  attempts: number;
}

export interface RunAgentOptions<T> {
  client: Pick<BedrockRuntimeClient, 'send'>;
  agent: string;
  modelId: string;
  system: string;
  content: ContentBlock[];
  schema: ZodType<T>;
  /** JSON Schema (Draft-07, self-contained) used as the tool input schema. */
  toolSchema: Record<string, unknown>;
  /** Return a message to reject an output that passed the schema. */
  semanticCheck?: (output: T) => string | undefined;
  maxTokens: number;
  maxThrottleRetries?: number;
  sleep?: (ms: number) => Promise<void>;
  random?: () => number;
}

const RETRYABLE = new Set([
  'ThrottlingException',
  'TooManyRequestsException',
  'ServiceUnavailableException',
  'ModelNotReadyException',
  'ModelTimeoutException',
  'InternalServerException',
]);

export const toolNameFor = (agent: string) => `emit_${agent}`;

/** Bedrock tool schemas take plain JSON Schema: drop the identity keywords. */
export function toToolInputSchema(schema: Record<string, unknown>): Record<string, unknown> {
  const { $schema: _s, $id: _i, title: _t, ...rest } = schema;
  return rest;
}

function describeZodError(error: { issues: Array<{ path: PropertyKey[]; message: string }> }): string {
  return error.issues
    .slice(0, 8)
    .map((i) => `${i.path.length ? i.path.map(String).join('.') : '(root)'}: ${i.message}`)
    .join('; ');
}

const defaultSleep = (ms: number) => new Promise<void>((r) => setTimeout(r, ms));

async function converseWithBackoff(
  opts: RunAgentOptions<unknown>,
  messages: Message[],
  toolConfig: ToolConfiguration,
) {
  const retries = opts.maxThrottleRetries ?? 3;
  const sleep = opts.sleep ?? defaultSleep;
  const random = opts.random ?? Math.random;
  for (let attempt = 0; ; attempt++) {
    try {
      return await opts.client.send(
        new ConverseCommand({
          modelId: opts.modelId,
          system: [{ text: opts.system }],
          messages,
          toolConfig,
          inferenceConfig: { maxTokens: opts.maxTokens, temperature: 0 },
        }),
      );
    } catch (err) {
      const name = err instanceof Error ? err.name : '';
      if (!RETRYABLE.has(name)) {
        throw new AgentError('upstream', `${opts.agent}: Bedrock call failed (${name || 'unknown error'})`, opts.agent);
      }
      if (attempt >= retries) {
        throw new AgentError('throttled', `${opts.agent}: Bedrock kept throttling (${name})`, opts.agent);
      }
      const delay = Math.min(8000, 500 * 2 ** attempt) * (0.5 + random());
      await sleep(delay);
    }
  }
}

export async function runAgent<T>(opts: RunAgentOptions<T>): Promise<AgentRun<T>> {
  const name = toolNameFor(opts.agent);
  const toolConfig: ToolConfiguration = {
    tools: [
      {
        toolSpec: {
          name,
          description: `Return the final result of the ${opts.agent}. This is the only way to answer.`,
          inputSchema: { json: toToolInputSchema(opts.toolSchema) as never },
        },
      },
    ],
    toolChoice: { tool: { name } },
  };

  let messages: Message[] = [{ role: 'user', content: opts.content }];
  const usage: TokenUsage = { inputTokens: 0, outputTokens: 0 };

  for (let attempt = 1; attempt <= 2; attempt++) {
    const response = await converseWithBackoff(opts as RunAgentOptions<unknown>, messages, toolConfig);
    usage.inputTokens += response.usage?.inputTokens ?? 0;
    usage.outputTokens += response.usage?.outputTokens ?? 0;

    const assistant = response.output?.message;
    const toolUse = assistant?.content?.find((b) => b.toolUse?.name === name)?.toolUse;

    let problem: string | undefined;
    if (!toolUse) {
      problem =
        response.stopReason === 'max_tokens'
          ? 'The answer was cut off. Call the tool again with a shorter answer.'
          : `You must answer by calling the tool ${name}.`;
    } else {
      const parsed = opts.schema.safeParse(toolUse.input);
      if (!parsed.success) {
        problem = `The tool input failed validation: ${describeZodError(parsed.error)}.`;
      } else {
        const semantic = opts.semanticCheck?.(parsed.data);
        if (semantic === undefined) {
          return { output: parsed.data, repaired: attempt === 2, usage, attempts: attempt };
        }
        problem = `The tool input broke a rule: ${semantic}`;
      }
    }

    if (attempt === 2) {
      throw new AgentError('invalid_output', `${opts.agent}: invalid output after one repair retry (${problem})`, opts.agent);
    }

    const hint = `${problem} Call ${name} again with a corrected input.`;
    if (toolUse && assistant?.content) {
      messages = [
        ...messages,
        { role: 'assistant', content: assistant.content },
        {
          role: 'user',
          content: [{ toolResult: { toolUseId: toolUse.toolUseId, status: 'error', content: [{ text: hint }] } }],
        },
      ];
    } else if (assistant?.content && assistant.content.length > 0) {
      messages = [...messages, { role: 'assistant', content: assistant.content }, { role: 'user', content: [{ text: hint }] }];
    } else {
      // No assistant content to echo: fold the hint into the user turn so roles still alternate.
      const first = messages[0] as Message;
      messages = [{ ...first, content: [...(first.content ?? []), { text: hint }] }];
    }
  }
  /* c8 ignore next */
  throw new AgentError('invalid_output', `${opts.agent}: unreachable`, opts.agent);
}
