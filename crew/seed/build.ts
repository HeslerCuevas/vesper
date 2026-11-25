// `npm run seed` (spec 02 task 9.2, Requirement 11.3): digests the Phase 1 Guest Vault with the real
// Seance Crew and writes app/assets/seed/guest_vault.json.
//
//   dart run tool/export_seed_source.dart   (in packages/vesper_core)  ->  crew/seed/guest_vault.source.json
//   npm run seed                            (in backend)               ->  app/assets/seed/guest_vault.json
//
// What the crew writes: headline, summary, topic tags, entities, mood, link bullets, voice
// transcripts and tables (Medium), and a Titan V2 embedding for every card. What stays authored,
// because the demo depends on it: card ids and times, raw inputs and media, context stamps, expiry,
// the Brain Dump slices, threads, action items, dossiers and notifications.
//
// Image cards: the committed PNGs are generated stand-ins, so the Seer would describe shapes. The
// authored OCR text and description are handed to the Archivist as the Seer's reading instead.
// Voice cards: the authored transcripts are handed over in place of Transcribe, because the WAV
// files are synthesized tones.
import { readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { sanitizeTable } from '../../backend/src/conductor/conductor';
import { AgentError } from '../../backend/src/crew/bedrock';
import {
  archivistContent,
  createAgentRunner,
  mediumContent,
  type AgentRunner,
  type CaptureMeta,
} from '../../backend/src/crew/agents';
import { bedrock } from '../../backend/src/lib/aws';
import { loadConfig } from '../../backend/src/lib/config';
import { embedText } from '../../backend/src/lib/embed';
import { validateVaultSnapshot } from '../../backend/scripts/vault-contract';

const here = dirname(fileURLToPath(import.meta.url));
const repoRoot = resolve(here, '..', '..');
const SOURCE = join(here, 'guest_vault.source.json');
const OUTPUT = join(repoRoot, 'app', 'assets', 'seed', 'guest_vault.json');
const LOG = join(here, 'last_build.json');

type Json = Record<string, any>;

const clip = (s: string, n: number) => (s.length <= n ? s : s.slice(0, n));
const round6 = (v: number) => Math.round(v * 1e6) / 1e6;

interface Usage {
  inputTokens: number;
  outputTokens: number;
  calls: number;
  repaired: number;
}

/** Wraps the runner: retries an upstream hiccup twice and totals tokens. */
function metered(run: AgentRunner, usage: Usage): AgentRunner {
  return (async (agent: any, content: any, check: any) => {
    for (let attempt = 0; ; attempt++) {
      try {
        const r = await run(agent, content, check);
        usage.calls++;
        usage.inputTokens += r.usage.inputTokens;
        usage.outputTokens += r.usage.outputTokens;
        if (r.repaired) usage.repaired++;
        return r;
      } catch (err) {
        if (attempt >= 2 || !(err instanceof AgentError) || err.kind === 'invalid_output') throw err;
        await new Promise((r) => setTimeout(r, 1500 * (attempt + 1)));
      }
    }
  }) as AgentRunner;
}

async function pool<T, R>(items: T[], size: number, fn: (item: T) => Promise<R>): Promise<R[]> {
  const out: R[] = new Array(items.length);
  let next = 0;
  await Promise.all(
    Array.from({ length: Math.min(size, items.length) }, async () => {
      while (next < items.length) {
        const i = next++;
        out[i] = await fn(items[i]!);
      }
    }),
  );
  return out;
}

const textOf = (card: Json) =>
  (card.rawInputs as Json[])
    .filter((r) => r.kind === 'text' && r.text)
    .map((r) => r.text as string)
    .join('\n');

const transcriptOf = (card: Json) => ((card.transcriptSegments ?? []) as Json[]).map((s) => s.text as string).join(' ');

/** `[12.4] words` lines, the form the Medium reads (the Transcribe reduction in production). */
const linesOf = (card: Json) => ((card.transcriptSegments ?? []) as Json[]).map((s) => `[${(s.startSec as number).toFixed(1)}] ${s.text}`).join('\n');

function metaOf(card: Json): CaptureMeta {
  const audio = (card.rawInputs as Json[]).find((r) => r.kind === 'audio');
  return {
    capturedAt: card.createdAt,
    ...(card.contextStamp?.timezone ? { timezone: card.contextStamp.timezone } : {}),
    utcOffsetMinutes: card.contextStamp?.utcOffsetMinutes ?? 0,
    modalities: card.modalities,
    ...(audio ? { durationSec: audio.durationSec } : {}),
  };
}

/** The text a card's embedding is computed from: the same recipe as the Conductor. */
function embedInput(card: Json, d: { headline: string; summary: string; topicTags: string[] }): string {
  return [
    d.headline,
    d.summary,
    d.topicTags.join(', '),
    card.visualDescription ? [card.visualDescription, clip(card.ocrText ?? '', 500)].filter(Boolean).join(' ') : undefined,
    textOf(card) ? clip(textOf(card), 3000) : undefined,
    transcriptOf(card) ? clip(transcriptOf(card), 2000) : undefined,
  ]
    .filter((p): p is string => Boolean(p && p.trim()))
    .join('\n')
    .slice(0, 8000);
}

async function digestCard(card: Json, all: Json[], run: AgentRunner, embedModel: string, client: ReturnType<typeof bedrock>) {
  const isChild = Boolean(card.brainDumpParentId);
  const isMaster = all.some((c) => c.brainDumpParentId === card.id);
  const links = ((card.linkArchives ?? []) as Json[]).filter((l) => l.snapshotText);
  const meta = metaOf(card);

  const arch = await run(
    'archivist',
    archivistContent({
      meta,
      ...(textOf(card) ? { text: textOf(card) } : {}),
      ...(transcriptOf(card) ? { transcript: transcriptOf(card) } : {}),
      ...(card.visualDescription || card.ocrText
        ? { visual: { ...(card.ocrText ? { ocrText: card.ocrText } : {}), ...(card.visualDescription ? { visualDescription: card.visualDescription } : {}) } }
        : {}),
      links: links.map((l) => ({ url: l.url, ...(l.title ? { title: l.title } : {}), text: l.snapshotText })),
    }),
  );
  const a = arch.output;

  const derived: Json = {
    headline: a.headline,
    summary: a.summary,
    topicTags: a.topicTags,
    entities: a.entities,
    moodProfile: a.moodProfile,
  };

  if (card.linkArchives) {
    const bullets = new Map((a.linkSummaries ?? []).map((s) => [s.url, s.bullets]));
    derived.linkArchives = (card.linkArchives as Json[]).map((l) => ({ ...l, bullets: bullets.get(l.url) ?? l.bullets }));
  }

  // Voice notes: the Medium cleans the transcript and finds comparisons. A Brain Dump master and its
  // children keep their authored segments, because the slices index into that timeline.
  const audio = (card.rawInputs as Json[]).find((r) => r.kind === 'audio');
  let table: Json | undefined;
  if (audio && card.transcriptSegments?.length && !isChild) {
    const med = await run('medium', mediumContent({ meta: { ...meta, brainDump: isMaster }, transcriptLines: linesOf(card) }));
    table = sanitizeTable(med.output.structuredTable);
    const segs = med.output.transcriptSegments;
    const duration = audio.durationSec as number;
    const ordered = segs.length > 0 && segs.every((s, i) => s.startSec < s.endSec && s.endSec <= duration + 0.5 && (i === 0 || s.startSec >= segs[i - 1]!.startSec));
    if (!isMaster && ordered) derived.transcriptSegments = segs;
    if (table) derived.structuredTable = table;
  }

  const emb = await embedText(client, embedModel, embedInput(card, a));
  derived.embedding = { model: emb.model, dims: emb.dims, vector: emb.vector.map(round6) };
  return { derived, repaired: arch.repaired, table: table !== undefined };
}

function formatSnapshot(snapshot: Json): string {
  // Vectors stay on one line each, so the file diffs and reads sanely (same as the Dart exporter).
  const vectors: string[] = [];
  const copy = structuredClone(snapshot);
  for (const card of copy.cards as Json[]) {
    if (card.embedding?.vector) {
      vectors.push(JSON.stringify(card.embedding.vector));
      card.embedding.vector = `@@VECTOR_${vectors.length - 1}@@`;
    }
  }
  let text = JSON.stringify(copy, null, 2);
  vectors.forEach((v, i) => {
    text = text.replace(`"@@VECTOR_${i}@@"`, () => v);
  });
  return `${text}\n`;
}

async function main() {
  const source = JSON.parse(readFileSync(SOURCE, 'utf8')) as Json;
  const config = loadConfig();
  const usage: Usage = { inputTokens: 0, outputTokens: 0, calls: 0, repaired: 0 };
  const client = bedrock();
  const run = metered(createAgentRunner({ client, config }), usage);
  const cards = source.cards as Json[];
  console.log(`Digesting ${cards.length} cards (seed version ${source.seedVersion}) with ${config.haikuModelId} and ${config.embedModelId}`);

  const results = await pool(cards, 3, async (card) => {
    const r = await digestCard(card, cards, run, config.embedModelId, client);
    console.log(`  ${card.id.padEnd(20)} ${r.derived.headline}${r.table ? '  [table]' : ''}`);
    return r;
  });

  const out: Json = {
    ...source,
    cards: cards.map((card, i) => ({
      ...card,
      ...results[i]!.derived,
      digestion: { status: 'indexed', mode: 'remote', failedSteps: [], updatedAt: card.digestion.updatedAt },
    })),
  };

  const errors = validateVaultSnapshot(out, join(repoRoot, 'contracts'));
  if (errors.length > 0) {
    console.error(`The digested vault breaks the vault_snapshot contract:\n${errors.join('\n')}`);
    process.exitCode = 1;
    return;
  }
  writeFileSync(OUTPUT, formatSnapshot(out));
  writeFileSync(
    LOG,
    `${JSON.stringify(
      {
        seedVersion: source.seedVersion,
        embedModel: config.embedModelId,
        textModel: config.haikuModelId,
        cards: cards.length,
        embeddingDims: out.cards[0].embedding.dims,
        tables: results.filter((r) => r.table).length,
        ...usage,
      },
      null,
      2,
    )}\n`,
  );
  console.log(`Wrote ${OUTPUT} (${cards.length} cards, ${usage.calls} agent calls, ${usage.inputTokens} in / ${usage.outputTokens} out tokens)`);
}

main().catch((err) => {
  console.error(err);
  process.exitCode = 1;
});
