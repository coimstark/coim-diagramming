# coim_diagram_core

**Tier 2 · Pure-Dart Editing Engine** · Part of the [Coim Native Diagramming Ecosystem](https://diagrams.coim.uk)

Domain-independent pure-Dart diagram modeling engine providing transactional `CommandStack`, undo/redo, modeling rules, snapping, orthogonal Manhattan routing, auto-place, and extension services.

## Why Choose `coim_diagram_core`

Shared editing backbone behind `coim_bpmn_modeler`, `coim_erd_modeler`, and `coim_diagram_flutter`. Never imported by lightweight viewer-only packages.

## Installation

```sh
dart pub add coim_diagram_core
```

## Quick Start

```dart
import 'package:coim_diagram_core/coim_diagram_core.dart';

void main() {
  final diagram = Diagram();
  final root = diagram.elementFactory.createRoot(id: 'root');
  diagram.canvas.addRootElement(root, activate: true);
  final a = diagram.modeling.createShape(
    diagram.elementFactory.createShape(id: 'a', width: 100, height: 60),
    const DiagramPoint(100, 100),
    root,
  );
  final b = diagram.modeling.createShape(
    diagram.elementFactory.createShape(id: 'b', width: 100, height: 60),
    const DiagramPoint(320, 100),
    root,
  );
  diagram.modeling.connect(a, b);
  print('Elements: ${diagram.elementRegistry.length}, canUndo=${diagram.commandStack.canUndo}');
  diagram.dispose();
}
```

## Capabilities

- Transactional `CommandStack` with nested commands, undo/redo, rollback, and commit hooks
- Graph manipulation (`Modeling`, `ElementFactory`, `Rules`, `Bendpoints`, `ConnectionDocking`, `CopyPaste`)
- Orthogonal Manhattan connection routing, alignment/distribution, snapping, auto-place, auto-resize, space tool
- Pure Dart — zero Flutter, WebView, or domain-specific imports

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

- **Excluded dependencies:** Does not include Flutter widgets, BPMN, ERD, FEEL, or collaboration.
- **Related packages:**
- `coim_diagram_scene` (read-only foundation)
- `coim_diagram_flutter` (interactive Flutter canvas)

## Documentation & Links

- Website & Guides: [https://diagrams.coim.uk](https://diagrams.coim.uk)
- API Reference: [https://diagrams.coim.uk/api/coim_diagram_core/](https://diagrams.coim.uk/api/coim_diagram_core/)
- Source Code: [https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_diagram_core](https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_diagram_core)
- Issue Tracker: [https://github.com/coimstark/coim-diagramming/issues](https://github.com/coimstark/coim-diagramming/issues)

## License & Attribution

Original Coim source code is licensed under the [MIT License](LICENSE). See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for upstream notices and provenance.
