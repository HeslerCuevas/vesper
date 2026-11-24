// Zod mirrors of the HTTP envelope contracts in contracts/ (uploads, embed, context,
// digest acceptance, errors).
import { z } from 'zod';
import { embedding, httpUrl, id, weatherCondition } from './common';
import { jobStatus } from './digest';

export const UPLOAD_KINDS = ['image', 'file', 'audio'] as const;
export const MAX_UPLOAD_BYTES = 26_214_400;

export const uploadRequest = z
  .object({
    cardId: id,
    kind: z.enum(UPLOAD_KINDS),
    mime: z
      .string()
      .max(100)
      .regex(/^[a-z]+\/[a-z0-9.+-]+$/, 'must be a normalized MIME type (lower-case, no ;parameters)'),
    sizeBytes: z.number().int().min(1).max(MAX_UPLOAD_BYTES),
  })
  .strict();
export type UploadRequest = z.infer<typeof uploadRequest>;

export const uploadResponse = z
  .object({
    key: z.string().min(1).max(300),
    url: httpUrl.regex(/^https:\/\//),
    method: z.literal('PUT'),
    headers: z.object({ 'Content-Type': z.string().regex(/^[a-z]+\/[a-z0-9.+-]+$/) }).strict(),
    expiresInSec: z.number().int().min(1).max(3600),
    maxBytes: z.number().int().min(1).max(MAX_UPLOAD_BYTES),
  })
  .strict();
export type UploadResponse = z.infer<typeof uploadResponse>;

export const embedRequest = z
  .object({ text: z.string().min(1).max(8000).regex(/\S/, 'text must contain a non-whitespace character') })
  .strict();
export type EmbedRequest = z.infer<typeof embedRequest>;

export const embedResponse = z
  .object({
    embedding: embedding.refine((e) => e.dims === 512 && e.vector.length === 512, 'expected a 512-d vector'),
  })
  .strict();
export type EmbedResponse = z.infer<typeof embedResponse>;

export const contextRequest = z
  .object({ latitude: z.number().min(-90).max(90), longitude: z.number().min(-180).max(180) })
  .strict();
export type ContextRequest = z.infer<typeof contextRequest>;

export const contextResponse = z
  .object({
    locationName: z.string().min(1).max(120).optional(),
    weatherCondition: weatherCondition.optional(),
    tempC: z.number().min(-90).max(60).optional(),
  })
  .strict();
export type ContextResponse = z.infer<typeof contextResponse>;

export const digestAccepted = z
  .object({ jobId: id, status: jobStatus, deduplicated: z.boolean() })
  .strict();
export type DigestAccepted = z.infer<typeof digestAccepted>;

export const API_ERROR_CODES = [
  'invalid_request',
  'not_found',
  'quota_exhausted',
  'upstream_unavailable',
  'internal',
] as const;
export type ApiErrorCode = (typeof API_ERROR_CODES)[number];

export const apiError = z
  .object({
    code: z.enum(API_ERROR_CODES),
    message: z.string().max(500),
    issues: z
      .array(z.object({ path: z.string().max(200), message: z.string().max(300) }).strict())
      .max(20)
      .optional(),
    retryAfterSec: z.number().int().min(0).optional(),
  })
  .strict();
export type ApiError = z.infer<typeof apiError>;
