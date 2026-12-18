import '../protocol/collab_types.dart';

/// Domain-independent contract implemented by domain adapters (e.g.
/// `BpmnCollabAdapter`, `ErdCollabAdapter`) so `coim_collab_core` never imports
/// BPMN, ERD, or `coim_diagram_core`.
abstract interface class CollabDomainAdapter {
  /// Short domain identifier (`bpmn`, `erd`, etc.).
  String get domain;

  /// Wire serialization format (`bpmn-xml`, `erd-json`, etc.).
  String get snapshotFormat;

  /// Serializes the current local model into a portable document snapshot.
  String exportSnapshot();

  /// Replaces the local model with [serializedDocument].
  void importSnapshot(String serializedDocument);

  /// Applies [operation] atomically to the local domain model. When [isRemote]
  /// is `true`, adapters must suppress echoing the change back as a local op.
  /// Returns `true` if applied cleanly.
  bool applyOperation(CollabOperation operation, {required bool isRemote});

  /// Validates [operation], separating blocking structural/domain errors from
  /// non-blocking lint warnings so incomplete authoring states stay editable.
  CollabValidationResult validateOperation(CollabOperation operation);

  /// Currently existing element/connection IDs for conflict checks.
  Set<String> elementIds();

  /// Map of elementId -> parentId for containment cycle checks.
  Map<String, String?> parentMap();

  /// Registers a callback invoked when the user commits a local domain edit.
  set onLocalOperation(void Function(CollabOperation operation)? callback);
}
