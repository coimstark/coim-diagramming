import 'dart:collection';

import 'package:flutter/painting.dart';

/// Level-of-detail tiers selected from current viewport zoom factor.
enum DiagramLodLevel {
  /// Coarse overview (`zoom < 0.35`): suppress secondary badges and dense labels.
  overview,

  /// Standard editing detail (`0.35 <= zoom < 1.2`).
  normal,

  /// Close-up detail (`zoom >= 1.2`).
  detailed,
}

DiagramLodLevel resolveDiagramLod(double zoom) {
  if (zoom < 0.35) return DiagramLodLevel.overview;
  if (zoom >= 1.2) return DiagramLodLevel.detailed;
  return DiagramLodLevel.normal;
}

/// Bounded LRU cache for compiled [Path] objects and laid-out [TextPainter]s.
///
/// Prevents unbounded memory growth and recomputation during pan/zoom animations.
class DiagramRenderCache {
  DiagramRenderCache({
    this.maxPaths = 2048,
    this.maxTextPainters = 2048,
  });

  final int maxPaths;
  final int maxTextPainters;

  final LinkedHashMap<String, Path> _paths = LinkedHashMap<String, Path>();
  final LinkedHashMap<String, TextPainter> _textPainters =
      LinkedHashMap<String, TextPainter>();

  int get pathCount => _paths.length;
  int get textPainterCount => _textPainters.length;

  Path getOrCreatePath(String key, Path Function() builder) {
    final existing = _paths.remove(key);
    if (existing != null) {
      _paths[key] = existing;
      return existing;
    }
    final created = builder();
    _paths[key] = created;
    while (_paths.length > maxPaths) {
      _paths.remove(_paths.keys.first);
    }
    return created;
  }

  TextPainter getOrCreateTextPainter(
    String key,
    TextPainter Function() builder,
  ) {
    final existing = _textPainters.remove(key);
    if (existing != null) {
      _textPainters[key] = existing;
      return existing;
    }
    final created = builder();
    _textPainters[key] = created;
    while (_textPainters.length > maxTextPainters) {
      final oldestKey = _textPainters.keys.first;
      final evicted = _textPainters.remove(oldestKey);
      evicted?.dispose();
    }
    return created;
  }

  void evictByPrefix(String prefix) {
    _paths.removeWhere((k, _) => k.startsWith(prefix));
    final tpKeys =
        _textPainters.keys.where((k) => k.startsWith(prefix)).toList();
    for (final k in tpKeys) {
      _textPainters.remove(k)?.dispose();
    }
  }

  void clear() {
    _paths.clear();
    for (final tp in _textPainters.values) {
      tp.dispose();
    }
    _textPainters.clear();
  }
}
