# Moving to 0.2 and versioning

## Replace the 0.1.0 packages

Coim 0.1.0 was split into many packages. Version 0.2 has one for Flutter apps:

```yaml
dependencies:
  coim_diagram_flutter: ^0.2.0
```

Remove the old packages and change the imports. Class names are the same unless listed below.

| 0.1.0 package | Import in a Flutter app | Import in pure Dart |
| --- | --- | --- |
| `coim_flutter_bpmnviewer` | `package:coim_diagram_flutter/bpmn_viewer.dart` | |
| `coim_diagram_flutter_viewer` | `package:coim_diagram_flutter/diagram_viewer.dart` | |
| `coim_diagram_flutter` | `package:coim_diagram_flutter/coim_diagram_flutter.dart` | |
| `coim_diagram_core` | `package:coim_diagram_flutter/coim_diagram_flutter.dart` | `package:coim_diagram_core/coim_diagram_core.dart` |
| `coim_diagram_scene` | `package:coim_diagram_flutter/diagram_viewer.dart` | `package:coim_diagram_core/scene.dart` |
| `coim_bpmn_moddle` | `package:coim_diagram_flutter/bpmn_viewer.dart` | `package:coim_diagram_core/bpmn.dart` |
| `coim_bpmn_viewer_core` | `package:coim_diagram_flutter/bpmn_viewer.dart` | `package:coim_diagram_core/bpmn.dart` |
| `coim_bpmn_modeler` | `package:coim_diagram_flutter/bpmn_editor.dart` | `package:coim_diagram_core/bpmn_editing.dart` |
| `coim_erd_core` | `package:coim_diagram_flutter/erd_viewer.dart` | `package:coim_diagram_core/erd.dart` |
| `coim_erd_modeler` | `package:coim_diagram_flutter/erd_editor.dart` | `package:coim_diagram_core/erd_editing.dart` |
| `coim_feel` | `package:coim_diagram_flutter/feel.dart` | `package:coim_diagram_core/feel.dart` |
| `coim_collab_core` | `package:coim_diagram_flutter/collab.dart` | `package:coim_diagram_core/collab.dart` |

The 0.1.0 releases stay available on pub.dev, but receive no updates.

Other changes:

- `CollabServerDomainValidator` is now `CollabDomainValidator`.
- Coim JSON documents need a `format` key, described next.

## Documents

Prefer the standard format of each domain for storage and exchange: BPMN, DMN, and CMMN XML,
UML XMI, SQL, Mermaid, OPML, or Markdown. Those formats are unaffected by Coim versions.

Coim's own JSON keeps details that some of those formats cannot. Each document names its format:

```json
{ "format": "coim-flowchart/1.0", "id": "login", "nodes": [], "edges": [] }
```

The formats are `coim-erd/1.0`, `coim-dmn/1.0`, `coim-cmmn/1.0`, `coim-uml/1.0`,
`coim-flowchart/1.0`, `coim-mindmap/1.0`, and `coim-workflow/1.0`. Readers accept only the format
they write and reject anything else with a `FormatException`. An incompatible change to a format
gets a new version and is announced in the changelog.

## Versions

- `coim_diagram_flutter` and `coim_diagram_core` are released together with the same version.
- Before 1.0, a minor release (0.3.0) may contain breaking changes, listed in the changelog. A
  patch release (0.2.1) does not.
- `coim_collab_server` has its own version. What must match between server and clients is the
  collaboration protocol version, which both sides check when connecting.
