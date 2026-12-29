import 'dart:async';

import '../conflict/collab_conflict_resolver.dart';
import '../protocol/collab_comments.dart';
import '../protocol/collab_presence.dart';
import '../protocol/collab_types.dart';
import '../protocol/collab_wire_message.dart';
import '../transport/collab_transport.dart';
import 'collab_domain_adapter.dart';
import 'collab_offline_queue.dart';

/// Lightweight read-only bridge allowing viewer-only packages (zero editing or
/// modeling dependencies) to track authoritative snapshots, presence, and
/// comments over a [CollabSessionController].
final class CollabReadOnlyBridge {
  CollabReadOnlyBridge({required this.session, required this.onSnapshot}) {
    _listener = () {
      final snap = session.latestSnapshot;
      if (snap != null && snap.revision != _lastRevision) {
        _lastRevision = snap.revision;
        onSnapshot(snap);
      }
    };
    session.addListener(_listener);
    final initial = session.latestSnapshot;
    if (initial != null) {
      _lastRevision = initial.revision;
      onSnapshot(initial);
    }
  }

  final CollabSessionController session;
  final void Function(CollabSnapshot snapshot) onSnapshot;
  late final void Function() _listener;
  int _lastRevision = -1;

  void dispose() {
    session.removeListener(_listener);
  }
}

/// Coordinates authoritative revisioned collaboration with optimistic local
/// application, ack/reject reconciliation, offline queueing, reconnect
/// catch-up, selective per-user undo, presence throttling, comments, and
/// version history navigation.
final class CollabSessionController {
  CollabSessionController({
    required this.documentId,
    required this.domain,
    required this.clientId,
    required this.userId,
    required this.displayName,
    required this.transport,
    this.adapter,
    this.authToken,
    this.colorHex = '#2563EB',
    this.role = CollabRole.viewer,
    this.deviceKind = CollabDeviceKind.pointer,
    this.resolver = const CollabConflictResolver(),
    Duration presenceMinInterval = const Duration(milliseconds: 50),
  }) : _throttler = PresenceThrottler(minInterval: presenceMinInterval) {
    _incomingSub = transport.incoming.listen(_handleIncoming);
    adapter?.onLocalOperation = _handleLocalAdapterOp;
  }

  final String documentId;
  final String domain;
  final String clientId;
  final String userId;
  final String displayName;
  final CollabTransport transport;
  final CollabDomainAdapter? adapter;
  final String? authToken;
  final String colorHex;
  CollabRole role;
  final CollabDeviceKind deviceKind;
  final CollabConflictResolver resolver;
  final PresenceThrottler _throttler;

  final CollabOfflineQueue offlineQueue = CollabOfflineQueue();
  final List<CollabOperation> _authoritativeOps = <CollabOperation>[];
  final Set<String> _appliedOpIds = <String>{};
  final List<CollabOperation> _myCommittedOps = <CollabOperation>[];
  final List<CollabOperation> _myUndoneOps = <CollabOperation>[];
  final List<CollabConflictRecord> _unresolvedConflicts =
      <CollabConflictRecord>[];
  final Map<String, CollabPresenceState> _presences =
      <String, CollabPresenceState>{};
  final Map<String, CollabCommentThread> _threads =
      <String, CollabCommentThread>{};
  final List<CollabHistoryEntry> _history = <CollabHistoryEntry>[];
  final Set<void Function()> _listeners = <void Function()>{};

  StreamSubscription<CollabWireMessage>? _incomingSub;
  CollabConnectionStatus _status = CollabConnectionStatus.disconnected;
  CollabSnapshot? _latestSnapshot;
  int _authoritativeRevision = 0;
  int _opSeq = 0;
  bool _offlineSimulated = false;
  bool _applyingRemote = false;
  bool _disposed = false;
  String? _lastError;
  Completer<void>? _joinedCompleter;

  CollabConnectionStatus get status => _status;
  CollabSnapshot? get latestSnapshot => _latestSnapshot;
  int get revision => _authoritativeRevision;
  String? get lastError => _lastError;
  bool get isReadOnly => !role.canEdit;
  bool get isOffline =>
      _offlineSimulated || _status == CollabConnectionStatus.offline;

  List<CollabConflictRecord> get unresolvedConflicts =>
      List<CollabConflictRecord>.unmodifiable(_unresolvedConflicts);
  Map<String, CollabPresenceState> get remotePresences =>
      Map<String, CollabPresenceState>.unmodifiable(_presences);
  List<CollabCommentThread> get commentThreads =>
      List<CollabCommentThread>.unmodifiable(_threads.values);
  List<CollabHistoryEntry> get history =>
      List<CollabHistoryEntry>.unmodifiable(_history);
  List<CollabOperation> get authoritativeOps =>
      List<CollabOperation>.unmodifiable(_authoritativeOps);
  bool get canUndoLocal => role.canEdit && _myCommittedOps.isNotEmpty;
  bool get canRedoLocal => role.canEdit && _myUndoneOps.isNotEmpty;

  void addListener(void Function() listener) => _listeners.add(listener);
  void removeListener(void Function() listener) => _listeners.remove(listener);

  void _notify() {
    if (_disposed) return;
    for (final fn in List<void Function()>.of(_listeners)) {
      fn();
    }
  }

  /// Connects to the server, negotiates protocol version, joins [documentId],
  /// and flushes any queued offline operations.
  Future<void> connect({CollabSnapshot? initialSnapshot}) async {
    if (_disposed) return;
    _offlineSimulated = false;
    _status = CollabConnectionStatus.connecting;
    _lastError = null;
    _notify();
    _joinedCompleter = Completer<void>();

    try {
      await transport.connect();
      await transport.send(
        HelloMessage(
          clientId: clientId,
          protocolVersion: kCollabProtocolVersion,
          authToken: authToken,
        ),
      );
      await transport.send(
        JoinMessage(
          documentId: documentId,
          domain: domain,
          initialSnapshot:
              initialSnapshot ??
              (adapter != null
                  ? CollabSnapshot(
                      documentId: documentId,
                      domain: domain,
                      revision: _authoritativeRevision,
                      serializedDocument: adapter!.exportSnapshot(),
                      format: adapter!.snapshotFormat,
                      createdAtUtc: DateTime.now().toUtc(),
                    )
                  : null),
        ),
      );
      await _joinedCompleter!.future.timeout(
        const Duration(seconds: 5),
        onTimeout: () {},
      );
    } catch (err) {
      _status = CollabConnectionStatus.error;
      _lastError = err.toString();
      _notify();
    }
  }

  /// Simulates going offline while keeping optimistic local editing and queue
  /// persistence active.
  Future<void> setOffline(bool offline) async {
    if (offline == _offlineSimulated) return;
    _offlineSimulated = offline;
    if (offline) {
      _status = CollabConnectionStatus.offline;
      await transport.disconnect();
      _notify();
    } else {
      await connect();
      if (_status == CollabConnectionStatus.connected) {
        await requestResync();
      }
    }
  }

  Future<void> disconnect() async {
    _status = CollabConnectionStatus.disconnected;
    await transport.disconnect();
    _notify();
  }

  Future<void> requestResync() async {
    if (!transport.isConnected || isOffline) return;
    await transport.send(
      ResyncRequestMessage(
        documentId: documentId,
        sinceRevision: _authoritativeRevision,
      ),
    );
  }

  void _handleLocalAdapterOp(CollabOperation op) {
    if (_applyingRemote || _disposed) return;
    if (!role.canEdit) return;
    _myUndoneOps.clear();
    offlineQueue.enqueue(op);
    _appliedOpIds.add(op.opId);
    if (!isOffline && transport.isConnected) {
      final snap = adapter != null
          ? CollabSnapshot(
              documentId: documentId,
              domain: domain,
              revision: _authoritativeRevision,
              serializedDocument: adapter!.exportSnapshot(),
              format: adapter!.snapshotFormat,
              createdAtUtc: DateTime.now().toUtc(),
            )
          : null;
      unawaited(
        transport.send(SubmitOpMessage(op, snapshot: snap)).catchError((
          Object _,
        ) {
          _status = CollabConnectionStatus.offline;
          _notify();
        }),
      );
    }
    _notify();
  }

  /// Submits a programmatic local operation with optimistic application.
  Future<CollabOperation?> submitLocalOperation({
    required List<CollabMutation> mutations,
    List<CollabMutation>? inverseMutations,
    String? opId,
    String? undoOfOpId,
    Map<String, Object?> metadata = const <String, Object?>{},
  }) async {
    if (!role.canEdit) {
      _lastError = 'Read-only role (${role.name}) cannot submit edits.';
      _notify();
      return null;
    }
    final nextId =
        opId ??
        '${clientId}_op_${++_opSeq}_${DateTime.now().microsecondsSinceEpoch}';
    final op = CollabOperation(
      opId: nextId,
      clientId: clientId,
      userId: userId,
      documentId: documentId,
      baseRevision: _authoritativeRevision,
      timestampUtc: DateTime.now().toUtc(),
      mutations: mutations,
      inverseMutations: inverseMutations,
      undoOfOpId: undoOfOpId,
      metadata: metadata,
    );

    if (adapter != null) {
      final validation = adapter!.validateOperation(op);
      if (!validation.isValid) {
        _lastError = validation.blockingErrors.join('; ');
        _notify();
        return null;
      }
      _applyingRemote = true;
      try {
        adapter!.applyOperation(op, isRemote: false);
      } finally {
        _applyingRemote = false;
      }
    }

    if (undoOfOpId == null) {
      _myUndoneOps.clear();
    }
    offlineQueue.enqueue(op);
    _appliedOpIds.add(op.opId);
    if (!isOffline && transport.isConnected) {
      try {
        final snap = adapter != null
            ? CollabSnapshot(
                documentId: documentId,
                domain: domain,
                revision: _authoritativeRevision,
                serializedDocument: adapter!.exportSnapshot(),
                format: adapter!.snapshotFormat,
                createdAtUtc: DateTime.now().toUtc(),
              )
            : null;
        await transport.send(SubmitOpMessage(op, snapshot: snap));
      } catch (_) {
        _status = CollabConnectionStatus.offline;
      }
    }
    _notify();
    return op;
  }

  /// Selective per-user undo that preserves subsequent edits made by other
  /// collaborators rather than blindly reverting shared document state.
  Future<CollabUndoResolution> undoLocal() async {
    if (!role.canEdit || _myCommittedOps.isEmpty) {
      return const CollabUndoResolution(
        status: CollabResolutionStatus.rejected,
      );
    }
    final target = _myCommittedOps.removeLast();
    final targetRev = target.serverRevision ?? 0;
    final subsequent = _authoritativeOps
        .where((o) => (o.serverRevision ?? 0) > targetRev)
        .toList(growable: false);
    final res = resolver.resolveSelectiveUndo(
      targetOp: target,
      subsequentServerOps: subsequent,
    );
    if (res.conflicts.isNotEmpty) {
      _unresolvedConflicts.addAll(res.conflicts);
    }
    if (res.canUndo) {
      _myUndoneOps.add(target);
      await submitLocalOperation(
        mutations: res.undoMutations,
        undoOfOpId: target.opId,
      );
    } else {
      _notify();
    }
    return res;
  }

  Future<CollabOperation?> redoLocal() async {
    if (!role.canEdit || _myUndoneOps.isEmpty) return null;
    final target = _myUndoneOps.removeLast();
    return submitLocalOperation(
      mutations: target.mutations,
      inverseMutations: target.inverseMutations,
    );
  }

  /// Emits throttled ephemeral presence updates (never persisted to op log).
  void updatePresence({
    CollabPoint? cursor,
    bool clearCursor = false,
    List<String> selectedElementIds = const <String>[],
    CollabRect? dragPreviewBounds,
    bool clearDragPreview = false,
    CollabRect? viewportRect,
    String? followingClientId,
    bool clearFollowing = false,
  }) {
    if (isOffline || !transport.isConnected) return;
    final state = CollabPresenceState(
      clientId: clientId,
      userId: userId,
      displayName: displayName,
      colorHex: colorHex,
      role: role,
      deviceKind: deviceKind,
      cursor: clearCursor ? null : cursor,
      selectedElementIds: selectedElementIds,
      dragPreviewBounds: clearDragPreview ? null : dragPreviewBounds,
      viewportRect: viewportRect,
      followingClientId: clearFollowing ? null : followingClientId,
      updatedAtUtc: DateTime.now().toUtc(),
    );
    _throttler.submit(state, (throttled) {
      if (transport.isConnected && !isOffline) {
        unawaited(
          transport
              .send(
                PresenceUpdateMessage(
                  documentId: documentId,
                  presence: throttled,
                ),
              )
              .catchError((_) {}),
        );
      }
    });
  }

  Future<void> addComment({
    required String elementId,
    required String body,
    String? threadId,
  }) async {
    if (!role.canComment || !transport.isConnected || isOffline) return;
    final tid =
        threadId ?? 'thr_${clientId}_${DateTime.now().microsecondsSinceEpoch}';
    final comment = CollabComment(
      commentId: 'cmt_${clientId}_${DateTime.now().microsecondsSinceEpoch}',
      authorUserId: userId,
      authorName: displayName,
      body: body,
      createdAtUtc: DateTime.now().toUtc(),
    );
    await transport.send(
      CommentActionMessage(
        documentId: documentId,
        action: threadId == null
            ? CollabCommentActionKind.createThread
            : CollabCommentActionKind.reply,
        threadId: tid,
        elementId: elementId,
        comment: comment,
      ),
    );
  }

  Future<void> resolveThread(String threadId, bool resolved) async {
    if (!role.canComment || !transport.isConnected || isOffline) return;
    await transport.send(
      CommentActionMessage(
        documentId: documentId,
        action: CollabCommentActionKind.setResolved,
        threadId: threadId,
        resolved: resolved,
      ),
    );
  }

  Future<void> fetchHistory() async {
    if (!transport.isConnected || isOffline) return;
    await transport.send(HistoryRequestMessage(documentId: documentId));
  }

  Future<void> restoreRevision(int revision) async {
    if (!role.canRestoreHistory || !transport.isConnected || isOffline) return;
    await transport.send(
      HistoryRequestMessage(documentId: documentId, restoreRevision: revision),
    );
  }

  void dismissConflict(String conflictId) {
    _unresolvedConflicts.removeWhere((c) => c.conflictId == conflictId);
    _notify();
  }

  /// Retries a rejected/conflicted local mutation on top of the current
  /// authoritative revision so affected users never lose offline work silently.
  Future<void> retryConflict(CollabConflictRecord record) async {
    dismissConflict(record.conflictId);
    await submitLocalOperation(
      mutations: <CollabMutation>[record.localMutation],
    );
  }

  void _handleIncoming(CollabWireMessage msg) {
    if (_disposed) return;
    switch (msg) {
      case WelcomeMessage():
        break;
      case JoinedMessage():
        role = msg.role;
        _status = CollabConnectionStatus.connected;
        if (msg.snapshot != null) {
          _applySnapshot(msg.snapshot!);
        }
        for (final op in msg.trailingOperations) {
          _recordAuthoritativeOp(op);
          if (!_appliedOpIds.contains(op.opId)) {
            _appliedOpIds.add(op.opId);
            if (adapter != null) {
              _applyingRemote = true;
              try {
                adapter!.applyOperation(op, isRemote: true);
              } finally {
                _applyingRemote = false;
              }
            }
          }
        }
        // Apply server authoritative revision AFTER snapshot/trailing replay so
        // an older snapshot revision never overwrites the room revision.
        _authoritativeRevision = msg.revision;
        for (final t in msg.threads) {
          _threads[t.threadId] = t;
        }
        for (final p in msg.presences) {
          if (p.clientId != clientId) _presences[p.clientId] = p;
        }
        _flushPendingOfflineOps();
        if (_joinedCompleter != null && !_joinedCompleter!.isCompleted) {
          _joinedCompleter!.complete();
        }
        _notify();

      case AckMessage():
        final acked = offlineQueue.removeById(msg.opId);
        if (msg.serverRevision > _authoritativeRevision) {
          _authoritativeRevision = msg.serverRevision;
        }
        if (acked != null) {
          final committed = acked.copyWith(serverRevision: msg.serverRevision);
          _recordAuthoritativeOp(committed);
          if (committed.undoOfOpId == null) {
            _myCommittedOps.add(committed);
          }
          if (adapter != null) {
            _latestSnapshot = CollabSnapshot(
              documentId: documentId,
              domain: domain,
              revision: _authoritativeRevision,
              serializedDocument: adapter!.exportSnapshot(),
              format: adapter!.snapshotFormat,
              createdAtUtc: DateTime.now().toUtc(),
            );
          }
        }
        _notify();

      case RejectMessage():
        final rejected = offlineQueue.removeById(msg.opId);
        if (rejected != null && rejected.mutations.isNotEmpty) {
          _unresolvedConflicts.add(
            CollabConflictRecord(
              conflictId: '${msg.opId}_srv_reject',
              opId: msg.opId,
              reason: CollabConflictReason.invalidContainment,
              message: '${msg.code}: ${msg.message}',
              localMutation: rejected.mutations.first,
              elementId: rejected.mutations.first.targetElementId,
              serverRevision: msg.currentRevision,
              createdAtUtc: DateTime.now().toUtc(),
            ),
          );
        }
        _lastError = '${msg.code}: ${msg.message}';
        _notify();

      case BroadcastOpMessage():
        final op = msg.operation;
        if (op.serverRevision != null &&
            op.serverRevision! <= _authoritativeRevision &&
            _appliedOpIds.contains(op.opId)) {
          return;
        }
        _recordAuthoritativeOp(op);
        if (op.serverRevision != null &&
            op.serverRevision! > _authoritativeRevision) {
          _authoritativeRevision = op.serverRevision!;
        }
        if (!_appliedOpIds.contains(op.opId)) {
          _appliedOpIds.add(op.opId);
          if (adapter != null) {
            _applyingRemote = true;
            try {
              adapter!.applyOperation(op, isRemote: true);
            } finally {
              _applyingRemote = false;
            }
          }
          _rebasePendingAgainst(<CollabOperation>[op]);
        }
        if (msg.snapshot != null) {
          _latestSnapshot = msg.snapshot;
        } else if (adapter != null) {
          _latestSnapshot = CollabSnapshot(
            documentId: documentId,
            domain: domain,
            revision: _authoritativeRevision,
            serializedDocument: adapter!.exportSnapshot(),
            format: adapter!.snapshotFormat,
            createdAtUtc: DateTime.now().toUtc(),
          );
        }
        _notify();

      case ResyncResponseMessage():
        if (msg.snapshot != null) {
          _applySnapshot(msg.snapshot!);
        }
        final missed = <CollabOperation>[];
        for (final op in msg.missedOperations) {
          if (_recordAuthoritativeOp(op)) {
            missed.add(op);
            if (!_appliedOpIds.contains(op.opId) && adapter != null) {
              _appliedOpIds.add(op.opId);
              _applyingRemote = true;
              try {
                adapter!.applyOperation(op, isRemote: true);
              } finally {
                _applyingRemote = false;
              }
            }
          }
        }
        if (msg.currentRevision > _authoritativeRevision) {
          _authoritativeRevision = msg.currentRevision;
        }
        _rebasePendingAgainst(missed);
        _flushPendingOfflineOps();
        _notify();

      case PresenceUpdateMessage():
        if (msg.presence.clientId == clientId) return;
        if (msg.removed) {
          _presences.remove(msg.presence.clientId);
        } else {
          _presences[msg.presence.clientId] = msg.presence;
        }
        _notify();

      case CommentBroadcastMessage():
        _threads[msg.thread.threadId] = msg.thread;
        _notify();

      case HistoryResponseMessage():
        _history
          ..clear()
          ..addAll(msg.entries);
        if (msg.restoredSnapshot != null) {
          _applySnapshot(msg.restoredSnapshot!);
        }
        _notify();

      case ErrorMessage():
        _lastError = '${msg.code}: ${msg.message}';
        _notify();

      case HelloMessage():
      case JoinMessage():
      case SubmitOpMessage():
      case ResyncRequestMessage():
      case CommentActionMessage():
      case HistoryRequestMessage():
        break;
    }
  }

  void _applySnapshot(CollabSnapshot snap) {
    _latestSnapshot = snap;
    _authoritativeRevision = snap.revision;
    if (adapter != null) {
      _applyingRemote = true;
      try {
        adapter!.importSnapshot(snap.serializedDocument);
      } finally {
        _applyingRemote = false;
      }
    }
  }

  bool _recordAuthoritativeOp(CollabOperation op) {
    if (_authoritativeOps.any((e) => e.opId == op.opId)) return false;
    _authoritativeOps.add(op);
    return true;
  }

  void _rebasePendingAgainst(List<CollabOperation> missedOps) {
    if (offlineQueue.isEmpty || missedOps.isEmpty) return;
    final ids = adapter?.elementIds() ?? <String>{};
    final parents = adapter?.parentMap() ?? <String, String?>{};
    final rebasedList = <CollabOperation>[];
    for (final pending in offlineQueue.pending) {
      final res = resolver.rebaseOperation(
        localOp: pending,
        concurrentServerOps: missedOps,
        existingElementIds: ids,
        currentParentMap: parents,
        targetRevision: _authoritativeRevision,
      );
      if (res.conflicts.isNotEmpty) {
        _unresolvedConflicts.addAll(res.conflicts);
      }
      if (res.rebasedOperation != null) {
        rebasedList.add(res.rebasedOperation!);
      }
    }
    offlineQueue.replaceAll(rebasedList);
  }

  void _flushPendingOfflineOps() {
    if (isOffline || !transport.isConnected) return;
    for (final pending in List<CollabOperation>.of(offlineQueue.pending)) {
      unawaited(
        transport
            .send(
              SubmitOpMessage(
                pending.copyWith(baseRevision: _authoritativeRevision),
              ),
            )
            .catchError((_) {}),
      );
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    adapter?.onLocalOperation = null;
    _throttler.dispose();
    _incomingSub?.cancel();
    _listeners.clear();
  }
}
