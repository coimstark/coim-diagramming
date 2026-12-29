import 'dart:math' as math;

import '../geometry/geometry.dart';
import '../geometry/point.dart';
import '../geometry/rect.dart';
import '../model/diagram_element.dart';
import '../model/graph_traversal.dart';
import 'element_registry.dart';
import 'event_bus.dart';

/// Pure-Dart viewport / viewbox state of [DiagramCanvas].
final class DiagramViewbox {
  const DiagramViewbox({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.scale,
    required this.inner,
    required this.outer,
  });

  final double x;
  final double y;
  final double width;
  final double height;
  final double scale;
  final DiagramRect inner;
  final DiagramRect outer;

  DiagramRect get visibleRect => DiagramRect(x, y, width, height);

  DiagramViewbox copyWith({
    double? x,
    double? y,
    double? width,
    double? height,
    double? scale,
    DiagramRect? inner,
    DiagramRect? outer,
  }) {
    return DiagramViewbox(
      x: x ?? this.x,
      y: y ?? this.y,
      width: width ?? this.width,
      height: height ?? this.height,
      scale: scale ?? this.scale,
      inner: inner ?? this.inner,
      outer: outer ?? this.outer,
    );
  }
}

/// Pure-Dart diagram canvas managing root planes, element lifecycle, markers,
/// and viewport state (matching `diagram-js/lib/core/Canvas.js`).
final class DiagramCanvas {
  DiagramCanvas(this._eventBus, this._elementRegistry) {
    _eventBus.on('diagram.clear', (_) => clear(), priority: 100);
    _eventBus.on('element.updateId', (event) {
      final oldId = (event['oldId'] ?? event['previousId']) as String?;
      final element = event['element'] as DiagramElement?;
      final newId = event['newId'] as String? ?? element?.id;
      if (oldId != null && newId != null && oldId != newId) {
        final existing = _markers.remove(oldId);
        if (existing != null && existing.isNotEmpty) {
          _markers.putIfAbsent(newId, () => <String>{}).addAll(existing);
        }
      }
      return null;
    });
  }

  final EventBus _eventBus;
  final ElementRegistry _elementRegistry;

  final List<DiagramRoot> _roots = <DiagramRoot>[];
  DiagramRoot? _activeRoot;
  final Map<String, Set<String>> _markers = <String, Set<String>>{};

  double _scale = 1.0;
  double _scrollX = 0.0;
  double _scrollY = 0.0;
  double _viewportWidth = 1000.0;
  double _viewportHeight = 700.0;

  List<DiagramRoot> get rootElements => List<DiagramRoot>.unmodifiable(_roots);

  DiagramRoot? get rootElement {
    if (_activeRoot != null) return _activeRoot;
    if (_roots.isNotEmpty) return _roots.first;
    return null;
  }

  /// Finds the root plane containing [element], or `null` if detached.
  DiagramRoot? findRoot(DiagramElement? element) {
    var current = element;
    while (current != null) {
      if (current is DiagramRoot) return current;
      final p = current.parent;
      current = p is DiagramElement ? p as DiagramElement : null;
    }
    return null;
  }

  DiagramRoot addRootElement(DiagramRoot root, {bool activate = false}) {
    if (!_roots.contains(root)) {
      _roots.add(root);
      _elementRegistry.add(root);
      _eventBus.fire('root.added', <String, Object?>{'element': root});
    }
    if (activate || _activeRoot == null) {
      setRootElement(root);
    }
    return root;
  }

  DiagramRoot? removeRootElement(
    DiagramRoot root, {
    bool removeChildren = false,
  }) {
    if (!_roots.contains(root)) return null;
    if (removeChildren) {
      for (final child in List<DiagramElement>.of(root.children)) {
        if (child is DiagramConnection) {
          removeConnection(child);
        } else if (child is DiagramShape) {
          removeShape(child);
        }
      }
    }
    _roots.remove(root);
    _elementRegistry.remove(root);
    _markers.remove(root.id);
    _eventBus.fire('root.removed', <String, Object?>{'element': root});
    if (identical(_activeRoot, root)) {
      _activeRoot = _roots.isNotEmpty ? _roots.first : null;
      _eventBus.fire('root.set', <String, Object?>{'element': _activeRoot});
    }
    return root;
  }

  DiagramRoot setRootElement(DiagramRoot root) {
    if (!_roots.contains(root)) {
      addRootElement(root, activate: false);
    }
    if (!identical(_activeRoot, root)) {
      _activeRoot = root;
      _eventBus.fire('root.set', <String, Object?>{'element': root});
    }
    return root;
  }

  DiagramShape addShape(
    DiagramShape shape, [
    DiagramContainer? parent,
    int? parentIndex,
  ]) {
    final targetParent = parent ?? rootElement ?? _ensureDefaultRoot();
    shape.setParentAt(targetParent, parentIndex);
    _elementRegistry.add(shape);
    _eventBus.fire('shape.added', <String, Object?>{
      'element': shape,
      'parent': targetParent,
    });
    return shape;
  }

  DiagramShape removeShape(DiagramShape shape) {
    // Remove children bottom-up if any remain
    for (final child in List<DiagramElement>.of(shape.children)) {
      if (child is DiagramConnection) {
        removeConnection(child);
      } else if (child is DiagramShape) {
        removeShape(child);
      }
    }
    _eventBus.fire('shape.remove', <String, Object?>{'element': shape});
    shape.parent = null;
    _elementRegistry.remove(shape);
    _markers.remove(shape.id);
    _eventBus.fire('shape.removed', <String, Object?>{'element': shape});
    return shape;
  }

  DiagramConnection addConnection(
    DiagramConnection connection, [
    DiagramContainer? parent,
    int? parentIndex,
  ]) {
    final targetParent = parent ?? rootElement ?? _ensureDefaultRoot();
    connection.setParentAt(targetParent, parentIndex);
    _elementRegistry.add(connection);
    _eventBus.fire('connection.added', <String, Object?>{
      'element': connection,
      'parent': targetParent,
    });
    return connection;
  }

  DiagramConnection removeConnection(DiagramConnection connection) {
    _eventBus.fire('connection.remove', <String, Object?>{
      'element': connection,
    });
    connection.parent = null;
    _elementRegistry.remove(connection);
    _markers.remove(connection.id);
    _eventBus.fire('connection.removed', <String, Object?>{
      'element': connection,
    });
    return connection;
  }

  // Markers ////////////////////////////

  void addMarker(Object elementOrId, String marker) {
    final id = elementOrId is DiagramElement
        ? elementOrId.id
        : elementOrId.toString();
    final set = _markers.putIfAbsent(id, () => <String>{});
    if (set.add(marker)) {
      _eventBus.fire('element.marker.update', <String, Object?>{
        'element': _elementRegistry.get(id),
        'marker': marker,
        'add': true,
      });
    }
  }

  void removeMarker(Object elementOrId, String marker) {
    final id = elementOrId is DiagramElement
        ? elementOrId.id
        : elementOrId.toString();
    final set = _markers[id];
    if (set != null && set.remove(marker)) {
      if (set.isEmpty) _markers.remove(id);
      _eventBus.fire('element.marker.update', <String, Object?>{
        'element': _elementRegistry.get(id),
        'marker': marker,
        'add': false,
      });
    }
  }

  bool hasMarker(Object elementOrId, String marker) {
    final id = elementOrId is DiagramElement
        ? elementOrId.id
        : elementOrId.toString();
    return _markers[id]?.contains(marker) ?? false;
  }

  void toggleMarker(Object elementOrId, String marker) {
    if (hasMarker(elementOrId, marker)) {
      removeMarker(elementOrId, marker);
    } else {
      addMarker(elementOrId, marker);
    }
  }

  Set<String> getMarkers(Object elementOrId) {
    final id = elementOrId is DiagramElement
        ? elementOrId.id
        : elementOrId.toString();
    return Set<String>.unmodifiable(_markers[id] ?? const <String>{});
  }

  // Viewport ///////////////////////////

  void setViewportSize(double width, double height) {
    final nextW = math.max(1.0, width);
    final nextH = math.max(1.0, height);
    final resized = nextW != _viewportWidth || nextH != _viewportHeight;
    _viewportWidth = nextW;
    _viewportHeight = nextH;
    _emitViewboxChanged();
    if (resized) {
      _eventBus.fire('canvas.resized', <String, Object?>{
        'width': _viewportWidth,
        'height': _viewportHeight,
      });
    }
  }

  DiagramViewbox viewbox([DiagramViewbox? next]) {
    if (next != null) {
      _scale = next.scale.clamp(0.1, 10.0);
      _scrollX = -next.x * _scale;
      _scrollY = -next.y * _scale;
      _emitViewboxChanged();
    }
    return _computeViewbox();
  }

  double zoom([double? newScale, DiagramPoint? center]) {
    if (newScale == null) return _scale;
    final clamped = newScale.clamp(0.1, 10.0);
    if (center != null) {
      final oldScale = _scale;
      final diagramX = (center.x - _scrollX) / oldScale;
      final diagramY = (center.y - _scrollY) / oldScale;
      _scale = clamped;
      _scrollX = center.x - diagramX * _scale;
      _scrollY = center.y - diagramY * _scale;
    } else {
      _scale = clamped;
    }
    _emitViewboxChanged();
    return _scale;
  }

  DiagramPoint scroll({double? dx, double? dy, double? x, double? y}) {
    if (dx != null) _scrollX += dx;
    if (dy != null) _scrollY += dy;
    if (x != null) _scrollX = x;
    if (y != null) _scrollY = y;
    _emitViewboxChanged();
    return DiagramPoint(_scrollX, _scrollY);
  }

  void scrollToElement(
    Object elementOrElements, {
    double padding = 40,
    bool forceCenter = false,
  }) {
    final targets = elementOrElements is Iterable<DiagramElement>
        ? elementOrElements.toList(growable: false)
        : (elementOrElements is DiagramElement
              ? <DiagramElement>[elementOrElements]
              : const <DiagramElement>[]);
    if (targets.isEmpty) return;

    final targetRoot = findRoot(targets.first);
    if (targetRoot != null && !identical(targetRoot, rootElement)) {
      setRootElement(targetRoot);
    }

    final b = getBBox(targets.map((e) => e.bounds));
    if (!forceCenter) {
      final viewRect = _computeViewbox().visibleRect;
      final margin = padding / _scale;
      if (b.left >= viewRect.left + margin &&
          b.right <= viewRect.right - margin &&
          b.top >= viewRect.top + margin &&
          b.bottom <= viewRect.bottom - margin) {
        return;
      }
    }

    final center = b.exactMid;
    _scrollX = _viewportWidth / 2 - center.x * _scale;
    _scrollY = _viewportHeight / 2 - center.y * _scale;
    _emitViewboxChanged();
  }

  /// Fits the active root's content cleanly into the viewport.
  double zoomToFit({double padding = 40, double maxScale = 1.5}) {
    final inner = _computeInnerBounds();
    if (inner.width <= 0 || inner.height <= 0) {
      _scale = 1.0;
      _scrollX = 0;
      _scrollY = 0;
      _emitViewboxChanged();
      return _scale;
    }
    final availW = math.max(1.0, _viewportWidth - padding * 2);
    final availH = math.max(1.0, _viewportHeight - padding * 2);
    _scale = math.min(
      maxScale,
      math.min(availW / inner.width, availH / inner.height),
    );
    _scale = _scale.clamp(0.1, 10.0);
    final contentMid = inner.exactMid;
    _scrollX = _viewportWidth / 2 - contentMid.x * _scale;
    _scrollY = _viewportHeight / 2 - contentMid.y * _scale;
    _emitViewboxChanged();
    return _scale;
  }

  void clear() {
    for (final root in List<DiagramRoot>.of(_roots)) {
      removeRootElement(root, removeChildren: true);
    }
    _elementRegistry.clear();
    _markers.clear();
  }

  DiagramRoot _ensureDefaultRoot() {
    final root = DiagramRoot(id: '__implicitroot');
    return addRootElement(root, activate: true);
  }

  DiagramRect _computeInnerBounds() {
    final root = rootElement;
    if (root == null || root.children.isEmpty) return DiagramRect.zero;
    final elements = selfAndAllChildren(root.children);
    final rects = <DiagramRect>[];
    for (final el in elements) {
      if (!el.hidden) {
        final b = el.bounds;
        if (b.width > 0 || b.height > 0) {
          rects.add(b);
        }
      }
    }
    return getBBox(rects);
  }

  DiagramViewbox _computeViewbox() {
    final inner = _computeInnerBounds();
    return DiagramViewbox(
      x: -_scrollX / _scale,
      y: -_scrollY / _scale,
      width: _viewportWidth / _scale,
      height: _viewportHeight / _scale,
      scale: _scale,
      inner: inner,
      outer: DiagramRect(0, 0, _viewportWidth, _viewportHeight),
    );
  }

  void _emitViewboxChanged() {
    _eventBus.fire('canvas.viewbox.changed', <String, Object?>{
      'viewbox': _computeViewbox(),
    });
  }
}
