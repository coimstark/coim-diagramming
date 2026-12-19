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
    if (doc.allowLoops) return false;
    final adj = <String, List<String>>{for (final n in doc.nodes) n.id: <String>[]};
    for (final e in doc.edges) {
      if (adj.containsKey(e.sourceNodeId) && adj.containsKey(e.targetNodeId)) {
        adj[e.sourceNodeId]!.add(e.targetNodeId);
      }
    }
    var index = 0;
    final indices = <String, int>{};
    final lowlink = <String, int>{};
    final onStack = <String>{};
    final stack = <String>[];
    var foundDisallowed = false;

    void strongConnect(String v) {
      indices[v] = index;
      lowlink[v] = index;
      index++;
      stack.add(v);
      onStack.add(v);

      for (final w in adj[v] ?? const <String>[]) {
        if (!indices.containsKey(w)) {
          strongConnect(w);
          final lw = lowlink[w]!;
          if (lw < lowlink[v]!) lowlink[v] = lw;
        } else if (onStack.contains(w)) {
          final iw = indices[w]!;
          if (iw < lowlink[v]!) lowlink[v] = iw;
        }
        if (foundDisallowed) return;
      }

      if (lowlink[v] == indices[v]) {
        final scc = <String>[];
        while (true) {
          final w = stack.removeLast();
          onStack.remove(w);
          scc.add(w);
          if (w == v) break;
        }
        final isSelfLoop = scc.length == 1 && (adj[v]?.contains(v) ?? false);
        if (scc.length > 1 || isSelfLoop) {
          final hasLoopNode = scc.any((id) {
            final node = doc.nodeById(id);
            return node != null && (catalog.get(node.definitionId)?.allowLoopBack ?? false);
          });
          if (!hasLoopNode) foundDisallowed = true;
        }
      }
    }

    for (final n in doc.nodes) {
      if (!indices.containsKey(n.id)) {
        strongConnect(n.id);
        if (foundDisallowed) return true;
      }
    }
    return false;
  }
}
