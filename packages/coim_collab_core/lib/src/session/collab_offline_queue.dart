import 'dart:convert';

import '../protocol/collab_types.dart';

/// JSON-serializable queue preserving offline local operations, ordering, and
/// `opId` idempotency across reconnects or application restarts.
final class CollabOfflineQueue {
  final List<CollabOperation> _pending = <CollabOperation>[];

  List<CollabOperation> get pending =>
      List<CollabOperation>.unmodifiable(_pending);

  bool get isEmpty => _pending.isEmpty;
  bool get isNotEmpty => _pending.isNotEmpty;
  int get length => _pending.length;

  void enqueue(CollabOperation op) {
    if (_pending.any((e) => e.opId == op.opId)) return;
    _pending.add(op);
  }

  CollabOperation? removeById(String opId) {
    final idx = _pending.indexWhere((e) => e.opId == opId);
    if (idx == -1) return null;
    return _pending.removeAt(idx);
  }

  void replaceAll(Iterable<CollabOperation> ops) {
    _pending
      ..clear()
      ..addAll(ops);
  }

  void clear() => _pending.clear();

  String encode() =>
      jsonEncode(_pending.map((o) => o.toJson()).toList(growable: false));

  void loadEncoded(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      throw const FormatException('Offline queue payload must be a JSON list.');
    }
    _pending
      ..clear()
      ..addAll(
        decoded.whereType<Map<Object?, Object?>>().map(
          (m) => CollabOperation.fromJson(m.map((k, v) => MapEntry('$k', v))),
        ),
      );
  }
}
