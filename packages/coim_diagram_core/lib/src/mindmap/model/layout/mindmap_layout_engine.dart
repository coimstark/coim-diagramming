import 'dart:math' as math;

import '../model/mindmap_model.dart';

/// Automatic layout engine supporting radial, balanced tree, left/right tree,
/// and org-chart arrangements without overlap while respecting `collapsed`.
final class MindMapLayoutEngine {
  const MindMapLayoutEngine();

  void layout(MindMapDocument doc) {
    final root = doc.root;
    root
      ..layoutWidth = math.max(176.0, root.title.length * 8.5 + 36)
      ..layoutHeight = 52
      ..layoutX = 0
      ..layoutY = 0;

    if (root.collapsed || root.children.isEmpty) return;

    switch (doc.layoutMode) {
      case MindMapLayoutMode.rightTree:
        _layoutSide(root.children, root.layoutWidth + 72, 0, dir: 1);
      case MindMapLayoutMode.leftTree:
        _layoutSide(root.children, -72, 0, dir: -1);
      case MindMapLayoutMode.balancedTree:
        final right = <MindMapTopic>[];
        final left = <MindMapTopic>[];
        for (var i = 0; i < root.children.length; i++) {
          root.children[i].branchColorIndex = i;
          (i.isEven ? right : left).add(root.children[i]);
        }
        _layoutSide(right, root.layoutWidth + 72, root.layoutHeight / 2, dir: 1);
        _layoutSide(left, -72, root.layoutHeight / 2, dir: -1);
      case MindMapLayoutMode.orgChart:
        _layoutOrg(root, 0, 0);
      case MindMapLayoutMode.radial:
        final n = root.children.length;
        for (var i = 0; i < n; i++) {
          final ch = root.children[i];
          ch.branchColorIndex = i;
          final angle = (2 * math.pi * i / n) - math.pi / 2;
          final dist = 230.0;
          final dir = math.cos(angle) >= 0 ? 1 : -1;
          ch
            ..layoutWidth = math.max(140.0, ch.title.length * 7.8 + 28)
            ..layoutHeight = 40
            ..layoutX = root.layoutWidth / 2 + math.cos(angle) * dist - (dir < 0 ? ch.layoutWidth : 0)
            ..layoutY = root.layoutHeight / 2 + math.sin(angle) * dist - ch.layoutHeight / 2;
          if (!ch.collapsed && ch.children.isNotEmpty) {
            _layoutSide(
              ch.children,
              dir > 0 ? ch.layoutX + ch.layoutWidth + 56 : ch.layoutX - 56,
              ch.layoutY + ch.layoutHeight / 2,
              dir: dir,
              colorIndex: i,
            );
          }
        }
    }
  }

  bool _hasBadges(MindMapTopic t) =>
      t.notes.isNotEmpty ||
      t.icons.isNotEmpty ||
      t.tags.isNotEmpty ||
      t.priority != null ||
      t.progress != null;

  double _subtreeHeight(MindMapTopic t) {
    final own = _hasBadges(t) ? 74.0 : 54.0;
    if (t.collapsed || t.children.isEmpty) return own;
    var sum = 0.0;
    for (final c in t.children) {
      sum += _subtreeHeight(c);
    }
    return math.max(own, sum);
  }

  void _layoutSide(
    List<MindMapTopic> nodes,
    double startX,
    double centerY, {
    required int dir,
    int? colorIndex,
  }) {
    if (nodes.isEmpty) return;
    final totalH = nodes.fold<double>(0, (s, n) => s + _subtreeHeight(n));
    var y = centerY - totalH / 2;
    for (var i = 0; i < nodes.length; i++) {
      final n = nodes[i];
      n.branchColorIndex = colorIndex ?? i;
      final h = _subtreeHeight(n);
      n
        ..layoutWidth = math.max(132.0, n.title.length * 7.6 + 28)
        ..layoutHeight = 38
        ..layoutX = dir > 0 ? startX : startX - n.layoutWidth
        ..layoutY = y + h / 2 - 19;
      if (!n.collapsed && n.children.isNotEmpty) {
        _layoutSide(
          n.children,
          dir > 0 ? n.layoutX + n.layoutWidth + 52 : n.layoutX - 52,
          n.layoutY + 19,
          dir: dir,
          colorIndex: n.branchColorIndex,
        );
      }
      y += h;
    }
  }

  double _subtreeWidth(MindMapTopic t) {
    final w = math.max(140.0, t.title.length * 7.6 + 28);
    if (t.collapsed || t.children.isEmpty) return w + 24;
    final sum = t.children.fold<double>(0, (s, c) => s + _subtreeWidth(c));
    return math.max(w + 24, sum);
  }

  void _layoutOrg(MindMapTopic node, double centerX, double y) {
    node
      ..layoutWidth = math.max(140.0, node.title.length * 7.6 + 28)
      ..layoutHeight = 40
      ..layoutX = centerX - node.layoutWidth / 2
      ..layoutY = y;
    if (node.collapsed || node.children.isEmpty) return;
    final totalW = node.children.fold<double>(0, (s, c) => s + _subtreeWidth(c));
    var x = centerX - totalW / 2;
    for (var i = 0; i < node.children.length; i++) {
      final c = node.children[i];
      c.branchColorIndex = i;
      final cw = _subtreeWidth(c);
      _layoutOrg(c, x + cw / 2, y + 96);
      x += cw;
    }
  }
}
