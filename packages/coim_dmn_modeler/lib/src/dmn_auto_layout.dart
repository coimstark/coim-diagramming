import 'dart:math' as math;

import 'package:coim_dmn_core/coim_dmn_core.dart';

/// Topological bottom-up layered DRD auto-layout placing inputs at the bottom,
/// intermediate decisions above them, root decisions at the top, and
/// knowledge sources/BKMs alongside their consumers.
final class DmnAutoLayout {
  const DmnAutoLayout();

  void layout(
    DmnDefinitions defs, {
    double horizontalGap = 48,
    double verticalGap = 64,
    double originX = 80,
    double originY = 60,
  }) {
    final ids = <String>[
      for (final d in defs.decisions) d.id,
      for (final i in defs.inputData) i.id,
      for (final b in defs.businessKnowledgeModels) b.id,
      for (final k in defs.knowledgeSources) k.id,
    ];
    if (ids.isEmpty) return;

    // Depth = longest path from any root decision (top = 0, inputs deepest).
    final incoming = <String, List<String>>{}; // target -> sources
    final outgoing = <String, List<String>>{}; // source -> targets
    for (final r in defs.requirements) {
      if (r.kind == DmnRequirementKind.association) continue;
      incoming.putIfAbsent(r.targetId, () => <String>[]).add(r.sourceId);
      outgoing.putIfAbsent(r.sourceId, () => <String>[]).add(r.targetId);
    }

    final layer = <String, int>{};
    int depthFromRoot(String id, Set<String> visiting) {
      if (layer.containsKey(id)) return layer[id]!;
      if (!visiting.add(id)) return 0;
      final parents = outgoing[id] ?? const <String>[];
      var d = 0;
      if (parents.isNotEmpty) {
        for (final p in parents) {
          d = math.max(d, depthFromRoot(p, visiting) + 1);
        }
      }
      visiting.remove(id);
      layer[id] = d;
      return d;
    }

    for (final id in ids) {
      depthFromRoot(id, <String>{});
    }

    // Group by layer and keep inputs/BKMs at least one tier below decisions when unlinked.
    final maxDecLayer = defs.decisions.isEmpty
        ? 0
        : defs.decisions.map((d) => layer[d.id] ?? 0).reduce(math.max);
    for (final i in defs.inputData) {
      if ((outgoing[i.id] ?? const []).isEmpty) {
        layer[i.id] = maxDecLayer + 1;
      }
    }
    for (final b in defs.businessKnowledgeModels) {
      if ((outgoing[b.id] ?? const []).isEmpty) {
        layer[b.id] = maxDecLayer + 2;
      }
    }

    final rows = <int, List<String>>{};
    for (final id in ids) {
      rows.putIfAbsent(layer[id] ?? 0, () => <String>[]).add(id);
    }

    final sortedLayers = rows.keys.toList()..sort();
    var y = originY;
    for (final l in sortedLayers) {
      final rowIds = rows[l]!;
      var x = originX;
      var rowHeight = 0.0;
      for (final id in rowIds) {
        final cur = defs.boundsOf(id);
        final w = cur?.width ?? _defaultWidth(defs, id);
        final h = cur?.height ?? _defaultHeight(defs, id);
        defs.setBounds(id, DmnBounds(x: x, y: y, width: w, height: h));
        x += w + horizontalGap;
        rowHeight = math.max(rowHeight, h);
      }
      y += rowHeight + verticalGap;
    }

    // Center shorter rows relative to the widest row.
    final maxRight = ids
        .map((id) {
          final b = defs.boundsOf(id)!;
          return b.x + b.width;
        })
        .reduce(math.max);
    for (final l in sortedLayers) {
      final rowIds = rows[l]!;
      final rowRight = rowIds
          .map((id) {
            final b = defs.boundsOf(id)!;
            return b.x + b.width;
          })
          .reduce(math.max);
      final shift = (maxRight - rowRight) / 2;
      if (shift > 1) {
        for (final id in rowIds) {
          final b = defs.boundsOf(id)!;
          defs.setBounds(id, DmnBounds(x: b.x + shift, y: b.y, width: b.width, height: b.height));
        }
      }
    }

    // Place text annotations to the right of the main grid.
    var annY = originY;
    for (final a in defs.textAnnotations) {
      final w = a.bounds?.width ?? 140;
      final h = a.bounds?.height ?? 56;
      a.bounds = DmnBounds(x: maxRight + horizontalGap, y: annY, width: w, height: h);
      annY += h + 24;
    }

    // Route requirement edges cleanly center-bottom / center-top.
    for (final r in defs.requirements) {
      final s = defs.boundsOf(r.sourceId);
      final t = defs.boundsOf(r.targetId);
      if (s == null || t == null) continue;
      final sx = s.x + s.width / 2;
      final sy = s.y + s.height / 2;
      final tx = t.x + t.width / 2;
      final ty = t.y + t.height / 2;
      final midY = (sy + ty) / 2;
      r.waypoints
        ..clear()
        ..addAll(
          (sy - ty).abs() > 30
              ? <DmnWaypoint>[
                  DmnWaypoint(sx, sy > ty ? s.y : s.y + s.height),
                  DmnWaypoint(sx, midY),
                  DmnWaypoint(tx, midY),
                  DmnWaypoint(tx, sy > ty ? t.y + t.height : t.y),
                ]
              : <DmnWaypoint>[
                  DmnWaypoint(sx > tx ? s.x : s.x + s.width, sy),
                  DmnWaypoint(sx > tx ? t.x + t.width : t.x, ty),
                ],
        );
    }
  }

  double _defaultWidth(DmnDefinitions defs, String id) => switch (defs.elementById(id)) {
    DmnDecision() => 180,
    DmnInputData() => 140,
    DmnBusinessKnowledgeModel() => 150,
    DmnKnowledgeSource() => 120,
    _ => 160,
  };

  double _defaultHeight(DmnDefinitions defs, String id) => switch (defs.elementById(id)) {
    DmnDecision() => 80,
    DmnInputData() => 48,
    DmnBusinessKnowledgeModel() => 52,
    DmnKnowledgeSource() => 68,
    _ => 60,
  };
}
