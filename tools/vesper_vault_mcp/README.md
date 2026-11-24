# vesper_vault_mcp

A read-only Model Context Protocol server over stdio that lets Kiro agents inspect a
Vesper vault snapshot. Every calculation comes from `vesper_core` (`Decay`,
`ExpiryPolicy`, `VaultInvariants`); the server has no code path that writes.

```bash
dart run bin/vesper_vault_mcp.dart --vault ../../app/assets/seed/guest_vault.json
```

`--contracts <dir>` points at the repository `contracts/` folder. It is found
automatically by walking up from the vault file and the working directory; without it,
`validate_vault` still checks the invariants and says the schema pass was skipped.

## Tools

| Tool | Arguments | Result |
|---|---|---|
| `vault_stats` | none | Counts: cards by modality, pinned, expiring, Brain Dump children, threads, actions, dossiers, notifications, media |
| `list_cards` | `modality`, `minAgeDays`, `maxAgeDays`, `pinned`, `asOf`, `limit` | Cards newest first, with age, pin and expiry |
| `get_card` | `id`, `includeEmbedding` | One card with its threads, action items, dossiers and Brain Dump children |
| `validate_vault` | none | JSON Schema errors and invariant violations, reported separately |
| `preview_decay` | `at`, `limit` | Prominence, mist intensity, veil and text alpha per card on a date, most misted first |
| `preview_expiry` | `at` | Cards that would dissolve by a date (only cards with an explicit `expiresAt`) |

Dates are ISO 8601; a value without a zone is read as UTC. A bad argument comes back as
an error result, never a crash. All six tools are annotated `readOnlyHint`, `idempotentHint`
and not `destructiveHint`.

## Kiro

Registered in `/.kiro/settings/mcp.json` as `vesper-vault`, run from the repository root.
Turn it on by setting `"disabled": false`:

```json
"vesper-vault": {
  "command": "dart",
  "args": ["run", "tools/vesper_vault_mcp/bin/vesper_vault_mcp.dart", "--vault", "app/assets/seed/guest_vault.json"]
}
```

## Tests

```bash
dart test
```

Covers every tool in process against the Guest Vault, error handling, the read-only
guarantee (file bytes and mtime unchanged, and no write APIs in `lib/`), and one run as a
real `dart run` stdio process.
