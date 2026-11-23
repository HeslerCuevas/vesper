# vesper_vault_mcp

A read-only Model Context Protocol server over stdio that lets Kiro agents inspect a
Vesper vault snapshot: stats, card listing, schema and invariant validation, and decay
and expiry previews. All calculations come from `vesper_core`.

```bash
dart run bin/vesper_vault_mcp.dart --vault ../../app/assets/seed/guest_vault.json
```

Registered in `/.kiro/settings/mcp.json` as `vesper-vault` (enabled once built in spec 01
task 10).
