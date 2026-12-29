import 'package:meta/meta.dart';

/// Current wire-protocol version negotiated between client and server.
const int kCollabProtocolVersion = 1;

/// Access role enforced on the server and reflected on clients.
enum CollabRole {
  viewer,
  commenter,
  editor,
  owner;

  bool get canComment =>
      this == CollabRole.commenter ||
      this == CollabRole.editor ||
      this == CollabRole.owner;

  bool get canEdit => this == CollabRole.editor || this == CollabRole.owner;

  bool get canRestoreHistory => this == CollabRole.owner;

  static CollabRole fromName(String? value) => CollabRole.values.firstWhere(
    (r) => r.name == value,
    orElse: () => CollabRole.viewer,
  );
}

/// Input device class attached to presence state so mobile touch participants
/// render selection badges instead of fake permanent mouse cursors.
enum CollabDeviceKind {
  pointer,
  touch,
  stylus;

  static CollabDeviceKind fromName(String? value) =>
      CollabDeviceKind.values.firstWhere(
        (d) => d.name == value,
        orElse: () => CollabDeviceKind.pointer,
      );
}

/// Client connection and synchronization state.
enum CollabConnectionStatus {
  disconnected,
  connecting,
  connected,
  reconnecting,
  offline,
  error,
}

/// Simple serializable 2D point for wire transport without Flutter types.
@immutable
final class CollabPoint {
  const CollabPoint(this.x, this.y);

  final double x;
  final double y;

  Map<String, Object?> toJson() => <String, Object?>{'x': x, 'y': y};

  factory CollabPoint.fromJson(Map<String, Object?> json) => CollabPoint(
    (json['x']! as num).toDouble(),
    (json['y']! as num).toDouble(),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CollabPoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);
}

/// Simple serializable rectangle for drag previews and viewport sync.
@immutable
final class CollabRect {
  const CollabRect(this.x, this.y, this.width, this.height);

  final double x;
  final double y;
  final double width;
  final double height;

  Map<String, Object?> toJson() => <String, Object?>{
    'x': x,
    'y': y,
    'width': width,
    'height': height,
  };

  factory CollabRect.fromJson(Map<String, Object?> json) => CollabRect(
    (json['x']! as num).toDouble(),
    (json['y']! as num).toDouble(),
    (json['width']! as num).toDouble(),
    (json['height']! as num).toDouble(),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CollabRect &&
          other.x == x &&
          other.y == y &&
          other.width == width &&
          other.height == height;

  @override
  int get hashCode => Object.hash(x, y, width, height);
}

/// Sealed hierarchy of 13 versioned, serializable diagram collaboration
/// mutations shared across all Coim domains.
sealed class CollabMutation {
  const CollabMutation();

  String get kind;

  /// Primary element ID affected by this mutation, when applicable.
  String? get targetElementId;

  Map<String, Object?> toJson();

  /// Returns a copy with any references to [oldId] rewritten to [newId].
  CollabMutation rewriteId(String oldId, String newId) => this;

  static CollabMutation fromJson(Map<String, Object?> json) {
    final kind = json['kind'] as String?;
    return switch (kind) {
      'createElement' => CreateElementMutation.fromJson(json),
      'deleteElement' => DeleteElementMutation.fromJson(json),
      'updateProperties' => UpdatePropertiesMutation.fromJson(json),
      'moveElement' => MoveElementMutation.fromJson(json),
      'resizeElement' => ResizeElementMutation.fromJson(json),
      'reparentElement' => ReparentElementMutation.fromJson(json),
      'updateId' => UpdateIdMutation.fromJson(json),
      'createConnection' => CreateConnectionMutation.fromJson(json),
      'reconnectConnection' => ReconnectConnectionMutation.fromJson(json),
      'updateWaypoints' => UpdateWaypointsMutation.fromJson(json),
      'replaceElement' => ReplaceElementMutation.fromJson(json),
      'applyTemplate' => ApplyTemplateMutation.fromJson(json),
      'domainCustom' => DomainCustomMutation.fromJson(json),
      _ => throw FormatException('Unknown CollabMutation kind: $kind'),
    };
  }
}

final class CreateElementMutation extends CollabMutation {
  const CreateElementMutation({
    required this.elementId,
    required this.elementType,
    required this.parentId,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    this.properties = const <String, Object?>{},
    this.hostId,
  });

  final String elementId;
  final String elementType;
  final String parentId;
  final double x;
  final double y;
  final double width;
  final double height;
  final Map<String, Object?> properties;
  final String? hostId;

  @override
  String get kind => 'createElement';
  @override
  String get targetElementId => elementId;

  @override
  CollabMutation rewriteId(String oldId, String newId) {
    if (elementId != oldId && parentId != oldId && hostId != oldId) return this;
    return CreateElementMutation(
      elementId: elementId == oldId ? newId : elementId,
      elementType: elementType,
      parentId: parentId == oldId ? newId : parentId,
      x: x,
      y: y,
      width: width,
      height: height,
      properties: properties,
      hostId: hostId == oldId ? newId : hostId,
    );
  }

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'kind': kind,
    'elementId': elementId,
    'elementType': elementType,
    'parentId': parentId,
    'x': x,
    'y': y,
    'width': width,
    'height': height,
    'properties': properties,
    if (hostId != null) 'hostId': hostId,
  };

  factory CreateElementMutation.fromJson(Map<String, Object?> json) =>
      CreateElementMutation(
        elementId: json['elementId']! as String,
        elementType: json['elementType']! as String,
        parentId: json['parentId']! as String,
        x: (json['x']! as num).toDouble(),
        y: (json['y']! as num).toDouble(),
        width: (json['width']! as num).toDouble(),
        height: (json['height']! as num).toDouble(),
        properties: _copyMap(json['properties']),
        hostId: json['hostId'] as String?,
      );
}

final class DeleteElementMutation extends CollabMutation {
  const DeleteElementMutation({
    required this.elementId,
    this.cascadeChildIds = const <String>[],
  });

  final String elementId;
  final List<String> cascadeChildIds;

  @override
  String get kind => 'deleteElement';
  @override
  String get targetElementId => elementId;

  @override
  CollabMutation rewriteId(String oldId, String newId) {
    final hit = elementId == oldId || cascadeChildIds.contains(oldId);
    if (!hit) return this;
    return DeleteElementMutation(
      elementId: elementId == oldId ? newId : elementId,
      cascadeChildIds: cascadeChildIds
          .map((id) => id == oldId ? newId : id)
          .toList(growable: false),
    );
  }

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'kind': kind,
    'elementId': elementId,
    if (cascadeChildIds.isNotEmpty) 'cascadeChildIds': cascadeChildIds,
  };

  factory DeleteElementMutation.fromJson(Map<String, Object?> json) =>
      DeleteElementMutation(
        elementId: json['elementId']! as String,
        cascadeChildIds: _copyStringList(json['cascadeChildIds']),
      );
}

final class UpdatePropertiesMutation extends CollabMutation {
  const UpdatePropertiesMutation({
    required this.elementId,
    required this.properties,
    this.previousProperties = const <String, Object?>{},
  });

  final String elementId;
  final Map<String, Object?> properties;
  final Map<String, Object?> previousProperties;

  @override
  String get kind => 'updateProperties';
  @override
  String get targetElementId => elementId;

  @override
  CollabMutation rewriteId(String oldId, String newId) => elementId == oldId
      ? UpdatePropertiesMutation(
          elementId: newId,
          properties: properties,
          previousProperties: previousProperties,
        )
      : this;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'kind': kind,
    'elementId': elementId,
    'properties': properties,
    if (previousProperties.isNotEmpty) 'previousProperties': previousProperties,
  };

  factory UpdatePropertiesMutation.fromJson(Map<String, Object?> json) =>
      UpdatePropertiesMutation(
        elementId: json['elementId']! as String,
        properties: _copyMap(json['properties']),
        previousProperties: _copyMap(json['previousProperties']),
      );
}

final class MoveElementMutation extends CollabMutation {
  const MoveElementMutation({
    required this.elementId,
    required this.dx,
    required this.dy,
    this.newParentId,
  });

  final String elementId;
  final double dx;
  final double dy;
  final String? newParentId;

  @override
  String get kind => 'moveElement';
  @override
  String get targetElementId => elementId;

  @override
  CollabMutation rewriteId(String oldId, String newId) {
    if (elementId != oldId && newParentId != oldId) return this;
    return MoveElementMutation(
      elementId: elementId == oldId ? newId : elementId,
      dx: dx,
      dy: dy,
      newParentId: newParentId == oldId ? newId : newParentId,
    );
  }

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'kind': kind,
    'elementId': elementId,
    'dx': dx,
    'dy': dy,
    if (newParentId != null) 'newParentId': newParentId,
  };

  factory MoveElementMutation.fromJson(Map<String, Object?> json) =>
      MoveElementMutation(
        elementId: json['elementId']! as String,
        dx: (json['dx']! as num).toDouble(),
        dy: (json['dy']! as num).toDouble(),
        newParentId: json['newParentId'] as String?,
      );
}

final class ResizeElementMutation extends CollabMutation {
  const ResizeElementMutation({
    required this.elementId,
    required this.bounds,
    this.previousBounds,
  });

  final String elementId;
  final CollabRect bounds;
  final CollabRect? previousBounds;

  @override
  String get kind => 'resizeElement';
  @override
  String get targetElementId => elementId;

  @override
  CollabMutation rewriteId(String oldId, String newId) => elementId == oldId
      ? ResizeElementMutation(
          elementId: newId,
          bounds: bounds,
          previousBounds: previousBounds,
        )
      : this;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'kind': kind,
    'elementId': elementId,
    'bounds': bounds.toJson(),
    if (previousBounds != null) 'previousBounds': previousBounds!.toJson(),
  };

  factory ResizeElementMutation.fromJson(Map<String, Object?> json) =>
      ResizeElementMutation(
        elementId: json['elementId']! as String,
        bounds: CollabRect.fromJson(_copyMap(json['bounds'])),
        previousBounds: json['previousBounds'] is Map
            ? CollabRect.fromJson(_copyMap(json['previousBounds']))
            : null,
      );
}

final class ReparentElementMutation extends CollabMutation {
  const ReparentElementMutation({
    required this.elementId,
    required this.newParentId,
    this.previousParentId,
  });

  final String elementId;
  final String newParentId;
  final String? previousParentId;

  @override
  String get kind => 'reparentElement';
  @override
  String get targetElementId => elementId;

  @override
  CollabMutation rewriteId(String oldId, String newId) {
    if (elementId != oldId &&
        newParentId != oldId &&
        previousParentId != oldId) {
      return this;
    }
    return ReparentElementMutation(
      elementId: elementId == oldId ? newId : elementId,
      newParentId: newParentId == oldId ? newId : newParentId,
      previousParentId: previousParentId == oldId ? newId : previousParentId,
    );
  }

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'kind': kind,
    'elementId': elementId,
    'newParentId': newParentId,
    if (previousParentId != null) 'previousParentId': previousParentId,
  };

  factory ReparentElementMutation.fromJson(Map<String, Object?> json) =>
      ReparentElementMutation(
        elementId: json['elementId']! as String,
        newParentId: json['newParentId']! as String,
        previousParentId: json['previousParentId'] as String?,
      );
}

final class UpdateIdMutation extends CollabMutation {
  const UpdateIdMutation({required this.oldId, required this.newId});

  final String oldId;
  final String newId;

  @override
  String get kind => 'updateId';
  @override
  String get targetElementId => oldId;

  @override
  CollabMutation rewriteId(String oldId, String newId) {
    if (this.oldId != oldId) return this;
    return UpdateIdMutation(oldId: newId, newId: this.newId);
  }

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'kind': kind,
    'oldId': oldId,
    'newId': newId,
  };

  factory UpdateIdMutation.fromJson(Map<String, Object?> json) =>
      UpdateIdMutation(
        oldId: json['oldId']! as String,
        newId: json['newId']! as String,
      );
}

final class CreateConnectionMutation extends CollabMutation {
  const CreateConnectionMutation({
    required this.connectionId,
    required this.connectionType,
    required this.sourceId,
    required this.targetId,
    required this.parentId,
    this.waypoints = const <CollabPoint>[],
    this.properties = const <String, Object?>{},
  });

  final String connectionId;
  final String connectionType;
  final String sourceId;
  final String targetId;
  final String parentId;
  final List<CollabPoint> waypoints;
  final Map<String, Object?> properties;

  @override
  String get kind => 'createConnection';
  @override
  String get targetElementId => connectionId;

  @override
  CollabMutation rewriteId(String oldId, String newId) {
    if (connectionId != oldId &&
        sourceId != oldId &&
        targetId != oldId &&
        parentId != oldId) {
      return this;
    }
    return CreateConnectionMutation(
      connectionId: connectionId == oldId ? newId : connectionId,
      connectionType: connectionType,
      sourceId: sourceId == oldId ? newId : sourceId,
      targetId: targetId == oldId ? newId : targetId,
      parentId: parentId == oldId ? newId : parentId,
      waypoints: waypoints,
      properties: properties,
    );
  }

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'kind': kind,
    'connectionId': connectionId,
    'connectionType': connectionType,
    'sourceId': sourceId,
    'targetId': targetId,
    'parentId': parentId,
    if (waypoints.isNotEmpty)
      'waypoints': waypoints.map((p) => p.toJson()).toList(growable: false),
    if (properties.isNotEmpty) 'properties': properties,
  };

  factory CreateConnectionMutation.fromJson(Map<String, Object?> json) =>
      CreateConnectionMutation(
        connectionId: json['connectionId']! as String,
        connectionType: json['connectionType']! as String,
        sourceId: json['sourceId']! as String,
        targetId: json['targetId']! as String,
        parentId: json['parentId']! as String,
        waypoints: _copyPointList(json['waypoints']),
        properties: _copyMap(json['properties']),
      );
}

final class ReconnectConnectionMutation extends CollabMutation {
  const ReconnectConnectionMutation({
    required this.connectionId,
    required this.newSourceId,
    required this.newTargetId,
    this.waypoints = const <CollabPoint>[],
    this.previousSourceId,
    this.previousTargetId,
  });

  final String connectionId;
  final String newSourceId;
  final String newTargetId;
  final List<CollabPoint> waypoints;
  final String? previousSourceId;
  final String? previousTargetId;

  @override
  String get kind => 'reconnectConnection';
  @override
  String get targetElementId => connectionId;

  @override
  CollabMutation rewriteId(String oldId, String newId) {
    if (connectionId != oldId &&
        newSourceId != oldId &&
        newTargetId != oldId &&
        previousSourceId != oldId &&
        previousTargetId != oldId) {
      return this;
    }
    return ReconnectConnectionMutation(
      connectionId: connectionId == oldId ? newId : connectionId,
      newSourceId: newSourceId == oldId ? newId : newSourceId,
      newTargetId: newTargetId == oldId ? newId : newTargetId,
      waypoints: waypoints,
      previousSourceId: previousSourceId == oldId ? newId : previousSourceId,
      previousTargetId: previousTargetId == oldId ? newId : previousTargetId,
    );
  }

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'kind': kind,
    'connectionId': connectionId,
    'newSourceId': newSourceId,
    'newTargetId': newTargetId,
    if (waypoints.isNotEmpty)
      'waypoints': waypoints.map((p) => p.toJson()).toList(growable: false),
    if (previousSourceId != null) 'previousSourceId': previousSourceId,
    if (previousTargetId != null) 'previousTargetId': previousTargetId,
  };

  factory ReconnectConnectionMutation.fromJson(Map<String, Object?> json) =>
      ReconnectConnectionMutation(
        connectionId: json['connectionId']! as String,
        newSourceId: json['newSourceId']! as String,
        newTargetId: json['newTargetId']! as String,
        waypoints: _copyPointList(json['waypoints']),
        previousSourceId: json['previousSourceId'] as String?,
        previousTargetId: json['previousTargetId'] as String?,
      );
}

final class UpdateWaypointsMutation extends CollabMutation {
  const UpdateWaypointsMutation({
    required this.connectionId,
    required this.waypoints,
    this.previousWaypoints = const <CollabPoint>[],
  });

  final String connectionId;
  final List<CollabPoint> waypoints;
  final List<CollabPoint> previousWaypoints;

  @override
  String get kind => 'updateWaypoints';
  @override
  String get targetElementId => connectionId;

  @override
  CollabMutation rewriteId(String oldId, String newId) => connectionId == oldId
      ? UpdateWaypointsMutation(
          connectionId: newId,
          waypoints: waypoints,
          previousWaypoints: previousWaypoints,
        )
      : this;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'kind': kind,
    'connectionId': connectionId,
    'waypoints': waypoints.map((p) => p.toJson()).toList(growable: false),
    if (previousWaypoints.isNotEmpty)
      'previousWaypoints': previousWaypoints
          .map((p) => p.toJson())
          .toList(growable: false),
  };

  factory UpdateWaypointsMutation.fromJson(Map<String, Object?> json) =>
      UpdateWaypointsMutation(
        connectionId: json['connectionId']! as String,
        waypoints: _copyPointList(json['waypoints']),
        previousWaypoints: _copyPointList(json['previousWaypoints']),
      );
}

final class ReplaceElementMutation extends CollabMutation {
  const ReplaceElementMutation({
    required this.elementId,
    required this.newElementType,
    this.properties = const <String, Object?>{},
  });

  final String elementId;
  final String newElementType;
  final Map<String, Object?> properties;

  @override
  String get kind => 'replaceElement';
  @override
  String get targetElementId => elementId;

  @override
  CollabMutation rewriteId(String oldId, String newId) => elementId == oldId
      ? ReplaceElementMutation(
          elementId: newId,
          newElementType: newElementType,
          properties: properties,
        )
      : this;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'kind': kind,
    'elementId': elementId,
    'newElementType': newElementType,
    if (properties.isNotEmpty) 'properties': properties,
  };

  factory ReplaceElementMutation.fromJson(Map<String, Object?> json) =>
      ReplaceElementMutation(
        elementId: json['elementId']! as String,
        newElementType: json['newElementType']! as String,
        properties: _copyMap(json['properties']),
      );
}

final class ApplyTemplateMutation extends CollabMutation {
  const ApplyTemplateMutation({
    required this.elementId,
    required this.templateId,
    this.boundProperties = const <String, Object?>{},
    this.templateVersion,
  });

  final String elementId;
  final String templateId;
  final Map<String, Object?> boundProperties;
  final int? templateVersion;

  @override
  String get kind => 'applyTemplate';
  @override
  String get targetElementId => elementId;

  @override
  CollabMutation rewriteId(String oldId, String newId) => elementId == oldId
      ? ApplyTemplateMutation(
          elementId: newId,
          templateId: templateId,
          boundProperties: boundProperties,
          templateVersion: templateVersion,
        )
      : this;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'kind': kind,
    'elementId': elementId,
    'templateId': templateId,
    if (templateVersion != null) 'templateVersion': templateVersion,
    if (boundProperties.isNotEmpty) 'boundProperties': boundProperties,
  };

  factory ApplyTemplateMutation.fromJson(Map<String, Object?> json) =>
      ApplyTemplateMutation(
        elementId: json['elementId']! as String,
        templateId: json['templateId']! as String,
        templateVersion: (json['templateVersion'] as num?)?.toInt(),
        boundProperties: _copyMap(json['boundProperties']),
      );
}

final class DomainCustomMutation extends CollabMutation {
  const DomainCustomMutation({
    required this.domain,
    required this.action,
    required this.payload,
    this.elementId,
  });

  final String domain;
  final String action;
  final Map<String, Object?> payload;
  final String? elementId;

  @override
  String get kind => 'domainCustom';
  @override
  String? get targetElementId => elementId;

  @override
  CollabMutation rewriteId(String oldId, String newId) {
    if (elementId != oldId) return this;
    return DomainCustomMutation(
      domain: domain,
      action: action,
      payload: payload,
      elementId: newId,
    );
  }

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'kind': kind,
    'domain': domain,
    'action': action,
    'payload': payload,
    if (elementId != null) 'elementId': elementId,
  };

  factory DomainCustomMutation.fromJson(Map<String, Object?> json) =>
      DomainCustomMutation(
        domain: json['domain']! as String,
        action: json['action']! as String,
        payload: _copyMap(json['payload']),
        elementId: json['elementId'] as String?,
      );
}

/// Atomic, idempotent collaboration operation containing one or more mutations.
@immutable
final class CollabOperation {
  const CollabOperation({
    required this.opId,
    required this.clientId,
    required this.userId,
    required this.documentId,
    required this.baseRevision,
    required this.timestampUtc,
    required this.mutations,
    this.serverRevision,
    this.schemaVersion = kCollabProtocolVersion,
    this.inverseMutations,
    this.undoOfOpId,
    this.metadata = const <String, Object?>{},
  });

  final String opId;
  final String clientId;
  final String userId;
  final String documentId;
  final int baseRevision;
  final int? serverRevision;
  final DateTime timestampUtc;
  final int schemaVersion;
  final List<CollabMutation> mutations;
  final List<CollabMutation>? inverseMutations;
  final String? undoOfOpId;
  final Map<String, Object?> metadata;

  CollabOperation copyWith({
    int? baseRevision,
    int? serverRevision,
    List<CollabMutation>? mutations,
    List<CollabMutation>? inverseMutations,
    Map<String, Object?>? metadata,
  }) => CollabOperation(
    opId: opId,
    clientId: clientId,
    userId: userId,
    documentId: documentId,
    baseRevision: baseRevision ?? this.baseRevision,
    serverRevision: serverRevision ?? this.serverRevision,
    timestampUtc: timestampUtc,
    schemaVersion: schemaVersion,
    mutations: mutations ?? this.mutations,
    inverseMutations: inverseMutations ?? this.inverseMutations,
    undoOfOpId: undoOfOpId,
    metadata: metadata ?? this.metadata,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'opId': opId,
    'clientId': clientId,
    'userId': userId,
    'documentId': documentId,
    'baseRevision': baseRevision,
    if (serverRevision != null) 'serverRevision': serverRevision,
    'timestampUtc': timestampUtc.toUtc().toIso8601String(),
    'schemaVersion': schemaVersion,
    'mutations': mutations.map((m) => m.toJson()).toList(growable: false),
    if (inverseMutations != null)
      'inverseMutations': inverseMutations!
          .map((m) => m.toJson())
          .toList(growable: false),
    if (undoOfOpId != null) 'undoOfOpId': undoOfOpId,
    if (metadata.isNotEmpty) 'metadata': metadata,
  };

  factory CollabOperation.fromJson(Map<String, Object?> json) =>
      CollabOperation(
        opId: json['opId']! as String,
        clientId: json['clientId']! as String,
        userId: json['userId']! as String,
        documentId: json['documentId']! as String,
        baseRevision: (json['baseRevision']! as num).toInt(),
        serverRevision: (json['serverRevision'] as num?)?.toInt(),
        timestampUtc: DateTime.parse(json['timestampUtc']! as String).toUtc(),
        schemaVersion:
            (json['schemaVersion'] as num?)?.toInt() ?? kCollabProtocolVersion,
        mutations: ((json['mutations'] as List<Object?>?) ?? const <Object?>[])
            .map((e) => CollabMutation.fromJson(_copyMap(e)))
            .toList(growable: false),
        inverseMutations: json['inverseMutations'] is List
            ? (json['inverseMutations']! as List<Object?>)
                  .map((e) => CollabMutation.fromJson(_copyMap(e)))
                  .toList(growable: false)
            : null,
        undoOfOpId: json['undoOfOpId'] as String?,
        metadata: _copyMap(json['metadata']),
      );
}

/// Authoritative serialized document snapshot for bootstrap & recovery.
@immutable
final class CollabSnapshot {
  const CollabSnapshot({
    required this.documentId,
    required this.domain,
    required this.revision,
    required this.serializedDocument,
    required this.format,
    required this.createdAtUtc,
    this.checksum,
  });

  final String documentId;
  final String domain;
  final int revision;
  final String serializedDocument;
  final String format;
  final DateTime createdAtUtc;
  final String? checksum;

  Map<String, Object?> toJson() => <String, Object?>{
    'documentId': documentId,
    'domain': domain,
    'revision': revision,
    'serializedDocument': serializedDocument,
    'format': format,
    'createdAtUtc': createdAtUtc.toUtc().toIso8601String(),
    if (checksum != null) 'checksum': checksum,
  };

  factory CollabSnapshot.fromJson(Map<String, Object?> json) => CollabSnapshot(
    documentId: json['documentId']! as String,
    domain: json['domain']! as String,
    revision: (json['revision']! as num).toInt(),
    serializedDocument: json['serializedDocument']! as String,
    format: json['format']! as String,
    createdAtUtc: DateTime.parse(json['createdAtUtc']! as String).toUtc(),
    checksum: json['checksum'] as String?,
  );
}

/// Summary row for collaborative version history UI.
@immutable
final class CollabHistoryEntry {
  const CollabHistoryEntry({
    required this.revision,
    required this.opId,
    required this.userId,
    required this.summary,
    required this.timestampUtc,
    this.hasSnapshot = false,
  });

  final int revision;
  final String opId;
  final String userId;
  final String summary;
  final DateTime timestampUtc;
  final bool hasSnapshot;

  Map<String, Object?> toJson() => <String, Object?>{
    'revision': revision,
    'opId': opId,
    'userId': userId,
    'summary': summary,
    'timestampUtc': timestampUtc.toUtc().toIso8601String(),
    'hasSnapshot': hasSnapshot,
  };

  factory CollabHistoryEntry.fromJson(Map<String, Object?> json) =>
      CollabHistoryEntry(
        revision: (json['revision']! as num).toInt(),
        opId: json['opId']! as String,
        userId: json['userId']! as String,
        summary: json['summary']! as String,
        timestampUtc: DateTime.parse(json['timestampUtc']! as String).toUtc(),
        hasSnapshot: (json['hasSnapshot'] as bool?) ?? false,
      );
}

/// Structured validation separating blocking structural/domain errors from
/// non-blocking lint warnings so incomplete models remain editable.
@immutable
final class CollabValidationResult {
  const CollabValidationResult({
    this.structuralErrors = const <String>[],
    this.domainErrors = const <String>[],
    this.lintWarnings = const <String>[],
  });

  static const CollabValidationResult valid = CollabValidationResult();

  final List<String> structuralErrors;
  final List<String> domainErrors;
  final List<String> lintWarnings;

  bool get isValid => structuralErrors.isEmpty && domainErrors.isEmpty;

  List<String> get blockingErrors => <String>[
    ...structuralErrors,
    ...domainErrors,
  ];
}

Map<String, Object?> _copyMap(Object? raw) {
  if (raw is Map) {
    return raw.map((k, v) => MapEntry<String, Object?>(k.toString(), v));
  }
  return <String, Object?>{};
}

List<String> _copyStringList(Object? raw) {
  if (raw is List) {
    return raw.map((e) => e.toString()).toList(growable: false);
  }
  return const <String>[];
}

List<CollabPoint> _copyPointList(Object? raw) {
  if (raw is List) {
    return raw
        .whereType<Map<Object?, Object?>>()
        .map((m) => CollabPoint.fromJson(_copyMap(m)))
        .toList(growable: false);
  }
  return const <CollabPoint>[];
}
