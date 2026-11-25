import { existsSync } from 'node:fs';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';
import { FIXTURES_DIR, MIN_FIXTURES_PER_AGENT, loadAllFixtures } from '../../../crew/evals/fixtures';
import { scoreChronomancer, scoreMedium, scoreOracle } from '../../../crew/evals/score';
import { AGENT_NAMES } from '../../src/contracts/agents';
import { localWeekday, userMessage } from '../../src/crew/agents';

// Offline checks of the eval suite itself (spec 02 task 9.1). The live run is `npm run eval`.
describe('crew eval fixtures', () => {
  const all = loadAllFixtures();

  it.each(AGENT_NAMES)('%s has at least 6 golden fixtures with unique ids', (agent) => {
    const fixtures = all[agent];
    expect(fixtures.length).toBeGreaterThanOrEqual(MIN_FIXTURES_PER_AGENT);
    expect(new Set(fixtures.map((f) => f.id)).size).toBe(fixtures.length);
    for (const f of fixtures) {
      expect(f.id.startsWith(`${agent}-`)).toBe(true);
      expect(Number.isFinite(Date.parse(f.meta.capturedAt))).toBe(true);
      expect(Object.keys(f.expect).length).toBeGreaterThan(0);
    }
  });

  it('every Seer fixture points at an image that exists', () => {
    for (const f of all.seer) {
      for (const image of f.input.images as string[]) expect(existsSync(join(FIXTURES_DIR, image)), image).toBe(true);
    }
  });
});

describe('localWeekday', () => {
  it('names the weekday in the capture timezone, not in UTC', () => {
    expect(localWeekday({ capturedAt: '2026-11-24T16:10:00-04:00', utcOffsetMinutes: -240 })).toBe('Tuesday');
    // 22:30 at UTC-4 is already Wednesday in UTC; the user is still on Tuesday.
    expect(localWeekday({ capturedAt: '2026-11-24T22:30:00-04:00', utcOffsetMinutes: -240 })).toBe('Tuesday');
    expect(localWeekday({ capturedAt: 'not a date', utcOffsetMinutes: 0 })).toBeUndefined();
  });

  it('is part of the capture_meta block the agents read', () => {
    const msg = userMessage(
      'chronomancer',
      { capturedAt: '2026-11-24T16:10:00-04:00', utcOffsetMinutes: -240, modalities: ['text'] },
      'x',
    );
    expect(msg).toContain('localWeekday: Tuesday');
    expect(msg).toContain('nextDays: Wed 2026-11-25, Thu 2026-11-26');
    // Monday is the 14th day count from Tuesday the 24th: Nov 30.
    expect(msg).toContain('Mon 2026-11-30');
  });
});

describe('eval scoring', () => {
  it('matches a due date to the minute, in any offset', () => {
    const item = { title: 'Call Maya', contextSnippet: 'call Maya', dueDate: '2026-11-26T00:00:00Z', dueGranularity: 'time' as const };
    const ok = scoreChronomancer({ actionItems: [item] }, { actions: [{ titleAny: ['maya'], due: ['2026-11-25T20:00:00-04:00'] }] });
    expect(ok.every((c) => c.ok)).toBe(true);
    const bad = scoreChronomancer({ actionItems: [{ ...item, dueDate: '2026-11-26T00:05:00Z' }] }, { actions: [{ titleAny: ['maya'], due: ['2026-11-25T20:00:00-04:00'] }] });
    expect(bad.some((c) => !c.ok)).toBe(true);
  });

  it('fails an expiry that was not asked for', () => {
    const checks = scoreChronomancer({ actionItems: [], expiry: { expiresAt: '2026-12-15T00:00:00Z', sourceSpan: 'December 15th' } }, { expiry: null });
    expect(checks.some((c) => !c.ok)).toBe(true);
  });

  it('counts a missed contradiction and a false alarm', () => {
    const none = { contradictions: [], threads: [], dossierTraits: [] };
    expect(scoreOracle(none, { contradiction: 'n1' }).some((c) => !c.ok)).toBe(true);
    expect(scoreOracle(none, { contradiction: null }).every((c) => c.ok)).toBe(true);
    const flagged = { ...none, contradictions: [{ targetCardId: 'n1', confidence: 0.9, newSpan: 'a', oldSpan: 'b', explanation: 'x' }] };
    expect(scoreOracle(flagged, { contradiction: null }).some((c) => !c.ok)).toBe(true);
  });

  it('requires a table to have the expected shape and a dash for unknown values', () => {
    const out = {
      transcriptSegments: [{ text: 'hello', startSec: 0, endSec: 2 }],
      structuredTable: { headers: ['Laptop', 'Price', 'Battery'], rows: [['Aero', '1200', '10 h'], ['Slate', '900', '\u2014']] },
    };
    const checks = scoreMedium(out, { table: { cols: 3, rows: 2, minUnknown: 1 } }, 5, false);
    expect(checks.every((c) => c.ok)).toBe(true);
  });
});
