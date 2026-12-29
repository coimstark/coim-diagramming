import 'dart:async';

import 'package:meta/meta.dart';

import 'collab_types.dart';

/// Ephemeral participant presence kept strictly outside durable document logs.
@immutable
final class CollabPresenceState {
  const CollabPresenceState({
    required this.clientId,
    required this.userId,
    required this.displayName,
    required this.colorHex,
    required this.role,
    required this.updatedAtUtc,
    this.deviceKind = CollabDeviceKind.pointer,
    this.cursor,
    this.selectedElementIds = const <String>[],
    this.dragPreviewBounds,
    this.viewportRect,
    this.followingClientId,
  });

  final String clientId;
  final String userId;
  final String displayName;
  final String colorHex;
  final CollabRole role;
  final CollabDeviceKind deviceKind;
  final CollabPoint? cursor;
  final List<String> selectedElementIds;
  final CollabRect? dragPreviewBounds;
  final CollabRect? viewportRect;
  final String? followingClientId;
  final DateTime updatedAtUtc;

  CollabPresenceState copyWith({
    CollabDeviceKind? deviceKind,
    CollabPoint? cursor,
    bool clearCursor = false,
    List<String>? selectedElementIds,
    CollabRect? dragPreviewBounds,
    bool clearDragPreview = false,
    CollabRect? viewportRect,
    String? followingClientId,
    bool clearFollowing = false,
    DateTime? updatedAtUtc,
  }) => CollabPresenceState(
    clientId: clientId,
    userId: userId,
    displayName: displayName,
    colorHex: colorHex,
    role: role,
    deviceKind: deviceKind ?? this.deviceKind,
    cursor: clearCursor ? null : (cursor ?? this.cursor),
    selectedElementIds: selectedElementIds ?? this.selectedElementIds,
    dragPreviewBounds: clearDragPreview
        ? null
        : (dragPreviewBounds ?? this.dragPreviewBounds),
    viewportRect: viewportRect ?? this.viewportRect,
    followingClientId: clearFollowing
        ? null
        : (followingClientId ?? this.followingClientId),
    updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'clientId': clientId,
    'userId': userId,
    'displayName': displayName,
    'colorHex': colorHex,
    'role': role.name,
    'deviceKind': deviceKind.name,
    if (cursor != null) 'cursor': cursor!.toJson(),
    if (selectedElementIds.isNotEmpty) 'selectedElementIds': selectedElementIds,
    if (dragPreviewBounds != null)
      'dragPreviewBounds': dragPreviewBounds!.toJson(),
    if (viewportRect != null) 'viewportRect': viewportRect!.toJson(),
    if (followingClientId != null) 'followingClientId': followingClientId,
    'updatedAtUtc': updatedAtUtc.toUtc().toIso8601String(),
  };

  factory CollabPresenceState.fromJson(Map<String, Object?> json) =>
      CollabPresenceState(
        clientId: json['clientId']! as String,
        userId: json['userId']! as String,
        displayName: json['displayName']! as String,
        colorHex: (json['colorHex'] as String?) ?? '#2563EB',
        role: CollabRole.fromName(json['role'] as String?),
        deviceKind: CollabDeviceKind.fromName(json['deviceKind'] as String?),
        cursor: json['cursor'] is Map
            ? CollabPoint.fromJson(
                (json['cursor']! as Map).map((k, v) => MapEntry('$k', v)),
              )
            : null,
        selectedElementIds: json['selectedElementIds'] is List
            ? (json['selectedElementIds']! as List)
                  .map((e) => e.toString())
                  .toList(growable: false)
            : const <String>[],
        dragPreviewBounds: json['dragPreviewBounds'] is Map
            ? CollabRect.fromJson(
                (json['dragPreviewBounds']! as Map).map(
                  (k, v) => MapEntry('$k', v),
                ),
              )
            : null,
        viewportRect: json['viewportRect'] is Map
            ? CollabRect.fromJson(
                (json['viewportRect']! as Map).map((k, v) => MapEntry('$k', v)),
              )
            : null,
        followingClientId: json['followingClientId'] as String?,
        updatedAtUtc: DateTime.parse(json['updatedAtUtc']! as String).toUtc(),
      );
}

/// Throttles ephemeral presence broadcasts to avoid flooding transports during
/// rapid pointer drags, while guaranteeing the latest state is always flushed.
final class PresenceThrottler {
  PresenceThrottler({
    this.minInterval = const Duration(milliseconds: 50),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final Duration minInterval;
  final DateTime Function() _clock;

  DateTime? _lastSent;
  CollabPresenceState? _pending;
  Timer? _timer;
  void Function(CollabPresenceState state)? _onEmit;

  int emittedCount = 0;
  int droppedCount = 0;

  void submit(
    CollabPresenceState state,
    void Function(CollabPresenceState state) onEmit,
  ) {
    _onEmit = onEmit;
    final now = _clock();
    final last = _lastSent;
    if (last == null || now.difference(last) >= minInterval) {
      _timer?.cancel();
      _timer = null;
      _pending = null;
      _lastSent = now;
      emittedCount++;
      onEmit(state);
      return;
    }

    if (_pending != null) {
      droppedCount++;
    }
    _pending = state;
    final remaining = minInterval - now.difference(last);
    _timer ??= Timer(remaining, () {
      _timer = null;
      final next = _pending;
      final cb = _onEmit;
      _pending = null;
      if (next != null && cb != null) {
        _lastSent = _clock();
        emittedCount++;
        cb(next);
      }
    });
  }

  void dispose() {
    _timer?.cancel();
    _timer = null;
    _pending = null;
    _onEmit = null;
  }
}
