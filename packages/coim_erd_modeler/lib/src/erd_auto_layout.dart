import 'dart:math' as math;

import 'package:coim_erd_core/coim_erd_core.dart';

/// Deterministic schema-clustered layered layout for [ErdSchemaDocument].
///
/// Groups tables by schema namespace, orders referenced (parent) tables before
/// dependent (child) tables using BFS topological layering while handling
/// cycles and disconnected components cleanly, and recomputes column-anchored
/// Crow's Foot waypoints.
class ErdAutoLayout {
  const ErdAutoLayout();

  void layout(
    ErdSchemaDocument doc, {
    double columnGap = 90.0,
    double rowGap = 48.0,
    double schemaPadding = 36.0,
  }) {
    if (doc.tables.isEmpty) return;

    // Cluster tables by schema namespace (deterministic sort)
    final clusters = <String, List<ErdTable>>{};
    for (final t in doc.tables) {
      final key = (t.schema ?? '').trim();
      clusters.putIfAbsent(key, () => <ErdTable>[]).add(t);
    }
    final schemaKeys = clusters.keys.toList()..sort();

    // Remove auto-generated schema groups; preserve manual color/custom groups
    doc.groups.removeWhere((g) => g.id.startsWith('__schema_group_'));

    var clusterOriginY = 60.0;
    for (final schemaKey in schemaKeys) {
      final tables = clusters[schemaKey]!
        ..sort((a, b) => a.name.compareTo(b.name));
      final tableIds = tables.map((t) => t.id).toSet();

      // Build parent -> child adjacency inside this cluster
      final inDegree = <String, int>{for (final t in tables) t.id: 0};
      final dependents = <String, List<String>>{
        for (final t in tables) t.id: <String>[],
      };
      for (final rel in doc.relationships) {
        if (rel.isSelfReferencing) continue;
        if (!tableIds.contains(rel.sourceTableId) ||
            !tableIds.contains(rel.targetTableId)) {
          continue;
        }
        dependents[rel.targetTableId]!.add(rel.sourceTableId);
        inDegree[rel.sourceTableId] = (inDegree[rel.sourceTableId] ?? 0) + 1;
      }

      // Layer assignment via Kahn BFS with cycle fallback
      final layerOf = <String, int>{};
      final queue = tables
          .where((t) => (inDegree[t.id] ?? 0) == 0)
          .map((t) => t.id)
          .toList();
      for (final id in queue) {
        layerOf[id] = 0;
      }
      var head = 0;
      while (head < queue.length) {
        final cur = queue[head++];
        final curLayer = layerOf[cur] ?? 0;
        for (final next in dependents[cur] ?? const <String>[]) {
          inDegree[next] = (inDegree[next] ?? 1) - 1;
          final nextLayer = math.max(layerOf[next] ?? 0, curLayer + 1);
          layerOf[next] = nextLayer;
          if (inDegree[next] == 0) {
            queue.add(next);
          }
        }
      }
      // Assign remaining tables (cycles) deterministically
      final maxLayer = layerOf.values.fold<int>(0, math.max);
      for (final t in tables) {
        layerOf.putIfAbsent(t.id, () => maxLayer > 0 ? maxLayer : 0);
      }

      // Organize into columns by layer (wrapping wide layers at 6 tables)
      final byLayer = <int, List<ErdTable>>{};
      for (final t in tables) {
        byLayer.putIfAbsent(layerOf[t.id] ?? 0, () => <ErdTable>[]).add(t);
      }
      final layers = byLayer.keys.toList()..sort();

      var cursorX = 60.0 + (schemaKey.isNotEmpty ? schemaPadding : 0.0);
      var clusterBottom = clusterOriginY;
      final startY =
          clusterOriginY + (schemaKey.isNotEmpty ? schemaPadding + 16 : 0.0);

      for (final layer in layers) {
        final colTables = byLayer[layer]!;
        var cursorY = startY;
        var maxW = ErdLayoutMetrics.minTableWidth;
        for (var i = 0; i < colTables.length; i++) {
          final t = colTables[i];
          final w = math.max(t.width, ErdLayoutMetrics.minTableWidth);
          final h = ErdLayoutMetrics.tableHeight(t);
          t
            ..x = cursorX
            ..y = cursorY
            ..width = w;
          maxW = math.max(maxW, w);
          cursorY += h + rowGap;
          clusterBottom = math.max(clusterBottom, cursorY);
          if ((i + 1) % 6 == 0 && i + 1 < colTables.length) {
            cursorX += maxW + columnGap;
            cursorY = startY;
            maxW = ErdLayoutMetrics.minTableWidth;
          }
        }
        cursorX += maxW + columnGap;
      }

      if (schemaKey.isNotEmpty) {
        doc.groups.add(
          ErdGroup(
            id: '__schema_group_$schemaKey',
            name: schemaKey,
            schema: schemaKey,
            x: 60.0,
            y: clusterOriginY,
            width: (cursorX - columnGap) - 60.0 + schemaPadding,
            height: (clusterBottom - rowGap) - clusterOriginY + schemaPadding,
            tableIds: tables.map((t) => t.id).toList(),
          ),
        );
      }

      clusterOriginY = clusterBottom + 60.0;
    }

    // Clear stale explicit waypoints so scene builder recomputes fresh orthogonal paths
    for (final rel in doc.relationships) {
      rel.waypoints.clear();
    }
  }
}
