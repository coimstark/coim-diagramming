import 'package:coim_cmmn_core/coim_cmmn_core.dart';

/// Deterministic layout arranging stages, nested plan items, case file items,
/// and enclosing `casePlanModel` bounds cleanly without overlap.
final class CmmnAutoLayout {
  const CmmnAutoLayout();

  void layout(CmmnDefinitions defs) {
    final cp = defs.primaryCase.casePlanModel;
    var cursorX = 80.0;
    const baseY = 100.0;

    final topLevel = cp.planItems.where((p) => p.parentStageId == null).toList();
    var maxBottom = 380.0;
    for (final p in topLevel) {
      if (p.kind == CmmnPlanItemKind.stage) {
        final children = cp.planItems.where((c) => c.parentStageId == p.id).toList();
        var cx = cursorX + 24;
        for (final ch in children) {
          final w = ch.kind == CmmnPlanItemKind.eventListener ? 44.0 : 140.0;
          final h = switch (ch.kind) {
            CmmnPlanItemKind.milestone => 48.0,
            CmmnPlanItemKind.eventListener => 44.0,
            _ => 80.0,
          };
          ch.bounds = CmmnBounds(x: cx, y: baseY + 54, width: w, height: h);
          cx += w + 36;
        }
        final stageW = (children.isEmpty ? 280.0 : cx - cursorX + 12).clamp(260.0, 960.0);
        p.bounds = CmmnBounds(x: cursorX, y: baseY, width: stageW, height: 184);
        cursorX += stageW + 52;
        if (baseY + 184 > maxBottom) maxBottom = baseY + 184;
      } else {
        final w = p.kind == CmmnPlanItemKind.eventListener ? 44.0 : 140.0;
        final h = switch (p.kind) {
          CmmnPlanItemKind.milestone => 48.0,
          CmmnPlanItemKind.eventListener => 44.0,
          _ => 80.0,
        };
        p.bounds = CmmnBounds(x: cursorX, y: baseY + 48, width: w, height: h);
        cursorX += w + 52;
      }
    }

    var fx = 80.0;
    for (final f in cp.caseFileItems) {
      f.bounds = CmmnBounds(x: fx, y: maxBottom + 36, width: 92, height: 64);
      fx += 124;
    }
    final cpWidth = (cursorX < 740 ? 740.0 : cursorX + 20);
    final cpHeight = (cp.caseFileItems.isEmpty ? maxBottom + 56 : maxBottom + 132) - 40;
    cp.bounds = CmmnBounds(x: 40, y: 40, width: cpWidth, height: cpHeight);
  }
}
