# Guest Vault seed

The bundled Guest Vault (spec 01, Requirement 6) is **authored as typed Dart**, not YAML:

- Source: `packages/vesper_core/tool/seed/guest_vault_source.dart` (content) and
  `packages/vesper_core/tool/seed/media_writer.dart` (generated PNG and WAV media).
- Generator: `packages/vesper_core/tool/build_guest_vault.dart`.
- Output (committed): `app/assets/seed/guest_vault.json` and `app/assets/seed/media/`.

```
cd packages/vesper_core
dart run tool/build_guest_vault.dart
```

Why Dart instead of the YAML named in the first task text: the models validate every
field at compile time, the builder computes embeddings, palettes and time offsets, and no
YAML dependency is needed. The output is deterministic and
`packages/vesper_core/test/seed/guest_vault_test.dart` fails when the committed files
differ from what the generator produces, when the JSON stops matching
`contracts/vault_snapshot.schema.json`, or when a Requirement 6.2 category goes missing.

All time is authored relative to `generatedAt`. `SeedImporter` shifts every timestamp by
`importTime - generatedAt`, so "today", "3 days ago", "3 weeks ago" and "6 months ago"
stay true on any date, and the expiring note always has about 8 minutes left.

Spec 02 replaces the hand-written digestion (headlines, tags, moods, 256-d hashed
bag-of-words embeddings) with Séance Crew output. The JSON format does not change.
