// The Seance Conductor (spec 02 task 5.6): runs the crew DAG for one capture.
//
//   [Archivist || Seer || Medium] -> Chronomancer -> Oracle -> embed
//
// Inputs that several agents need are prepared once and shared: Transcribe words (Medium and
// Archivist), image pixels (Seer and the palette), link snapshots (Archivist). Archivist starts as
// soon as the text, the link snapshots, the transcript and the Seer's reading of the images it
// needs are available, so a voice-only or screenshot-only capture still gets a headline and a
// combo capture is digested jointly (requirement 3.2). Text-only captures start all three at once.
//
// Failure model: every step reports its own status (ok, failed, skipped). A failed step never
// blocks the others, partial results are written to the job after every step, and a job only
// FAILS when every step that ran failed.
import type { ChronomancerOutput, OracleOutput } from '../contracts/agents';
import type { DigestStep, Embedding, StructuredTable, VisualMetadata } from '../contracts/common';
import type { DigestRequest, LinkArchive, StepStatus } from '../contracts/digest';
import {
  archivistContent,
  chronomancerContent,
  clip,
  mediumContent,
  oracleContent,
  oracleNeighborText,
  oracleNewCardText,
  seerContent,
  type AgentRunner,
  type CaptureMeta,
  type OracleNeighbor,
  type SeerImage,
} from '../crew/agents';
import { alignSegments, alignTopics } from '../crew/align';
import { prepareImageForModel, type PreparedImage } from '../lib/image';
import type { JobPatch, JobRecord, JobStore } from '../lib/jobs';
import type { LinkSnapshot } from '../lib/links';
import { audioMimeFromKey } from '../lib/mime';
import { extractPalette, toVisualPalette } from '../lib/palette';
import { plainTranscript, reduceToLines, type Transcript } from '../lib/transcribe';
import type { ConductorEvent } from './types';

export interface ConductorDeps {
  jobs: JobStore;
  runAgent: AgentRunner;
  embed: (text: string) => Promise<Embedding>;
  fetchLinks: (urls: string[]) => Promise<LinkSnapshot[]>;
  loadObject: (key: string) => Promise<Uint8Array>;
  transcribe: (audio: { key: string; mime: string; durationSec: number }, jobId: string) => Promise<Transcript>;
  log?: (message: string) => void;
}

type Outcome<T> = { status: 'ok'; value: T } | { status: 'failed'; reason: string } | { status: 'skipped' };
type ResultFields = JobRecord['result'];

export const MIN_CONTRADICTION_CONFIDENCE = 0.7;
const MAX_IMAGES = 2;
const EM_DASH = '—';

const norm = (s: string) => s.toLowerCase().replace(/\s+/g, ' ').trim();
const reasonOf = (err: unknown) => (err instanceof Error ? `${err.name}: ${err.message}` : String(err));

// --- Pure post-processing, exported for tests ------------------------------------------------

/**
 * Chronomancer output the server can check without a model: unparsable or implausible dates are
 * cleared, an expiry survives only if it lies after the capture and quotes words from the capture.
 */
export function sanitizeChronomancer(
  out: ChronomancerOutput,
  capturedAt: string,
  captureText: string,
): Pick<ResultFields, 'actionItems' | 'expiry'> {
  const captured = Date.parse(capturedAt);
  const earliest = captured - 24 * 3600 * 1000;
  const latest = captured + 10 * 365 * 24 * 3600 * 1000;
  const actionItems = out.actionItems.map((item) => {
    const due = item.dueDate === null ? Number.NaN : Date.parse(item.dueDate);
    const ok = Number.isFinite(due) && due >= earliest && due <= latest;
    const { dueGranularity, dueDate: _due, ...rest } = item;
    return ok
      ? { ...rest, dueDate: item.dueDate, ...(dueGranularity ? { dueGranularity } : {}) }
      : { ...rest, dueDate: null };
  });

  let expiry: ChronomancerOutput['expiry'];
  if (out.expiry) {
    const at = Date.parse(out.expiry.expiresAt);
    const quoted = norm(captureText).includes(norm(out.expiry.sourceSpan));
    if (Number.isFinite(at) && at > captured && at <= latest && quoted) expiry = out.expiry;
  }
  return { actionItems, ...(expiry ? { expiry } : {}) };
}

/** Oracle output the server can verify: confidence bar, real neighbors, verbatim quotes. */
export function sanitizeOracle(
  out: OracleOutput,
  newCardText: string,
  neighbors: ReadonlyArray<{ id: string; text: string }>,
  selfId: string,
): OracleOutput {
  const byId = new Map(neighbors.filter((n) => n.id !== selfId).map((n) => [n.id, n.text]));
  const haystack = norm(newCardText);
  const seenTargets = new Set<string>();

  const contradictions = out.contradictions
    .filter((c) => c.confidence >= MIN_CONTRADICTION_CONFIDENCE)
    .filter((c) => {
      const old = byId.get(c.targetCardId);
      return old !== undefined && haystack.includes(norm(c.newSpan)) && norm(old).includes(norm(c.oldSpan));
    })
    .filter((c) => !seenTargets.has(c.targetCardId) && seenTargets.add(c.targetCardId))
    .slice(0, 5);

  const threadTargets = new Set<string>();
  const threads = out.threads
    .filter((t) => byId.has(t.targetCardId))
    .filter((t) => !threadTargets.has(t.targetCardId) && threadTargets.add(t.targetCardId))
    .slice(0, 5);

  const traitKeys = new Set<string>();
  const dossierTraits = out.dossierTraits.filter((t) => {
    const key = `${norm(t.personName)}|${norm(t.text)}`;
    return !traitKeys.has(key) && traitKeys.add(key);
  });
  return { contradictions, threads, dossierTraits };
}

/** A table is kept only when every row fits its headers: short rows are padded, long rows drop it. */
export function sanitizeTable(table: StructuredTable | undefined): StructuredTable | undefined {
  if (!table) return undefined;
  const width = table.headers.length;
  if (table.rows.some((r) => r.length > width)) return undefined;
  const rows = table.rows.map((r) => [...r, ...Array<string>(width - r.length).fill(EM_DASH)]);
  return rows.length >= 2 && width >= 2 ? { headers: table.headers, rows } : undefined;
}

// --- The run ---------------------------------------------------------------------------------

class JobWriter {
  steps: Partial<Record<DigestStep, StepStatus>>;
  result: ResultFields = {};
  status: JobRecord['status'] = 'running';
  private queue: Promise<void> = Promise.resolve();

  constructor(
    private readonly jobs: JobStore,
    private readonly jobId: string,
    steps: readonly DigestStep[],
    private readonly log: (m: string) => void,
  ) {
    this.steps = Object.fromEntries(steps.map((s) => [s, 'pending' as const]));
  }

  /** Writes are chained so an older snapshot can never overwrite a newer one. */
  flush(extra: JobPatch = {}): Promise<void> {
    const patch: JobPatch = { status: this.status, steps: { ...this.steps }, result: { ...this.result }, ...extra };
    this.queue = this.queue
      .then(() => this.jobs.updateJob(this.jobId, patch))
      .catch((err) => this.log(`job write failed: ${reasonOf(err)}`));
    return this.queue;
  }
}

export async function runConductor(deps: ConductorDeps, event: ConductorEvent): Promise<void> {
  const { jobId, request } = event;
  const log = deps.log ?? (() => {});
  const requested = new Set<DigestStep>(request.steps);
  const writer = new JobWriter(deps.jobs, jobId, request.steps, log);
  await writer.flush();

  const meta: CaptureMeta = {
    capturedAt: request.capturedAt,
    ...(request.timezone ? { timezone: request.timezone } : {}),
    utcOffsetMinutes: request.utcOffsetMinutes,
    modalities: request.modalities,
    ...(request.audio ? { brainDump: request.audio.brainDump, durationSec: request.audio.durationSec } : {}),
  };

  const text = request.text?.trim() ?? '';
  const imageRefs = request.mediaKeys.filter((m) => m.kind === 'image').slice(0, MAX_IMAGES);
  const audio = request.audio;
  const hasInputs = text !== '' || request.urls.length > 0 || imageRefs.length > 0 || audio !== undefined;

  // What must run (a retry of one step still needs its inputs; those extra results stay internal).
  const needArchivist = requested.has('archivist') || requested.has('chronomancer') || requested.has('oracle') || requested.has('embed');
  const needSeer = imageRefs.length > 0 && (requested.has('seer') || needArchivist);
  const needTranscript = audio !== undefined && (requested.has('medium') || needArchivist);
  const needLinks = request.urls.length > 0 && needArchivist;

  /** Records a step outcome and, for reported steps, its fields. */
  const record = async <T>(name: DigestStep, outcome: Outcome<T>, fields?: (value: T) => ResultFields): Promise<Outcome<T>> => {
    if (outcome.status === 'failed') log(`step ${name} failed: ${outcome.reason}`);
    if (requested.has(name)) {
      writer.steps[name] = outcome.status;
      if (outcome.status === 'ok' && fields) Object.assign(writer.result, fields(outcome.value));
      await writer.flush();
    }
    return outcome;
  };
  const attempt = async <T>(fn: () => Promise<T>): Promise<Outcome<T>> => {
    try {
      return { status: 'ok', value: await fn() };
    } catch (err) {
      return { status: 'failed', reason: reasonOf(err) };
    }
  };

  // --- Shared inputs ---------------------------------------------------------------------
  const transcriptP: Promise<Outcome<Transcript>> = needTranscript
    ? attempt(() => {
        const mime = request.mediaKeys.find((m) => m.key === audio!.key)?.mime ?? audioMimeFromKey(audio!.key) ?? '';
        return deps.transcribe({ key: audio!.key, mime, durationSec: audio!.durationSec }, jobId);
      })
    : Promise.resolve({ status: 'skipped' });

  const linksP: Promise<LinkSnapshot[]> = needLinks
    ? deps.fetchLinks(request.urls).catch((err) => {
        log(`link fetch failed: ${reasonOf(err)}`);
        return request.urls.map((url) => ({ url, text: '', error: 'network' as const }));
      })
    : Promise.resolve([]);

  const imagesP: Promise<PreparedImage[]> = needSeer
    ? Promise.all(
        imageRefs.map(async (ref) => {
          try {
            return prepareImageForModel(await deps.loadObject(ref.key));
          } catch (err) {
            log(`image ${ref.key} unusable: ${reasonOf(err)}`);
            return undefined;
          }
        }),
      ).then((all) => all.filter((p): p is PreparedImage => p !== undefined))
    : Promise.resolve([]);

  // --- Seer -------------------------------------------------------------------------------
  interface SeerResult {
    ocrText: string;
    visualDescription: string;
    visualMetadata: VisualMetadata;
  }
  const seerP: Promise<Outcome<SeerResult>> = (async () => {
    if (imageRefs.length === 0) return record<SeerResult>('seer', { status: 'skipped' });
    if (!needSeer) return { status: 'skipped' } as const;
    const prepared = await imagesP;
    if (prepared.length === 0) return record<SeerResult>('seer', { status: 'failed', reason: 'no usable image' });
    const outcome = await attempt(async () => {
      const images: SeerImage[] = prepared.map((p) => ({ format: p.format, bytes: p.bytes }));
      const run = await deps.runAgent('seer', seerContent({ meta, ...(text ? { caption: text } : {}), images }));
      const palette = toVisualPalette(extractPalette(prepared.flatMap((p) => (p.pixels ? [p.pixels] : []))));
      const visualMetadata: VisualMetadata = { ...palette, layoutTags: run.output.layoutTags };
      return { ocrText: run.output.ocrText, visualDescription: run.output.visualDescription, visualMetadata };
    });
    return record('seer', outcome, (v) => v);
  })();

  // --- Medium -----------------------------------------------------------------------------
  interface MediumResult {
    transcriptSegments: NonNullable<ResultFields['transcriptSegments']>;
    brainDump?: NonNullable<ResultFields['brainDump']>;
    structuredTable?: StructuredTable;
  }
  const mediumP: Promise<Outcome<MediumResult>> = (async () => {
    if (!audio) return record<MediumResult>('medium', { status: 'skipped' });
    if (!requested.has('medium')) return { status: 'skipped' } as const;
    const transcript = await transcriptP;
    if (transcript.status !== 'ok') {
      return record<MediumResult>('medium', { status: 'failed', reason: transcript.status === 'failed' ? transcript.reason : 'no transcript' });
    }
    const { words, durationSec } = transcript.value;
    if (words.length === 0) {
      return record<MediumResult>('medium', { status: 'ok', value: { transcriptSegments: [] } }, (v) => v);
    }
    const outcome = await attempt(async () => {
      const run = await deps.runAgent('medium', mediumContent({ meta: { ...meta, durationSec }, transcriptLines: reduceToLines(words) }));
      const table = sanitizeTable(run.output.structuredTable);
      const topics = audio.brainDump && run.output.brainDump ? alignTopics(run.output.brainDump.topics, words, durationSec) : [];
      return {
        transcriptSegments: alignSegments(run.output.transcriptSegments, words, durationSec),
        ...(topics.length > 0 ? { brainDump: { topics } } : {}),
        ...(table ? { structuredTable: table } : {}),
      } satisfies MediumResult;
    });
    return record('medium', outcome, (v) => v);
  })();

  // --- Archivist --------------------------------------------------------------------------
  interface ArchivistResult {
    headline: string;
    summary: string;
    topicTags: string[];
    entities: NonNullable<ResultFields['entities']>;
    moodProfile: NonNullable<ResultFields['moodProfile']>;
    links: LinkArchive[];
  }
  const archivistP: Promise<Outcome<ArchivistResult>> = (async () => {
    if (!hasInputs) return record<ArchivistResult>('archivist', { status: 'skipped' });
    if (!needArchivist) return { status: 'skipped' } as const;
    const [links, transcript, seer] = await Promise.all([linksP, transcriptP, seerP]);
    const transcriptText = transcript.status === 'ok' ? plainTranscript(transcript.value.words) : '';
    const visual = seer.status === 'ok' ? seer.value : undefined;
    const usableLinks = links.filter((l) => l.text.trim() !== '');
    const hasMaterial = text !== '' || transcriptText !== '' || visual !== undefined || usableLinks.length > 0;
    if (!hasMaterial) {
      return record<ArchivistResult>('archivist', { status: 'failed', reason: 'nothing readable in this capture (links unreachable, no transcript)' });
    }
    const outcome = await attempt(async () => {
      const run = await deps.runAgent(
        'archivist',
        archivistContent({
          meta,
          ...(text ? { text } : {}),
          ...(transcriptText ? { transcript: transcriptText } : {}),
          ...(visual ? { visual: { ocrText: visual.ocrText, visualDescription: visual.visualDescription } } : {}),
          links: usableLinks.map((l) => ({ url: l.url, ...(l.title ? { title: l.title } : {}), text: l.text })),
        }),
      );
      const bullets = new Map((run.output.linkSummaries ?? []).map((s) => [s.url, s.bullets]));
      const linkArchives: LinkArchive[] = links.map((l) => ({
        url: l.url,
        ...(l.title ? { title: l.title } : {}),
        ...(l.faviconUrl ? { faviconUrl: l.faviconUrl } : {}),
        ...(l.previewImageUrl ? { previewImageUrl: l.previewImageUrl } : {}),
        ...(l.text ? { snapshotText: l.text.slice(0, 12_000) } : {}),
        bullets: (bullets.get(l.url) ?? []).slice(0, 3),
      }));
      return {
        headline: run.output.headline,
        summary: run.output.summary,
        topicTags: run.output.topicTags,
        entities: run.output.entities,
        moodProfile: run.output.moodProfile,
        links: linkArchives,
      };
    });
    return record('archivist', outcome, ({ links: l, ...rest }) => ({ ...rest, ...(l.length > 0 ? { links: l } : {}) }));
  })();

  // The DAG's first layer completes before the Chronomancer starts.
  const [archivist, seer] = await Promise.all([archivistP, seerP, mediumP]);
  const transcript = await transcriptP;
  const transcriptText = transcript.status === 'ok' ? plainTranscript(transcript.value.words) : '';
  const digest = archivist.status === 'ok' ? archivist.value : undefined;
  const visual = seer.status === 'ok' ? seer.value : undefined;
  const captureText = [text, transcriptText, visual?.ocrText ?? ''].filter(Boolean).join('\n');
  const material = captureText !== '' || digest !== undefined || visual !== undefined;

  // --- Chronomancer -----------------------------------------------------------------------
  if (requested.has('chronomancer')) {
    if (!material) {
      await record('chronomancer', { status: 'skipped' });
    } else {
      await record(
        'chronomancer',
        await attempt(async () => {
          const run = await deps.runAgent(
            'chronomancer',
            chronomancerContent({
              meta,
              ...(text ? { text } : {}),
              ...(transcriptText ? { transcript: transcriptText } : {}),
              ...(digest ? { headline: digest.headline, summary: digest.summary } : {}),
              ...(visual?.ocrText ? { ocrText: visual.ocrText } : {}),
              ...(digest ? { linkBullets: digest.links.flatMap((l) => l.bullets) } : {}),
            }),
          );
          return sanitizeChronomancer(run.output, request.capturedAt, captureText);
        }),
        (v) => v,
      );
    }
  }

  // --- Oracle -----------------------------------------------------------------------------
  if (requested.has('oracle')) {
    const neighbors: OracleNeighbor[] = request.neighbors
      .filter((n) => n.id !== request.cardId)
      .map((n) => ({
        id: n.id,
        headline: n.headline,
        ...(n.summary ? { summary: n.summary } : {}),
        createdAt: n.createdAt,
      }));
    if (neighbors.length === 0 || !material) {
      await record('oracle', { status: 'skipped' });
    } else {
      await record(
        'oracle',
        await attempt(async () => {
          const newCard = {
            ...(digest ? { headline: digest.headline, summary: digest.summary } : {}),
            ...(text ? { text } : {}),
            ...(transcriptText ? { transcript: transcriptText } : {}),
          };
          const run = await deps.runAgent(
            'oracle',
            oracleContent({ meta, ...newCard, ...(digest ? { entities: digest.entities } : {}), neighbors }),
          );
          return sanitizeOracle(
            run.output,
            `${oracleNewCardText(newCard)}\n${visual?.ocrText ?? ''}`,
            neighbors.map((n) => ({ id: n.id, text: oracleNeighborText(n) })),
            request.cardId,
          );
        }),
        (oracleOut) => ({ oracle: oracleOut }),
      );
    }
  }

  // --- Embedding --------------------------------------------------------------------------
  if (requested.has('embed')) {
    const embedText = [
      digest?.headline,
      digest?.summary,
      digest?.topicTags.join(', '),
      visual ? [visual.visualDescription, clip(visual.ocrText, 500)].filter(Boolean).join(' ') : undefined,
      text ? clip(text, 3000) : undefined,
      transcriptText ? clip(transcriptText, 2000) : undefined,
    ]
      .filter((p): p is string => Boolean(p && p.trim()))
      .join('\n')
      .slice(0, 8000);
    // Titan V2 rejects empty input: nothing to embed means the step is skipped, never sent blank.
    if (embedText.trim() === '') {
      await record('embed', { status: 'skipped' });
    } else {
      await record('embed', await attempt(() => deps.embed(embedText)), (embedding) => ({ embedding }));
    }
  }

  // The client-side context step is not run here.
  if (requested.has('context')) await record('context', { status: 'skipped' });

  // --- Finish -----------------------------------------------------------------------------
  const reported = [...requested].map((s) => writer.steps[s]);
  const ranSomething = reported.some((s) => s === 'ok' || s === 'failed');
  const allFailed = ranSomething && !reported.some((s) => s === 'ok');
  writer.status = allFailed ? 'failed' : 'done';
  await writer.flush(
    allFailed ? { error: { code: 'upstream_unavailable', message: 'Every digestion step failed. Please retry later.' } } : {},
  );
}

