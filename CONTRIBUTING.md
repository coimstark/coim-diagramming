# Contributing to Coim Diagramming

Thank you for helping improve the **Coim** native Dart & Flutter diagramming ecosystem.

## Architecture Principles

Every contribution must preserve the four-tier acyclic dependency rules defined in [`AGENTS.md`](AGENTS.md):

1. Pure-Dart packages must never import `package:flutter`, `dart:ui`, `dart:html`, `dart:js`, or `dart:ffi`.
2. Generic foundation packages (`coim_diagram_scene`, `coim_diagram_core`, `coim_diagram_flutter_viewer`, `coim_diagram_flutter`) must never import domain or collaboration packages (`coim_bpmn_*`, `coim_erd_*`, `coim_feel`, `coim_collab_*`).
3. ERD packages must never import `coim_bpmn_*`, `coim_feel`, or `coim_collab_*`.
4. Viewer packages must never depend on editors, `coim_diagram_core`, `coim_diagram_flutter`, `coim_feel`, simulation, Element Templates, or collaboration.
5. Collaboration foundation packages (`coim_collab_core`, `coim_collab_server`, `coim_flutter_collab`) must never import domain packages or editing engines.
6. No WebView, embedded browser, or JavaScript runtime may be introduced into production packages.

## Local Development Setup

Prerequisites:

- Dart `3.14.3`+ and Flutter `3.50.3`+
- Node.js `24`+ and Python `3` (`pyyaml`) for differential oracles and release verification scripts

```sh
flutter pub get
```

## Verification Checklist Before Opening a PR

```sh
# 1. Deterministic moddle codegen check (SHA-256 + clean snapshot)
dart run tools/codegen/bin/verify_codegen.dart

# 2. Static analysis & tests
dart analyze packages/coim_diagram_scene packages/coim_diagram_core \
  packages/coim_bpmn_moddle packages/coim_feel packages/coim_bpmn_viewer_core \
  packages/coim_bpmn_modeler packages/coim_erd_core packages/coim_erd_modeler \
  packages/coim_collab_core packages/coim_collab_server \
  packages/coim_bpmn_collab packages/coim_erd_collab tools/codegen benchmarks
dart test packages/coim_diagram_scene packages/coim_diagram_core \
  packages/coim_bpmn_moddle packages/coim_feel packages/coim_bpmn_viewer_core \
  packages/coim_bpmn_modeler packages/coim_erd_core packages/coim_erd_modeler \
  packages/coim_collab_core packages/coim_collab_server \
  packages/coim_bpmn_collab packages/coim_erd_collab

flutter analyze packages/coim_diagram_flutter_viewer packages/coim_diagram_flutter \
  packages/coim_flutter_bpmnviewer packages/coim_flutter_bpmn \
  packages/coim_flutter_erdviewer packages/coim_flutter_erd \
  packages/coim_flutter_collab example
flutter test packages/coim_diagram_flutter_viewer packages/coim_diagram_flutter \
  packages/coim_flutter_bpmnviewer packages/coim_flutter_bpmn \
  packages/coim_flutter_erdviewer packages/coim_flutter_erd \
  packages/coim_flutter_collab example/test

# 3. Release archive isolation & clean-snapshot reproducibility
python3 tools/release/verify_release_consumers.py
python3 tools/release/verify_repo_reproducibility.py
```

If you modify BPMN metamodel, modeling rules, differ, linter, auto-layout, renderer, or simulation behavior, also run the 7 upstream differential oracles:

```sh
node tools/upstream/sync.mjs --checkout
(cd tools/differential && npm ci)
node tools/differential/compare_moddle.mjs --verify-oracle
node tools/differential/compare_modeler.mjs --verify-oracle
node tools/differential/compare_differ.mjs --verify-oracle
node tools/differential/compare_linter.mjs --verify-oracle
node tools/differential/compare_auto_layout.mjs --verify-oracle
node tools/differential/compare_rendering.mjs --verify-oracle
node tools/differential/compare_simulation.mjs --verify-oracle
```

## Pull Requests

- Keep PRs focused and include regression tests for behavioral changes.
- Do not edit generated `*.g.dart` files by hand; regenerate via `tools/codegen`.
- Follow the [Code of Conduct](CODE_OF_CONDUCT.md) and disclose any licensing impact for external contributions.
