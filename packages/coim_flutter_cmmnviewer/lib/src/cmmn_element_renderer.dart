import 'dart:math' as math;

import 'package:coim_cmmn_core/coim_cmmn_core.dart';
import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'cmmn_theme.dart';

/// Native Flutter Canvas renderer for OMG CMMN 1.1 notation.
final class CmmnElementRenderer extends DiagramElementRenderer {
  const CmmnElementRenderer({required this.cmmnTheme});
  final CmmnThemeData cmmnTheme;

  @override
  int get priority => 1000;

  @override
  bool canRender(DiagramElement element) => element.type.startsWith('cmmn:');

  @override
  void paintShape(
    Canvas canvas,
    DiagramShape shape,
    DiagramPaintContext context,
  ) {
    final rect = Rect.fromLTWH(shape.x, shape.y, shape.width, shape.height);
    final bo = shape.businessObject;
    final statusStroke = _statusColor(context.markers) ?? cmmnTheme.strokeColor;
    final strokeW = _statusColor(context.markers) != null ? 2.4 : 1.5;
    final strokePaint = Paint()
      ..color = statusStroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW;

    switch (bo) {
      case final CmmnCasePlanModel cp:
        // Folder tab header.
        final tab = Path()
          ..moveTo(rect.left, rect.top + 22)
          ..lineTo(rect.left, rect.top + 4)
          ..quadraticBezierTo(rect.left, rect.top, rect.left + 6, rect.top)
          ..lineTo(rect.left + math.min(200, rect.width * 0.48), rect.top)
          ..lineTo(rect.left + math.min(214, rect.width * 0.52), rect.top + 22)
          ..close();
        canvas.drawPath(tab, Paint()..color = cmmnTheme.casePlanFill);
        canvas.drawPath(tab, strokePaint);
        final body = Rect.fromLTWH(rect.left, rect.top + 22, rect.width, rect.height - 22);
        canvas.drawRect(body, Paint()..color = cmmnTheme.casePlanFill.withValues(alpha: 0.72));
        canvas.drawRect(body, strokePaint);
        _paintText(canvas, cp.name, Rect.fromLTWH(rect.left + 10, rect.top + 2, 188, 18), align: TextAlign.left, bold: true, fontSize: 11);

      case final CmmnPlanItem p when p.kind == CmmnPlanItemKind.stage:
        // Chamfered rectangle for CMMN stage.
        const ch = 12.0;
        final path = Path()
          ..moveTo(rect.left + ch, rect.top)
          ..lineTo(rect.right - ch, rect.top)
          ..lineTo(rect.right, rect.top + ch)
          ..lineTo(rect.right, rect.bottom - ch)
          ..lineTo(rect.right - ch, rect.bottom)
          ..lineTo(rect.left + ch, rect.bottom)
          ..lineTo(rect.left, rect.bottom - ch)
          ..lineTo(rect.left, rect.top + ch)
          ..close();
        canvas.drawPath(path, Paint()..color = cmmnTheme.stageFill.withValues(alpha: 0.92));
        _drawPath(canvas, path, strokePaint, dashed: p.isDiscretionary);
        _paintText(canvas, p.name, Rect.fromLTWH(rect.left + 14, rect.top + 6, rect.width - 28, 22), bold: true, fontSize: 11.5);
        final isCollapsed = shape.collapsed || p.collapsed;
        if (isCollapsed) {
          _paintCollapseBadge(canvas, rect, statusStroke);
        }
        _paintItemControls(canvas, rect, p, shiftRight: isCollapsed);

      case final CmmnPlanItem p when p.kind == CmmnPlanItemKind.task:
        final rr = RRect.fromRectAndRadius(rect, const Radius.circular(10));
        canvas.drawRRect(rr, Paint()..color = cmmnTheme.taskFill);
        if (p.isDiscretionary) {
          _drawPath(canvas, Path()..addRRect(rr), strokePaint, dashed: true);
        } else {
          canvas.drawRRect(rr, strokePaint);
        }
        _paintTaskGlyph(canvas, rect, p.taskKind);
        _paintText(canvas, p.name, rect.deflate(10));
        _paintItemControls(canvas, rect, p);

      case final CmmnPlanItem p when p.kind == CmmnPlanItemKind.milestone:
        final rr = RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2));
        canvas.drawRRect(rr, Paint()..color = cmmnTheme.milestoneFill);
        canvas.drawRRect(rr, strokePaint);
        _paintText(canvas, p.name, rect.deflate(10), fontSize: 11.5);
        _paintItemControls(canvas, rect, p);

      case final CmmnPlanItem p when p.kind == CmmnPlanItemKind.eventListener:
        final c = rect.center;
        final r = rect.shortestSide / 2;
        canvas.drawCircle(c, r, Paint()..color = cmmnTheme.stageFill);
        canvas.drawCircle(c, r, strokePaint);
        canvas.drawCircle(c, r - 4, Paint()..color = statusStroke..style = PaintingStyle.stroke..strokeWidth = 1.1);
        final sym = switch (p.eventListenerKind) {
          CmmnEventListenerKind.timer => '⏱',
          CmmnEventListenerKind.user => '◎',
          CmmnEventListenerKind.generic => '',
        };
        if (sym.isNotEmpty) {
          _paintText(canvas, sym, rect, fontSize: 13);
        }

      case final CmmnCriterion cr:
        final path = Path()
          ..moveTo(rect.center.dx, rect.top)
          ..lineTo(rect.right, rect.center.dy)
          ..lineTo(rect.center.dx, rect.bottom)
          ..lineTo(rect.left, rect.center.dy)
          ..close();
        canvas.drawPath(
          path,
          Paint()..color = cr.kind == CmmnCriterionKind.exit ? cmmnTheme.strokeColor : cmmnTheme.stageFill,
        );
        canvas.drawPath(path, strokePaint);

      case final CmmnCaseFileItem f:
        const fold = 14.0;
        final path = Path()
          ..moveTo(rect.left, rect.top)
          ..lineTo(rect.right - fold, rect.top)
          ..lineTo(rect.right, rect.top + fold)
          ..lineTo(rect.right, rect.bottom)
          ..lineTo(rect.left, rect.bottom)
          ..close();
        canvas.drawPath(path, Paint()..color = cmmnTheme.caseFileFill);
        canvas.drawPath(path, strokePaint);
        canvas.drawLine(
          Offset(rect.right - fold, rect.top),
          Offset(rect.right - fold, rect.top + fold),
          strokePaint,
        );
        canvas.drawLine(
          Offset(rect.right - fold, rect.top + fold),
          Offset(rect.right, rect.top + fold),
          strokePaint,
        );
        _paintText(canvas, f.name, rect.deflate(6), fontSize: 10.5);

      case final CmmnTextAnnotation a:
        final bracket = Path()
          ..moveTo(rect.left + 14, rect.top)
          ..lineTo(rect.left, rect.top)
          ..lineTo(rect.left, rect.bottom)
          ..lineTo(rect.left + 14, rect.bottom);
        canvas.drawPath(bracket, strokePaint);
        _paintText(canvas, a.text, rect.deflate(8), align: TextAlign.left, fontSize: 11);

      default:
        break;
    }
  }

  @override
  void paintConnection(
    Canvas canvas,
    DiagramConnection connection,
    DiagramPaintContext context,
  ) {
    final wps = connection.waypoints;
    if (wps.length < 2) return;
    final path = Path()..moveTo(wps.first.x, wps.first.y);
    for (final wp in wps.skip(1)) {
      path.lineTo(wp.x, wp.y);
    }
    final paint = Paint()
      ..color = cmmnTheme.strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    _drawPath(canvas, path, paint, dashed: true);
    final label = (connection.metadata['name'] as String?) ?? '';
    if (label.isNotEmpty) {
      final mid = Offset((wps.first.x + wps.last.x) / 2, (wps.first.y + wps.last.y) / 2 - 10);
      _paintText(canvas, label, Rect.fromCenter(center: mid, width: 90, height: 18), fontSize: 9.5);
    }
  }

  Color? _statusColor(Set<String> markers) {
    if (markers.contains('failed')) return const Color(0xFFDC2626);
    if (markers.contains('active')) return const Color(0xFF2563EB);
    if (markers.contains('completed')) return const Color(0xFF16A34A);
    if (markers.contains('enabled')) return const Color(0xFFF59E0B);
    if (markers.contains('suspended')) return const Color(0xFF9333EA);
    if (markers.contains('terminated')) return const Color(0xFF64748B);
    return null;
  }

  void _paintTaskGlyph(Canvas canvas, Rect rect, CmmnTaskKind kind) {
    if (kind == CmmnTaskKind.generic) return;
    final p = Paint()
      ..color = cmmnTheme.strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25;
    final ox = rect.left + 8.0;
    final oy = rect.top + 7.0;
    switch (kind) {
      case CmmnTaskKind.human:
        canvas.drawCircle(Offset(ox + 6, oy + 3.5), 3.0, p);
        canvas.drawArc(
          Rect.fromLTWH(ox + 1, oy + 7.5, 10, 8),
          3.14159,
          3.14159,
          false,
          p,
        );
      case CmmnTaskKind.process:
        final chevron = Path()
          ..moveTo(ox, oy + 1)
          ..lineTo(ox + 9, oy + 1)
          ..lineTo(ox + 13, oy + 6)
          ..lineTo(ox + 9, oy + 11)
          ..lineTo(ox, oy + 11)
          ..lineTo(ox + 3.5, oy + 6)
          ..close();
        canvas.drawPath(chevron, p);
      case CmmnTaskKind.decision:
        final box = Rect.fromLTWH(ox, oy + 1, 13, 10);
        canvas.drawRect(box, p);
        canvas.drawLine(Offset(ox, oy + 4.5), Offset(ox + 13, oy + 4.5), p);
        canvas.drawLine(Offset(ox + 4.5, oy + 4.5), Offset(ox + 4.5, oy + 11), p);
      case CmmnTaskKind.caseTask:
        final folder = Path()
          ..moveTo(ox, oy + 3)
          ..lineTo(ox + 4.5, oy + 3)
          ..lineTo(ox + 6, oy + 1)
          ..lineTo(ox + 10.5, oy + 1)
          ..lineTo(ox + 12, oy + 3)
          ..lineTo(ox + 13, oy + 3)
          ..lineTo(ox + 13, oy + 11)
          ..lineTo(ox, oy + 11)
          ..close();
        canvas.drawPath(folder, p);
      case CmmnTaskKind.generic:
        break;
    }
  }

  void _paintCollapseBadge(Canvas canvas, Rect rect, Color strokeColor) {
    final badgeRect = Rect.fromCenter(
      center: Offset(rect.center.dx, rect.bottom - 11),
      width: 14,
      height: 14,
    );
    final rr = RRect.fromRectAndRadius(badgeRect, const Radius.circular(2));
    canvas.drawRRect(rr, Paint()..color = cmmnTheme.stageFill);
    canvas.drawRRect(
      rr,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    final plusPaint = Paint()
      ..color = strokeColor
      ..strokeWidth = 1.3;
    final c = badgeRect.center;
    canvas.drawLine(Offset(c.dx - 4, c.dy), Offset(c.dx + 4, c.dy), plusPaint);
    canvas.drawLine(Offset(c.dx, c.dy - 4), Offset(c.dx, c.dy + 4), plusPaint);
  }

  void _paintItemControls(
    Canvas canvas,
    Rect rect,
    CmmnPlanItem p, {
    bool shiftRight = false,
  }) {
    final chars = <String>[
      if (p.itemControl.requiredRule) '!',
      if (p.itemControl.repetitionRule) '#',
      if (p.itemControl.manualActivationRule) '▷',
      if (p.itemControl.autoComplete) '■',
    ];
    if (chars.isEmpty) return;
    final targetRect = shiftRight
        ? Rect.fromLTWH(rect.center.dx + 12, rect.bottom - 18, math.max(10, rect.width / 2 - 22), 16)
        : Rect.fromLTWH(rect.left, rect.bottom - 18, rect.width, 16);
    _paintText(
      canvas,
      chars.join(' '),
      targetRect,
      align: shiftRight ? TextAlign.right : TextAlign.center,
      fontSize: 10,
      bold: true,
    );
  }

  void _drawPath(Canvas canvas, Path path, Paint paint, {required bool dashed}) {
    if (!dashed) {
      canvas.drawPath(path, paint);
      return;
    }
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        final end = math.min(d + 6, m.length);
        canvas.drawPath(m.extractPath(d, end), paint);
        d += 10;
      }
    }
  }

  void _paintText(
    Canvas canvas,
    String text,
    Rect rect, {
    TextAlign align = TextAlign.center,
    bool bold = false,
    double fontSize = 11.5,
  }) {
    if (text.isEmpty) return;
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: cmmnTheme.textColor,
          fontSize: fontSize,
          fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
      textAlign: align,
      textDirection: TextDirection.ltr,
      maxLines: 3,
      ellipsis: '…',
    )..layout(maxWidth: math.max(10, rect.width));
    final dx = align == TextAlign.left ? rect.left : rect.left + (rect.width - tp.width) / 2;
    final dy = rect.top + (rect.height - tp.height) / 2;
    tp.paint(canvas, Offset(dx, dy));
  }
}
