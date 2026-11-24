import type { ConverseCommand } from '@aws-sdk/client-bedrock-runtime';
import { describe, expect, it } from 'vitest';
import { z } from 'zod';
import { AgentError, runAgent, toToolInputSchema } from '../../src/crew/bedrock';

const schema = z.object({ headline: z.string().min(1) }).strict();
const toolSchema = {
  $schema: 'http://json-schema.org/draft-07/schema#',
  $id: 'https://schemas.vesper.invalid/v1/crew/x.json',
  title: 'X',
  type: 'object',
  properties: { headline: { type: 'string' } },
  required: ['headline'],
};

type Reply = Record<string, unknown> | Error;

const toolReply = (input: unknown, toolUseId = 't1') => ({
  output: { message: { role: 'assistant', content: [{ toolUse: { toolUseId, name: 'emit_archivist', input } }] } },
  stopReason: 'tool_use',
  usage: { inputTokens: 100, outputTokens: 20 },
});
const textReply = (text: string, stopReason = 'end_turn') => ({
  output: { message: { role: 'assistant', content: [{ text }] } },
  stopReason,
  usage: { inputTokens: 100, outputTokens: 20 },
});
const throttle = () => Object.assign(new Error('slow down'), { name: 'ThrottlingException' });

function stub(replies: Reply[]) {
  const calls: ConverseCommand['input'][] = [];
  return {
    calls,
    client: {
      send: async (cmd: ConverseCommand) => {
        calls.push(cmd.input);
        const next = replies.shift();
        if (!next) throw new Error('stub exhausted');
        if (next instanceof Error) throw next;
        return next;
      },
    } as never,
  };
}

function run(replies: Reply[], extra: Partial<Parameters<typeof runAgent<z.infer<typeof schema>>>[0]> = {}) {
  const s = stub(replies);
  const sleeps: number[] = [];
  const promise = runAgent({
    client: s.client,
    agent: 'archivist',
    modelId: 'us.anthropic.claude-haiku-4-5-20251001-v1:0',
    system: 'system prompt',
    content: [{ text: 'hello' }],
    schema,
    toolSchema,
    maxTokens: 500,
    sleep: async (ms) => void sleeps.push(ms),
    random: () => 0.5,
    ...extra,
  });
  return { promise, calls: s.calls, sleeps };
}

describe('runAgent', () => {
  it('forces the emit tool, runs at temperature 0 and strips schema identity keys', async () => {
    const { promise, calls } = run([toolReply({ headline: 'Hello there world' })]);
    const result = await promise;
    expect(result.output).toEqual({ headline: 'Hello there world' });
    expect(result.repaired).toBe(false);
    expect(result.usage).toEqual({ inputTokens: 100, outputTokens: 20 });
    const call = calls[0]!;
    expect(call.modelId).toBe('us.anthropic.claude-haiku-4-5-20251001-v1:0');
    expect(call.toolConfig?.toolChoice).toEqual({ tool: { name: 'emit_archivist' } });
    expect(call.inferenceConfig).toEqual({ maxTokens: 500, temperature: 0 });
    const spec = call.toolConfig?.tools?.[0]?.toolSpec;
    expect(spec?.name).toBe('emit_archivist');
    expect(spec?.inputSchema).toEqual({ json: toToolInputSchema(toolSchema) });
    expect(JSON.stringify(spec?.inputSchema)).not.toContain('$schema');
    expect(JSON.stringify(spec?.inputSchema)).not.toContain('$id');
  });

  it('repairs once: the model sees its validation error as a tool result', async () => {
    const { promise, calls } = run([toolReply({ headline: '' }, 'bad1'), toolReply({ headline: 'Fixed headline here' })]);
    const result = await promise;
    expect(result.repaired).toBe(true);
    expect(result.attempts).toBe(2);
    expect(result.usage.inputTokens).toBe(200);
    const second = calls[1]!.messages!;
    expect(second.map((m) => m.role)).toEqual(['user', 'assistant', 'user']);
    const toolResult = second[2]!.content![0]!.toolResult!;
    expect(toolResult.toolUseId).toBe('bad1');
    expect(toolResult.status).toBe('error');
    expect(JSON.stringify(toolResult.content)).toContain('headline');
  });

  it('fails the step after exactly one repair retry', async () => {
    const { promise, calls } = run([toolReply({ nope: 1 }), toolReply({ headline: 5 })]);
    await expect(promise).rejects.toMatchObject({ name: 'AgentError', kind: 'invalid_output', agent: 'archivist' });
    expect(calls).toHaveLength(2);
  });

  it('repairs a reply that never called the tool, keeping roles alternating', async () => {
    const { promise, calls } = run([textReply('Sure! Here is the headline.'), toolReply({ headline: 'Called the tool' })]);
    expect((await promise).repaired).toBe(true);
    expect(calls[1]!.messages!.map((m) => m.role)).toEqual(['user', 'assistant', 'user']);
  });

  it('folds the hint into the user turn when the model returned nothing at all', async () => {
    const empty = { output: { message: { role: 'assistant', content: [] } }, stopReason: 'max_tokens' };
    const { promise, calls } = run([empty, toolReply({ headline: 'Second try works' })]);
    expect((await promise).repaired).toBe(true);
    const messages = calls[1]!.messages!;
    expect(messages.map((m) => m.role)).toEqual(['user']);
    expect(JSON.stringify(messages[0])).toContain('cut off');
  });

  it('applies the semantic check and repairs on its message', async () => {
    const { promise, calls } = run([toolReply({ headline: 'Too short' }), toolReply({ headline: 'Long enough headline' })], {
      semanticCheck: (o) => (o.headline.length < 12 ? 'headline is too short' : undefined),
    });
    expect((await promise).output.headline).toBe('Long enough headline');
    expect(JSON.stringify(calls[1]!.messages)).toContain('headline is too short');
  });

  it('backs off on throttling with growing, jittered delays and then succeeds', async () => {
    const { promise, sleeps, calls } = run([throttle(), throttle(), toolReply({ headline: 'Eventually fine' })]);
    expect((await promise).output.headline).toBe('Eventually fine');
    expect(calls).toHaveLength(3);
    expect(sleeps).toEqual([500, 1000]); // 500 * 2^n * (0.5 + 0.5)
  });

  it('gives up after three throttle retries with kind=throttled', async () => {
    const { promise, calls } = run([throttle(), throttle(), throttle(), throttle()]);
    await expect(promise).rejects.toMatchObject({ kind: 'throttled' });
    expect(calls).toHaveLength(4);
  });

  it('does not retry client errors', async () => {
    const denied = Object.assign(new Error('no access'), { name: 'AccessDeniedException' });
    const { promise, calls } = run([denied]);
    await expect(promise).rejects.toMatchObject({ kind: 'upstream' });
    expect(calls).toHaveLength(1);
  });

  it('throws AgentError instances', async () => {
    const { promise } = run([new Error('boom')]);
    await expect(promise).rejects.toBeInstanceOf(AgentError);
  });
});
