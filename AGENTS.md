# AGENTS.md — `bpmn-dart` Engineering Guide

## Overview

`bpmn-dart` is a native Dart & Flutter BPMN 2.0.2 SDK modeled on the `bpmn-io`
ecosystem (`bpmn-js`, `diagram-js`, `bpmn-moddle`, `moddle`, `moddle-xml`,
`bpmn-auto-layout`, `bpmnlint`, `bpmn-js-token-simulation`, `bpmn-js-differ`,
`bpmn-js-properties-panel`).

Zero WebView, zero embedded browser, zero JS runtime in production.

## Workspace Packages (Dart 3.14 Pub Workspace)

- `packages/diagram_core` — Pure Dart diagram engine (graph, commands, undo/redo, rules, events, geometry, routing, spatial index).
- `packages/bpmn_moddle` — Pure Dart BPMN 2.0.2 + DI + vendor extensions metamodel and streaming XML reader/writer.
- `packages/bpmn_modeler` — Pure Dart BPMN modeling engine (rules, updater, behaviors, auto-layout, differ, linter, token simulator).
- `packages/diagram_flutter` — Flutter Canvas/CustomPainter diagram renderer, viewport, hit testing, desktop/tablet/mobile interactions.
- `packages/bpmn_flutter` — Public Flutter BPMN Viewer/Modeler widgets, palette, context pad, properties editor, minimap, simulation UI.
- `tools/codegen` — Deterministic Dart code generator from upstream moddle JSON descriptors.
- `tools/upstream` — Upstream repo cloning, pinning (`upstream/manifest.json`), and source audit scripts.
- `tools/differential` — Node.js/Dart differential test oracle comparing native Dart behavior against pinned upstream JS packages (dev/test only).
- `benchmarks` — Reproducible performance benchmark suite.
- `example` — Reference Flutter application consuming `bpmn_flutter` public APIs.

## Common Commands

```bash
# Resolve Pub workspace dependencies
flutter pub get

# Sync / checkout pinned upstream repos (for audit or differential tests)
node tools/upstream/sync.mjs --checkout
node tools/upstream/audit.mjs

# Regenerate typed moddle models deterministically
dart run tools/codegen/bin/generate_moddle.dart

# Static analysis & tests
dart analyze
dart test packages/bpmn_moddle

# Differential verification against pinned bpmn-moddle
node tools/differential/compare_moddle.mjs
```

## Non-Negotiables

1. Pure Dart packages (`diagram_core`, `bpmn_moddle`, `bpmn_modeler`) must never import `package:flutter`.
2. Generated files (`*.g.dart`) must remain deterministic (re-running codegen produces zero diff) and be committed to the repo.
3. Preserve unknown XML namespaces, attributes, and `ExtensionElements` (`ModdleAnyElement`) cleanly across XML round-trips.
4. Respect upstream licenses and attribution (`THIRD_PARTY_NOTICES.md`).
