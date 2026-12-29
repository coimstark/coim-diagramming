import 'dart:convert';
import 'dart:io';

import 'package:coim_diagram_core/collab.dart';

/// Durable storage record reconstructed when loading a document session.
final class StoredDocumentState {
  StoredDocumentState({
    required this.documentId,
    required this.domain,
    this.snapshot,
    List<CollabOperation>? operations,
    List<CollabCommentThread>? threads,
    Map<int, CollabSnapshot>? historicalSnapshots,
  }) : operations = operations ?? <CollabOperation>[],
       threads = threads ?? <CollabCommentThread>[],
       historicalSnapshots = historicalSnapshots ?? <int, CollabSnapshot>{};

  final String documentId;
  final String domain;
  CollabSnapshot? snapshot;
  final List<CollabOperation> operations;
  final List<CollabCommentThread> threads;
  final Map<int, CollabSnapshot> historicalSnapshots;
}

/// Pluggable persistence backend for durable operation logs, snapshots, and
/// comment threads.
abstract interface class CollabStorage {
  Future<StoredDocumentState?> loadDocument(String documentId);
  Future<void> appendOperation(String documentId, CollabOperation operation);
  Future<void> saveSnapshot(String documentId, CollabSnapshot snapshot);
  Future<void> saveThreads(
    String documentId,
    List<CollabCommentThread> threads,
  );
  Future<List<String>> listDocuments();
}

/// Ephemeral in-memory storage suitable for tests and local demos.
final class InMemoryCollabStorage implements CollabStorage {
  final Map<String, StoredDocumentState> _docs =
      <String, StoredDocumentState>{};

  StoredDocumentState _ensure(String docId, String domain) => _docs.putIfAbsent(
    docId,
    () => StoredDocumentState(documentId: docId, domain: domain),
  );

  @override
  Future<StoredDocumentState?> loadDocument(String documentId) async =>
      _docs[documentId];

  @override
  Future<void> appendOperation(
    String documentId,
    CollabOperation operation,
  ) async {
    final d = _ensure(documentId, 'unknown');
    d.operations.add(operation);
  }

  @override
  Future<void> saveSnapshot(String documentId, CollabSnapshot snapshot) async {
    final d = _ensure(documentId, snapshot.domain);
    d.snapshot = snapshot;
    d.historicalSnapshots[snapshot.revision] = snapshot;
  }

  @override
  Future<void> saveThreads(
    String documentId,
    List<CollabCommentThread> threads,
  ) async {
    final d = _ensure(documentId, 'unknown');
    d.threads
      ..clear()
      ..addAll(threads);
  }

  @override
  Future<List<String>> listDocuments() async => _docs.keys.toList();
}

/// Durable file-system storage writing append-only `<docId>.ops.jsonl` logs and
/// atomic `<docId>.snapshot.json` files (temp-file + rename) for crash and
/// restart recovery.
final class FileSystemCollabStorage implements CollabStorage {
  FileSystemCollabStorage(this.directory);

  final Directory directory;

  // Reversible, so two document IDs can never share a file.
  String _safe(String docId) => Uri.encodeComponent(docId);

  File _opsFile(String docId) =>
      File('${directory.path}/${_safe(docId)}.ops.jsonl');

  File _snapFile(String docId) =>
      File('${directory.path}/${_safe(docId)}.snapshot.json');

  File _threadsFile(String docId) =>
      File('${directory.path}/${_safe(docId)}.threads.json');

  Future<void> _ensureDir() async {
    if (!directory.existsSync()) {
      await directory.create(recursive: true);
    }
  }

  Future<void> _atomicWrite(File target, String content) async {
    await _ensureDir();
    final tmp = File('${target.path}.tmp');
    await tmp.writeAsString(content, flush: true);
    await tmp.rename(target.path);
  }

  @override
  Future<StoredDocumentState?> loadDocument(String documentId) async {
    final snapF = _snapFile(documentId);
    final opsF = _opsFile(documentId);
    final thrF = _threadsFile(documentId);
    if (!snapF.existsSync() && !opsF.existsSync()) return null;

    CollabSnapshot? snap;
    var domain = 'unknown';
    if (snapF.existsSync()) {
      final raw = jsonDecode(await snapF.readAsString());
      if (raw is Map) {
        snap = CollabSnapshot.fromJson(raw.map((k, v) => MapEntry('$k', v)));
        domain = snap.domain;
      }
    }

    final ops = <CollabOperation>[];
    if (opsF.existsSync()) {
      final lines = await opsF.readAsLines();
      for (final line in lines) {
        if (line.trim().isEmpty) continue;
        final raw = jsonDecode(line);
        if (raw is Map) {
          ops.add(
            CollabOperation.fromJson(raw.map((k, v) => MapEntry('$k', v))),
          );
        }
      }
    }

    final threads = <CollabCommentThread>[];
    if (thrF.existsSync()) {
      final raw = jsonDecode(await thrF.readAsString());
      if (raw is List) {
        for (final entry in raw) {
          if (entry is Map) {
            threads.add(
              CollabCommentThread.fromJson(
                entry.map((k, v) => MapEntry('$k', v)),
              ),
            );
          }
        }
      }
    }

    return StoredDocumentState(
      documentId: documentId,
      domain: domain,
      snapshot: snap,
      operations: ops,
      threads: threads,
      historicalSnapshots: snap != null
          ? <int, CollabSnapshot>{snap.revision: snap}
          : <int, CollabSnapshot>{},
    );
  }

  @override
  Future<void> appendOperation(
    String documentId,
    CollabOperation operation,
  ) async {
    await _ensureDir();
    final f = _opsFile(documentId);
    await f.writeAsString(
      '${jsonEncode(operation.toJson())}\n',
      mode: FileMode.append,
      flush: true,
    );
  }

  @override
  Future<void> saveSnapshot(String documentId, CollabSnapshot snapshot) async {
    await _atomicWrite(_snapFile(documentId), jsonEncode(snapshot.toJson()));
  }

  @override
  Future<void> saveThreads(
    String documentId,
    List<CollabCommentThread> threads,
  ) async {
    await _atomicWrite(
      _threadsFile(documentId),
      jsonEncode(threads.map((t) => t.toJson()).toList(growable: false)),
    );
  }

  @override
  Future<List<String>> listDocuments() async {
    if (!directory.existsSync()) return const <String>[];
    final ids = <String>{};
    await for (final entity in directory.list()) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.last;
      if (name.endsWith('.snapshot.json')) {
        ids.add(name.substring(0, name.length - '.snapshot.json'.length));
      } else if (name.endsWith('.ops.jsonl')) {
        ids.add(name.substring(0, name.length - '.ops.jsonl'.length));
      }
    }
    return ids.map(Uri.decodeComponent).toList(growable: false);
  }
}
