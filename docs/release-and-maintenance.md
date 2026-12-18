# Release, Upstream Maintenance & Contribution Guide

## Versioned Release Manifest & Publication Topological Order (`pub.dev`)

The authoritative release manifest lives at [`tools/release/release_manifest.json`](../tools/release/release_manifest.json) (current version: **`0.1.0`**, Dart **`^3.14.0`**, Flutter **`>=3.38.0`**). Do **not** publish externally without explicit owner authorization.

Publish packages strictly in dependency order:

1. **Tier 1 (Leaf Pure-Dart Packages — publish in parallel first):**
   - `packages/diagram_core`
   - `packages/bpmn_moddle` (includes all 10 deterministic `lib/src/generated/*.g.dart` files)
2. **Tier 2 (Pure-Dart Engine & Generic Flutter Engine — publish after Tier 1 is live on `pub.dev`):**
   - `packages/bpmn_modeler` (depends on `diagram_core: ^0.1.0`, `bpmn_moddle: ^0.1.0`)
   - `packages/diagram_flutter` (depends on `diagram_core: ^0.1.0`)
3. **Tier 3 (Public Flutter SDK — publish after Tier 2 is live on `pub.dev`):**
   - `packages/bpmn_flutter` (depends on `bpmn_moddle: ^0.1.0`, `bpmn_modeler: ^0.1.0`, `diagram_core: ^0.1.0`, `diagram_flutter: ^0.1.0`)

## Pre-Release Verification Gate

```bash
# 1. Runtime isolation checks
! grep -rnE "package:flutter|dart:ui|dart:html|dart:js|dart:ffi|webview|WebView" packages/diagram_core/lib packages/bpmn_moddle/lib packages/bpmn_modeler/lib
! grep -rnE "package:bpmn_" packages/diagram_flutter/lib
! grep -rnE "webview|WebView|dart:html|dart:js" packages/diagram_flutter/lib packages/bpmn_flutter/lib example/lib

# 2. Deterministic SHA-256 metamodel codegen (independent of Git tracking)
dart run tools/codegen/bin/verify_codegen.dart

# 3. Static analysis & automated test suites
dart analyze packages/diagram_core packages/bpmn_moddle packages/bpmn_modeler tools/codegen benchmarks
flutter analyze packages/diagram_flutter packages/bpmn_flutter example
dart test packages/bpmn_moddle packages/diagram_core packages/bpmn_modeler
flutter test packages/diagram_flutter packages/bpmn_flutter example/test

# 4. All 7 upstream differential oracles with negative controls
node tools/differential/compare_moddle.mjs --verify-oracle
node tools/differential/compare_modeler.mjs --verify-oracle
node tools/differential/compare_differ.mjs --verify-oracle
node tools/differential/compare_linter.mjs --verify-oracle
node tools/differential/compare_auto_layout.mjs --verify-oracle
node tools/differential/compare_rendering.mjs --verify-oracle
node tools/differential/compare_simulation.mjs --verify-oracle

# 5. Package publish dry-runs, staged release consumer check, and clean-snapshot reproducibility
(cd packages/diagram_core && dart pub publish --dry-run)
(cd packages/bpmn_moddle && dart pub publish --dry-run)
(cd packages/bpmn_modeler && dart pub publish --dry-run)
(cd packages/diagram_flutter && flutter pub publish --dry-run)
(cd packages/bpmn_flutter && flutter pub publish --dry-run)
python3 tools/release/verify_release_consumers.py
python3 tools/release/verify_repo_reproducibility.py
```

Note: `verify_release_consumers.py` verifies release-form `.tar.gz` archives against a staged loopback hosted-pub HTTP server (`PUB_HOSTED_URL`), redirecting third-party dependencies to `https://pub.dev`. It is distinct from live `pub.dev` publication and resolution.

## Long-Term Upstream Maintenance Workflow

`bpmn-dart` pins 28 upstream [`bpmn-io`](https://github.com/bpmn-io) repositories in `upstream/manifest.json`:

1. **Sync / update pinned revisions:**
   ```bash
   node tools/upstream/sync.mjs --checkout
   node tools/upstream/audit.mjs
   ```
2. **Detect metamodel descriptor changes & verify deterministic codegen:**
   ```bash
   dart run tools/codegen/bin/generate_moddle.dart
   dart run tools/codegen/bin/verify_codegen.dart
   ```
3. **Run all 7 differential comparison oracles** (see step 4 above).
4. **Refresh compatibility evidence & docs:**
   ```bash
   node tools/upstream/rebuild_matrix.mjs
   ```

## Contributing

- Keep `diagram_core`, `bpmn_moddle`, and `bpmn_modeler` strictly pure Dart (`no package:flutter`, `dart:ui`, `dart:html`, `dart:js`, or `dart:ffi`).
- Keep `diagram_flutter` BPMN-agnostic (`no package:bpmn_*` imports).
- Every bug fix or upstream parity fix should include a regression test and, where applicable, a fixture in `tools/differential/`.
- Preserve upstream attributions and license texts in `THIRD_PARTY_NOTICES.md`, each package's `THIRD_PARTY_NOTICES.md`, and `upstream/licenses/`.
