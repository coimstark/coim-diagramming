# Release, Upstream Maintenance & Contribution Guide

## Versioned Release Manifest & Publication Topological Order (`pub.dev`)

The authoritative release manifest lives at [`tools/release/release_manifest.json`](../tools/release/release_manifest.json) (brand: **Coim**, version: **`0.1.0`**, Dart **`^3.14.0`**, Flutter **`>=3.38.0`**, **19** packages across **4** acyclic tiers). Do **not** publish externally without explicit owner authorization.

Publish packages strictly in topological tier order:

1. **Tier 1 (Leaf pure-Dart packages — publish in parallel first):**
   - `coim_diagram_scene`
   - `coim_bpmn_moddle` (includes all 10 deterministic `lib/src/generated/*.g.dart` files)
   - `coim_feel`
2. **Tier 2 (Pure-Dart engines & lightweight Flutter viewer engine):**
   - `coim_diagram_core`
   - `coim_diagram_flutter_viewer`
   - `coim_bpmn_viewer_core`
   - `coim_erd_core`
   - `coim_collab_core`
3. **Tier 3 (Modelers, public viewer packages, Flutter editing/collab & collab server):**
   - `coim_diagram_flutter`
   - `coim_bpmn_modeler`
   - `coim_erd_modeler`
   - `coim_flutter_bpmnviewer` (public lightweight BPMN viewer)
   - `coim_flutter_erdviewer` (public lightweight ERD viewer)
   - `coim_collab_server`
   - `coim_flutter_collab`
4. **Tier 4 (Full public domain SDKs & domain collaboration adapters):**
   - `coim_flutter_bpmn` (re-exports `coim_flutter_bpmnviewer`)
   - `coim_flutter_erd` (re-exports `coim_flutter_erdviewer`)
   - `coim_bpmn_collab`
   - `coim_erd_collab`

## Pre-Release Verification Gate

```bash
# 1. Runtime & domain isolation checks across all 19 packages
! grep -rnE "package:flutter|dart:ui|dart:html|dart:js|dart:ffi|webview|WebView" \
  packages/coim_diagram_scene/lib packages/coim_diagram_core/lib \
  packages/coim_bpmn_moddle/lib packages/coim_feel/lib \
  packages/coim_bpmn_viewer_core/lib packages/coim_bpmn_modeler/lib \
  packages/coim_erd_core/lib packages/coim_erd_modeler/lib \
  packages/coim_collab_core/lib packages/coim_collab_server/lib \
  packages/coim_bpmn_collab/lib packages/coim_erd_collab/lib
! grep -rnE "package:(coim_bpmn|coim_erd|coim_feel|coim_collab)" \
  packages/coim_diagram_scene/lib packages/coim_diagram_core/lib \
  packages/coim_diagram_flutter_viewer/lib packages/coim_diagram_flutter/lib
! grep -rnE "package:(coim_bpmn|coim_feel|coim_collab)" \
  packages/coim_erd_core/lib packages/coim_erd_modeler/lib \
  packages/coim_flutter_erdviewer/lib packages/coim_flutter_erd/lib
! grep -rnE "package:(coim_bpmn|coim_erd|coim_feel|coim_diagram_core|coim_diagram_flutter([^_]|$))" \
  packages/coim_collab_core/lib packages/coim_collab_server/lib \
  packages/coim_flutter_collab/lib

# 2. Deterministic SHA-256 metamodel codegen (independent of Git tracking)
dart run tools/codegen/bin/verify_codegen.dart

# 3. Static analysis & automated test suites
dart analyze \
  packages/coim_diagram_scene packages/coim_diagram_core \
  packages/coim_bpmn_moddle packages/coim_feel \
  packages/coim_bpmn_viewer_core packages/coim_bpmn_modeler \
  packages/coim_erd_core packages/coim_erd_modeler \
  packages/coim_collab_core packages/coim_collab_server \
  packages/coim_bpmn_collab packages/coim_erd_collab \
  tools/codegen benchmarks
flutter analyze \
  packages/coim_diagram_flutter_viewer packages/coim_diagram_flutter \
  packages/coim_flutter_bpmnviewer packages/coim_flutter_bpmn \
  packages/coim_flutter_erdviewer packages/coim_flutter_erd \
  packages/coim_flutter_collab example
dart test \
  packages/coim_diagram_scene packages/coim_diagram_core \
  packages/coim_bpmn_moddle packages/coim_feel \
  packages/coim_bpmn_viewer_core packages/coim_bpmn_modeler \
  packages/coim_erd_core packages/coim_erd_modeler \
  packages/coim_collab_core packages/coim_collab_server \
  packages/coim_bpmn_collab packages/coim_erd_collab -r compact
flutter test \
  packages/coim_diagram_flutter_viewer packages/coim_diagram_flutter \
  packages/coim_flutter_bpmnviewer packages/coim_flutter_bpmn \
  packages/coim_flutter_erdviewer packages/coim_flutter_erd \
  packages/coim_flutter_collab example/test -r compact

# 4. All 7 upstream BPMN differential oracles with negative controls
node tools/differential/compare_moddle.mjs --verify-oracle
node tools/differential/compare_modeler.mjs --verify-oracle
node tools/differential/compare_differ.mjs --verify-oracle
node tools/differential/compare_linter.mjs --verify-oracle
node tools/differential/compare_auto_layout.mjs --verify-oracle
node tools/differential/compare_rendering.mjs --verify-oracle
node tools/differential/compare_simulation.mjs --verify-oracle

# 5. Tier-1 dry-runs, 7-consumer archive isolation, footprint probe & repo reproducibility
(cd packages/coim_diagram_scene && dart pub publish --dry-run)
(cd packages/coim_bpmn_moddle && dart pub publish --dry-run)
(cd packages/coim_feel && dart pub publish --dry-run)
python3 tools/benchmarks/measure_footprint.py
python3 tools/release/verify_release_consumers.py
python3 tools/release/verify_repo_reproducibility.py
```

Note: `verify_release_consumers.py` and `measure_footprint.py` resolve release-form `.tar.gz` archives against a staged loopback hosted-pub HTTP server (`PUB_HOSTED_URL`), redirecting third-party packages to `https://pub.dev`. This is distinct from live `pub.dev` publication and resolution.

## Long-Term Upstream Maintenance Workflow

`coim_bpmn_*` pins 28 upstream [`bpmn-io`](https://github.com/bpmn-io) repositories in `upstream/manifest.json`:

1. `node tools/upstream/sync.mjs --checkout && node tools/upstream/audit.mjs`
2. `dart run tools/codegen/bin/generate_moddle.dart && dart run tools/codegen/bin/verify_codegen.dart`
3. Run all 7 differential comparison oracles above.
4. `node tools/upstream/rebuild_matrix.mjs`
