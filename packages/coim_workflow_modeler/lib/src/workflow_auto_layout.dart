import 'dart:collection';
import 'dart:math' as math;

import 'package:coim_workflow_core/coim_workflow_core.dart';

final class WorkflowAutoLayout {
  const WorkflowAutoLayout();

  void layout(WorkflowDocument doc) {
    final inDeg = <String, int>{for (final n in doc.nodes) n.id: 0};
    final adj = <String, List<String>>{for (final n in doc.nodes) n.id: []};
    for (final e in doc.edges) {
      if (adj.containsKey(e.sourceNodeId) && inDeg.containsKey(e.targetNodeId)) {
        adj[e.sourceNodeId]!.add(e.targetNodeId);
        inDeg[e.targetNodeId] = (inDeg[e.targetNodeId] ?? 0) + 1;
      }
    }
    final layer = <String, int>{for (final n in doc.nodes) n.id: 0};
    final q = Queue<String>.from(inDeg.entries.where((e) => e.value == 0).map((e) => e.key));
    final seen = <String>{};
    while (q.isNotEmpty) {
      final u = q.removeFirst();
      if (!seen.add(u)) continue;
      for (final v in adj[u] ?? const <String>[]) {
        layer[v] = math.max(layer[v] ?? 0, (layer[u] ?? 0) + 1);
        inDeg[v] = (inDeg[v] ?? 1) - 1;
        if (inDeg[v]! <= 0) q.add(v);
      }
    }
    final byLayer = <int, List<WorkflowNode>>{};
    for (final n in doc.nodes) {
      byLayer.putIfAbsent(layer[n.id] ?? 0, () => []).add(n);
    }
    for (final entry in byLayer.entries) {
      for (var i = 0; i < entry.value.length; i++) {
        entry.value[i]
          ..x = 60.0 + entry.key * 256.0
          ..y = 80.0 + i * 136.0;
      }
    }
  }
}
