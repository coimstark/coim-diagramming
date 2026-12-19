import 'dart:collection';
import 'dart:math' as math;

import 'package:coim_flowchart_core/coim_flowchart_core.dart';

/// Layered topological TD/LR flowchart auto-layout.
final class FlowchartAutoLayout {
  const FlowchartAutoLayout();

  void layout(FlowchartDocument doc) {
    if (doc.nodes.isEmpty) return;
    final inDeg = <String, int>{for (final n in doc.nodes) n.id: 0};
    final out = <String, List<String>>{for (final n in doc.nodes) n.id: <String>[]};
    for (final e in doc.edges) {
      if (out.containsKey(e.sourceId) && inDeg.containsKey(e.targetId)) {
        out[e.sourceId]!.add(e.targetId);
        inDeg[e.targetId] = (inDeg[e.targetId] ?? 0) + 1;
      }
    }
    final layer = <String, int>{for (final n in doc.nodes) n.id: 0};
    final q = Queue<String>.from(inDeg.entries.where((e) => e.value == 0).map((e) => e.key));
    final seen = <String>{};
    while (q.isNotEmpty) {
      final u = q.removeFirst();
      if (!seen.add(u)) continue;
      for (final v in out[u] ?? const <String>[]) {
        layer[v] = math.max(layer[v] ?? 0, (layer[u] ?? 0) + 1);
        inDeg[v] = (inDeg[v] ?? 1) - 1;
        if (inDeg[v]! <= 0) q.add(v);
      }
    }
    final byLayer = <int, List<FlowchartNode>>{};
    for (final n in doc.nodes) {
      byLayer.putIfAbsent(layer[n.id] ?? 0, () => <FlowchartNode>[]).add(n);
    }
    final lr = doc.direction == FlowchartDirection.leftRight;
    for (final entry in byLayer.entries) {
      final l = entry.key;
      final group = entry.value;
      for (var i = 0; i < group.length; i++) {
        group[i]
          ..x = lr ? (64.0 + l * 212.0) : (64.0 + i * 204.0)
          ..y = lr ? (64.0 + i * 116.0) : (64.0 + l * 124.0);
      }
    }
    const pad = 28.0;
    const header = 32.0;
    for (final g in doc.groups) {
      final members = doc.nodes.where((n) => n.groupId == g.id).toList();
      if (members.isEmpty) continue;
      var minX = members.first.x;
      var minY = members.first.y;
      var maxX = members.first.x + members.first.width;
      var maxY = members.first.y + members.first.height;
      for (final n in members.skip(1)) {
        minX = math.min(minX, n.x);
        minY = math.min(minY, n.y);
        maxX = math.max(maxX, n.x + n.width);
        maxY = math.max(maxY, n.y + n.height);
      }
      g
        ..x = minX - pad
        ..y = minY - header
        ..width = (maxX - minX) + pad * 2
        ..height = (maxY - minY) + header + pad;
    }
  }
}
