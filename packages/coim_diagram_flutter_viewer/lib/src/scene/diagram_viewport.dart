import 'dart:async';
import 'dart:math' as math;

import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

/// Bidirectional viewport controller mapping between diagram world coordinates
/// and screen logical pixels while staying synchronized with [DiagramCanvas].
class DiagramViewportController extends ChangeNotifier {
  DiagramViewportController({
    this.canvas,
    this.eventBus,
    this.minZoom = 0.1,
    this.maxZoom = 4.0,
    double? initialZoom,
    Offset? initialPan,
  }) : _zoom = (initialZoom ?? 1.0).clamp(minZoom, maxZoom),
       _pan = initialPan ?? Offset.zero {
    final c = canvas;
    if (c != null) {
      if (initialZoom != null || initialPan != null) {
        _pushToCanvas();
      } else {
        final vb = c.viewbox();
        _zoom = vb.scale.clamp(minZoom, maxZoom);
        _pan = Offset(-vb.x * _zoom, -vb.y * _zoom);
      }
    }
    _viewboxListener = eventBus?.on('canvas.viewbox.changed', (event) {
      if (_syncing) return null;
      final vb = event['viewbox'];
      if (vb is DiagramViewbox) {
        final nextZoom = vb.scale.clamp(minZoom, maxZoom);
        final nextPan = Offset(-vb.x * nextZoom, -vb.y * nextZoom);
        if (nextZoom != _zoom || nextPan != _pan) {
          _zoom = nextZoom;
          _pan = nextPan;
          notifyListeners();
        }
      }
      return null;
    });
  }

  final DiagramCanvas? canvas;
  final EventBus? eventBus;
  final double minZoom;
  final double maxZoom;

  VoidCallback? _viewboxListener;
  bool _syncing = false;
  bool _disposed = false;
  bool _pendingZoomToFit = false;
  double _pendingFitPadding = 40;
  double _pendingFitMaxScale = 1.5;

  Offset _pan;
  double _zoom;
  Size _viewportSize = Size.zero;

  Offset get pan => _pan;
  double get zoom => _zoom;
  Size get viewportSize => _viewportSize;

  DiagramRect get visibleDiagramRect {
    if (_viewportSize.isEmpty) {
      return const DiagramRect(0, 0, 1000, 700);
    }
    return screenRectToDiagram(Offset.zero & _viewportSize);
  }

  Offset diagramToScreen(DiagramPoint point) {
    return Offset(point.x * _zoom + _pan.dx, point.y * _zoom + _pan.dy);
  }

  DiagramPoint screenToDiagram(Offset screenPoint) {
    return DiagramPoint(
      (screenPoint.dx - _pan.dx) / _zoom,
      (screenPoint.dy - _pan.dy) / _zoom,
    );
  }

  Rect diagramRectToScreen(DiagramRect rect) {
    return Rect.fromLTWH(
      rect.x * _zoom + _pan.dx,
      rect.y * _zoom + _pan.dy,
      rect.width * _zoom,
      rect.height * _zoom,
    );
  }

  DiagramRect screenRectToDiagram(Rect rect) {
    return DiagramRect(
      (rect.left - _pan.dx) / _zoom,
      (rect.top - _pan.dy) / _zoom,
      rect.width / _zoom,
      rect.height / _zoom,
    );
  }

  void setViewportSize(Size size) {
    if (size == _viewportSize) return;
    _viewportSize = size;
    final c = canvas;
    if (c != null && !size.isEmpty) {
      _syncing = true;
      try {
        c.setViewportSize(size.width, size.height);
      } finally {
        _syncing = false;
      }
      if (_pendingZoomToFit) {
        _pendingZoomToFit = false;
        final pad = _pendingFitPadding;
        final maxScale = _pendingFitMaxScale;
        scheduleMicrotask(() {
          if (!_disposed && !_viewportSize.isEmpty) {
            zoomToFit(padding: pad, maxScale: maxScale);
          }
        });
        return;
      }
      // Pick up synchronous canvas.viewbox adjustments (e.g. KeepSelectionVisible)
      // triggered during canvas.resized without calling notifyListeners during build.
      final vb = c.viewbox();
      final nextZoom = vb.scale.clamp(minZoom, maxZoom);
      final nextPan = Offset(-vb.x * nextZoom, -vb.y * nextZoom);
      if (nextZoom != _zoom || nextPan != _pan) {
        _zoom = nextZoom;
        _pan = nextPan;
      }
      scheduleMicrotask(() {
        if (!_disposed) {
          notifyListeners();
        }
      });
    }
  }

  void panBy(Offset screenDelta) {
    if (screenDelta == Offset.zero) return;
    _pendingZoomToFit = false;
    _pan += screenDelta;
    _pushToCanvas();
    notifyListeners();
  }

  void setTransform({required Offset pan, required double zoom}) {
    _pendingZoomToFit = false;
    final nextZoom = zoom.clamp(minZoom, maxZoom);
    if (pan == _pan && nextZoom == _zoom) return;
    _pan = pan;
    _zoom = nextZoom;
    _pushToCanvas();
    notifyListeners();
  }

  void zoomAt(double nextZoom, Offset focalScreenPoint) {
    _pendingZoomToFit = false;
    final clamped = nextZoom.clamp(minZoom, maxZoom);
    if (clamped == _zoom) return;
    final diagramFocal = screenToDiagram(focalScreenPoint);
    _zoom = clamped;
    _pan = Offset(
      focalScreenPoint.dx - diagramFocal.x * _zoom,
      focalScreenPoint.dy - diagramFocal.y * _zoom,
    );
    _pushToCanvas();
    notifyListeners();
  }

  void zoomByFactor(double factor, [Offset? focalScreenPoint]) {
    final center =
        focalScreenPoint ??
        Offset(_viewportSize.width / 2, _viewportSize.height / 2);
    zoomAt(_zoom * factor, center);
  }

  void centerOn(DiagramPoint diagramPoint) {
    _pendingZoomToFit = false;
    if (_viewportSize.isEmpty) return;
    _pan = Offset(
      _viewportSize.width / 2 - diagramPoint.x * _zoom,
      _viewportSize.height / 2 - diagramPoint.y * _zoom,
    );
    _pushToCanvas();
    notifyListeners();
  }

  void scrollToElement(DiagramElement element) {
    centerOn(element.bounds.exactMid);
  }

  double zoomToFit({double padding = 40, double maxScale = 1.5}) {
    final c = canvas;
    if (_viewportSize.isEmpty) {
      _pendingZoomToFit = true;
      _pendingFitPadding = padding;
      _pendingFitMaxScale = maxScale;
    } else {
      _pendingZoomToFit = false;
    }
    if (c != null) {
      _syncing = true;
      try {
        if (!_viewportSize.isEmpty) {
          c.setViewportSize(_viewportSize.width, _viewportSize.height);
        }
        final fitted = c.zoomToFit(
          padding: padding,
          maxScale: math.min(maxScale, maxZoom),
        );
        final vb = c.viewbox();
        _zoom = fitted.clamp(minZoom, maxZoom);
        _pan = Offset(-vb.x * _zoom, -vb.y * _zoom);
      } finally {
        _syncing = false;
      }
      notifyListeners();
      return _zoom;
    }
    reset();
    return _zoom;
  }

  void reset() {
    _pendingZoomToFit = false;
    _zoom = 1.0.clamp(minZoom, maxZoom);
    _pan = Offset.zero;
    _pushToCanvas();
    notifyListeners();
  }

  void _pushToCanvas() {
    final c = canvas;
    if (c == null) return;
    _syncing = true;
    try {
      c.viewbox(
        DiagramViewbox(
          x: -_pan.dx / _zoom,
          y: -_pan.dy / _zoom,
          width: (_viewportSize.isEmpty ? 1000 : _viewportSize.width) / _zoom,
          height: (_viewportSize.isEmpty ? 700 : _viewportSize.height) / _zoom,
          scale: _zoom,
          inner: DiagramRect.zero,
          outer: DiagramRect.zero,
        ),
      );
    } finally {
      _syncing = false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _viewboxListener?.call();
    _viewboxListener = null;
    super.dispose();
  }
}
