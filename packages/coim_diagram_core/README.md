# coim_diagram_core

The pure-Dart engine behind
[`coim_diagram_flutter`](https://pub.dev/packages/coim_diagram_flutter).

**Building a Flutter app? Install `coim_diagram_flutter` instead.** It already includes
this package. Install `coim_diagram_core` directly for servers, command-line tools, and
tests that work with diagrams without a user interface.

```sh
dart pub add coim_diagram_core
```

```dart
import 'package:coim_diagram_core/bpmn_editing.dart';

final laidOut = const BpmnAutoLayout().layoutXml(xml);
final modeler = HeadlessBpmnModeler()..importXmlSync(laidOut.xml);

final issues = BpmnLinter().lint(modeler.definitions!).issues;
final svg = const BpmnSvgExporter().export(modeler);
modeler.dispose();
```

## Libraries

Every domain (`bpmn`, `erd`, `dmn`, `cmmn`, `uml`, `flowchart`, `mindmap`, `workflow`) has
the same three libraries:

| Library | Contents |
| --- | --- |
| `<domain>.dart` | Document model, import and export, validation, SVG |
| `<domain>_editing.dart` | The above plus commands, undo and redo, rules, and layout |
| `<domain>_collab.dart` | Collaboration adapter and server-side validator |

Shared libraries: `coim_diagram_core.dart` (generic editing engine), `scene.dart` (read-only
foundation), `feel.dart` (FEEL), and `collab.dart` (collaboration protocol and client).

## More

- [Documentation](https://diagrams.coim.uk/docs/headless-processing/)
- [Moving from the 0.1.0 packages](https://github.com/coimstark/coim-diagramming/blob/main/docs/migration-and-versioning.md)

Licensed under MIT. See
[THIRD_PARTY_NOTICES.md](https://github.com/coimstark/coim-diagramming/blob/main/packages/coim_diagram_core/THIRD_PARTY_NOTICES.md)
for the projects this work is based on.
