import 'dart:async';
import 'dart:io';

import 'package:coim_diagram_core/collab.dart';

import 'collab_auth.dart';
import 'collab_storage.dart';
import 'domain_validators.dart';

final class _ConnectedClient {
  _ConnectedClient({
    required this.socket,
    required this.principal,
    required this.clientId,
  });

  final WebSocket socket;
  final CollabAuthPrincipal principal;
  String clientId;
  String? documentId;
  CollabRole role = CollabRole.viewer;
  bool protocolAccepted = false;
  final List<DateTime> recentOpTimes = <DateTime>[];

  void send(CollabWireMessage msg) {
    if (socket.readyState == WebSocket.open) {
      socket.add(msg.encode());
    }
  }
}

final class _DocumentRoom {
  _DocumentRoom({
    required this.documentId,
    required this.domain,
    this.snapshot,
    List<CollabOperation>? operations,
    Map<String, CollabCommentThread>? threads,
    Map<int, CollabSnapshot>? historicalSnapshots,
  }) : operations = operations ?? <CollabOperation>[],
       threads = threads ?? <String, CollabCommentThread>{},
       historicalSnapshots = historicalSnapshots ?? <int, CollabSnapshot>{};

  final String documentId;
  String domain;
  CollabSnapshot? snapshot;
  int revision = 0;
  final List<CollabOperation> operations;
  final Map<String, int> opIdToRevision = <String, int>{};
  final Map<String, CollabCommentThread> threads;
  final Map<int, CollabSnapshot> historicalSnapshots;
  final Set<_ConnectedClient> clients = <_ConnectedClient>{};
  final Map<String, CollabPresenceState> presences =
      <String, CollabPresenceState>{};
}

/// WebSocket collaboration server enforcing authentication, server-side roles,
/// an exact protocol version, `opId` idempotency, rate/size limits, durable op
/// logs, snapshot recovery, comments, and ephemeral presence fan-out.
///
/// Operations are checked by [builtInDomainValidators] unless `validators`
/// replaces them.
final class CollabServer {
  CollabServer({
    required this.authProvider,
    CollabStorage? storage,
    Map<String, CollabDomainValidator>? validators,
    this.maxMessageBytes = 1024 * 1024,
    this.maxOpsPerSecond = 60,
    this.snapshotEveryNOps = 50,
    this.serverVersion = '0.2.0',
  }) : storage = storage ?? InMemoryCollabStorage(),
       _validators = validators ?? builtInDomainValidators;

  final CollabAuthProvider authProvider;
  final CollabStorage storage;
  final Map<String, CollabDomainValidator> _validators;
  final int maxMessageBytes;
  final int maxOpsPerSecond;
  final int snapshotEveryNOps;
  final String serverVersion;

  HttpServer? _httpServer;
  final Map<String, _DocumentRoom> _rooms = <String, _DocumentRoom>{};
  final Set<_ConnectedClient> _clients = <_ConnectedClient>{};

  int get port => _httpServer?.port ?? 0;
  Uri get wsUri => Uri.parse('ws://${_httpServer!.address.host}:$port/collab');
  bool get isRunning => _httpServer != null;

  Future<void> start({String host = '127.0.0.1', int port = 0}) async {
    if (_httpServer != null) return;
    _httpServer = await HttpServer.bind(host, port);
    unawaited(_serve(_httpServer!));
  }

  Future<void> _serve(HttpServer server) async {
    await for (final req in server) {
      if (req.uri.path == '/health') {
        req.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write('{"status":"ok","protocolVersion":$kCollabProtocolVersion}');
        await req.response.close();
        continue;
      }
      if (!WebSocketTransformer.isUpgradeRequest(req)) {
        req.response
          ..statusCode = HttpStatus.upgradeRequired
          ..write('WebSocket upgrade required.');
        await req.response.close();
        continue;
      }

      final authHeader = req.headers.value(HttpHeaders.authorizationHeader);
      String? token;
      if (authHeader != null && authHeader.startsWith('Bearer ')) {
        token = authHeader.substring(7).trim();
      } else {
        token = req.uri.queryParameters['token'];
      }
      final principal = await authProvider.authenticate(token);
      if (principal == null) {
        req.response
          ..statusCode = HttpStatus.unauthorized
          ..write('Unauthorized');
        await req.response.close();
        continue;
      }

      // ignore: close_sinks
      final ws = await WebSocketTransformer.upgrade(req);
      final client = _ConnectedClient(
        socket: ws,
        principal: principal,
        clientId: 'pending_${DateTime.now().microsecondsSinceEpoch}',
      );
      _clients.add(client);
      ws.listen(
        (raw) => unawaited(_handleRaw(client, raw)),
        onDone: () => _removeClient(client),
        onError: (_) => _removeClient(client),
      );
    }
  }

  Future<void> _handleRaw(_ConnectedClient client, Object? raw) async {
    if (raw is! String) {
      client.send(
        const ErrorMessage(
          code: 'invalid_frame',
          message: 'Only UTF-8 JSON text frames are supported.',
        ),
      );
      return;
    }
    if (raw.length > maxMessageBytes) {
      client.send(
        ErrorMessage(
          code: 'payload_too_large',
          message: 'Message exceeds maxMessageBytes ($maxMessageBytes).',
        ),
      );
      return;
    }

    final CollabWireMessage msg;
    try {
      msg = CollabWireMessage.decode(raw);
    } catch (err) {
      client.send(ErrorMessage(code: 'malformed_json', message: '$err'));
      return;
    }

    if (!client.protocolAccepted && msg is! HelloMessage) {
      client.send(
        const ErrorMessage(
          code: 'hello_required',
          message: 'The first message must be a hello with a protocolVersion.',
        ),
      );
      await client.socket.close(
        WebSocketStatus.protocolError,
        'hello_required',
      );
      return;
    }

    switch (msg) {
      case HelloMessage():
        if (msg.protocolVersion != kCollabProtocolVersion) {
          client.send(
            ErrorMessage(
              code: 'version_mismatch',
              message:
                  'Server expects protocolVersion $kCollabProtocolVersion, got ${msg.protocolVersion}.',
            ),
          );
          await client.socket.close(
            WebSocketStatus.protocolError,
            'version_mismatch',
          );
          return;
        }
        client.protocolAccepted = true;
        client.clientId = msg.clientId;
        client.send(
          WelcomeMessage(
            serverVersion: serverVersion,
            userId: client.principal.userId,
            displayName: client.principal.displayName,
          ),
        );

      case JoinMessage():
        final room = await _ensureRoom(msg.documentId, msg.domain);
        final role = client.principal.roleForDocument(msg.documentId);
        client.documentId = msg.documentId;
        client.role = role;
        room.clients.add(client);

        if (room.snapshot == null &&
            msg.initialSnapshot != null &&
            role.canEdit) {
          final seed = CollabSnapshot(
            documentId: msg.documentId,
            domain: msg.domain,
            revision: 0,
            serializedDocument: msg.initialSnapshot!.serializedDocument,
            format: msg.initialSnapshot!.format,
            createdAtUtc: DateTime.now().toUtc(),
          );
          room.snapshot = seed;
          room.historicalSnapshots[0] = seed;
          await storage.saveSnapshot(msg.documentId, seed);
        }

        final snapRev = room.snapshot?.revision ?? -1;
        final trailing = room.operations
            .where((o) => (o.serverRevision ?? 0) > snapRev)
            .toList(growable: false);
        client.send(
          JoinedMessage(
            documentId: msg.documentId,
            role: role,
            revision: room.revision,
            snapshot: room.snapshot,
            trailingOperations: trailing,
            threads: room.threads.values.toList(growable: false),
            presences: room.presences.values.toList(growable: false),
          ),
        );

      case SubmitOpMessage():
        await _handleSubmitOp(
          client,
          msg.operation,
          submittedSnapshot: msg.snapshot,
        );

      case ResyncRequestMessage():
        final room = _rooms[msg.documentId];
        if (room == null) {
          client.send(
            ResyncResponseMessage(
              documentId: msg.documentId,
              currentRevision: 0,
            ),
          );
          return;
        }
        final sinceRev = msg.sinceRevision;
        final missed = room.operations
            .where((o) => (o.serverRevision ?? 0) > sinceRev)
            .toList(growable: false);
        client.send(
          ResyncResponseMessage(
            documentId: msg.documentId,
            currentRevision: room.revision,
            snapshot: room.snapshot,
            missedOperations: missed,
          ),
        );

      case PresenceUpdateMessage():
        final room = _rooms[msg.documentId];
        if (room == null) return;
        if (msg.removed) {
          room.presences.remove(msg.presence.clientId);
        } else {
          room.presences[msg.presence.clientId] = msg.presence;
        }
        _broadcast(room, msg, except: client);

      case CommentActionMessage():
        await _handleCommentAction(client, msg);

      case HistoryRequestMessage():
        await _handleHistoryRequest(client, msg);

      case WelcomeMessage():
      case JoinedMessage():
      case AckMessage():
      case RejectMessage():
      case BroadcastOpMessage():
      case ResyncResponseMessage():
      case CommentBroadcastMessage():
      case HistoryResponseMessage():
      case ErrorMessage():
        break;
    }
  }

  Future<void> _handleSubmitOp(
    _ConnectedClient client,
    CollabOperation op, {
    CollabSnapshot? submittedSnapshot,
  }) async {
    final docId = client.documentId;
    if (docId == null || docId != op.documentId) {
      client.send(
        RejectMessage(
          opId: op.opId,
          code: 'not_joined',
          message: 'Client has not joined document ${op.documentId}.',
        ),
      );
      return;
    }
    if (!client.role.canEdit) {
      client.send(
        RejectMessage(
          opId: op.opId,
          code: 'forbidden',
          message: 'Role ${client.role.name} cannot modify documents.',
        ),
      );
      return;
    }

    // Rate limit per client.
    final now = DateTime.now();
    client.recentOpTimes.removeWhere(
      (t) => now.difference(t) > const Duration(seconds: 1),
    );
    if (client.recentOpTimes.length >= maxOpsPerSecond) {
      client.send(
        RejectMessage(
          opId: op.opId,
          code: 'rate_limited',
          message: 'Exceeded $maxOpsPerSecond ops/sec limit.',
        ),
      );
      return;
    }
    client.recentOpTimes.add(now);

    final room = _rooms[docId]!;
    // Idempotency check.
    final existingRev = room.opIdToRevision[op.opId];
    if (existingRev != null) {
      client.send(
        AckMessage(opId: op.opId, serverRevision: existingRev, duplicate: true),
      );
      return;
    }

    final validator = _validators[room.domain];
    if (validator != null) {
      final result = validator.validateOperation(
        operation: op,
        latestSnapshot: room.snapshot,
        committedOps: room.operations,
      );
      if (!result.isValid) {
        client.send(
          RejectMessage(
            opId: op.opId,
            code: 'validation_failed',
            message: result.blockingErrors.join('; '),
            currentRevision: room.revision,
          ),
        );
        return;
      }
    }

    final nextRev = room.revision + 1;
    final committed = op.copyWith(serverRevision: nextRev);
    room.revision = nextRev;
    room.operations.add(committed);
    room.opIdToRevision[committed.opId] = nextRev;
    await storage.appendOperation(docId, committed);

    CollabSnapshot? updatedSnap;
    if (submittedSnapshot != null) {
      updatedSnap = CollabSnapshot(
        documentId: docId,
        domain: room.domain,
        revision: nextRev,
        serializedDocument: submittedSnapshot.serializedDocument,
        format: submittedSnapshot.format,
        createdAtUtc: DateTime.now().toUtc(),
      );
      room.snapshot = updatedSnap;
      room.historicalSnapshots[nextRev] = updatedSnap;
      if (snapshotEveryNOps > 0 && nextRev % snapshotEveryNOps == 0) {
        await storage.saveSnapshot(docId, updatedSnap);
      } else {
        await storage.saveSnapshot(docId, updatedSnap);
      }
    } else if (snapshotEveryNOps > 0 &&
        nextRev % snapshotEveryNOps == 0 &&
        room.snapshot != null) {
      updatedSnap = CollabSnapshot(
        documentId: docId,
        domain: room.domain,
        revision: nextRev,
        serializedDocument: room.snapshot!.serializedDocument,
        format: room.snapshot!.format,
        createdAtUtc: DateTime.now().toUtc(),
      );
      room.snapshot = updatedSnap;
      room.historicalSnapshots[nextRev] = updatedSnap;
      await storage.saveSnapshot(docId, updatedSnap);
    }

    client.send(AckMessage(opId: committed.opId, serverRevision: nextRev));
    _broadcast(
      room,
      BroadcastOpMessage(operation: committed, snapshot: updatedSnap),
      except: client,
    );
  }

  Future<void> _handleCommentAction(
    _ConnectedClient client,
    CommentActionMessage msg,
  ) async {
    final room = _rooms[msg.documentId];
    if (room == null) return;
    if (!client.role.canComment) {
      client.send(
        const ErrorMessage(
          code: 'forbidden',
          message: 'Viewer role cannot post or modify comments.',
        ),
      );
      return;
    }

    final existing = room.threads[msg.threadId];
    final CollabCommentThread updated;
    switch (msg.action) {
      case CollabCommentActionKind.createThread:
        updated = CollabCommentThread(
          threadId: msg.threadId,
          documentId: msg.documentId,
          elementId: msg.elementId ?? '',
          comments: msg.comment != null
              ? <CollabComment>[msg.comment!]
              : const <CollabComment>[],
        );
      case CollabCommentActionKind.reply:
        if (existing == null) return;
        updated = existing.copyWith(
          comments: <CollabComment>[
            ...existing.comments,
            if (msg.comment != null) msg.comment!,
          ],
        );
      case CollabCommentActionKind.setResolved:
        if (existing == null) return;
        updated = existing.copyWith(resolved: msg.resolved ?? true);
    }
    room.threads[updated.threadId] = updated;
    await storage.saveThreads(
      room.documentId,
      room.threads.values.toList(growable: false),
    );
    _broadcast(
      room,
      CommentBroadcastMessage(documentId: room.documentId, thread: updated),
    );
  }

  Future<void> _handleHistoryRequest(
    _ConnectedClient client,
    HistoryRequestMessage msg,
  ) async {
    final room = _rooms[msg.documentId];
    if (room == null) return;
    CollabSnapshot? restored;
    if (msg.restoreRevision != null) {
      if (!client.role.canRestoreHistory) {
        client.send(
          const ErrorMessage(
            code: 'forbidden',
            message: 'Only document owners can restore historical revisions.',
          ),
        );
        return;
      }
      restored = room.historicalSnapshots[msg.restoreRevision!];
      if (restored != null) {
        room.revision += 1;
        final promoted = CollabSnapshot(
          documentId: room.documentId,
          domain: room.domain,
          revision: room.revision,
          serializedDocument: restored.serializedDocument,
          format: restored.format,
          createdAtUtc: DateTime.now().toUtc(),
        );
        room.snapshot = promoted;
        room.historicalSnapshots[room.revision] = promoted;
        await storage.saveSnapshot(room.documentId, promoted);
        restored = promoted;
      }
    }

    final entries = room.operations
        .map(
          (o) => CollabHistoryEntry(
            revision: o.serverRevision ?? 0,
            opId: o.opId,
            userId: o.userId,
            summary: o.mutations.isEmpty
                ? 'edit'
                : o.mutations.map((m) => m.kind).join(', '),
            timestampUtc: o.timestampUtc,
            hasSnapshot: room.historicalSnapshots.containsKey(
              o.serverRevision ?? -1,
            ),
          ),
        )
        .toList(growable: false);
    client.send(
      HistoryResponseMessage(
        documentId: room.documentId,
        entries: entries,
        restoredSnapshot: restored,
      ),
    );
  }

  Future<_DocumentRoom> _ensureRoom(String documentId, String domain) async {
    final existing = _rooms[documentId];
    if (existing != null) return existing;

    final loaded = await storage.loadDocument(documentId);
    if (loaded != null) {
      final room = _DocumentRoom(
        documentId: documentId,
        domain: loaded.domain == 'unknown' ? domain : loaded.domain,
        snapshot: loaded.snapshot,
        operations: loaded.operations,
        threads: <String, CollabCommentThread>{
          for (final t in loaded.threads) t.threadId: t,
        },
        historicalSnapshots: loaded.historicalSnapshots,
      );
      for (final op in loaded.operations) {
        final rev = op.serverRevision ?? 0;
        if (rev > room.revision) room.revision = rev;
        room.opIdToRevision[op.opId] = rev;
      }
      if (loaded.snapshot != null &&
          loaded.snapshot!.revision > room.revision) {
        room.revision = loaded.snapshot!.revision;
      }
      _rooms[documentId] = room;
      return room;
    }

    final created = _DocumentRoom(documentId: documentId, domain: domain);
    _rooms[documentId] = created;
    return created;
  }

  void _broadcast(
    _DocumentRoom room,
    CollabWireMessage msg, {
    _ConnectedClient? except,
  }) {
    for (final c in List<_ConnectedClient>.of(room.clients)) {
      if (identical(c, except)) continue;
      c.send(msg);
    }
  }

  void _removeClient(_ConnectedClient client) {
    _clients.remove(client);
    final docId = client.documentId;
    if (docId != null) {
      final room = _rooms[docId];
      if (room != null) {
        room.clients.remove(client);
        final removed = room.presences.remove(client.clientId);
        if (removed != null) {
          _broadcast(
            room,
            PresenceUpdateMessage(
              documentId: docId,
              presence: removed,
              removed: true,
            ),
          );
        }
      }
    }
  }

  Future<void> stop() async {
    for (final c in List<_ConnectedClient>.of(_clients)) {
      await c.socket.close();
    }
    _clients.clear();
    _rooms.clear();
    await _httpServer?.close(force: true);
    _httpServer = null;
  }
}
