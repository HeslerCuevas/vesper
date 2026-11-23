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
