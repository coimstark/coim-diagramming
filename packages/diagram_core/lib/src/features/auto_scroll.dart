import 'dart:async';
import 'dart:math' as math;

import '../core/canvas_model.dart';
import '../core/event_bus.dart';
import '../geometry/point.dart';

/// Configuration options for edge auto-scrolling during active drag operations
/// (matching `diagram-js/lib/features/auto-scroll/AutoScroll.js`).
final class AutoScrollConfig {
  const AutoScrollConfig({
    this.thresholdIn = 24.0,
    this.thresholdOut = 0.0,
    this.step = 12.0,
    this.interval = const Duration(milliseconds: 16),
    this.enabled = true,
  });

  final double thresholdIn;
  final double thresholdOut;
  final double step;
  final Duration interval;
  final bool enabled;
}

/// Pure-Dart edge auto-scroll controller that smoothly scrolls [canvas] when
/// a dragged pointer approaches the viewport boundaries.
class AutoScrollController {
  AutoScrollController({
    required EventBus eventBus,
    required this.canvas,
    this.config = const AutoScrollConfig(),
    this.onScrollStep,
  }) {
    eventBus.onMany(
      const <String>['diagram.destroy', 'diagram.clear'],
      (_) => stopDrag(),
    );
  }

  final DiagramCanvas canvas;
  AutoScrollConfig config;

  /// Optional callback invoked on each auto-scroll tick (`dx`, `dy` in screen
  /// pixels). Defaults to `canvas.scroll(dx: dx, dy: dy)`.
  void Function(double dx, double dy)? onScrollStep;

  Timer? _timer;
  bool _dragging = false;
  double _dx = 0;
  double _dy = 0;

  bool get isScrolling => _timer != null;

  /// Marks the start of a pointer drag session.
  void startDrag() {
    _dragging = true;
  }

  /// Updates pointer proximity relative to the viewport `(width, height)`.
  void updatePointer(
    DiagramPoint localPosition,
    double viewportWidth,
    double viewportHeight,
  ) {
    if (!config.enabled || !_dragging || viewportWidth <= 0 || viewportHeight <= 0) {
      _stopTimer();
      return;
    }

    final delta = computeScrollDelta(
      localPosition,
      viewportWidth,
      viewportHeight,
    );
    _dx = delta.x;
    _dy = delta.y;

    if (_dx == 0 && _dy == 0) {
      _stopTimer();
      return;
    }

    _timer ??= Timer.periodic(config.interval, (_) => _tick());
  }

  /// Computes edge scroll step `(dx, dy)` in screen coordinates for [pos].
  DiagramPoint computeScrollDelta(
    DiagramPoint pos,
    double viewportWidth,
    double viewportHeight,
  ) {
    final tIn = config.thresholdIn;
    final tOut = config.thresholdOut;
    final step = config.step;

    var dx = 0.0;
    var dy = 0.0;

    if (pos.x < tIn && pos.x >= -tOut) {
      final ratio = ((tIn - pos.x) / math.max(1.0, tIn)).clamp(0.25, 1.0);
      dx = step * ratio;
    } else if (pos.x > viewportWidth - tIn && pos.x <= viewportWidth + tOut) {
      final ratio =
          ((pos.x - (viewportWidth - tIn)) / math.max(1.0, tIn)).clamp(0.25, 1.0);
      dx = -step * ratio;
    }

    if (pos.y < tIn && pos.y >= -tOut) {
      final ratio = ((tIn - pos.y) / math.max(1.0, tIn)).clamp(0.25, 1.0);
      dy = step * ratio;
    } else if (pos.y > viewportHeight - tIn &&
        pos.y <= viewportHeight + tOut) {
      final ratio =
          ((pos.y - (viewportHeight - tIn)) / math.max(1.0, tIn)).clamp(0.25, 1.0);
      dy = -step * ratio;
    }

    return DiagramPoint(dx, dy);
  }

  void _tick() {
    if (!_dragging || (_dx == 0 && _dy == 0)) {
      _stopTimer();
      return;
    }
    if (onScrollStep != null) {
      onScrollStep!(_dx, _dy);
    } else {
      canvas.scroll(dx: _dx, dy: _dy);
    }
  }

  /// Stops edge auto-scrolling and ends the drag session.
  void stopDrag() {
    _dragging = false;
    _dx = 0;
    _dy = 0;
    _stopTimer();
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }
}
