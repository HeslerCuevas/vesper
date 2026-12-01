# Contracts

JSON Schemas (**Draft-07**, `definitions` only, never `$defs`) for every Vesper wire
format. They are the single source of truth: the Dart models in `vesper_core`, the zod
schemas in `backend/src/contracts/` and the Séance Crew output schemas follow them, and
the `contract-sync` hook keeps the layers in step.

| Schema | Entity |
|---|---|
| `common.schema.json` | Shared value objects (ids, timestamps, context stamp, mood, palette, transcript, table, entity) |
| `memory_card.schema.json` | `MemoryCard` (raw inputs, digestion state, derived fields) |
| `memory_thread.schema.json` | `MemoryThread` |
| `action_item.schema.json` | `ActionItem` with `MicroStep` |
| `person_dossier.schema.json` | `PersonDossier` |
| `notification_event.schema.json` | `NotificationEvent` |
| `digest_request.schema.json` | `POST /v1/digest` body |
| `digest_result.schema.json` | `GET /v1/digest/{jobId}` response |
| `vault_snapshot.schema.json` | Whole-vault document (Guest Vault seed, exports, MCP input) |
| `insights.schema.json` | `.vesper-insights.json` from the Seance Crew: additive threads, contradictions, dossier traits, serendipity pairs and Memory Echo digests. No cards, no raw inputs, no resolutions. Dart model: `InsightsFile` |
| `upload_request` / `upload_response` | `POST /v1/uploads` presign (normalized MIME, one presigned PUT) |
| `embed_request` / `embed_response` | `POST /v1/embed` (non-blank text in, 512-d Titan V2 vector out) |
| `compile_request` / `compile_response` | `POST /v1/compile` (a mode and 2 to 20 cards in, Markdown with `[n]` citations out) |
| `microsteps_request` / `microsteps_response` | Wire-only, no Dart model. Shares `POST /v1/compile`, selected by `mode: "microsteps"` (one goal in, 3 to 5 verb-first steps out) |
| `context_request` / `context_response` | `POST /v1/context` (coordinates in, place and weather out) |
| `digest_accepted.schema.json` | `POST /v1/digest` 202 response |
| `api_error.schema.json` | Typed error body for every 4xx/5xx |

The wire-only schemas (the last five rows) have no Dart model yet. Dart validates their
fixtures against the schema, and the backend mirrors them in zod
(`backend/src/contracts/`).

Crew agent outputs live in `crew/schemas/<agent>.output.schema.json` with fixtures in
`crew/schemas/fixtures/`. They are self-contained (no `$ref`) because they are sent to Bedrock as
forced tool input schemas. Both sides run the same fixtures.

Every `$id` lives under `https://schemas.vesper.invalid/v1/`. The `.invalid` host is
reserved and never resolves: validators preload all schemas by `$id`, and refs between
files are relative (`common.schema.json#/definitions/id`).

Rules JSON Schema cannot express (for example `startSec < endSec`, no self-linking
threads, table rows matching the header count) are enforced in `vesper_core` and covered
by property-based tests.

## Fixtures

`fixtures/valid/<schema>.<case>.json` must validate and `fixtures/invalid/<schema>.<case>.json`
must fail, where `<schema>` is the schema file name without `.schema.json`.

Regenerate the invalid set with `dart contracts/tool/generate_invalid_fixtures.dart` (each case breaks exactly one rule, named by its suffix).
