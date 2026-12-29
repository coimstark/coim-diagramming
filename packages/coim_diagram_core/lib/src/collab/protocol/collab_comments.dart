import 'package:meta/meta.dart';

/// Single message inside an element-anchored collaborative comment thread.
@immutable
final class CollabComment {
  const CollabComment({
    required this.commentId,
    required this.authorUserId,
    required this.authorName,
    required this.body,
    required this.createdAtUtc,
  });

  final String commentId;
  final String authorUserId;
  final String authorName;
  final String body;
  final DateTime createdAtUtc;

  Map<String, Object?> toJson() => <String, Object?>{
    'commentId': commentId,
    'authorUserId': authorUserId,
    'authorName': authorName,
    'body': body,
    'createdAtUtc': createdAtUtc.toUtc().toIso8601String(),
  };

  factory CollabComment.fromJson(Map<String, Object?> json) => CollabComment(
    commentId: json['commentId']! as String,
    authorUserId: json['authorUserId']! as String,
    authorName: json['authorName']! as String,
    body: json['body']! as String,
    createdAtUtc: DateTime.parse(json['createdAtUtc']! as String).toUtc(),
  );
}

/// Element-anchored discussion thread synchronized across participants.
@immutable
final class CollabCommentThread {
  const CollabCommentThread({
    required this.threadId,
    required this.documentId,
    required this.elementId,
    this.resolved = false,
    this.comments = const <CollabComment>[],
  });

  final String threadId;
  final String documentId;
  final String elementId;
  final bool resolved;
  final List<CollabComment> comments;

  CollabCommentThread copyWith({
    bool? resolved,
    List<CollabComment>? comments,
  }) => CollabCommentThread(
    threadId: threadId,
    documentId: documentId,
    elementId: elementId,
    resolved: resolved ?? this.resolved,
    comments: comments ?? this.comments,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'threadId': threadId,
    'documentId': documentId,
    'elementId': elementId,
    'resolved': resolved,
    'comments': comments.map((c) => c.toJson()).toList(growable: false),
  };

  factory CollabCommentThread.fromJson(Map<String, Object?> json) =>
      CollabCommentThread(
        threadId: json['threadId']! as String,
        documentId: json['documentId']! as String,
        elementId: json['elementId']! as String,
        resolved: (json['resolved'] as bool?) ?? false,
        comments: ((json['comments'] as List<Object?>?) ?? const <Object?>[])
            .whereType<Map<Object?, Object?>>()
            .map(
              (m) => CollabComment.fromJson(m.map((k, v) => MapEntry('$k', v))),
            )
            .toList(growable: false),
      );
}

enum CollabCommentActionKind {
  createThread,
  reply,
  setResolved;

  static CollabCommentActionKind fromName(String? value) =>
      CollabCommentActionKind.values.firstWhere(
        (k) => k.name == value,
        orElse: () => CollabCommentActionKind.reply,
      );
}
