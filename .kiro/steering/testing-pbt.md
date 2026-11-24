---
inclusion: fileMatch
fileMatchPattern: ["packages/**", "**/test/**", "backend/test/**"]
---

# Testing & Property-Based Testing

## Layers

| Layer | Where | Tooling | Runs |
|---|---|---|---|
| Domain PBT + unit | `packages/vesper_core/test/` | `test` + `kiri_check` | Every core edit (hook), every CI run |
| Contract | `packages/vesper_core/test/contract/`, `backend/test/contract/` | JSON Schema fixtures in `contracts/fixtures/` | When contracts change, and in CI |
| Widget + golden | `app/test/` | `flutter_test`, goldens at 390×844, 1280×720, 1440×900 | UI tasks, CI |
| Backend unit | `backend/test/` | `vitest` + `fast-check` | Backend edits, CI |
| Crew evals | `crew/evals/` | golden fixtures, scored by schema validity + key-field checks | Before any prompt change |

Run targeted suites while iterating (`dart test test/decay_test.dart`). Run the full
suite before a milestone commit.

## PBT conventions (`kiri_check`)

- Tag property tests `@Tags(['pbt'])` and name them `property: <invariant>`.
- Default 300 runs per property in CI and 100 locally (`KIRI_RUNS` env var).
- Generators live in `test/support/arbitraries.dart` and produce valid domain objects
  (cards, threads, action items, transcripts) with edge cases built in: empty
  strings, zero durations, clock at DST boundaries, leap days, and equal timestamps.
- All time comes from an injected `Clock`. Properties drive arbitrary clock jumps,
  including backwards.
- Stateful properties (expiry lifecycle, task sync, thread graph) use `kiri_check`
  stateful testing with a simple model and command generators.
- When a property fails, keep the shrunk counterexample as a named regression unit
  test next to it.

## Core invariants (each one has a PBT suite — see spec 01 design §PBT)

1. **Decay:** prominence is non-increasing in age, stays within [0.45, 1.0], is exactly
   1.0 for pinned cards and for ages ≤ 3 days, and text contrast stays ≥ 4.5:1 for every
   text role at every prominence.
2. **Expiry safety:** under any sequence of clock jumps, pins, edits and syncs, a card
   with `expiresAt == null` is never deleted. A card with `expiresAt <= now` is removed
   exactly once, together with its threads, action items and media references.
3. **Brain Dump integrity:** for each slice, `0 ≤ startSec < endSec ≤ totalDuration`.
   Slices are sorted, don't overlap, and each starts on a word boundary.
4. **Task sync convergence:** any interleaving of complete / dismiss / snooze /
   reschedule / reopen commands issued from the card chip or the Grimoire produces the
   same final state as the same commands applied to the single reducer.
   Commands are idempotent, and snooze strictly increases `dueDate`.
5. **Thread graph:** no self-links, no duplicate edges (unordered pair + type), symmetry
   in both directions, and no edge pointing at a missing card after any insert or
   delete sequence.
6. **Temporal resolution:** relative phrases resolve on or after the capture date, land
   on the named weekday, and don't change with the capture's time of day.
7. **Micro-steps:** 3–5 steps of 10 minutes each, placed only in free slots inside
   working hours, never overlapping each other or existing events.
8. **Serialization:** `fromJson(toJson(x)) == x` for every entity, and every fixture in
   `contracts/fixtures/` validates against its schema.
9. **Search scoring:** fused scores stay in [0, 1], ranking doesn't depend on insertion
   order, and an exact keyword hit is always in the results.
10. **Citations:** every `[n]` in a synthesized answer maps to a card that was in the
    request, and the parser never invents an ID.
