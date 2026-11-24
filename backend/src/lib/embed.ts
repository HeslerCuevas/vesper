// Titan Text Embeddings V2 (512 dimensions). Shared by POST /v1/embed and the Conductor.
import { InvokeModelCommand, type BedrockRuntimeClient } from '@aws-sdk/client-bedrock-runtime';
import { z } from 'zod';
import type { Embedding } from '../contracts/common';
import { EMBED_DIMENSIONS } from './config';

const titanResponse = z.object({ embedding: z.array(z.number()).length(EMBED_DIMENSIONS) });

/** Titan V2 caps input at 8,192 tokens. The API contract caps text at 8,000 characters. */
export const MAX_EMBED_CHARS = 8000;

export class EmptyEmbedInputError extends Error {
  constructor() {
    super('Titan V2 rejects empty input');
    this.name = 'EmptyEmbedInputError';
  }
}

export async function embedText(
  client: Pick<BedrockRuntimeClient, 'send'>,
  modelId: string,
  text: string,
): Promise<Embedding> {
  const input = text.trim().slice(0, MAX_EMBED_CHARS);
  if (input.length === 0) throw new EmptyEmbedInputError();

  const response = await client.send(
    new InvokeModelCommand({
      modelId,
      contentType: 'application/json',
      accept: 'application/json',
      body: JSON.stringify({ inputText: input, dimensions: EMBED_DIMENSIONS, normalize: true }),
    }),
  );
  const parsed = titanResponse.parse(JSON.parse(new TextDecoder().decode(response.body)));
  return { model: modelId, dims: EMBED_DIMENSIONS, vector: parsed.embedding };
}
