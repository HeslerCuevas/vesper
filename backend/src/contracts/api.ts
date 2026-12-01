// Zod mirrors of the HTTP envelope contracts in contracts/ (uploads, embed, context,
// digest acceptance, synthesis, errors).
import { z } from 'zod';
import { dateTime, embedding, httpUrl, id, weatherCondition } from './common';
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

export const MAX_SYNTHESIS_CARDS = 12;
export const MAX_ANSWER_BULLETS = 6;

export const synthesisCard = z
  .object({
    ref: z.number().int().min(1).max(MAX_SYNTHESIS_CARDS),
    id,
    headline: z.string().max(200),
    summary: z.string().max(1000).optional(),
    snippets: z.array(z.string().max(400)).max(3),
    createdAt: dateTime,
  })
  .strict();
export type SynthesisCard = z.infer<typeof synthesisCard>;

// Uniqueness of refs and ids cannot be expressed in JSON Schema, so only zod enforces it.
export const synthesizeRequest = z
  .object({
    question: z.string().min(1).max(500),
    now: dateTime,
    timezone: z.string().min(1).max(64),
    cards: z.array(synthesisCard).min(1).max(MAX_SYNTHESIS_CARDS),
  })
  .strict()
  .refine((r) => new Set(r.cards.map((c) => c.ref)).size === r.cards.length, {
    path: ['cards'],
    message: 'refs must be unique',
  })
  .refine((r) => new Set(r.cards.map((c) => c.id)).size === r.cards.length, {
    path: ['cards'],
    message: 'ids must be unique',
  });
export type SynthesizeRequest = z.infer<typeof synthesizeRequest>;

export const answerBullet = z
  .object({
    text: z.string().min(1).max(400),
    refs: z
      .array(z.number().int().min(1).max(MAX_SYNTHESIS_CARDS))
      .min(1)
      .max(MAX_SYNTHESIS_CARDS)
      .refine((a) => new Set(a).size === a.length, 'refs must be unique'),
  })
  .strict();
export type AnswerBullet = z.infer<typeof answerBullet>;

export const synthesizeResponse = z
  .object({ bullets: z.array(answerBullet).min(1).max(MAX_ANSWER_BULLETS) })
  .strict();
export type SynthesizeResponse = z.infer<typeof synthesizeResponse>;

// --- Compile (spec 04 requirement 9) -----------------------------------------------------------

export const COMPILE_MODES = ['outline', 'checklist', 'summary'] as const;
export type CompileMode = (typeof COMPILE_MODES)[number];
export const MAX_COMPILE_CARDS = 20;
export const MIN_COMPILE_CARDS = 2;
export const MAX_COMPILE_MARKDOWN_CHARS = 8000;

export const compileCard = z
  .object({
    ref: z.number().int().min(1).max(MAX_COMPILE_CARDS),
    id,
    headline: z.string().max(200),
    summary: z.string().max(1000).optional(),
    snippets: z.array(z.string().max(400)).max(3),
    createdAt: dateTime,
  })
  .strict();
export type CompileCard = z.infer<typeof compileCard>;

// Uniqueness of refs and ids cannot be expressed in JSON Schema, so only zod enforces it.
export const compileRequest = z
  .object({
    mode: z.enum(COMPILE_MODES),
    now: dateTime,
    timezone: z.string().min(1).max(64),
    cards: z.array(compileCard).min(MIN_COMPILE_CARDS).max(MAX_COMPILE_CARDS),
  })
  .strict()
  .refine((r) => new Set(r.cards.map((c) => c.ref)).size === r.cards.length, {
    path: ['cards'],
    message: 'refs must be unique',
  })
  .refine((r) => new Set(r.cards.map((c) => c.id)).size === r.cards.length, {
    path: ['cards'],
    message: 'ids must be unique',
  });
export type CompileRequest = z.infer<typeof compileRequest>;

export const compileResponse = z
  .object({ markdown: z.string().min(1).max(MAX_COMPILE_MARKDOWN_CHARS) })
  .strict();
export type CompileResponse = z.infer<typeof compileResponse>;

// --- Micro-steps (spec 05 task 3.2): POST /v1/compile with mode "microsteps" --------------------

export const MIN_MICRO_STEPS = 3;
export const MAX_MICRO_STEPS = 5;
export const MAX_MICRO_STEP_CHARS = 140;

export const microStepsRequest = z
  .object({
    mode: z.literal('microsteps'),
    now: dateTime,
    timezone: z.string().min(1).max(64),
    goal: z
      .object({
        title: z.string().min(1).max(200),
        contextSnippet: z.string().max(400).optional(),
      })
      .strict(),
  })
  .strict();
export type MicroStepsRequest = z.infer<typeof microStepsRequest>;

export const microStepsResponse = z
  .object({
    steps: z
      .array(z.object({ title: z.string().min(1).max(MAX_MICRO_STEP_CHARS) }).strict())
      .min(MIN_MICRO_STEPS)
      .max(MAX_MICRO_STEPS),
  })
  .strict();
export type MicroStepsResponse = z.infer<typeof microStepsResponse>;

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
  'synthesis_unavailable',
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
