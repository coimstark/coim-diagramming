# Collaboration

Collaboration is optional. Viewers and editors work offline, and an app that does not import a
`*_collab.dart` library contains no collaboration code.

## Connect an editor

```dart
import 'package:coim_diagram_flutter/bpmn_collab.dart';
import 'package:coim_diagram_flutter/bpmn_editor.dart';

final controller = CoimBpmnController()..createDiagram();
final session = CollabSessionController(
  documentId: 'order-process',
  domain: 'bpmn',
  clientId: 'alice-laptop',
  userId: 'alice',
  displayName: 'Alice',
  transport: WebSocketCollabTransport(
    uri: Uri.parse('wss://collab.example.com/collab'),
    authToken: token,
  ),
  adapter: BpmnCollabAdapter(
    modeler: controller.modeler,
    documentId: 'order-process',
    clientId: 'alice-laptop',
    userId: 'alice',
  ),
);
await session.connect();
```

A complete app is in
[`example/bpmn_collab.dart`](../packages/coim_diagram_flutter/example/bpmn_collab.dart).
The other domains work the same way through their own adapter.

`CoimCollabCanvasBridge` links a session to a canvas for the ready-made widgets:
`CoimCollabParticipantBar`, `CoimCollabPresencePainter`, `CoimCollabCommentBadges`,
`CoimCollabCommentsPanel`, `CoimCollabConflictBanner`, and `CoimCollabHistoryDrawer`.

## Watch without editing

Combine a viewer with `collab.dart`. No editing code is included.

```dart
import 'package:coim_diagram_flutter/bpmn_viewer.dart';
import 'package:coim_diagram_flutter/collab.dart';

CollabReadOnlyBridge(
  session: session,
  onSnapshot: (snapshot) => viewer.importXmlSync(snapshot.serializedDocument),
);
```

## How it works

- The server orders edits and gives each document an increasing revision.
- Clients apply their own edits at once and reconcile them when the server answers. Edits made
  offline are queued and sent on reconnection.
- Cursors, selections, and follow mode are never stored.
- The server checks every edit with the domain's `CollabDomainValidator`.
- Client and server must use the same protocol version (currently 1). A mismatch is refused
  with an explicit error, so upgrade them together.

## Conflicts

| Situation | Result |
| --- | --- |
| Different properties of one element | Both kept |
| The same property | The server's value wins; the local one is reported |
| Edit or connect to a deleted element | Rejected; the element stays deleted |
| Move and resize | Both kept |
| Two moves of one element | The server's position wins; reported |
| Move into a deleted parent, or a cycle | Rejected |
| Two renames of one ID | References are rewritten; a collision is reported |
| Two rewirings of one connection | The first one wins; reported |
| Add to a deleted container | Rejected |
| Undo after someone else's change | Their change is preserved |

Reported conflicts appear in `CoimCollabConflictBanner`, where the user can retry or dismiss them.
