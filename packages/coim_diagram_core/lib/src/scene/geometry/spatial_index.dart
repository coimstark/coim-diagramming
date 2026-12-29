import 'point.dart';
import 'rect.dart';

/// QuadTree-backed 2D spatial index supporting fast viewport culling and
/// hit-test queries over arbitrary diagram bounds.
final class SpatialIndex<T extends Object> {
  SpatialIndex({
    DiagramRect initialBounds = const DiagramRect(-10000, -10000, 20000, 20000),
    this.maxObjectsPerNode = 16,
    this.maxDepth = 10,
  }) : _root = _QuadNode<T>(initialBounds, 0);

  final int maxObjectsPerNode;
  final int maxDepth;

  _QuadNode<T> _root;
  final Map<T, DiagramRect> _itemBounds = <T, DiagramRect>{};
  final Set<T> _overflowItems = <T>{};

  int get length => _itemBounds.length;

  static bool _isFiniteRect(DiagramRect rect) =>
      rect.x.isFinite &&
      rect.y.isFinite &&
      rect.width.isFinite &&
      rect.height.isFinite;

  /// Inserts or updates [item] with [bounds].
  void insert(T item, DiagramRect bounds) {
    if (!_isFiniteRect(bounds)) return;
    if (_itemBounds.containsKey(item)) {
      update(item, bounds);
      return;
    }
    _itemBounds[item] = bounds;
    if (!_root.bounds.containsRect(bounds)) {
      _overflowItems.add(item);
      if (_overflowItems.length > 32) {
        _rebuildEnclosing(bounds);
      }
      return;
    }
    _insertIntoNode(_root, item, bounds);
  }

  /// Updates the indexed [bounds] of an existing [item].
  void update(T item, DiagramRect bounds) {
    remove(item);
    insert(item, bounds);
  }

  /// Removes [item] from the spatial index.
  bool remove(T item) {
    final oldBounds = _itemBounds.remove(item);
    if (oldBounds == null) return false;
    if (_overflowItems.remove(item)) return true;
    _removeFromNode(_root, item, oldBounds);
    return true;
  }

  /// Removes all entries from the spatial index.
  void clear() {
    _itemBounds.clear();
    _overflowItems.clear();
    _root = _QuadNode<T>(_root.bounds, 0);
  }

  /// Returns all items whose indexed bounds intersect [viewport].
  List<T> queryRect(DiagramRect viewport) {
    final results = <T>[];
    for (final item in _overflowItems) {
      final b = _itemBounds[item];
      if (b != null && b.intersects(viewport)) {
        results.add(item);
      }
    }
    _queryNode(_root, viewport, results);
    return results;
  }

  /// Returns all items whose indexed bounds contain [point] within [tolerance].
  List<T> queryPoint(DiagramPoint point, {double tolerance = 0}) {
    final rect = DiagramRect(
      point.x - tolerance,
      point.y - tolerance,
      tolerance * 2,
      tolerance * 2,
    );
    return queryRect(rect);
  }

  void _rebuildEnclosing(DiagramRect extraBounds) {
    var combined = _root.bounds.union(extraBounds);
    for (final b in _itemBounds.values) {
      combined = combined.union(b);
    }
    // Pad slightly so future nearby inserts fit inside root
    combined = combined.expand(1024);
    final newRoot = _QuadNode<T>(combined, 0);
    _overflowItems.clear();
    _root = newRoot;
    _itemBounds.forEach((item, bounds) {
      _insertIntoNode(_root, item, bounds);
    });
  }

  void _insertIntoNode(_QuadNode<T> node, T item, DiagramRect bounds) {
    if (node.children != null) {
      final childIdx = node.childIndexFor(bounds);
      if (childIdx != -1) {
        _insertIntoNode(node.children![childIdx], item, bounds);
        return;
      }
    }

    node.items.add(item);

    if (node.items.length > maxObjectsPerNode &&
        node.depth < maxDepth &&
        node.children == null) {
      node.split();
      final remaining = <T>[];
      for (final existing in node.items) {
        final b = _itemBounds[existing]!;
        final idx = node.childIndexFor(b);
        if (idx != -1) {
          _insertIntoNode(node.children![idx], existing, b);
        } else {
          remaining.add(existing);
        }
      }
      node.items
        ..clear()
        ..addAll(remaining);
    }
  }

  bool _removeFromNode(_QuadNode<T> node, T item, DiagramRect bounds) {
    if (node.items.remove(item)) return true;
    final children = node.children;
    if (children == null) return false;
    bool removed = false;
    final idx = node.childIndexFor(bounds);
    if (idx != -1) {
      removed = _removeFromNode(children[idx], item, bounds);
    } else {
      for (final c in children) {
        if (_removeFromNode(c, item, bounds)) {
          removed = true;
          break;
        }
      }
    }
    if (removed && node.children != null && _allChildrenEmpty(node.children!)) {
      node.children = null;
    }
    return removed;
  }

  bool _allChildrenEmpty(List<_QuadNode<T>> children) {
    for (final c in children) {
      if (c.items.isNotEmpty || c.children != null) return false;
    }
    return true;
  }

  void _queryNode(_QuadNode<T> node, DiagramRect viewport, List<T> out) {
    if (!node.bounds.intersects(viewport)) return;
    for (final item in node.items) {
      final b = _itemBounds[item];
      if (b != null && b.intersects(viewport)) {
        out.add(item);
      }
    }
    final children = node.children;
    if (children != null) {
      for (final child in children) {
        _queryNode(child, viewport, out);
      }
    }
  }
}

final class _QuadNode<T extends Object> {
  _QuadNode(this.bounds, this.depth);

  final DiagramRect bounds;
  final int depth;
  final List<T> items = <T>[];
  List<_QuadNode<T>>? children;

  void split() {
    final halfW = bounds.width / 2;
    final halfH = bounds.height / 2;
    final x = bounds.x;
    final y = bounds.y;
    children = <_QuadNode<T>>[
      _QuadNode<T>(DiagramRect(x + halfW, y, halfW, halfH), depth + 1),
      _QuadNode<T>(DiagramRect(x, y, halfW, halfH), depth + 1),
      _QuadNode<T>(DiagramRect(x, y + halfH, halfW, halfH), depth + 1),
      _QuadNode<T>(DiagramRect(x + halfW, y + halfH, halfW, halfH), depth + 1),
    ];
  }

  int childIndexFor(DiagramRect rect) {
    final midX = bounds.x + bounds.width / 2;
    final midY = bounds.y + bounds.height / 2;

    final fitsTop = rect.top >= bounds.top && rect.bottom <= midY;
    final fitsBottom = rect.top >= midY && rect.bottom <= bounds.bottom;
    final fitsLeft = rect.left >= bounds.left && rect.right <= midX;
    final fitsRight = rect.left >= midX && rect.right <= bounds.right;

    if (fitsTop) {
      if (fitsRight) return 0;
      if (fitsLeft) return 1;
    } else if (fitsBottom) {
      if (fitsLeft) return 2;
      if (fitsRight) return 3;
    }
    return -1;
  }
}
