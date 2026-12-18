# Coim Optional Live Collaboration Guide

Collaboration in Coim is **100% optional** and domain-independent. Standalone
viewers and editors never depend on `coim_collab_*` and run completely offline.

## Packages

- **`coim_collab_core`** (pure Dart): Protocol v1 (`kCollabProtocolVersion = 1`),
  sealed 13-type `CollabMutation` hierarchy, `CollabWireMessage` JSON codec,
  10-policy `CollabConflictResolver`, selective per-user undo, JSON-serializable
  `CollabOfflineQueue`, `PresenceThrottler`, fault-injecting
  `InMemoryCollabHub`, pure `dart:io` `WebSocketCollabTransport`,
  `CollabSessionController`, and zero-editor `CollabReadOnlyBridge`.
- **`coim_collab_server`** (pure Dart): Optional self-hosted HTTP/WebSocket
  server (`bin/coim_collab_server.dart`) with `StaticTokenAuthProvider` /
  custom `CollabAuthProvider`, server-side RBAC (`viewer`, `commenter`,
  `editor`, `owner`), `opId` idempotency, rate/size limits,
  `FileSystemCollabStorage` (JSONL op log + atomic snapshot recovery), and
  pluggable `CollabServerDomainValidator`.
- **`coim_bpmn_collab`** / **`coim_erd_collab`** (pure Dart): Domain adapters
  translating `CommandStack` transactions into serializable operations (with
  `elements.move` + `shape.move` deduplication) plus server validators.
- **`coim_flutter_collab`** (Flutter, zero editor dependencies):
  `CoimCollabCanvasBridge`, device-aware `CoimCollabPresencePainter` (renders
  mouse cursors only for `pointer`/`stylus`, selection badges for `touch`),
  `CoimCollabParticipantBar` (Follow Collaborator + sync/offline pills),
  `CoimCollabCommentBadges` + `CoimCollabCommentsPanel`,
  `CoimCollabConflictBanner`, and `CoimCollabHistoryDrawer`.

## 10 Explicit Conflict Policies

1. Property edits merge on distinct keys; same-key conflicts retain local delta in `CollabConflictRecord`.
2. Delete vs edit rejects ghost resurrections (`elementDeleted`).
3. Delete vs connect prevents dangling edges (`endpointDeleted`).
4. Move + resize compose cleanly; move-vs-move records `moveConflict`.
5. Reparenting prevents containment cycles and deleted-parent orphans (`invalidContainment`).
6. Concurrent ID renames rewrite dependent references across pending mutations (`idCollision` / rebase).
7. Concurrent connection rewiring preserves authoritative revision (`connectionRewireConflict`).
8. Container deletion vs child creation rejects orphaned children (`parentDeleted`).
9. Template apply vs property edit merges non-overlapping keys (`templatePropertyConflict`).
10. Selective per-user undo preserves subsequent collaborator edits (`undoSuperseded`).

## Zero-Editor Live Monitoring

Combine `coim_flutter_bpmnviewer` + `coim_flutter_collab` +
`CollabReadOnlyBridge` to monitor live sessions with zero editing, modeling,
FEEL, simulation, or template dependencies.
