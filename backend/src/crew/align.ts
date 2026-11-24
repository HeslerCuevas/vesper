// Server-side alignment of Medium output to Transcribe word times (requirement 9.1: +/- 1 s).
// The client (`vesper_core` snapSlices) stays the authority for Brain Dump slices; this just keeps
// obviously wrong numbers from ever leaving the backend.
import type { TranscriptSegment } from '../contracts/common';
import type { TranscriptWord } from '../lib/transcribe';

export const ALIGN_TOLERANCE_SEC = 1;

const clamp = (v: number, lo: number, hi: number) => Math.min(hi, Math.max(lo, v));

function nearest(values: readonly number[], target: number): number | undefined {
  let best: number | undefined;
  let bestD = Number.POSITIVE_INFINITY;
  for (const v of values) {
    const d = Math.abs(v - target);
    if (d < bestD) {
      best = v;
      bestD = d;
    }
  }
  return best;
}

/**
 * Snaps segment edges to word boundaries when one lies within 1 s, clamps to [0, total], keeps
 * time order, removes overlaps and drops empty or inverted segments.
 */
export function alignSegments(
  segments: readonly TranscriptSegment[],
  words: readonly TranscriptWord[],
  totalSec: number,
): TranscriptSegment[] {
  const starts = words.map((w) => w.start);
  const ends = words.map((w) => w.end);
  const out: TranscriptSegment[] = [];
  let cursor = 0;
  for (const seg of [...segments].sort((a, b) => a.startSec - b.startSec || a.endSec - b.endSec)) {
    const text = seg.text.trim();
    if (!text) continue;
    const s0 = nearest(starts, seg.startSec);
    const e0 = nearest(ends, seg.endSec);
    let start = s0 !== undefined && Math.abs(s0 - seg.startSec) <= ALIGN_TOLERANCE_SEC ? s0 : seg.startSec;
    let end = e0 !== undefined && Math.abs(e0 - seg.endSec) <= ALIGN_TOLERANCE_SEC ? e0 : seg.endSec;
    start = clamp(Math.max(start, cursor), 0, totalSec);
    end = clamp(end, 0, totalSec);
    if (end <= start) continue;
    out.push({ text, startSec: start, endSec: end });
    cursor = end;
  }
  return out;
}

/** Snaps Brain Dump topic starts to the nearest word start, keeps them inside (0, total), sorted and unique. */
export function alignTopics(
  topics: ReadonlyArray<{ title: string; boundarySec: number }>,
  words: readonly TranscriptWord[],
  totalSec: number,
): Array<{ title: string; boundarySec: number }> {
  const starts = words.map((w) => w.start);
  const snapped = topics
    .filter((t) => Number.isFinite(t.boundarySec) && t.boundarySec >= 0 && t.boundarySec < totalSec && t.title.trim() !== '')
    .map((t) => ({ title: t.title.trim(), boundarySec: nearest(starts, t.boundarySec) ?? t.boundarySec }))
    .filter((t) => t.boundarySec < totalSec)
    .sort((a, b) => a.boundarySec - b.boundarySec);
  const out: Array<{ title: string; boundarySec: number }> = [];
  for (const t of snapped) {
    if (out.length > 0 && out[out.length - 1]!.boundarySec === t.boundarySec) continue;
    out.push(t);
  }
  return out;
}
