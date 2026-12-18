# bpmn-dart

A production-grade, 100% native Dart & Flutter BPMN 2.0.2 SDK modeled on the [`bpmn-io`](https://github.com/bpmn-io) ecosystem (`bpmn-js`, `diagram-js`, `bpmn-moddle`, `moddle`, `moddle-xml`, `bpmnlint`, `bpmn-js-differ`, `bpmn-auto-layout`, `bpmn-js-token-simulation`, `bpmn-js-properties-panel`, `diagram-js-minimap`).

- **Zero WebView, zero embedded browser, zero JavaScript runtime** in production.
- **Full offline operation** with zero network calls or required backend.
- **Mobile-first interaction design** (two-finger pinch/pan, selected-before-drag pan safety on touch, zoom-independent 48 px+ hit targets, searchable element palette, bottom-sheet properties editor, edge auto-scroll, haptic context pad) alongside tablet and desktop mouse/trackpad/stylus/keyboard UX.
- **Lossless BPMN 2.0.2 XML round-trips** preserving unknown namespaces, extension attributes, `bpmn:ExtensionElements`, `bioc`/`color`, Camunda 7 (`camunda:*`), and Camunda 8 / Zeebe (`zeebe:*`).
- **Differentially verified** against pinned upstream JS packages and headless Chrome `bpmn-js@18.33.1` under `tools/differential/`.

## Workspace Packages

| Package | Responsibility | Runtime Deps | Guide & Example |
| --- | --- | --- | --- |
| [`diagram_core`](packages/diagram_core) | Pure-Dart graph model, `CommandStack`, `EventBus`, `Rules`, QuadTree `SpatialIndex`, `ManhattanLayout`, `GeometricConnectionDocking`, `CopyPaste`, `Align`/`Distribute`/`SpaceTool`/`AutoPlace`/`AutoResize`/`Snapping`, `AutoScrollController`, `KeepSelectionVisible`, `DiagramScheduler` | Pure Dart | [README](packages/diagram_core/README.md) · [Example](packages/diagram_core/example/main.dart) |
| [`bpmn_moddle`](packages/bpmn_moddle) | Deterministic code-generated BPMN 2.0.2 + BPMNDI + DC + DI + `bioc`/`color` + Camunda 7 + Zeebe metamodels, dynamic `ModdlePackageDescriptor` registration, streaming XML reader/writer, security guards | Pure Dart | [README](packages/bpmn_moddle/README.md) · [Example](packages/bpmn_moddle/example/main.dart) |
| [`bpmn_modeler`](packages/bpmn_modeler) | Headless BPMN engine: `HeadlessBpmnModeler`, `BpmnImporter`, `BpmnRules`, `BpmnUpdater`, `BpmnLayouter`, `BpmnReplace`, `BpmnDiffer`, `BpmnLinter` + `BpmnLintQuickFixProvider`, `BpmnTokenSimulator`, `BpmnAutoLayout`, `BpmnPathMap`, `BpmnSvgExporter` | Pure Dart | [README](packages/bpmn_modeler/README.md) · [Example](packages/bpmn_modeler/example/main.dart) |
| [`diagram_flutter`](packages/diagram_flutter) | Generic BPMN-free retained scene controller, viewport controller, LRU `Path`/`TextPainter` caches, LOD tiers, 3-layer `CustomPainter`s, multi-pointer gesture controller, inline `DiagramDirectEditor`, overlays, `Semantics` | Flutter (`diagram_core`) | [README](packages/diagram_flutter/README.md) · [Example](packages/diagram_flutter/example/main.dart) |
| [`bpmn_flutter`](packages/bpmn_flutter) | Public Flutter SDK: `BpmnViewer`, responsive `BpmnModeler`, `BpmnModelerController`, `BpmnElementRenderer`, `BpmnSymbolIcon`, `BpmnPngExporter`, `BpmnPalette`, `BpmnContextPad`, `BpmnPropertiesPanel`, `BpmnMinimap`, `BpmnLintPanel`, `BpmnSimulationControls`, `BpmnLocalizations` (`en`, `de`, `id`) | Flutter (`bpmn_modeler`, `diagram_flutter`) | [README](packages/bpmn_flutter/README.md) · [Example](packages/bpmn_flutter/example/main.dart) |

## Installation

For Flutter applications rendering and editing BPMN diagrams:

```yaml
dependencies:
  bpmn_flutter: ^0.1.0
```

For pure-Dart CLI/server XML processing or headless modeling:

```yaml
dependencies:
  bpmn_moddle: ^0.1.0   # XML parsing/serialization only
  bpmn_modeler: ^0.1.0  # Headless modeling, lint, diff, layout, SVG, simulation
```

## Quick Start

### 1. Read-Only Viewer with Status Highlighting

```dart
import 'package:bpmn_flutter/bpmn_flutter.dart';
import 'package:flutter/material.dart';

BpmnViewer(
  xml: bpmnXml,
  onElementTap: (element) => debugPrint('Tapped ${element.id}'),
)
```

### 2. Full Interactive Modeler

```dart
final controller = BpmnModelerController(
  profile: BpmnModdleProfile.zeebe,
);

BpmnModeler(
  controller: controller,
  initialXml: bpmnXml,
  onChanged: (event) {
    final xml = controller.saveXmlSync().xml;
    // Persist updated BPMN XML locally or remotely.
  },
)
```

### 3. Programmatic Modeling, Status Visualization & Export

```dart
await controller.importXml(bpmnXml);
final review = controller.createTask(
  name: 'Review Document',
  position: const Offset(280, 140),
);
controller.markElement(review.id, status: BpmnElementStatus.active);
controller.undo();
controller.redo();

final lintResult = controller.lint();
final svg = controller.exportSvg();
final pngBytes = await controller.exportPng();
```

### 4. Localization

```dart
MaterialApp(
  locale: const Locale('de'), // Supports 'en', 'de', 'id' + overrides
  supportedLocales: BpmnLocalizations.supportedLocales,
  localizationsDelegates: const [
    BpmnLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: BpmnModeler(controller: controller),
)
```

## Platform Support

| Platform | Target Status |
| --- | --- |
| Android | Debug & Release APKs built and verified (`example/build/app/outputs/flutter-apk/`) |
| iOS & iPadOS | Simulator Debug & Unsigned Device Release built; live UI verified on iPhone 17 & iPad Pro 11 Simulators |
| macOS (`arm64`) | Debug, Profile AOT & Release `.app` bundles built and executed |
| Linux & Windows | Native runners scaffolded (`example/linux`, `example/windows`) and configured in CI (`.github/workflows/ci.yml`) |

## Documentation

- [Architecture Guide](docs/architecture.md)
- [Extensibility Guide](docs/extensibility.md)
- [Upstream Compatibility & Verification Evidence](docs/upstream-compatibility.md)
- [Performance Benchmarks](docs/benchmarks.md)
- [Release, Maintenance & Contribution Guide](docs/release-and-maintenance.md)
- [Reference Flutter Application](example/lib/main.dart)
- [Third-Party Notices](THIRD_PARTY_NOTICES.md)
