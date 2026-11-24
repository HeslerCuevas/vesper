// Zod mirror of contracts/digest_request.schema.json and contracts/digest_result.schema.json.
import { z } from 'zod';
import {
  dateTime,
  digestStep,
  embedding,
  entity,
  httpUrl,
  id,
  modality,
  moodProfile,
  neighborSummary,
  nonNegativeSeconds,
  nullableDateTime,
  sha256,
  structuredTable,
  transcriptSegment,
  unitInterval,
  visualMetadata,
} from './common';

const mediaKeyString = z.string().min(1).max(300);

export const digestRequest = z
  .object({
    cardId: id,
    contentHash: sha256,
    capturedAt: dateTime,
    timezone: z.string().max(64).optional(),
    utcOffsetMinutes: z.number().int().min(-840).max(840),
    modalities: z
      .array(modality)
      .min(1)
      .refine((a) => new Set(a).size === a.length, 'modalities must be unique'),
    text: z.string().max(50000).optional(),
    urls: z
      .array(httpUrl)
      .max(12)
      .refine((a) => new Set(a).size === a.length, 'urls must be unique'),
    mediaKeys: z
      .array(
        z
          .object({
            key: mediaKeyString,
            kind: z.enum(['image', 'file', 'audio']),
            mime: z.string().regex(/^[a-z]+\/[A-Za-z0-9.+-]+$/),
          })
          .strict(),
      )
      .max(12),
    audio: z
      .object({
        key: mediaKeyString,
        durationSec: z.number().gt(0).max(600),
        brainDump: z.boolean(),
      })
      .strict()
      .optional(),
    neighbors: z.array(neighborSummary).max(5),
    steps: z
      .array(digestStep)
      .min(1)
      .refine((a) => new Set(a).size === a.length, 'steps must be unique'),
  })
  .strict();
export type DigestRequest = z.infer<typeof digestRequest>;

export const STEP_STATUSES = ['pending', 'ok', 'failed', 'skipped'] as const;
export const stepStatus = z.enum(STEP_STATUSES);
export type StepStatus = z.infer<typeof stepStatus>;

export const JOB_STATUSES = ['queued', 'running', 'done', 'failed'] as const;
export const jobStatus = z.enum(JOB_STATUSES);
export type JobStatus = z.infer<typeof jobStatus>;

export const linkArchive = z
  .object({
    url: httpUrl,
    title: z.string().max(300).optional(),
    faviconUrl: z.url().optional(),
    previewImageUrl: z.url().optional(),
    snapshotText: z.string().max(12000).optional(),
    bullets: z.array(z.string().max(300)).max(3),
  })
  .strict();
export type LinkArchive = z.infer<typeof linkArchive>;

export const actionItemDigest = z
  .object({
    title: z.string().min(1).max(200),
    contextSnippet: z.string().max(400),
    dueDate: nullableDateTime,
    dueGranularity: z.enum(['day', 'time']).optional(),
    isGoal: z.boolean().optional(),
    microSteps: z.array(z.string().min(1).max(140)).min(3).max(5).optional(),
  })
  .strict();

export const expiryDigest = z
  .object({ expiresAt: dateTime, sourceSpan: z.string().min(1).max(200) })
  .strict();

export const oracleDigest = z
  .object({
    contradictions: z
      .array(
        z
          .object({
            targetCardId: id,
            confidence: unitInterval,
            newSpan: z.string().min(1).max(400),
            oldSpan: z.string().min(1).max(400),
            explanation: z.string().max(400),
          })
          .strict(),
      )
      .max(5),
    threads: z
      .array(z.object({ targetCardId: id, explanation: z.string().max(400) }).strict())
      .max(5),
    dossierTraits: z
      .array(z.object({ personName: z.string().min(1).max(120), text: z.string().min(1).max(200) }).strict())
      .max(20),
  })
  .strict();
export type OracleDigest = z.infer<typeof oracleDigest>;

export const digestErrorCode = z.enum(['invalid_request', 'quota_exhausted', 'upstream_unavailable', 'internal']);

export const digestResult = z
  .object({
    jobId: id,
    cardId: id,
    status: jobStatus,
    steps: z.partialRecord(digestStep, stepStatus),
    headline: z.string().max(120).optional(),
    summary: z.string().max(1000).optional(),
    topicTags: z.array(z.string().min(1).max(40)).max(8).optional(),
    entities: z.array(entity).max(40).optional(),
    moodProfile: moodProfile.optional(),
    ocrText: z.string().max(20000).optional(),
    visualDescription: z.string().max(500).optional(),
    visualMetadata: visualMetadata.optional(),
    transcriptSegments: z.array(transcriptSegment).optional(),
    brainDump: z
      .object({
        topics: z
          .array(
            z
              .object({ title: z.string().min(1).max(120), boundarySec: nonNegativeSeconds })
              .strict(),
          )
          .min(1)
          .max(20),
      })
      .strict()
      .optional(),
    structuredTable: structuredTable.optional(),
    links: z.array(linkArchive).max(12).optional(),
    actionItems: z.array(actionItemDigest).max(20).optional(),
    expiry: expiryDigest.optional(),
    oracle: oracleDigest.optional(),
    embedding: embedding.optional(),
    error: z.object({ code: digestErrorCode, message: z.string().max(500) }).strict().optional(),
  })
  .strict();
export type DigestResult = z.infer<typeof digestResult>;
