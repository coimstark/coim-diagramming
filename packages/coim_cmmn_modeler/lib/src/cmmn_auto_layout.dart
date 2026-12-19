import 'package:coim_cmmn_core/coim_cmmn_core.dart';

/// Deterministic layout arranging stages, nested plan items, case file items,
/// and enclosing `casePlanModel` bounds cleanly without overlap.
final class CmmnAutoLayout {
  const CmmnAutoLayout();

  void layout(CmmnDefinitions defs) {
    final cp = defs.primaryCase.casePlanModel;

    double layoutItem(CmmnPlanItem p, double x, double y, Set<String> visiting) {
      if (!visiting.add(p.id)) return 0;
      if (p.kind == CmmnPlanItemKind.stage) {
        final children = cp.planItems.where((c) => c.parentStageId == p.id).toList();
        var cx = x + 24;
        var maxChildH = 80.0;
        for (final ch in children) {
          final cy = ch.kind == CmmnPlanItemKind.stage ? y + 40 : y + 54;
          final cw = layoutItem(ch, cx, cy, visiting);
          final chBounds = ch.bounds;
          if (chBounds != null && (chBounds.y + chBounds.height - (y + 40)) > maxChildH) {
            maxChildH = chBounds.y + chBounds.height - (y + 40);
          }
          cx += cw + 36;
        }
        final stageW = (children.isEmpty ? 280.0 : cx - x - 12).clamp(260.0, 1600.0);
        final stageH = children.isEmpty ? 184.0 : (maxChildH + 64).clamp(184.0, 1200.0);
        p.bounds = CmmnBounds(x: x, y: y, width: stageW, height: stageH);
        visiting.remove(p.id);
        return stageW;
      }
      final w = p.kind == CmmnPlanItemKind.eventListener ? 44.0 : 140.0;
      final h = switch (p.kind) {
        CmmnPlanItemKind.milestone => 48.0,
        CmmnPlanItemKind.eventListener => 44.0,
        _ => 80.0,
      };
      p.bounds = CmmnBounds(x: x, y: y, width: w, height: h);
      visiting.remove(p.id);
      return w;
    }

    var cursorX = 80.0;
    const baseY = 100.0;
    final topLevel = cp.planItems.where((p) => p.parentStageId == null).toList();
    var maxBottom = 380.0;
    final visiting = <String>{};
    for (final p in topLevel) {
      final y = p.kind == CmmnPlanItemKind.stage ? baseY : baseY + 48;
      final w = layoutItem(p, cursorX, y, visiting);
      final b = p.bounds;
      if (b != null && b.y + b.height > maxBottom) {
        maxBottom = b.y + b.height;
      }
      cursorX += w + 52;
    }

    var fx = 80.0;
    for (final f in cp.caseFileItems) {
      f.bounds = CmmnBounds(x: fx, y: maxBottom + 36, width: 92, height: 64);
      fx += 124;
    }
    // Clear cached criterion bounds and auto-routed waypoints so diamonds and
    // dashed sentry connectors snap cleanly to the new layout.
    for (final cr in cp.criteria) {
      cr.bounds = null;
    }
    for (final s in cp.sentries) {
      for (final op in s.onParts) {
        op.waypoints.clear();
      }
    }
    final cpWidth = (cursorX < 740 ? 740.0 : cursorX + 20);
    final cpHeight = (cp.caseFileItems.isEmpty ? maxBottom + 56 : maxBottom + 132) - 40;
    cp.bounds = CmmnBounds(x: 40, y: 40, width: cpWidth, height: cpHeight);
  }
}
