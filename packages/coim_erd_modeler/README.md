# coim_erd_modeler

**Tier 3 · Headless Pure-Dart ERD Modeler** · Part of the [Coim Native Diagramming Ecosystem](https://diagrams.coim.uk)

Headless pure-Dart ERD modeling engine built on `coim_diagram_core` and `coim_erd_core` with undo/redo CRUD, relationship/junction helpers, validation, and deterministic auto-layout.

## Why Choose `coim_erd_modeler`

Powers `coim_flutter_erd`, `coim_erd_collab`, and headless schema transformation tools with zero BPMN or Flutter dependencies.

## Installation

```sh
dart pub add coim_erd_modeler
```

## Quick Start

```dart
import 'package:coim_erd_modeler/coim_erd_modeler.dart';

void main() {
  final modeler = HeadlessErdModeler()..createBlankSchema(name: 'Demo');
  final users = modeler.erdModeling.createTable(name: 'users', x: 80, y: 80);
  final roles = modeler.erdModeling.createTable(name: 'roles', x: 420, y: 80);
  final junction = modeler.erdModeling.materializeManyToMany(
    tableAId: users.id,
    tableBId: roles.id,
  );
  print('Junction: ${junction.name}, rels: ${modeler.document!.relationships.length}');
  modeler.undo();
  modeler.dispose();
}
```

## Capabilities

- `HeadlessErdModeler` with full undo/redo `CommandStack` for tables, columns, constraints, indexes, notes, groups, and relationships
- One-to-one, one-to-many, self-referencing, composite FK, and `materializeManyToMany` junction helpers
- Deterministic schema `ErdAutoLayout` and structural validation
- Pure Dart — zero BPMN, FEEL, or Flutter dependencies

## Platform Support

| Platform | Status | Runtime |
| --- | --- | --- |
| Android | Supported | Native Dart / Flutter (no WebView) |
| iOS & iPadOS | Supported | Native Dart / Flutter (no WebView) |
| macOS | Supported | Native Dart / Flutter (no WebView) |
| Windows | Supported | Native Dart / Flutter (no WebView) |
| Linux | Supported | Native Dart / Flutter (no WebView) |
| Web | Not supported | Native-only package |

## Ecosystem Boundaries

- **Excluded dependencies:** Strictly excludes BPMN, FEEL, collaboration, and Flutter.
- **Related packages:**
- `coim_flutter_erd` (full Flutter ERD SDK)
- `coim_erd_collab` (optional live collaboration)

## Documentation & Links

- Website & Guides: [https://diagrams.coim.uk](https://diagrams.coim.uk)
- API Reference: [https://diagrams.coim.uk/api/coim_erd_modeler/](https://diagrams.coim.uk/api/coim_erd_modeler/)
- Source Code: [https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_erd_modeler](https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_erd_modeler)
- Issue Tracker: [https://github.com/coimstark/coim-diagramming/issues](https://github.com/coimstark/coim-diagramming/issues)

## License & Attribution

Original Coim source code is licensed under the [MIT License](LICENSE). See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for upstream notices and provenance.
