# coim_diagram_flutter

Native Flutter viewers and editors for eight kinds of diagram: BPMN, ERD, DMN,
CMMN, UML, flowchart, mind map, and workflow. Everything is drawn by Flutter; there
is no WebView and no JavaScript.

```sh
flutter pub add coim_diagram_flutter
```

This is the only package a Flutter app needs. Runs on Android, iOS, macOS, Windows,
and Linux. Flutter web is not supported.

## Show a diagram

```dart
import 'package:coim_diagram_flutter/bpmn_viewer.dart';

final controller = CoimBpmnViewerController();
await controller.importXml(xmlFromYourApi);
controller.applyExecutionState({
  'ReviewOrder': BpmnElementStatus.active,
  'OrderReceived': BpmnElementStatus.completed,
});

CoimBpmnViewer.controller(
  controller: controller,
  onElementTap: (element) => print(element.id),
);
```

## Edit a diagram

```dart
import 'package:coim_diagram_flutter/erd_editor.dart';

final controller = CoimErdController()
  ..importSql(ddl, dialect: ErdDialect.postgresql);

CoimErdEditor(controller: controller);

final sql = controller.exportSql(dialect: ErdDialect.mysql);
```

## Import only what you use

Each library is independent, so an app that only displays BPMN does not compile the
editors or the other seven domains.

| Domain | Viewer | Editor | Formats |
| --- | --- | --- | --- |
| BPMN 2.0.2 | `bpmn_viewer.dart` | `bpmn_editor.dart` | BPMN XML, Camunda 7, Zeebe |
| ERD | `erd_viewer.dart` | `erd_editor.dart` | PostgreSQL, MySQL, SQLite, SQL Server, JSON |
| DMN 1.3 | `dmn_viewer.dart` | `dmn_editor.dart` | DMN XML, JSON, FEEL |
| CMMN 1.1 | `cmmn_viewer.dart` | `cmmn_editor.dart` | CMMN XML, JSON |
| UML 2.5 (14 diagram types) | `uml_viewer.dart` | `uml_editor.dart` | XMI, JSON |
| Flowchart | `flowchart_viewer.dart` | `flowchart_editor.dart` | Mermaid, JSON, DOT (export) |
| Mind map | `mindmap_viewer.dart` | `mindmap_editor.dart` | Markdown, OPML, FreeMind, JSON |
| Workflow | `workflow_viewer.dart` | `workflow_editor.dart` | JSON |

- An editor library includes its viewer library.
- `diagram_viewer.dart` and `coim_diagram_flutter.dart` provide the generic read-only
  and interactive canvases for your own diagram types.
- `feel.dart` provides the FEEL parser and evaluator.

Viewers and editors load from strings, bytes, files, assets, parsed documents, or a
controller. The package makes no network requests of its own.

## Edit together (optional)

`bpmn_collab.dart` and its seven counterparts connect an editor to a self-hosted
[`coim_collab_server`](https://github.com/coimstark/coim-diagramming/blob/main/docs/server-deployment.md), with presence,
comments, history, and offline edits. Apps that do not import them contain no
collaboration code.

## More

- [Documentation](https://diagrams.coim.uk/docs/)
- [Moving from the 0.1.0 packages](https://github.com/coimstark/coim-diagramming/blob/main/docs/migration-and-versioning.md)
- [Issues](https://github.com/coimstark/coim-diagramming/issues)

Licensed under MIT. See
[THIRD_PARTY_NOTICES.md](https://github.com/coimstark/coim-diagramming/blob/main/packages/coim_diagram_flutter/THIRD_PARTY_NOTICES.md)
for the projects this work is based on.
