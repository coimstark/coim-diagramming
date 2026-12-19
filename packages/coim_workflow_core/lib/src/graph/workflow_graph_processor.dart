import 'dart:collection';

import '../model/workflow_model.dart';

/// Pure-Dart headless workflow graph analyzer (topological order, upstream,
/// downstream, and cycle detection).
final class WorkflowGraphProcessor {
  const WorkflowGraphProcessor();

  List<String> topologicalOrder(WorkflowDocument doc) {
    final inDeg = <String, int>{for (final n in doc.nodes) n.id: 0};
    final adj = <String, List<String>>{for (final n in doc.nodes) n.id: <String>[]};
    for (final e in doc.edges) {
      if (adj.containsKey(e.sourceNodeId) && inDeg.containsKey(e.targetNodeId)) {
        adj[e.sourceNodeId]!.add(e.targetNodeId);
        inDeg[e.targetNodeId] = (inDeg[e.targetNodeId] ?? 0) + 1;
      }
    }
    final q = Queue<String>.from(inDeg.entries.where((e) => e.value == 0).map((e) => e.key));
    final order = <String>[];
    while (q.isNotEmpty) {
      final u = q.removeFirst();
      order.add(u);
      for (final v in adj[u] ?? const <String>[]) {
        inDeg[v] = (inDeg[v] ?? 1) - 1;
        if (inDeg[v] == 0) q.add(v);
      }
    }
    return order;
  }

  Set<String> downstreamOf(WorkflowDocument doc, String nodeId) {
    final seen = <String>{};
    final q = Queue<String>()..add(nodeId);
    while (q.isNotEmpty) {
      final cur = q.removeFirst();
      for (final e in doc.edges.where((e) => e.sourceNodeId == cur)) {
        if (seen.add(e.targetNodeId)) q.add(e.targetNodeId);
      }
    }
    return seen;
  }

  Set<String> upstreamOf(WorkflowDocument doc, String nodeId) {
    final seen = <String>{};
    final q = Queue<String>()..add(nodeId);
    while (q.isNotEmpty) {
      final cur = q.removeFirst();
      for (final e in doc.edges.where((e) => e.targetNodeId == cur)) {
        if (seen.add(e.sourceNodeId)) q.add(e.sourceNodeId);
      }
    }
    return seen;
  }

  bool hasDisallowedCycle(WorkflowDocument doc, WorkflowNodeCatalog catalog) {
    final order = topologicalOrder(doc);
    if (order.length == doc.nodes.length) return false;
    final inCycle = doc.nodes.where((n) => !order.contains(n.id));
    return !inCycle.any((n) => catalog.get(n.definitionId)?.allowLoopBack ?? false);
  }
}
