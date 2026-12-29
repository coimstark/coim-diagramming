# Coim Diagramming

Native Flutter viewers and editors for BPMN, ERD, DMN, CMMN, UML, flowchart, mind map, and
workflow diagrams, with an optional self-hosted collaboration server. No WebView and no
JavaScript.

![BPMN editor](docs/assets/screenshots/desktop_bpmn_editor.png)

```sh
flutter pub add coim_diagram_flutter
```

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

## One SDK

| Part | What it is | How you get it |
| --- | --- | --- |
| [`coim_diagram_flutter`](packages/coim_diagram_flutter) | The Flutter SDK | pub.dev; the only package apps install |
| [`coim_diagram_core`](packages/coim_diagram_core) | The pure-Dart engine behind it | pub.dev; installed automatically, or directly for servers and tools |
| [`coim_collab_server`](packages/coim_collab_server) | Optional collaboration server | Container or native executable |

Each diagram domain has its own viewer and editor library, so apps compile only what they
import:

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

## Learn more

- [Documentation, gallery, and API reference](https://diagrams.coim.uk)
- [Moving from the 0.1.0 packages](docs/migration-and-versioning.md)
- [Collaboration](docs/collaboration.md) and [server deployment](docs/server-deployment.md)
- [Architecture](docs/architecture.md) and [contributing](CONTRIBUTING.md)

Try everything in Coim Studio, the example app:

```sh
cd example && flutter run
```

## License

[MIT](LICENSE). See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for the bpmn.io projects
and OMG specifications this work is based on.
