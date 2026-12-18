import '../core/canvas_model.dart';
import '../core/event_bus.dart';
import '../geometry/geometry.dart';
import '../selection/selection.dart';
import 'diagram_scheduler.dart';

/// Keeps selected elements visible across viewport resize events when they were
/// previously visible inside the canvas viewbox (matching
/// `diagram-js/lib/features/keep-selection-visible`).
class KeepSelectionVisible {
  KeepSelectionVisible({
    required EventBus eventBus,
    required this.canvas,
    required this.selection,
    required this.scheduler,
    this.debounceDuration = const Duration(milliseconds: 300),
    this.padding = 40.0,
    this.enabled = true,
  }) {
    eventBus.onMany(
      const <String>['selection.changed', 'canvas.viewbox.changed'],
      (_) {
        _scheduleVisibilityUpdate();
        return null;
      },
    );
    eventBus.on('canvas.resized', (_) {
      _onCanvasResized();
      return null;
    });
    eventBus.on('diagram.clear', (_) {
      _selectionWasVisible = false;
      return null;
    });
  }

  final DiagramCanvas canvas;
  final Selection selection;
  final DiagramScheduler scheduler;
  final Duration debounceDuration;
  final double padding;
  bool enabled;

  bool _selectionWasVisible = false;

  bool get selectionWasVisible => _selectionWasVisible;

  void _scheduleVisibilityUpdate() {
    if (!enabled) return;
    scheduler.schedule<void>(
      updateVisibilityState,
      id: 'keepSelectionVisible.update',
      delay: debounceDuration,
    );
  }

  /// Synchronously recomputes whether the current selection lies inside the
  /// canvas viewport.
  void updateVisibilityState() {
    final selected = selection.selectedElements;
    if (selected.isEmpty) {
      _selectionWasVisible = false;
      return;
    }
    final bbox = getBBox(selected.map((e) => e.bounds));
    final viewRect = canvas.viewbox().visibleRect;
    _selectionWasVisible = viewRect.intersects(bbox);
  }

  void _onCanvasResized() {
    if (!enabled || !_selectionWasVisible) return;
    final selected = selection.selectedElements;
    if (selected.isEmpty) return;

    final bbox = getBBox(selected.map((e) => e.bounds));
    final viewRect = canvas.viewbox().visibleRect;
    final fullyContained = bbox.left >= viewRect.left &&
        bbox.right <= viewRect.right &&
        bbox.top >= viewRect.top &&
        bbox.bottom <= viewRect.bottom;

    if (!fullyContained) {
      canvas.scrollToElement(selected, padding: padding, forceCenter: true);
      updateVisibilityState();
    }
  }
}
