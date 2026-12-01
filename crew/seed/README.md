# Guest Vault seed

The bundled Guest Vault (spec 01 Requirement 6, spec 02 Requirement 11.3) has one source of truth,
the typed Dart definitions, and is digested by the real Seance Crew:

```
cd packages/vesper_core
dart run tool/export_seed_source.dart   # -> crew/seed/guest_vault.source.json + app/assets/seed/media/*

cd backend
npm run seed                            # -> app/assets/seed/guest_vault.json  (live Bedrock, us-east-1)
```

- Source: `packages/vesper_core/tool/seed/guest_vault_source.dart` (content, authored relative to
  `generatedAt`) and `media_writer.dart` (generated PNG and WAV originals). There is no second,
  hand-kept YAML.
- `crew/seed/guest_vault.source.json` is generated and committed so `npm run seed` does not need Dart.
  `last_build.json` records the models, calls and tokens of the last seed run.
- Needs an AWS profile with Bedrock access in `us-east-1` and costs a few cents.

## What the crew writes, and what stays authored

The crew writes headline, summary, topic tags, entities, mood, link bullets, a Titan V2 embedding
(512 dimensions) on every card, voice transcripts and the comparison table (Medium). Authored and
kept as is: card ids and times, raw inputs and media, context stamps, the expiring note, Brain Dump
slices and their transcript timeline, threads, action items, dossiers and notifications. The demo
relies on those.

The committed PNGs are generated stand-ins, so image cards use their authored OCR text and
description as the Seer's reading. The WAVs are synthesized tones, so voice cards use their authored
transcripts in place of Transcribe.

`SeedImporter` shifts every timestamp by `importTime - generatedAt`, so "today", "3 days ago",
"3 weeks ago" and "6 months ago" stay true on any date. Bump `seedVersion` in the Dart source
whenever the content changes. `packages/vesper_core/test/seed/guest_vault_test.dart` fails when the
authored parts drift from the Dart source, when the JSON stops matching
`contracts/vault_snapshot.schema.json`, or when a Requirement 6.2 category goes missing.

## Memories added after the last crew run

Seven memories (`card_gym`, `card_pricing`, `card_carlos_voice`, `card_resto_pilar`, `card_resto_dumpling`, `card_resto_mill` and `card_site`) exist so that every sample query of the requirements finds its card (spec 04, task 12.1). They are listed in `handDigestedIds` in the Dart source. Until `npm run seed` digests them, `dart run tool/add_seed_cards.dart` writes them into `app/assets/seed/guest_vault.json` with their hand-digested fields and a local hash embedding, and leaves every memory the crew already digested exactly as it was. `npm run seed` replaces them with real crew output and Titan V2 embeddings, and `handDigestedIds` can then be emptied.

`card_receipt` (last Tuesday) and the three restaurant notes (earlier this month) are also placed by the calendar when the vault is imported (`SeedAnchors` in `vesper_core`), because "last Tuesday" and "this month" depend on the day the vault is opened.

The flyer's task (	ask_concert) is placed by the calendar too: SeedAnchors.guestVaultActions puts its due date at 8 PM two days after the day the vault is imported, so it sits on the right calendar day beside the flyer on any date. The seeded goal (	ask_story) arrives with four unscheduled micro-steps, so the Micro-Step Splitter places them live.
