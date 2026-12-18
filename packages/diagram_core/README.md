# diagram_core

Framework-independent pure-Dart diagram graph, command stack, rules, geometry, spatial indexing, and orthogonal connection routing engine modeled on [`diagram-js`](https://github.com/bpmn-io/diagram-js).

## Installation

```yaml
dependencies:
  diagram_core: ^0.1.0
```

## Capabilities

- Zero Flutter, DOM, WebView, or JavaScript dependencies.
- Atomic undo/redo `CommandStack` with composite transactions and automatic rollback.
- QuadTree `SpatialIndex`, `ManhattanLayout` orthogonal routing, `GeometricConnectionDocking`, snapping, align/distribute, copy/paste, space tool, auto-place, auto-resize, `AutoScrollController`, `KeepSelectionVisible`, and `DiagramScheduler`.

## Attribution

See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and [example/main.dart](example/main.dart).
