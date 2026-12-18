import 'dart:math' as math;

import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../model/erd_model.dart';

/// Shared geometry constants ensuring pixel-exact alignment between pure-Dart
/// connection routing, SVG export, and Flutter Canvas rendering / column hit testing.
final class ErdLayoutMetrics {
  const ErdLayoutMetrics._();

  static const double headerHeight = 36.0;
  static const double columnRowHeight = 26.0;
  static const double footerPadding = 8.0;
  static const double minTableWidth = 220.0;
  static const double defaultTableWidth = 250.0;
  static const double selfLoopOffset = 46.0;

  /// Computes total vertical card height for [table].
  static double tableHeight(ErdTable table) {
    if (table.collapsed) return headerHeight;
    final rows = math.max(1, table.columns.length);
    return headerHeight + rows * columnRowHeight + footerPadding;
  }

  /// Computes diagram Y coordinate of the vertical center of [columnId] inside
  /// [tableShape]. Falls back to the card vertical midpoint when collapsed or
  /// unknown.
  static double columnAnchorY(
    DiagramShape tableShape,
    String? columnId, {
    ErdTable? table,
  }) {
    final resolvedTable =
        table ??
        (tableShape.businessObject is ErdTable
            ? tableShape.businessObject! as ErdTable
            : null);
    if (resolvedTable == null || resolvedTable.collapsed || columnId == null) {
      return tableShape.y + headerHeight / 2;
    }
    final idx = resolvedTable.columns.indexWhere((c) => c.id == columnId);
    if (idx < 0) return tableShape.y + tableShape.height / 2;
    return tableShape.y +
        headerHeight +
        idx * columnRowHeight +
        columnRowHeight / 2;
  }

  /// Computes orthogonal column-anchored waypoints connecting [srcShape] to
  /// [tgtShape], including a clean right-side loop for self-referencing edges.
  static List<DiagramPoint> computeRelationshipWaypoints({
    required DiagramShape srcShape,
    required DiagramShape tgtShape,
    required ErdRelationship rel,
    ErdTable? srcTable,
    ErdTable? tgtTable,
  }) {
    final srcCol = rel.sourceColumnIds.firstOrNull;
    final tgtCol = rel.targetColumnIds.firstOrNull;
    final srcY = columnAnchorY(srcShape, srcCol, table: srcTable);
    final tgtY = columnAnchorY(tgtShape, tgtCol, table: tgtTable);

    if (identical(srcShape, tgtShape) || srcShape.id == tgtShape.id) {
      final loopX = srcShape.bounds.right + selfLoopOffset;
      final endY = (tgtY - srcY).abs() < 12.0 ? srcY + 18.0 : tgtY;
      return <DiagramPoint>[
        DiagramPoint(srcShape.bounds.right, srcY),
        DiagramPoint(loopX, srcY),
        DiagramPoint(loopX, endY),
        DiagramPoint(srcShape.bounds.right, endY),
      ];
    }

    final srcCenterX = srcShape.bounds.exactMid.x;
    final tgtCenterX = tgtShape.bounds.exactMid.x;
    final gap = 24.0;

    if (srcShape.bounds.right + gap <= tgtShape.bounds.left) {
      final start = DiagramPoint(srcShape.bounds.right, srcY);
      final end = DiagramPoint(tgtShape.bounds.left, tgtY);
      final midX = (start.x + end.x) / 2;
      return (srcY - tgtY).abs() < 2
          ? <DiagramPoint>[start, end]
          : <DiagramPoint>[
              start,
              DiagramPoint(midX, srcY),
              DiagramPoint(midX, tgtY),
              end,
            ];
    }

    if (tgtShape.bounds.right + gap <= srcShape.bounds.left) {
      final start = DiagramPoint(srcShape.bounds.left, srcY);
      final end = DiagramPoint(tgtShape.bounds.right, tgtY);
      final midX = (start.x + end.x) / 2;
      return (srcY - tgtY).abs() < 2
          ? <DiagramPoint>[start, end]
          : <DiagramPoint>[
              start,
              DiagramPoint(midX, srcY),
              DiagramPoint(midX, tgtY),
              end,
            ];
    }

    // Vertically overlapping / stacked tables: exit on the closer outer side.
    final exitRight = srcCenterX <= tgtCenterX;
    final startX = exitRight ? srcShape.bounds.right : srcShape.bounds.left;
    final endX = exitRight ? tgtShape.bounds.right : tgtShape.bounds.left;
    final railX = exitRight
        ? math.max(srcShape.bounds.right, tgtShape.bounds.right) + 32.0
        : math.min(srcShape.bounds.left, tgtShape.bounds.left) - 32.0;
    return <DiagramPoint>[
      DiagramPoint(startX, srcY),
      DiagramPoint(railX, srcY),
      DiagramPoint(railX, tgtY),
      DiagramPoint(endX, tgtY),
    ];
  }
}
