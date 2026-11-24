// Zod mirror of contracts/common.schema.json. The JSON Schemas are the source of truth;
// test/contract/contract.test.ts proves this mirror and Ajv agree on every fixture.
import { z } from 'zod';

export const id = z
  .string()
  .min(1)
  .max(64)
  .regex(/^[A-Za-z0-9_-]+$/);

export const dateTime = z.iso.datetime({ offset: true });
export const nullableDateTime = dateTime.nullable();
export const nonNegativeSeconds = z.number().min(0);
export const unitInterval = z.number().min(0).max(1);
export const hexColor = z.string().regex(/^#[0-9A-Fa-f]{6}$/);
export const sha256 = z.string().regex(/^[0-9a-f]{64}$/);
export const httpUrl = z
  .string()
  .regex(/^https?:\/\//)
  .refine((v) => URL.canParse(v), 'not a valid URI');

export const MODALITIES = ['text', 'audio', 'image', 'url', 'file'] as const;
export const modality = z.enum(MODALITIES);

export const VIBES = [
  'inspired',
  'stressed',
  'excited',
  'skeptical',
  'funny',
  'urgent',
  'reflective',
  'calm',
  'curious',
  'frustrated',
] as const;
export const vibe = z.enum(VIBES);

export const DIGEST_STEPS = [
  'archivist',
  'seer',
  'medium',
  'chronomancer',
  'oracle',
  'embed',
  'context',
] as const;
export const digestStep = z.enum(DIGEST_STEPS);
export type DigestStep = z.infer<typeof digestStep>;

export const WEATHER_CONDITIONS = [
  'clear',
  'partly_cloudy',
  'cloudy',
  'fog',
  'drizzle',
  'rain',
  'snow',
  'thunderstorm',
] as const;
export const weatherCondition = z.enum(WEATHER_CONDITIONS);
export type WeatherCondition = z.infer<typeof weatherCondition>;

export const ENTITY_TYPES = ['person', 'place', 'organization', 'book', 'tool', 'price', 'other'] as const;

export const entity = z
  .object({
    type: z.enum(ENTITY_TYPES),
    name: z.string().min(1).max(200),
    value: z.string().max(200).optional(),
  })
  .strict();
export type Entity = z.infer<typeof entity>;

export const moodProfile = z
  .object({
    primaryVibe: vibe,
    tags: z
      .array(vibe)
      .max(5)
      .refine((a) => new Set(a).size === a.length, 'tags must be unique'),
  })
  .strict();
export type MoodProfile = z.infer<typeof moodProfile>;

export const visualMetadata = z
  .object({
    dominantColors: z.array(z.string().min(1).max(40)).max(8),
    hexPalette: z.array(hexColor).max(8),
    paletteShares: z.array(unitInterval).max(8).optional(),
    layoutTags: z.array(z.string().min(1).max(40)).max(12),
  })
  .strict();
export type VisualMetadata = z.infer<typeof visualMetadata>;

export const transcriptSegment = z
  .object({ text: z.string(), startSec: nonNegativeSeconds, endSec: nonNegativeSeconds })
  .strict();
export type TranscriptSegment = z.infer<typeof transcriptSegment>;

export const structuredTable = z
  .object({
    headers: z.array(z.string()).min(2).max(12),
    rows: z.array(z.array(z.string()).min(2).max(12)).min(2).max(50),
  })
  .strict();
export type StructuredTable = z.infer<typeof structuredTable>;

export const neighborSummary = z
  .object({
    id,
    headline: z.string().max(200),
    summary: z.string().max(1000).optional(),
    createdAt: dateTime,
    entities: z.array(entity).max(20).optional(),
  })
  .strict();
export type NeighborSummary = z.infer<typeof neighborSummary>;

/** Titan V2 vector as carried on the wire (`memory_card.schema.json#/definitions/embedding`). */
export const embedding = z
  .object({
    model: z.string().min(1),
    dims: z.union([z.literal(256), z.literal(512), z.literal(1024)]),
    vector: z.array(z.number()).min(256).max(1024),
  })
  .strict();
export type Embedding = z.infer<typeof embedding>;
