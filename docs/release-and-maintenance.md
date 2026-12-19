# Release, Upstream Maintenance & Contribution Guide

## Resumable 49-Package Publication Plan (`pub.dev`)

Two authoritative manifests govern publication without losing historical `0.1.0` provenance:

- [`tools/release/release_manifest.json`](../tools/release/release_manifest.json): immutable initial **19-package `0.1.0`** wave (12 live pending transfer to `coim.uk`, 7 queued for snapshot commit **`22d1d50`**).
- [`tools/release/ecosystem_manifest.json`](../tools/release/ecosystem_manifest.json): full **49-package** 8-domain catalog (`44 @ 0.1.0`, `5 @ 0.1.1`) organized into 4 dependency-ordered `publicationWaves` honoring `pub.dev`'s 12 new-packages/day rate limit.

[`tools/release/publication_ledger.json`](../tools/release/publication_ledger.json) records immutable archive SHA-256 hashes and preserves earlier version entries when `0.1.1` versions are published. Do **not** publish externally without explicit owner authorization.

### Resumable Commands

```bash
# Wave 1: Finish the remaining 7 queued 0.1.0 packages from exact snapshot 22d1d50
python3 tools/release/publish_all.py --snapshot-ref 22d1d50 --dry-run-plan
# python3 tools/release/publish_all.py --snapshot-ref 22d1d50 --execute
# Then transfer all 19 live packages to verified publisher `coim.uk` via pub.dev admin UI.

# Wave 2: 5 existing 0.1.1 bumps (incl. coim_feel 0.1.1 BEFORE DMN modeler/SDK) + 12 new pkgs
python3 tools/release/publish_all.py --manifest tools/release/ecosystem_manifest.json --wave 2 --dry-run-plan

# Wave 3: Next 12 new domain packages
python3 tools/release/publish_all.py --manifest tools/release/ecosystem_manifest.json --wave 3 --dry-run-plan

# Wave 4: Final 6 new domain packages
python3 tools/release/publish_all.py --manifest tools/release/ecosystem_manifest.json --wave 4 --dry-run-plan
```

## Change-Aware CI (`tools/ci/select_affected_packages.py`)

`.github/workflows/ci.yml` computes the reverse-dependency closure of changed files via `tools/ci/select_affected_packages.py`: isolated single-domain edits only analyze and test that domain's 5 packages, while foundation changes safely fan out to their dependents. Full 49-package checks, native build matrices, differential oracles, and release checks remain manually dispatchable via `workflow_dispatch`.

## Original 19-Package Topological Tiers (`release_manifest.json`)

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
