// Amazon Transcribe batch job wrapper (spec 02 task 5.5): start, poll, read word timestamps.
// MediaFormat comes from the NORMALIZED MIME type: audio/webm -> webm, audio/mp4 and
// audio/m4a -> mp4 (see transcribeMediaFormat).
import { GetObjectCommand, type S3Client } from '@aws-sdk/client-s3';
import {
  GetTranscriptionJobCommand,
  StartTranscriptionJobCommand,
  type LanguageCode,
  type TranscribeClient,
} from '@aws-sdk/client-transcribe';
import { z } from 'zod';
import { normalizeMime, transcribeMediaFormat } from './mime';

export type TranscribeErrorCode = 'unsupported_media' | 'job_failed' | 'timeout' | 'bad_result';

export class TranscribeError extends Error {
  constructor(
    readonly code: TranscribeErrorCode,
    message: string,
  ) {
    super(message);
    this.name = 'TranscribeError';
  }
}

export interface TranscriptWord {
  /** The word with any trailing punctuation attached ("today."). */
  text: string;
  start: number;
  end: number;
}

export interface Transcript {
  words: TranscriptWord[];
  language?: string;
  durationSec: number;
}

export interface TranscribeDeps {
  transcribe: Pick<TranscribeClient, 'send'>;
  s3: Pick<S3Client, 'send'>;
  bucket: string;
  languageOptions?: string[];
  pollIntervalMs?: number;
  /** Total wait for the job. The Conductor Lambda runs for up to 15 minutes. */
  timeoutMs?: number;
  sleep?: (ms: number) => Promise<void>;
  now?: () => number;
  newSuffix?: () => string;
}

export const DEFAULT_LANGUAGE_OPTIONS = ['en-US', 'es-US', 'es-ES', 'fr-FR', 'pt-BR', 'de-DE', 'it-IT'];

const transcribeJson = z.object({
  results: z.object({
    language_code: z.string().optional(),
    items: z.array(
      z.object({
        type: z.enum(['pronunciation', 'punctuation']),
        start_time: z.string().optional(),
        end_time: z.string().optional(),
        alternatives: z.array(z.object({ content: z.string() })).min(1),
      }),
    ),
  }),
});

/** Parses Transcribe's result JSON into words, attaching punctuation to the previous word. */
export function parseTranscribeResult(json: unknown): { words: TranscriptWord[]; language?: string } {
  const parsed = transcribeJson.safeParse(json);
  if (!parsed.success) throw new TranscribeError('bad_result', 'Unexpected Transcribe result format.');
  const words: TranscriptWord[] = [];
  for (const item of parsed.data.results.items) {
    const content = item.alternatives[0]!.content;
    if (item.type === 'punctuation') {
      const last = words[words.length - 1];
      if (last) last.text += content;
      continue;
    }
    const start = Number(item.start_time);
    const end = Number(item.end_time);
    if (!Number.isFinite(start) || !Number.isFinite(end)) continue;
    words.push({ text: content, start, end: Math.max(end, start) });
  }
  const language = parsed.data.results.language_code;
  return { words, ...(language ? { language } : {}) };
}

const defaultSleep = (ms: number) => new Promise<void>((r) => setTimeout(r, ms));

export interface TranscribeRequest {
  /** Conductor job id, used in the job name and the output key. */
  jobId: string;
  /** S3 key of the uploaded clip. */
  key: string;
  /** Normalized (or raw) MIME type of the clip. */
  mime: string;
  /** Duration declared by the client, used when the result has no words. */
  durationSec: number;
}

export async function transcribeAudio(deps: TranscribeDeps, req: TranscribeRequest): Promise<Transcript> {
  const format = transcribeMediaFormat(req.mime);
  if (!format) {
    throw new TranscribeError('unsupported_media', `Cannot transcribe ${normalizeMime(req.mime) || 'this media type'}.`);
  }
  const sleep = deps.sleep ?? defaultSleep;
  const now = deps.now ?? Date.now;
  const poll = deps.pollIntervalMs ?? 3000;
  const timeout = deps.timeoutMs ?? 8 * 60_000;
  const suffix = (deps.newSuffix ?? (() => Math.random().toString(36).slice(2, 10)))();
  const safeId = req.jobId.replace(/[^0-9A-Za-z._-]/g, '-');
  const jobName = `vesper-${safeId}-${suffix}`.slice(0, 200);
  const outputKey = `transcripts/${jobName}.json`;

  await deps.transcribe.send(
    new StartTranscriptionJobCommand({
      TranscriptionJobName: jobName,
      Media: { MediaFileUri: `s3://${deps.bucket}/${req.key}` },
      MediaFormat: format,
      IdentifyLanguage: true,
      LanguageOptions: (deps.languageOptions ?? DEFAULT_LANGUAGE_OPTIONS) as LanguageCode[],
      OutputBucketName: deps.bucket,
      OutputKey: outputKey,
    }),
  );

  const deadline = now() + timeout;
  for (;;) {
    const { TranscriptionJob: job } = await deps.transcribe.send(new GetTranscriptionJobCommand({ TranscriptionJobName: jobName }));
    const status = job?.TranscriptionJobStatus;
    if (status === 'COMPLETED') break;
    if (status === 'FAILED') {
      throw new TranscribeError('job_failed', `Transcribe job failed: ${job?.FailureReason ?? 'unknown reason'}`);
    }
    if (now() >= deadline) throw new TranscribeError('timeout', `Transcribe did not finish within ${Math.round(timeout / 1000)} s.`);
    await sleep(poll);
  }

  const object = await deps.s3.send(new GetObjectCommand({ Bucket: deps.bucket, Key: outputKey }));
  const body = await object.Body?.transformToString('utf-8');
  if (!body) throw new TranscribeError('bad_result', 'Transcribe produced no result file.');
  let json: unknown;
  try {
    json = JSON.parse(body);
  } catch {
    throw new TranscribeError('bad_result', 'Transcribe result is not valid JSON.');
  }
  const { words, language } = parseTranscribeResult(json);
  const lastEnd = words.reduce((m, w) => Math.max(m, w.end), 0);
  return { words, ...(language ? { language } : {}), durationSec: Math.max(lastEnd, req.durationSec) };
}

export interface LineOptions {
  maxWordsPerLine?: number;
  /** A pause at least this long starts a new line. */
  gapSec?: number;
}

/**
 * Reduces word timestamps to `[t] words` lines for the Medium: a new line starts at a pause, after
 * sentence-ending punctuation, or after `maxWordsPerLine` words. `t` is the start of the first word.
 */
export function reduceToLines(words: readonly TranscriptWord[], opts: LineOptions = {}): string {
  const maxWords = opts.maxWordsPerLine ?? 14;
  const gap = opts.gapSec ?? 0.8;
  const lines: string[] = [];
  let current: TranscriptWord[] = [];
  const flush = () => {
    if (current.length === 0) return;
    lines.push(`[${current[0]!.start.toFixed(1)}] ${current.map((w) => w.text).join(' ')}`);
    current = [];
  };
  for (const w of words) {
    const prev = current[current.length - 1];
    if (prev && (w.start - prev.end >= gap || current.length >= maxWords)) flush();
    current.push(w);
    if (/[.!?…]["')\]]?$/.test(w.text)) flush();
  }
  flush();
  return lines.join('\n');
}

/** Plain transcript text (no timestamps) for the Archivist and the Chronomancer. */
export function plainTranscript(words: readonly TranscriptWord[]): string {
  return words.map((w) => w.text).join(' ');
}
