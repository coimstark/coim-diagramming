import 'dart:math' as math;

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_erd_core/coim_erd_core.dart';
import 'package:flutter/rendering.dart';

import 'erd_theme.dart';

/// Native Flutter Crow's Foot [DiagramElementRenderer] for ERD tables, columns,
/// relationships, schema groups, and notes.
class ErdElementRenderer extends DiagramElementRenderer {
  const ErdElementRenderer({
    this.erdTheme,
    this.modelingMode = ErdModelingMode.physical,
    this.selectedColumnKey,
  });

  final ErdThemeData? erdTheme;
  final ErdModelingMode modelingMode;

  /// Optional `"<tableId>::<columnId>"` highlight for focused column inspection.
  final String? selectedColumnKey;

  @override
  int get priority => 1000;

  @override
  bool canRender(DiagramElement element) => element.type.startsWith('erd:');

  /// Resolves the [ErdColumn] under [diagramPoint] inside [tableShape], or
  /// `null` if the point lies in the header, padding, or outside the card.
  static ErdColumn? hitTestColumn(
    DiagramShape tableShape,
    DiagramPoint diagramPoint,
  ) {
    final bo = tableShape.businessObject;
    if (bo is! ErdTable || bo.collapsed) return null;
    if (!tableShape.bounds.containsPoint(diagramPoint)) return null;
    final relY = diagramPoint.y - tableShape.y - ErdLayoutMetrics.headerHeight;
    if (relY < 0) return null;
    final idx = (relY / ErdLayoutMetrics.columnRowHeight).floor();
    if (idx < 0 || idx >= bo.columns.length) return null;
    return bo.columns[idx];
  }

  @override
  void paintShape(
    Canvas canvas,
    DiagramShape shape,
    DiagramPaintContext context,
  ) {
    final theme = erdTheme ?? ErdThemeData.light();
    final bo = shape.businessObject;
    if (bo is ErdTable) {
      _paintTable(canvas, shape, bo, theme, context);
    } else if (bo is ErdGroup) {
      _paintGroup(canvas, shape, bo, theme);
    } else if (bo is ErdNote) {
      _paintNote(canvas, shape, bo, theme, context);
    } else {
      const DefaultDiagramRenderer().paintShape(canvas, shape, context);
    }
  }

  void _paintTable(
    Canvas canvas,
    DiagramShape shape,
    ErdTable table,
    ErdThemeData theme,
    DiagramPaintContext context,
  ) {
    final rect = Rect.fromLTWH(shape.x, shape.y, shape.width, shape.height);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(8));

    // Subtle elevation shadow
    canvas.drawRRect(
      rrect.shift(const Offset(0, 2)),
      Paint()
        ..color = const Color(0x14000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    // Card body
    canvas.drawRRect(rrect, Paint()..color = theme.cardFill);

    // Header band
    final headerColor = parseCssColor(table.colorHex) ?? theme.headerFill;
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawRect(
      Rect.fromLTWH(
        shape.x,
        shape.y,
        shape.width,
        ErdLayoutMetrics.headerHeight,
      ),
      Paint()..color = headerColor,
    );

    final title =
        (table.schema != null &&
            table.schema!.isNotEmpty &&
            modelingMode == ErdModelingMode.physical)
        ? '${table.schema}.${table.displayName(modelingMode)}'
        : table.displayName(modelingMode);
    DefaultDiagramRenderer.paintCenteredText(
      canvas: canvas,
      text: title,
      bounds: Rect.fromLTWH(
        shape.x + 10,
        shape.y,
        shape.width - 34,
        ErdLayoutMetrics.headerHeight,
      ),
      style: TextStyle(
        color: theme.headerTextColor,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
      cache: context.cache,
      cacheKey: '${table.id}::hdr::$title::${shape.width.round()}',
      textAlign: TextAlign.left,
    );

    // Collapse chevron indicator
    final cx = shape.x + shape.width - 16;
    final cy = shape.y + ErdLayoutMetrics.headerHeight / 2;
    final chev = Path();
    if (table.collapsed) {
      chev
        ..moveTo(cx - 3, cy - 4)
        ..lineTo(cx + 2, cy)
        ..lineTo(cx - 3, cy + 4);
    } else {
      chev
        ..moveTo(cx - 4, cy - 2)
        ..lineTo(cx, cy + 3)
        ..lineTo(cx + 4, cy - 2);
    }
    canvas.drawPath(
      chev,
      Paint()
        ..color = theme.headerTextColor.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );

    if (!table.collapsed && context.lod != DiagramLodLevel.overview) {
      final divPaint = Paint()
        ..color = theme.rowDividerColor
        ..strokeWidth = 1.0;

      for (var i = 0; i < table.columns.length; i++) {
        final col = table.columns[i];
        final rowTop =
            shape.y +
            ErdLayoutMetrics.headerHeight +
            i * ErdLayoutMetrics.columnRowHeight;
        final rowRect = Rect.fromLTWH(
          shape.x,
          rowTop,
          shape.width,
          ErdLayoutMetrics.columnRowHeight,
        );

        if (selectedColumnKey == '${table.id}::${col.id}') {
          canvas.drawRect(rowRect, Paint()..color = theme.selectedColumnFill);
        }
        if (i > 0) {
          canvas.drawLine(
            Offset(shape.x, rowTop),
            Offset(shape.x + shape.width, rowTop),
            divPaint,
          );
        }

        // Key chip
        final badge = col.isPrimaryKey
            ? 'PK'
            : (col.isForeignKey ? 'FK' : (col.isUnique ? 'UK' : null));
        if (badge != null) {
          final bColor = col.isPrimaryKey
              ? theme.pkBadgeColor
              : (col.isForeignKey ? theme.fkBadgeColor : theme.ukBadgeColor);
          final chipRect = RRect.fromRectAndRadius(
            Rect.fromLTWH(shape.x + 8, rowTop + 5, 22, 16),
            const Radius.circular(4),
          );
          canvas.drawRRect(
            chipRect,
            Paint()..color = bColor.withValues(alpha: 0.14),
          );
          DefaultDiagramRenderer.paintCenteredText(
            canvas: canvas,
            text: badge,
            bounds: chipRect.outerRect,
            style: TextStyle(
              color: bColor,
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
            ),
            cache: context.cache,
            cacheKey: '${col.id}::badge::$badge',
          );
        }

        final nameStr =
            '${col.displayName(modelingMode)}${col.isNullable ? '' : '*'}';
        final nameLeft = shape.x + 36;
        final typeWidth = math.min(92.0, shape.width * 0.36);
        final nameWidth = math.max(20.0, shape.width - 44 - typeWidth);

        DefaultDiagramRenderer.paintCenteredText(
          canvas: canvas,
          text: nameStr,
          bounds: Rect.fromLTWH(
            nameLeft,
            rowTop,
            nameWidth,
            ErdLayoutMetrics.columnRowHeight,
          ),
          style: TextStyle(
            color: theme.columnTextColor,
            fontSize: 11.5,
            fontWeight: col.isPrimaryKey ? FontWeight.w600 : FontWeight.w400,
          ),
          cache: context.cache,
          cacheKey: '${col.id}::name::$nameStr::${nameWidth.round()}',
          textAlign: TextAlign.left,
        );

        DefaultDiagramRenderer.paintCenteredText(
          canvas: canvas,
          text: col.dataType,
          bounds: Rect.fromLTWH(
            shape.x + shape.width - typeWidth - 8,
            rowTop,
            typeWidth,
            ErdLayoutMetrics.columnRowHeight,
          ),
          style: TextStyle(color: theme.typeTextColor, fontSize: 10.2),
          cache: context.cache,
          cacheKey: '${col.id}::type::${col.dataType}::${typeWidth.round()}',
          textAlign: TextAlign.right,
        );
      }
    }
    canvas.restore();

    // Card border
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = theme.cardBorder
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25,
    );
  }

  void _paintGroup(
    Canvas canvas,
    DiagramShape shape,
    ErdGroup group,
    ErdThemeData theme,
  ) {
    final rect = Rect.fromLTWH(shape.x, shape.y, shape.width, shape.height);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(10));
    final tint = parseCssColor(group.colorHex);
    canvas.drawRRect(
      rrect,
      Paint()..color = tint?.withValues(alpha: 0.14) ?? theme.groupFill,
    );
    final borderPath = Path()..addRRect(rrect);
    canvas.drawPath(
      buildDashedPath(borderPath, 6, 4),
      Paint()
        ..color = tint ?? theme.groupBorder
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    final labelPainter = TextPainter(
      text: TextSpan(
        text: group.name,
        style: TextStyle(
          color: theme.typeTextColor,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: math.max(20, shape.width - 24));
    labelPainter.paint(canvas, Offset(shape.x + 12, shape.y + 8));
  }

  void _paintNote(
    Canvas canvas,
    DiagramShape shape,
    ErdNote note,
    ErdThemeData theme,
    DiagramPaintContext context,
  ) {
    const fold = 14.0;
    final p = Path()
      ..moveTo(shape.x, shape.y)
      ..lineTo(shape.x + shape.width - fold, shape.y)
      ..lineTo(shape.x + shape.width, shape.y + fold)
      ..lineTo(shape.x + shape.width, shape.y + shape.height)
      ..lineTo(shape.x, shape.y + shape.height)
      ..close();
    canvas.drawPath(
      p,
      Paint()..color = parseCssColor(note.colorHex) ?? theme.noteFill,
    );
    canvas.drawPath(
      p,
      Paint()
        ..color = theme.noteBorder
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
    final foldCorner = Path()
      ..moveTo(shape.x + shape.width - fold, shape.y)
      ..lineTo(shape.x + shape.width - fold, shape.y + fold)
      ..lineTo(shape.x + shape.width, shape.y + fold);
    canvas.drawPath(
      foldCorner,
      Paint()
        ..color = theme.noteBorder
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    DefaultDiagramRenderer.paintCenteredText(
      canvas: canvas,
      text: note.text,
      bounds: Rect.fromLTWH(
        shape.x + 10,
        shape.y + 10,
        shape.width - 20,
        shape.height - 20,
      ),
      style: TextStyle(color: theme.noteTextColor, fontSize: 11.5),
      cache: context.cache,
      cacheKey: '${note.id}::note::${note.text}::${shape.width.round()}',
      textAlign: TextAlign.left,
      verticalAlignment: Alignment.topLeft,
    );
  }

  @override
  void paintConnection(
    Canvas canvas,
    DiagramConnection connection,
    DiagramPaintContext context,
  ) {
    final wps = connection.waypoints;
    if (wps.length < 2) return;
    final theme = erdTheme ?? ErdThemeData.light();
    final rel = connection.businessObject is ErdRelationship
        ? connection.businessObject! as ErdRelationship
        : null;
    final color = theme.relationshipColor;

    final path = Path()..moveTo(wps.first.x, wps.first.y);
    for (var i = 1; i < wps.length; i++) {
      path.lineTo(wps[i].x, wps[i].y);
    }
    final paintPath = (rel?.identifying ?? false)
        ? path
        : buildDashedPath(path, 6, 4);
    canvas.drawPath(
      paintPath,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round,
    );

    if (rel != null) {
      _paintCrowsFoot(
        canvas,
        Offset(wps[1].x, wps[1].y),
        Offset(wps[0].x, wps[0].y),
        rel.sourceCardinality,
        color,
        theme.cardFill,
      );
      _paintCrowsFoot(
        canvas,
        Offset(wps[wps.length - 2].x, wps[wps.length - 2].y),
        Offset(wps.last.x, wps.last.y),
        rel.targetCardinality,
        color,
        theme.cardFill,
      );
      if (rel.name != null &&
          rel.name!.isNotEmpty &&
          context.lod == DiagramLodLevel.detailed) {
        final mid = connection.mid;
        final tp = TextPainter(
          text: TextSpan(
            text: rel.name!,
            style: TextStyle(
              color: theme.typeTextColor,
              fontSize: 9.5,
              backgroundColor: theme.diagramTheme.backgroundColor.withValues(
                alpha: 0.85,
              ),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(mid.x - tp.width / 2, mid.y - tp.height - 4));
      }
    }
  }

  void _paintCrowsFoot(
    Canvas canvas,
    Offset from,
    Offset end,
    ErdCardinality cardinality,
    Color strokeColor,
    Color bgFill,
  ) {
    final delta = end - from;
    final len = delta.distance;
    if (len < 0.001) return;
    final u = delta / len;
    final perp = Offset(-u.dy, u.dx);
    final stroke = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    final fill = Paint()
      ..color = bgFill
      ..style = PaintingStyle.fill;

    switch (cardinality) {
      case ErdCardinality.exactlyOne:
        final b1 = end - u * 6;
        final b2 = end - u * 11;
        canvas.drawLine(b1 - perp * 6, b1 + perp * 6, stroke);
        canvas.drawLine(b2 - perp * 6, b2 + perp * 6, stroke);
      case ErdCardinality.zeroOrOne:
        final b = end - u * 6;
        final c = end - u * 14;
        canvas.drawLine(b - perp * 6, b + perp * 6, stroke);
        canvas.drawCircle(c, 4.0, fill);
        canvas.drawCircle(c, 4.0, stroke);
      case ErdCardinality.oneOrMany:
        final tip = end - u * 10;
        canvas.drawLine(tip, end - perp * 6, stroke);
        canvas.drawLine(tip, end + perp * 6, stroke);
        canvas.drawLine(tip - perp * 6, tip + perp * 6, stroke);
      case ErdCardinality.zeroOrMany:
        final tip = end - u * 10;
        final c = end - u * 15;
        canvas.drawLine(tip, end - perp * 6, stroke);
        canvas.drawLine(tip, end + perp * 6, stroke);
        canvas.drawCircle(c, 4.0, fill);
        canvas.drawCircle(c, 4.0, stroke);
    }
  }
}
