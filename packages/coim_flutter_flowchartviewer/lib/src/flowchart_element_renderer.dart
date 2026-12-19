import 'dart:math' as math;

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_flowchart_core/coim_flowchart_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'flowchart_theme.dart';

final class FlowchartElementRenderer extends DiagramElementRenderer {
  const FlowchartElementRenderer({required this.fcTheme});
  final FlowchartThemeData fcTheme;

  @override
  int get priority => 1000;

  @override
  bool canRender(DiagramElement element) => element.type.startsWith('fc:');

  @override
  void paintShape(Canvas canvas, DiagramShape shape, DiagramPaintContext context) {
    final r = Rect.fromLTWH(shape.x, shape.y, shape.width, shape.height);
    final bo = shape.businessObject;
    final stroke = Paint()
      ..color = fcTheme.strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    if (bo is FlowchartSwimlane) {
      canvas.drawRect(r, Paint()..color = fcTheme.laneFill.withValues(alpha: 0.7));
      canvas.drawRect(r, stroke);
      canvas.drawLine(Offset(r.left + 28, r.top), Offset(r.left + 28, r.bottom), stroke);
      _text(canvas, bo.name, Rect.fromLTWH(r.left + 34, r.top + 6, r.width - 44, 20), align: TextAlign.left, bold: true);
      return;
    }
    if (bo is FlowchartGroup) {
      final rr = RRect.fromRectAndRadius(r, const Radius.circular(10));
      canvas.drawRRect(rr, Paint()..color = fcTheme.laneFill.withValues(alpha: 0.4));
      canvas.drawRRect(rr, stroke);
      _text(canvas, bo.name, Rect.fromLTWH(r.left + 10, r.top + 4, r.width - 20, 18), align: TextAlign.left, bold: true);
      return;
    }
    if (bo is! FlowchartNode) return;

    switch (bo.kind) {
      case FlowchartNodeKind.terminator:
        final rr = RRect.fromRectAndRadius(r, Radius.circular(r.height / 2));
        canvas.drawRRect(rr, Paint()..color = fcTheme.terminatorFill);
        canvas.drawRRect(rr, stroke);
      case FlowchartNodeKind.decision:
        final p = Path()
          ..moveTo(r.center.dx, r.top)
          ..lineTo(r.right, r.center.dy)
          ..lineTo(r.center.dx, r.bottom)
          ..lineTo(r.left, r.center.dy)
          ..close();
        canvas.drawPath(p, Paint()..color = fcTheme.decisionFill);
        canvas.drawPath(p, stroke);
      case FlowchartNodeKind.subprocess:
        canvas.drawRect(r, Paint()..color = fcTheme.nodeFill);
        canvas.drawRect(r, stroke);
        canvas.drawLine(Offset(r.left + 10, r.top), Offset(r.left + 10, r.bottom), stroke);
        canvas.drawLine(Offset(r.right - 10, r.top), Offset(r.right - 10, r.bottom), stroke);
      case FlowchartNodeKind.io:
        const sk = 14.0;
        final p = Path()
          ..moveTo(r.left + sk, r.top)
          ..lineTo(r.right, r.top)
          ..lineTo(r.right - sk, r.bottom)
          ..lineTo(r.left, r.bottom)
          ..close();
        canvas.drawPath(p, Paint()..color = fcTheme.nodeFill);
        canvas.drawPath(p, stroke);
      case FlowchartNodeKind.document || FlowchartNodeKind.multiDocument:
        final p = Path()
          ..moveTo(r.left, r.top)
          ..lineTo(r.right, r.top)
          ..lineTo(r.right, r.bottom - 10)
          ..quadraticBezierTo(r.left + r.width * 0.75, r.bottom - 22, r.center.dx, r.bottom - 10)
          ..quadraticBezierTo(r.left + r.width * 0.25, r.bottom + 4, r.left, r.bottom - 10)
          ..close();
        canvas.drawPath(p, Paint()..color = fcTheme.nodeFill);
        canvas.drawPath(p, stroke);
      case FlowchartNodeKind.database:
        final topOval = Rect.fromLTWH(r.left, r.top, r.width, 16);
        final botOval = Rect.fromLTWH(r.left, r.bottom - 16, r.width, 16);
        canvas.drawRect(Rect.fromLTWH(r.left, r.top + 8, r.width, r.height - 16), Paint()..color = fcTheme.nodeFill);
        canvas.drawOval(botOval, Paint()..color = fcTheme.nodeFill);
        canvas.drawOval(botOval, stroke);
        canvas.drawOval(topOval, Paint()..color = fcTheme.nodeFill);
        canvas.drawOval(topOval, stroke);
        canvas.drawLine(Offset(r.left, r.top + 8), Offset(r.left, r.bottom - 8), stroke);
        canvas.drawLine(Offset(r.right, r.top + 8), Offset(r.right, r.bottom - 8), stroke);
      case FlowchartNodeKind.preparation:
        const cut = 14.0;
        final p = Path()
          ..moveTo(r.left + cut, r.top)
          ..lineTo(r.right - cut, r.top)
          ..lineTo(r.right, r.center.dy)
          ..lineTo(r.right - cut, r.bottom)
          ..lineTo(r.left + cut, r.bottom)
          ..lineTo(r.left, r.center.dy)
          ..close();
        canvas.drawPath(p, Paint()..color = fcTheme.nodeFill);
        canvas.drawPath(p, stroke);
      case FlowchartNodeKind.onPageConnector:
        canvas.drawOval(r, Paint()..color = fcTheme.nodeFill);
        canvas.drawOval(r, stroke);
      case FlowchartNodeKind.delay:
        final p = Path()
          ..moveTo(r.left, r.top)
          ..lineTo(r.center.dx, r.top)
          ..arcToPoint(Offset(r.center.dx, r.bottom), radius: Radius.circular(r.height / 2))
          ..lineTo(r.left, r.bottom)
          ..close();
        canvas.drawPath(p, Paint()..color = fcTheme.nodeFill);
        canvas.drawPath(p, stroke);
      case FlowchartNodeKind.manualOperation:
        const sk = 12.0;
        final p = Path()
          ..moveTo(r.left, r.top)
          ..lineTo(r.right, r.top)
          ..lineTo(r.right - sk, r.bottom)
          ..lineTo(r.left + sk, r.bottom)
          ..close();
        canvas.drawPath(p, Paint()..color = fcTheme.nodeFill);
        canvas.drawPath(p, stroke);
      default:
        final rr = RRect.fromRectAndRadius(r, const Radius.circular(6));
        canvas.drawRRect(rr, Paint()..color = fcTheme.nodeFill);
        canvas.drawRRect(rr, stroke);
    }
    _text(canvas, bo.label, r.deflate(10));
  }

  @override
  void paintConnection(Canvas canvas, DiagramConnection connection, DiagramPaintContext context) {
    final wps = connection.waypoints;
    if (wps.length < 2) return;
    final path = Path()..moveTo(wps.first.x, wps.first.y);
    for (final p in wps.skip(1)) {
      path.lineTo(p.x, p.y);
    }
    final paint = Paint()
      ..color = fcTheme.strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawPath(path, paint);
    final a = Offset(wps[wps.length - 2].x, wps[wps.length - 2].y);
    final b = Offset(wps.last.x, wps.last.y);
    final ang = math.atan2(b.dy - a.dy, b.dx - a.dx);
    final tri = Path()
      ..moveTo(b.dx, b.dy)
      ..lineTo(b.dx - 9 * math.cos(ang - 0.45), b.dy - 9 * math.sin(ang - 0.45))
      ..lineTo(b.dx - 9 * math.cos(ang + 0.45), b.dy - 9 * math.sin(ang + 0.45))
      ..close();
    canvas.drawPath(tri, Paint()..color = fcTheme.strokeColor);
    final label = (connection.metadata['name'] as String?) ?? '';
    if (label.isNotEmpty) {
      final mid = Offset((wps.first.x + wps.last.x) / 2, (wps.first.y + wps.last.y) / 2 - 10);
      _text(canvas, label, Rect.fromCenter(center: mid, width: 90, height: 18), fontSize: 10);
    }
  }

  void _text(Canvas canvas, String text, Rect rect, {TextAlign align = TextAlign.center, bool bold = false, double fontSize = 11.5}) {
    if (text.isEmpty) return;
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: fcTheme.textColor, fontSize: fontSize, fontWeight: bold ? FontWeight.w600 : FontWeight.w400),
      ),
      textAlign: align,
      textDirection: TextDirection.ltr,
      maxLines: 3,
      ellipsis: '…',
    )..layout(maxWidth: math.max(8, rect.width));
    final dx = align == TextAlign.left ? rect.left : rect.left + (rect.width - tp.width) / 2;
    tp.paint(canvas, Offset(dx, rect.top + (rect.height - tp.height) / 2));
  }
}
