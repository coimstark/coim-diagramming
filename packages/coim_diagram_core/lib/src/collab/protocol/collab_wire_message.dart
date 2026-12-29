import 'dart:convert';

import 'collab_comments.dart';
import 'collab_presence.dart';
import 'collab_types.dart';

/// Sealed wire-protocol messages exchanged over WebSocket or in-memory hubs.
sealed class CollabWireMessage {
  const CollabWireMessage();

  String get type;

  Map<String, Object?> toJson();

  String encode() => jsonEncode(toJson());

  static CollabWireMessage decode(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('Wire message must be a JSON object.');
    }
    return fromJson(decoded.map((k, v) => MapEntry('$k', v)));
  }

  static CollabWireMessage fromJson(Map<String, Object?> json) {
    final type = json['type'] as String?;
    return switch (type) {
      'hello' => HelloMessage.fromJson(json),
      'welcome' => WelcomeMessage.fromJson(json),
      'join' => JoinMessage.fromJson(json),
      'joined' => JoinedMessage.fromJson(json),
      'submitOp' => SubmitOpMessage.fromJson(json),
      'ack' => AckMessage.fromJson(json),
      'reject' => RejectMessage.fromJson(json),
      'broadcastOp' => BroadcastOpMessage.fromJson(json),
      'resyncRequest' => ResyncRequestMessage.fromJson(json),
      'resyncResponse' => ResyncResponseMessage.fromJson(json),
      'presenceUpdate' => PresenceUpdateMessage.fromJson(json),
      'commentAction' => CommentActionMessage.fromJson(json),
      'commentBroadcast' => CommentBroadcastMessage.fromJson(json),
      'historyRequest' => HistoryRequestMessage.fromJson(json),
      'historyResponse' => HistoryResponseMessage.fromJson(json),
      'error' => ErrorMessage.fromJson(json),
      _ => throw FormatException('Unknown CollabWireMessage type: $type'),
    };
  }
}

final class HelloMessage extends CollabWireMessage {
  const HelloMessage({
    required this.clientId,
    this.protocolVersion = kCollabProtocolVersion,
    this.authToken,
  });

  final String clientId;
  final int protocolVersion;
  final String? authToken;

  @override
  String get type => 'hello';

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type,
    'clientId': clientId,
    'protocolVersion': protocolVersion,
    if (authToken != null) 'authToken': authToken,
  };

  factory HelloMessage.fromJson(Map<String, Object?> json) => HelloMessage(
    clientId: json['clientId']! as String,
    protocolVersion: (json['protocolVersion'] as num?)?.toInt() ?? 1,
    authToken: json['authToken'] as String?,
  );
}

final class WelcomeMessage extends CollabWireMessage {
  const WelcomeMessage({
    required this.serverVersion,
    required this.userId,
    required this.displayName,
    this.protocolVersion = kCollabProtocolVersion,
  });

  final String serverVersion;
  final String userId;
  final String displayName;
  final int protocolVersion;

  @override
  String get type => 'welcome';

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type,
    'serverVersion': serverVersion,
    'userId': userId,
    'displayName': displayName,
    'protocolVersion': protocolVersion,
  };

  factory WelcomeMessage.fromJson(Map<String, Object?> json) => WelcomeMessage(
    serverVersion: json['serverVersion']! as String,
    userId: json['userId']! as String,
    displayName: json['displayName']! as String,
    protocolVersion: (json['protocolVersion'] as num?)?.toInt() ?? 1,
  );
}

final class JoinMessage extends CollabWireMessage {
  const JoinMessage({
    required this.documentId,
    required this.domain,
    this.initialSnapshot,
  });

  final String documentId;
  final String domain;
  final CollabSnapshot? initialSnapshot;

  @override
  String get type => 'join';

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type,
    'documentId': documentId,
    'domain': domain,
    if (initialSnapshot != null) 'initialSnapshot': initialSnapshot!.toJson(),
  };

  factory JoinMessage.fromJson(Map<String, Object?> json) => JoinMessage(
    documentId: json['documentId']! as String,
    domain: json['domain']! as String,
    initialSnapshot: json['initialSnapshot'] is Map
        ? CollabSnapshot.fromJson(_map(json['initialSnapshot']))
        : null,
  );
}

final class JoinedMessage extends CollabWireMessage {
  const JoinedMessage({
    required this.documentId,
    required this.role,
    required this.revision,
    required this.snapshot,
    this.trailingOperations = const <CollabOperation>[],
    this.threads = const <CollabCommentThread>[],
    this.presences = const <CollabPresenceState>[],
  });

  final String documentId;
  final CollabRole role;
  final int revision;
  final CollabSnapshot? snapshot;
  final List<CollabOperation> trailingOperations;
  final List<CollabCommentThread> threads;
  final List<CollabPresenceState> presences;

  @override
  String get type => 'joined';

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type,
    'documentId': documentId,
    'role': role.name,
    'revision': revision,
    if (snapshot != null) 'snapshot': snapshot!.toJson(),
    if (trailingOperations.isNotEmpty)
      'trailingOperations': trailingOperations
          .map((o) => o.toJson())
          .toList(growable: false),
    if (threads.isNotEmpty)
      'threads': threads.map((t) => t.toJson()).toList(growable: false),
    if (presences.isNotEmpty)
      'presences': presences.map((p) => p.toJson()).toList(growable: false),
  };

  factory JoinedMessage.fromJson(Map<String, Object?> json) => JoinedMessage(
    documentId: json['documentId']! as String,
    role: CollabRole.fromName(json['role'] as String?),
    revision: (json['revision']! as num).toInt(),
    snapshot: json['snapshot'] is Map
        ? CollabSnapshot.fromJson(_map(json['snapshot']))
        : null,
    trailingOperations:
        ((json['trailingOperations'] as List<Object?>?) ?? const <Object?>[])
            .whereType<Map<Object?, Object?>>()
            .map((m) => CollabOperation.fromJson(_map(m)))
            .toList(growable: false),
    threads: ((json['threads'] as List<Object?>?) ?? const <Object?>[])
        .whereType<Map<Object?, Object?>>()
        .map((m) => CollabCommentThread.fromJson(_map(m)))
        .toList(growable: false),
    presences: ((json['presences'] as List<Object?>?) ?? const <Object?>[])
        .whereType<Map<Object?, Object?>>()
        .map((m) => CollabPresenceState.fromJson(_map(m)))
        .toList(growable: false),
  );
}

final class SubmitOpMessage extends CollabWireMessage {
  const SubmitOpMessage(this.operation, {this.snapshot});

  final CollabOperation operation;
  final CollabSnapshot? snapshot;

  @override
  String get type => 'submitOp';

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type,
    'operation': operation.toJson(),
    if (snapshot != null) 'snapshot': snapshot!.toJson(),
  };

  factory SubmitOpMessage.fromJson(Map<String, Object?> json) =>
      SubmitOpMessage(
        CollabOperation.fromJson(_map(json['operation'])),
        snapshot: json['snapshot'] is Map
            ? CollabSnapshot.fromJson(_map(json['snapshot']))
            : null,
      );
}

final class AckMessage extends CollabWireMessage {
  const AckMessage({
    required this.opId,
    required this.serverRevision,
    this.duplicate = false,
  });

  final String opId;
  final int serverRevision;
  final bool duplicate;

  @override
  String get type => 'ack';

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type,
    'opId': opId,
    'serverRevision': serverRevision,
    if (duplicate) 'duplicate': duplicate,
  };

  factory AckMessage.fromJson(Map<String, Object?> json) => AckMessage(
    opId: json['opId']! as String,
    serverRevision: (json['serverRevision']! as num).toInt(),
    duplicate: (json['duplicate'] as bool?) ?? false,
  );
}

final class RejectMessage extends CollabWireMessage {
  const RejectMessage({
    required this.opId,
    required this.code,
    required this.message,
    this.currentRevision,
  });

  final String opId;
  final String code;
  final String message;
  final int? currentRevision;

  @override
  String get type => 'reject';

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type,
    'opId': opId,
    'code': code,
    'message': message,
    if (currentRevision != null) 'currentRevision': currentRevision,
  };

  factory RejectMessage.fromJson(Map<String, Object?> json) => RejectMessage(
    opId: json['opId']! as String,
    code: json['code']! as String,
    message: json['message']! as String,
    currentRevision: (json['currentRevision'] as num?)?.toInt(),
  );
}

final class BroadcastOpMessage extends CollabWireMessage {
  const BroadcastOpMessage({required this.operation, this.snapshot});

  final CollabOperation operation;
  final CollabSnapshot? snapshot;

  @override
  String get type => 'broadcastOp';

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type,
    'operation': operation.toJson(),
    if (snapshot != null) 'snapshot': snapshot!.toJson(),
  };

  factory BroadcastOpMessage.fromJson(Map<String, Object?> json) =>
      BroadcastOpMessage(
        operation: CollabOperation.fromJson(_map(json['operation'])),
        snapshot: json['snapshot'] is Map
            ? CollabSnapshot.fromJson(_map(json['snapshot']))
            : null,
      );
}

final class ResyncRequestMessage extends CollabWireMessage {
  const ResyncRequestMessage({
    required this.documentId,
    required this.sinceRevision,
  });

  final String documentId;
  final int sinceRevision;

  @override
  String get type => 'resyncRequest';

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type,
    'documentId': documentId,
    'sinceRevision': sinceRevision,
  };

  factory ResyncRequestMessage.fromJson(Map<String, Object?> json) =>
      ResyncRequestMessage(
        documentId: json['documentId']! as String,
        sinceRevision: (json['sinceRevision']! as num).toInt(),
      );
}

final class ResyncResponseMessage extends CollabWireMessage {
  const ResyncResponseMessage({
    required this.documentId,
    required this.currentRevision,
    this.snapshot,
    this.missedOperations = const <CollabOperation>[],
  });

  final String documentId;
  final int currentRevision;
  final CollabSnapshot? snapshot;
  final List<CollabOperation> missedOperations;

  @override
  String get type => 'resyncResponse';

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type,
    'documentId': documentId,
    'currentRevision': currentRevision,
    if (snapshot != null) 'snapshot': snapshot!.toJson(),
    if (missedOperations.isNotEmpty)
      'missedOperations': missedOperations
          .map((o) => o.toJson())
          .toList(growable: false),
  };

  factory ResyncResponseMessage.fromJson(Map<String, Object?> json) =>
      ResyncResponseMessage(
        documentId: json['documentId']! as String,
        currentRevision: (json['currentRevision']! as num).toInt(),
        snapshot: json['snapshot'] is Map
            ? CollabSnapshot.fromJson(_map(json['snapshot']))
            : null,
        missedOperations:
            ((json['missedOperations'] as List<Object?>?) ?? const <Object?>[])
                .whereType<Map<Object?, Object?>>()
                .map((m) => CollabOperation.fromJson(_map(m)))
                .toList(growable: false),
      );
}

final class PresenceUpdateMessage extends CollabWireMessage {
  const PresenceUpdateMessage({
    required this.documentId,
    required this.presence,
    this.removed = false,
  });

  final String documentId;
  final CollabPresenceState presence;
  final bool removed;

  @override
  String get type => 'presenceUpdate';

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type,
    'documentId': documentId,
    'presence': presence.toJson(),
    if (removed) 'removed': removed,
  };

  factory PresenceUpdateMessage.fromJson(Map<String, Object?> json) =>
      PresenceUpdateMessage(
        documentId: json['documentId']! as String,
        presence: CollabPresenceState.fromJson(_map(json['presence'])),
        removed: (json['removed'] as bool?) ?? false,
      );
}

final class CommentActionMessage extends CollabWireMessage {
  const CommentActionMessage({
    required this.documentId,
    required this.action,
    required this.threadId,
    this.elementId,
    this.comment,
    this.resolved,
  });

  final String documentId;
  final CollabCommentActionKind action;
  final String threadId;
  final String? elementId;
  final CollabComment? comment;
  final bool? resolved;

  @override
  String get type => 'commentAction';

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type,
    'documentId': documentId,
    'action': action.name,
    'threadId': threadId,
    if (elementId != null) 'elementId': elementId,
    if (comment != null) 'comment': comment!.toJson(),
    if (resolved != null) 'resolved': resolved,
  };

  factory CommentActionMessage.fromJson(Map<String, Object?> json) =>
      CommentActionMessage(
        documentId: json['documentId']! as String,
        action: CollabCommentActionKind.fromName(json['action'] as String?),
        threadId: json['threadId']! as String,
        elementId: json['elementId'] as String?,
        comment: json['comment'] is Map
            ? CollabComment.fromJson(_map(json['comment']))
            : null,
        resolved: json['resolved'] as bool?,
      );
}

final class CommentBroadcastMessage extends CollabWireMessage {
  const CommentBroadcastMessage({
    required this.documentId,
    required this.thread,
  });

  final String documentId;
  final CollabCommentThread thread;

  @override
  String get type => 'commentBroadcast';

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type,
    'documentId': documentId,
    'thread': thread.toJson(),
  };

  factory CommentBroadcastMessage.fromJson(Map<String, Object?> json) =>
      CommentBroadcastMessage(
        documentId: json['documentId']! as String,
        thread: CollabCommentThread.fromJson(_map(json['thread'])),
      );
}

final class HistoryRequestMessage extends CollabWireMessage {
  const HistoryRequestMessage({required this.documentId, this.restoreRevision});

  final String documentId;
  final int? restoreRevision;

  @override
  String get type => 'historyRequest';

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type,
    'documentId': documentId,
    if (restoreRevision != null) 'restoreRevision': restoreRevision,
  };

  factory HistoryRequestMessage.fromJson(Map<String, Object?> json) =>
      HistoryRequestMessage(
        documentId: json['documentId']! as String,
        restoreRevision: (json['restoreRevision'] as num?)?.toInt(),
      );
}

final class HistoryResponseMessage extends CollabWireMessage {
  const HistoryResponseMessage({
    required this.documentId,
    required this.entries,
    this.restoredSnapshot,
  });

  final String documentId;
  final List<CollabHistoryEntry> entries;
  final CollabSnapshot? restoredSnapshot;

  @override
  String get type => 'historyResponse';

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type,
    'documentId': documentId,
    'entries': entries.map((e) => e.toJson()).toList(growable: false),
    if (restoredSnapshot != null)
      'restoredSnapshot': restoredSnapshot!.toJson(),
  };

  factory HistoryResponseMessage.fromJson(Map<String, Object?> json) =>
      HistoryResponseMessage(
        documentId: json['documentId']! as String,
        entries: ((json['entries'] as List<Object?>?) ?? const <Object?>[])
            .whereType<Map<Object?, Object?>>()
            .map((m) => CollabHistoryEntry.fromJson(_map(m)))
            .toList(growable: false),
        restoredSnapshot: json['restoredSnapshot'] is Map
            ? CollabSnapshot.fromJson(_map(json['restoredSnapshot']))
            : null,
      );
}

final class ErrorMessage extends CollabWireMessage {
  const ErrorMessage({required this.code, required this.message});

  final String code;
  final String message;

  @override
  String get type => 'error';

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type,
    'code': code,
    'message': message,
  };

  factory ErrorMessage.fromJson(Map<String, Object?> json) => ErrorMessage(
    code: json['code']! as String,
    message: json['message']! as String,
  );
}

Map<String, Object?> _map(Object? raw) {
  if (raw is Map) {
    return raw.map((k, v) => MapEntry<String, Object?>(k.toString(), v));
  }
  return <String, Object?>{};
}
