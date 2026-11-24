# vesper_core

Pure Dart domain logic shared by the Vesper app and the `vesper-vault` MCP server:
models, decay, expiry, thread graph, task reducer, Brain Dump slicing, temporal
resolution, scheduling, search scoring and color matching.

No Flutter imports. Property-based tests (`kiri_check`) are tagged `pbt`:

```bash
dart test                 # everything
dart test --tags pbt      # property suites only (KIRI_RUNS controls the run count)
```
