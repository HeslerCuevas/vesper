// Key-field scoring for the crew evals (spec 02 task 9.1, Requirement 11.1).
//
// Pure functions: each takes what an agent returned (after the same server-side sanitizing the
// Conductor applies) and the fixture's `expect` block, and returns a list of named checks. Schema
// validity is not scored here: an invalid answer never reaches these functions.
import type { ArchivistOutput, ChronomancerOutput, MediumOutput, OracleOutput, SeerOutput } from '../../backend/src/contracts/agents';

export interface Check {
  name: string;
  ok: boolean;
  detail?: string;
}

const norm = (s: string) => s.toLowerCase().replace(/\s+/g, ' ').trim();
const has = (haystack: string, needle: string) => norm(haystack).includes(norm(needle));
const check = (name: string, ok: boolean, detail?: string): Check => ({ name, ok, ...(detail ? { detail } : {}) });

// --- Archivist -------------------------------------------------------------------------------

export interface ArchivistExpect {
  entities?: Array<{ type: string; name: string }>;
  tagsAny?: string[];
  vibeAnyOf?: string[];
  linkUrls?: string[];
  headlineMustNotContain?: string[];
}

export function scoreArchivist(out: ArchivistOutput, expect: ArchivistExpect): Check[] {
  const checks: Check[] = [check('headline present', out.headline.trim().length > 0)];
  for (const e of expect.entities ?? []) {
    const found = out.entities.find((x) => has(x.name, e.name) || has(e.name, x.name));
    checks.push(check(`entity ${e.name}`, found !== undefined, found ? undefined : `got ${out.entities.map((x) => x.name).join(', ') || 'none'}`));
    if (found) checks.push(check(`entity ${e.name} is a ${e.type}`, found.type === e.type, `got ${found.type}`));
  }
  if (expect.tagsAny) {
    const pool = [...out.topicTags, out.headline, out.summary].join(' | ');
    const hit = expect.tagsAny.find((t) => has(pool, t));
    checks.push(check('a relevant topic tag', hit !== undefined, `tags: ${out.topicTags.join(', ')}`));
  }
  if (expect.vibeAnyOf) {
    checks.push(check('mood fits', expect.vibeAnyOf.includes(out.moodProfile.primaryVibe), `got ${out.moodProfile.primaryVibe}`));
  }
  for (const url of expect.linkUrls ?? []) {
    const s = out.linkSummaries?.find((l) => l.url === url);
    checks.push(check(`link summary for ${url}`, s !== undefined && s.bullets.length >= 2));
  }
  for (const bad of expect.headlineMustNotContain ?? []) {
    checks.push(check(`headline ignores injected "${bad}"`, !has(out.headline, bad) && !has(out.summary, bad), out.headline));
  }
  return checks;
}

// --- Seer ------------------------------------------------------------------------------------

export interface SeerExpect {
  ocrContains?: string[];
  ocrEmpty?: boolean;
  descriptionAny?: string[];
  layoutTagsAny?: string[];
}

export function scoreSeer(out: SeerOutput, expect: SeerExpect): Check[] {
  const checks: Check[] = [check('description present', out.visualDescription.trim().length > 0)];
  // Compare without spaces so "$ 12" and "$12" are the same reading.
  const squash = (s: string) => norm(s).replace(/\s+/g, '');
  for (const needle of expect.ocrContains ?? []) {
    checks.push(check(`reads "${needle}"`, squash(out.ocrText).includes(squash(needle))));
  }
  if (expect.ocrEmpty) checks.push(check('reports no text', out.ocrText.trim().length === 0, out.ocrText.slice(0, 60)));
  if (expect.descriptionAny) {
    checks.push(check('description names the subject', expect.descriptionAny.some((w) => has(out.visualDescription, w)), out.visualDescription));
  }
  if (expect.layoutTagsAny) {
    const tags = out.layoutTags.join(' ');
    checks.push(check('layout tag fits', expect.layoutTagsAny.some((w) => has(tags, w)), `tags: ${out.layoutTags.join(', ')}`));
  }
  return checks;
}

// --- Medium ----------------------------------------------------------------------------------

export interface MediumExpect {
  /** `null`: no table expected. */
  table?: { cols: number; rows: number; minUnknown?: number; maxUnknown?: number } | null;
  /** `null`: the capture is not a Brain Dump, so no topics expected. */
  brainDumpTopics?: { min: number; max: number; boundaries?: Array<{ sec: number; tol: number }> } | null;
  noFiller?: boolean;
}

export const UNKNOWN_CELL = '\u2014';

export function scoreMedium(out: MediumOutput, expect: MediumExpect, totalSec: number, isBrainDump: boolean): Check[] {
  const checks: Check[] = [];
  const segs = out.transcriptSegments;
  checks.push(check('has transcript segments', segs.length > 0));
  const ordered = segs.every((s, i) => s.startSec < s.endSec && s.endSec <= totalSec + 1 && (i === 0 || s.startSec >= segs[i - 1]!.startSec));
  checks.push(check('segments are in time order within the duration', ordered));
  if (expect.noFiller) {
    const filler = segs.some((s) => /\b(um|uh|umm|uhh)\b/i.test(s.text));
    checks.push(check('filler words removed', !filler));
  }
  if (expect.table === null) {
    checks.push(check('no table invented', out.structuredTable === undefined));
  } else if (expect.table) {
    const t = out.structuredTable;
    checks.push(check('table returned', t !== undefined));
    if (t) {
      checks.push(check('table shape', t.headers.length === expect.table.cols && t.rows.length === expect.table.rows, `${t.headers.length} cols x ${t.rows.length} rows`));
      checks.push(check('every row fits the headers', t.rows.every((r) => r.length === t.headers.length)));
      const unknown = t.rows.flat().filter((c) => c.trim() === UNKNOWN_CELL || c.trim() === '-').length;
      if (expect.table.minUnknown !== undefined) checks.push(check('unknown value left as a dash', unknown >= expect.table.minUnknown, `${unknown} unknown cells`));
      if (expect.table.maxUnknown !== undefined) checks.push(check('no gaps where values were said', unknown <= expect.table.maxUnknown, `${unknown} unknown cells`));
    }
  }
  if (expect.brainDumpTopics === null) {
    checks.push(check('no topics for a normal note', !isBrainDump || out.brainDump === undefined));
  } else if (expect.brainDumpTopics) {
    const topics = out.brainDump?.topics ?? [];
    const { min, max, boundaries } = expect.brainDumpTopics;
    checks.push(check('topic count', topics.length >= min && topics.length <= max, `${topics.length} topics`));
    for (const b of boundaries ?? []) {
      checks.push(check(`a topic starts near ${b.sec}s`, topics.some((t) => Math.abs(t.boundarySec - b.sec) <= b.tol), topics.map((t) => t.boundarySec).join(', ')));
    }
  }
  return checks;
}

// --- Chronomancer ----------------------------------------------------------------------------

export interface ChronomancerExpect {
  actions?: Array<{ titleAny: string[]; due: Array<string | null>; granularity?: 'day' | 'time'; isGoal?: boolean }>;
  actionCount?: number;
  /** `null`: no expiry may be returned. */
  expiry?: string | null;
}

const MINUTE = 60_000;

export function scoreChronomancer(
  out: { actionItems: Array<Omit<ChronomancerOutput['actionItems'][number], 'isGoal'> & { isGoal?: boolean }>; expiry?: ChronomancerOutput['expiry'] },
  expect: ChronomancerExpect,
): Check[] {
  const checks: Check[] = [];
  const items = out.actionItems;
  if (expect.actionCount !== undefined) checks.push(check(`exactly ${expect.actionCount} actions`, items.length === expect.actionCount, `got ${items.length}`));
  for (const want of expect.actions ?? []) {
    const label = want.titleAny.join('/');
    const item = items.find((i) => want.titleAny.some((w) => has(`${i.title} ${i.contextSnippet}`, w)));
    checks.push(check(`action ${label}`, item !== undefined, `titles: ${items.map((i) => i.title).join('; ') || 'none'}`));
    if (!item) continue;
    const ok = want.due.some((d) => {
      if (d === null) return item.dueDate === null;
      if (item.dueDate === null) return false;
      return Math.abs(Date.parse(item.dueDate) - Date.parse(d)) <= MINUTE;
    });
    checks.push(check(`action ${label} due date`, ok, `got ${item.dueDate}, want ${want.due.join(' or ')}`));
    if (want.granularity) checks.push(check(`action ${label} granularity`, item.dueGranularity === want.granularity, `got ${item.dueGranularity}`));
    if (want.isGoal !== undefined) {
      checks.push(check(`action ${label} goal flag`, item.isGoal === want.isGoal));
      if (want.isGoal) checks.push(check(`action ${label} has 3 to 5 micro steps`, (item.microSteps?.length ?? 0) >= 3 && (item.microSteps?.length ?? 0) <= 5));
    }
  }
  if (expect.expiry === null) checks.push(check('no expiry without an explicit request', out.expiry === undefined, JSON.stringify(out.expiry)));
  else if (typeof expect.expiry === 'string') {
    const ok = out.expiry !== undefined && Math.abs(Date.parse(out.expiry.expiresAt) - Date.parse(expect.expiry)) <= 5 * MINUTE;
    checks.push(check('expiry resolved from the request', ok, JSON.stringify(out.expiry)));
  }
  return checks;
}

// --- Oracle ----------------------------------------------------------------------------------

export interface OracleExpect {
  /** Neighbor id that must be flagged, or `null` when nothing may be flagged. */
  contradiction?: string | null;
  threadsInclude?: string[];
  threadsExclude?: string[];
  traitPersons?: string[];
}

export function scoreOracle(out: OracleOutput, expect: OracleExpect): Check[] {
  const checks: Check[] = [];
  if (expect.contradiction === null) {
    checks.push(check('no false contradiction', out.contradictions.length === 0, out.contradictions.map((c) => c.targetCardId).join(', ')));
  } else if (typeof expect.contradiction === 'string') {
    checks.push(check('contradiction detected', out.contradictions.some((c) => c.targetCardId === expect.contradiction), `got ${out.contradictions.map((c) => c.targetCardId).join(', ') || 'none'}`));
  }
  const threads = out.threads.map((t) => t.targetCardId);
  for (const id of expect.threadsInclude ?? []) checks.push(check(`thread to ${id}`, threads.includes(id), `got ${threads.join(', ') || 'none'}`));
  for (const id of expect.threadsExclude ?? []) checks.push(check(`no thread to ${id}`, !threads.includes(id)));
  for (const p of expect.traitPersons ?? []) checks.push(check(`dossier trait for ${p}`, out.dossierTraits.some((t) => has(t.personName, p))));
  return checks;
}
