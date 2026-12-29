import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import '../protocol/collab_wire_message.dart';

/// Transport-independent bidirectional wire channel for collaboration sessions.
abstract interface class CollabTransport {
  Stream<CollabWireMessage> get incoming;
  bool get isConnected;
  Future<void> connect();
  Future<void> send(CollabWireMessage message);
  Future<void> disconnect();
}

/// Fault-injection configuration for deterministic multi-client testing.
final class CollabFaultConfig {
  const CollabFaultConfig({
    this.seed = 42,
    this.minDelayMs = 0,
    this.maxDelayMs = 0,
    this.dropProbability = 0.0,
    this.duplicateProbability = 0.0,
    this.reorderProbability = 0.0,
  });

  final int seed;
  final int minDelayMs;
  final int maxDelayMs;
  final double dropProbability;
  final double duplicateProbability;
  final double reorderProbability;
}

/// In-memory hub connecting [InMemoryCollabTransport] endpoints with optional
/// seeded delay, drop, duplicate, out-of-order, and partition fault injection.
final class InMemoryCollabHub {
  InMemoryCollabHub({this.faults = const CollabFaultConfig()})
    : _rng = math.Random(faults.seed);

  final CollabFaultConfig faults;
  final math.Random _rng;
  final Map<String, InMemoryCollabTransport> _clients =
      <String, InMemoryCollabTransport>{};
  final Set<String> _partitioned = <String>{};
  void Function(String clientId, CollabWireMessage message)? onClientMessage;

  int droppedCount = 0;
  int duplicatedCount = 0;
  int reorderedCount = 0;

  InMemoryCollabTransport registerClient(String clientId) {
    final t = InMemoryCollabTransport(clientId: clientId, hub: this);
    _clients[clientId] = t;
    return t;
  }

  void setPartitioned(String clientId, bool partitioned) {
    if (partitioned) {
      _partitioned.add(clientId);
    } else {
      _partitioned.remove(clientId);
    }
  }

  bool isPartitioned(String clientId) => _partitioned.contains(clientId);

  void sendFromClient(String clientId, CollabWireMessage message) {
    if (_partitioned.contains(clientId)) {
      droppedCount++;
      return;
    }
    _schedule(() {
      if (_partitioned.contains(clientId)) return;
      onClientMessage?.call(clientId, message);
    }, allowFaults: true);
  }

  void deliverToClient(
    String clientId,
    CollabWireMessage message, {
    bool allowFaults = true,
  }) {
    final target = _clients[clientId];
    if (target == null ||
        !target.isConnected ||
        _partitioned.contains(clientId)) {
      if (allowFaults) droppedCount++;
      return;
    }
    _schedule(() {
      if (!target.isConnected || _partitioned.contains(clientId)) return;
      target._pushIncoming(CollabWireMessage.decode(message.encode()));
    }, allowFaults: allowFaults);
  }

  void _schedule(void Function() action, {required bool allowFaults}) {
    if (allowFaults &&
        faults.dropProbability > 0 &&
        _rng.nextDouble() < faults.dropProbability) {
      droppedCount++;
      return;
    }

    final span = math.max(0, faults.maxDelayMs - faults.minDelayMs);
    var delayMs = faults.minDelayMs + (span > 0 ? _rng.nextInt(span + 1) : 0);
    if (allowFaults &&
        faults.reorderProbability > 0 &&
        _rng.nextDouble() < faults.reorderProbability) {
      delayMs += 5 + _rng.nextInt(20);
      reorderedCount++;
    }

    void runOnce(int ms) {
      if (ms <= 0) {
        scheduleMicrotask(action);
      } else {
        Timer(Duration(milliseconds: ms), action);
      }
    }

    runOnce(delayMs);

    if (allowFaults &&
        faults.duplicateProbability > 0 &&
        _rng.nextDouble() < faults.duplicateProbability) {
      duplicatedCount++;
      runOnce(delayMs + 3);
    }
  }

  void dispose() {
    for (final c in _clients.values) {
      c._close();
    }
    _clients.clear();
    _partitioned.clear();
  }
}

/// In-memory [CollabTransport] backed by [InMemoryCollabHub].
final class InMemoryCollabTransport implements CollabTransport {
  InMemoryCollabTransport({required this.clientId, required this.hub});

  final String clientId;
  final InMemoryCollabHub hub;
  final StreamController<CollabWireMessage> _incoming =
      StreamController<CollabWireMessage>.broadcast();
  bool _connected = false;

  @override
  Stream<CollabWireMessage> get incoming => _incoming.stream;

  @override
  bool get isConnected => _connected && !hub.isPartitioned(clientId);

  @override
  Future<void> connect() async {
    _connected = true;
  }

  @override
  Future<void> send(CollabWireMessage message) async {
    if (!_connected) {
      throw StateError('Transport is not connected.');
    }
    hub.sendFromClient(clientId, CollabWireMessage.decode(message.encode()));
  }

  @override
  Future<void> disconnect() async {
    _connected = false;
  }

  void _pushIncoming(CollabWireMessage message) {
    if (!_incoming.isClosed) {
      _incoming.add(message);
    }
  }

  void _close() {
    _connected = false;
    if (!_incoming.isClosed) {
      _incoming.close();
    }
  }
}

/// Pure `dart:io` WebSocket transport with optional bearer token header and
/// exponential backoff reconnection support.
final class WebSocketCollabTransport implements CollabTransport {
  WebSocketCollabTransport({
    required this.uri,
    this.authToken,
    this.maxReconnectAttempts = 5,
    this.initialBackoff = const Duration(milliseconds: 150),
  });

  final Uri uri;
  final String? authToken;
  final int maxReconnectAttempts;
  final Duration initialBackoff;

  final StreamController<CollabWireMessage> _incoming =
      StreamController<CollabWireMessage>.broadcast();
  WebSocket? _socket;
  StreamSubscription<dynamic>? _sub;
  bool _manuallyClosed = false;
  int _reconnectAttempts = 0;

  @override
  Stream<CollabWireMessage> get incoming => _incoming.stream;

  @override
  bool get isConnected =>
      _socket != null && _socket!.readyState == WebSocket.open;

  @override
  Future<void> connect() async {
    _manuallyClosed = false;
    _reconnectAttempts = 0;
    await _openSocket();
  }

  Future<void> _openSocket() async {
    final headers = <String, dynamic>{
      if (authToken != null && authToken!.isNotEmpty)
        HttpHeaders.authorizationHeader: 'Bearer $authToken',
    };
    // ignore: close_sinks
    final ws = await WebSocket.connect(uri.toString(), headers: headers);
    _socket = ws;
    await _sub?.cancel();
    _sub = ws.listen(
      (data) {
        if (data is String && !_incoming.isClosed) {
          _incoming.add(CollabWireMessage.decode(data));
        }
      },
      onDone: () {
        _socket = null;
        if (!_manuallyClosed && _reconnectAttempts < maxReconnectAttempts) {
          _reconnectAttempts++;
          final delay = Duration(
            milliseconds:
                initialBackoff.inMilliseconds * (1 << (_reconnectAttempts - 1)),
          );
          Timer(delay, () {
            if (!_manuallyClosed) {
              _openSocket().catchError((_) {});
            }
          });
        }
      },
      onError: (_) {
        _socket = null;
      },
    );
  }

  @override
  Future<void> send(CollabWireMessage message) async {
    final ws = _socket;
    if (ws == null || ws.readyState != WebSocket.open) {
      throw StateError('WebSocket transport is not connected.');
    }
    ws.add(message.encode());
  }

  @override
  Future<void> disconnect() async {
    _manuallyClosed = true;
    await _sub?.cancel();
    _sub = null;
    await _socket?.close();
    _socket = null;
  }

  Future<void> dispose() async {
    await disconnect();
    if (!_incoming.isClosed) {
      await _incoming.close();
    }
  }
}
