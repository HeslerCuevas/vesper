// Zod mirrors of crew/schemas/*.output.schema.json (forced tool-use inputs).
import { z } from 'zod';
import { ENTITY_TYPES, VIBES, dateTime, nonNegativeSeconds, structuredTable } from './common';

const vibe = z.enum(VIBES);
const targetId = z
  .string()
  .min(1)
  .max(64)
  .regex(/^[A-Za-z0-9_-]+$/);

export const archivistOutput = z
  .object({
    headline: z
      .string()
      .max(120)
      .regex(/^\S+(\s+\S+){2,6}$/, 'headline must be 3 to 7 words'),
    summary: z.string().max(1000),
    topicTags: z.array(z.string().min(1).max(40)).min(2).max(5),
    entities: z
      .array(
        z
          .object({
            type: z.enum(ENTITY_TYPES),
            name: z.string().min(1).max(200),
            value: z.string().max(200).optional(),
          })
          .strict(),
      )
      .max(40),
    moodProfile: z
      .object({
        primaryVibe: vibe,
        tags: z
          .array(vibe)
          .max(5)
          .refine((a) => new Set(a).size === a.length, 'tags must be unique'),
      })
      .strict(),
    linkSummaries: z
      .array(
        z
          .object({
            url: z.string().regex(/^https?:\/\//).max(2000),
            bullets: z.array(z.string().min(1).max(300)).min(2).max(3),
          })
          .strict(),
      )
      .max(12)
      .optional(),
  })
  .strict();
export type ArchivistOutput = z.infer<typeof archivistOutput>;

export const seerOutput = z
  .object({
    ocrText: z.string().max(20000),
    visualDescription: z.string().max(500),
    layoutTags: z.array(z.string().min(1).max(40)).max(12),
  })
  .strict();
export type SeerOutput = z.infer<typeof seerOutput>;

export const mediumOutput = z
  .object({
    transcriptSegments: z
      .array(
        z
          .object({ text: z.string().min(1), startSec: nonNegativeSeconds, endSec: nonNegativeSeconds })
          .strict(),
      )
      .max(400),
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
  })
  .strict();
export type MediumOutput = z.infer<typeof mediumOutput>;

const chronoItem = z
  .object({
    title: z.string().min(1).max(200),
    contextSnippet: z.string().max(400),
    dueDate: dateTime.nullable(),
    dueGranularity: z.enum(['day', 'time']).optional(),
    isGoal: z.boolean(),
    microSteps: z.array(z.string().min(1).max(140)).min(3).max(5).optional(),
  })
  .strict()
  .refine((i) => !i.isGoal || i.microSteps !== undefined, {
    message: 'microSteps are required when isGoal is true',
    path: ['microSteps'],
  });

export const chronomancerOutput = z
  .object({
    actionItems: z.array(chronoItem).max(20),
    expiry: z
      .object({ expiresAt: dateTime, sourceSpan: z.string().min(1).max(200) })
      .strict()
      .optional(),
  })
  .strict();
export type ChronomancerOutput = z.infer<typeof chronomancerOutput>;

export const oracleOutput = z
  .object({
    contradictions: z
      .array(
        z
          .object({
            targetCardId: targetId,
            confidence: z.number().min(0).max(1),
            newSpan: z.string().min(1).max(400),
            oldSpan: z.string().min(1).max(400),
            explanation: z.string().max(400),
          })
          .strict(),
      )
      .max(5),
    threads: z
      .array(z.object({ targetCardId: targetId, explanation: z.string().max(400) }).strict())
      .max(5),
    dossierTraits: z
      .array(z.object({ personName: z.string().min(1).max(120), text: z.string().min(1).max(200) }).strict())
      .max(20),
  })
  .strict();
export type OracleOutput = z.infer<typeof oracleOutput>;

export const AGENT_NAMES = ['archivist', 'seer', 'medium', 'chronomancer', 'oracle'] as const;
export type AgentName = (typeof AGENT_NAMES)[number];

export const agentOutputSchemas = {
  archivist: archivistOutput,
  seer: seerOutput,
  medium: mediumOutput,
  chronomancer: chronomancerOutput,
  oracle: oracleOutput,
} as const;
