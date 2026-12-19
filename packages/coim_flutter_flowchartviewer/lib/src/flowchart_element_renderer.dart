import 'dart:math' as math;

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_flowchart_core/coim_flowchart_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'flowchart_theme.dart';

final class FlowchartElementRenderer extends DiagramElementRenderer {
  const FlowchartElementRenderer({required this.fcTheme, this.catalog});

  final FlowchartThemeData fcTheme;
  final FlowchartNodeCatalog? catalog;

  @override
  int get priority => 1000;

  @override
  bool canRender(DiagramElement element) => element.type.startsWith('fc:');

  @override
  void paintShape(Canvas canvas, DiagramShape shape, DiagramPaintContext context) {
    final r = Rect.fromLTWH(shape.x, shape.y, shape.width, shape.height);
    final bo = shape.businessObject;
    final defaultStroke = Paint()
      ..color = fcTheme.strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    if (bo is FlowchartSwimlane) {
      canvas.drawRect(r, Paint()..color = fcTheme.laneFill.withValues(alpha: 0.72));
      canvas.drawRect(r, defaultStroke);
      canvas.drawLine(Offset(r.left + 28, r.top), Offset(r.left + 28, r.bottom), defaultStroke);
      _text(
        canvas,
        bo.name,
        Rect.fromLTWH(r.left + 34, r.top + 6, math.max(8, r.width - 44), 20),
        align: TextAlign.left,
        bold: true,
      );
      return;
    }
    if (bo is FlowchartGroup) {
      final rr = RRect.fromRectAndRadius(r, const Radius.circular(10));
      canvas.drawRRect(rr, Paint()..color = fcTheme.laneFill.withValues(alpha: 0.42));
      _drawDashedPath(canvas, Path()..addRRect(rr), defaultStroke);
      _text(
        canvas,
        bo.name,
        Rect.fromLTWH(r.left + 10, r.top + 4, math.max(8, r.width - 20), 18),
        align: TextAlign.left,
        bold: true,
      );
      return;
    }
    if (bo is! FlowchartNode) return;

    final customDef = bo.customTypeKey == null
        ? null
        : catalog?.get(bo.customTypeKey!);
    final overrideFill =
        parseHexColor(bo.fillHex) ??
        parseHexColor(shape.metadata['fillHex'] as String?) ??
        parseHexColor(customDef?.defaultFillHex) ??
        parseHexColor(shape.metadata['defaultFillHex'] as String?);
    final overrideStroke =
        parseHexColor(bo.strokeHex) ??
        parseHexColor(shape.metadata['strokeHex'] as String?) ??
        parseHexColor(customDef?.defaultStrokeHex) ??
        parseHexColor(shape.metadata['defaultStrokeHex'] as String?);

    final fillColor =
        overrideFill ??
        switch (bo.kind) {
          FlowchartNodeKind.terminator => fcTheme.terminatorFill,
          FlowchartNodeKind.decision => fcTheme.decisionFill,
          _ => fcTheme.nodeFill,
        };
    final strokeColor = overrideStroke ?? fcTheme.strokeColor;
    final fillPaint = Paint()..color = fillColor;
    final stroke = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = bo.kind == FlowchartNodeKind.custom ? 2.0 : 1.5;

    switch (bo.kind) {
      case FlowchartNodeKind.terminator:
        final rr = RRect.fromRectAndRadius(r, Radius.circular(r.height / 2));
        canvas.drawRRect(rr, fillPaint);
        canvas.drawRRect(rr, stroke);
      case FlowchartNodeKind.decision:
        final p = Path()
          ..moveTo(r.center.dx, r.top)
          ..lineTo(r.right, r.center.dy)
          ..lineTo(r.center.dx, r.bottom)
          ..lineTo(r.left, r.center.dy)
          ..close();
        canvas.drawPath(p, fillPaint);
        canvas.drawPath(p, stroke);
      case FlowchartNodeKind.subprocess:
        canvas.drawRect(r, fillPaint);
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
        canvas.drawPath(p, fillPaint);
        canvas.drawPath(p, stroke);
      case FlowchartNodeKind.document:
        final p = _documentPath(r);
        canvas.drawPath(p, fillPaint);
        canvas.drawPath(p, stroke);
      case FlowchartNodeKind.multiDocument:
        final back = _documentPath(r.shift(const Offset(5, -5)));
        canvas.drawPath(back, fillPaint);
        canvas.drawPath(back, stroke);
        final front = _documentPath(r);
        canvas.drawPath(front, fillPaint);
        canvas.drawPath(front, stroke);
      case FlowchartNodeKind.database:
        final topOval = Rect.fromLTWH(r.left, r.top, r.width, 16);
        final botOval = Rect.fromLTWH(r.left, r.bottom - 16, r.width, 16);
        canvas.drawRect(
          Rect.fromLTWH(r.left, r.top + 8, r.width, math.max(0, r.height - 16)),
          fillPaint,
        );
        canvas.drawOval(botOval, fillPaint);
        canvas.drawOval(botOval, stroke);
        canvas.drawOval(topOval, fillPaint);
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
        canvas.drawPath(p, fillPaint);
        canvas.drawPath(p, stroke);
      case FlowchartNodeKind.onPageConnector:
        canvas.drawOval(r, fillPaint);
        canvas.drawOval(r, stroke);
      case FlowchartNodeKind.offPageConnector:
        final p = Path()
          ..moveTo(r.left, r.top)
          ..lineTo(r.right, r.top)
          ..lineTo(r.right, r.bottom - 14)
          ..lineTo(r.center.dx, r.bottom)
          ..lineTo(r.left, r.bottom - 14)
          ..close();
        canvas.drawPath(p, fillPaint);
        canvas.drawPath(p, stroke);
      case FlowchartNodeKind.delay:
        final rad = r.height / 2;
        final p = Path()
          ..moveTo(r.left, r.top)
          ..lineTo(r.right - rad, r.top)
          ..arcToPoint(Offset(r.right - rad, r.bottom), radius: Radius.circular(rad))
          ..lineTo(r.left, r.bottom)
          ..close();
        canvas.drawPath(p, fillPaint);
        canvas.drawPath(p, stroke);
      case FlowchartNodeKind.manualOperation:
        const sk = 12.0;
        final p = Path()
          ..moveTo(r.left, r.top)
          ..lineTo(r.right, r.top)
          ..lineTo(r.right - sk, r.bottom)
          ..lineTo(r.left + sk, r.bottom)
          ..close();
        canvas.drawPath(p, fillPaint);
        canvas.drawPath(p, stroke);
      case FlowchartNodeKind.manualInput:
        final p = Path()
          ..moveTo(r.left, r.top + 12)
          ..lineTo(r.right, r.top)
          ..lineTo(r.right, r.bottom)
          ..lineTo(r.left, r.bottom)
          ..close();
        canvas.drawPath(p, fillPaint);
        canvas.drawPath(p, stroke);
      case FlowchartNodeKind.display:
        final tip = math.min(20.0, r.width * 0.18);
        final rad = r.height / 2;
        final p = Path()
          ..moveTo(r.left + tip, r.top)
          ..lineTo(r.right - rad, r.top)
          ..arcToPoint(Offset(r.right - rad, r.bottom), radius: Radius.circular(rad))
          ..lineTo(r.left + tip, r.bottom)
          ..lineTo(r.left, r.center.dy)
          ..close();
        canvas.drawPath(p, fillPaint);
        canvas.drawPath(p, stroke);
      case FlowchartNodeKind.process:
        final rr = RRect.fromRectAndRadius(r, const Radius.circular(6));
        canvas.drawRRect(rr, fillPaint);
        canvas.drawRRect(rr, stroke);
      case FlowchartNodeKind.custom:
        final rr = RRect.fromRectAndRadius(r, const Radius.circular(8));
        canvas.drawRRect(rr, fillPaint);
        canvas.drawRRect(rr, stroke);
    }

    final textColor = overrideFill != null
        ? (fillColor.computeLuminance() < 0.42
              ? const Color(0xFFF8FAFC)
              : const Color(0xFF0F172A))
        : fcTheme.textColor;
    _text(canvas, bo.label, r.deflate(10), color: textColor);
  }

  @override
  void paintConnection(
    Canvas canvas,
    DiagramConnection connection,
    DiagramPaintContext context,
  ) {
    final wps = connection.waypoints;
    if (wps.length < 2) return;

    final bo = connection.businessObject;
    final routing = bo is FlowchartEdge
        ? bo.routing
        : FlowchartRoutingStyle.values.firstWhere(
            (r) => r.name == connection.metadata['routing'],
            orElse: () => FlowchartRoutingStyle.orthogonal,
          );
    final lineStyle = bo is FlowchartEdge
        ? bo.lineStyle
        : FlowchartEdgeStyle.values.firstWhere(
            (s) => s.name == connection.metadata['lineStyle'],
            orElse: () => FlowchartEdgeStyle.solid,
          );

    final path = Path();
    final Offset arrowFrom;
    final Offset arrowTo = Offset(wps.last.x, wps.last.y);
    final Offset labelMid;

    if (routing == FlowchartRoutingStyle.curved) {
      final p0 = Offset(wps.first.x, wps.first.y);
      final cp1 = _readPoint(connection.metadata['curveCp1']);
      final cp2 = _readPoint(connection.metadata['curveCp2']);
      final Offset c1;
      final Offset c2;
      if (cp1 != null && cp2 != null) {
        c1 = cp1;
        c2 = cp2;
      } else {
        final dy = math.max(40.0, (arrowTo.dy - p0.dy).abs() * 0.5);
        c1 = Offset(p0.dx, p0.dy + (arrowTo.dy >= p0.dy ? dy : -dy));
        c2 = Offset(arrowTo.dx, arrowTo.dy + (arrowTo.dy >= p0.dy ? -dy : dy));
      }
      path
        ..moveTo(p0.dx, p0.dy)
        ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, arrowTo.dx, arrowTo.dy);
      arrowFrom = (arrowTo - c2).distance > 0.01 ? c2 : p0;
      labelMid = Offset(
        0.125 * p0.dx + 0.375 * c1.dx + 0.375 * c2.dx + 0.125 * arrowTo.dx,
        0.125 * p0.dy + 0.375 * c1.dy + 0.375 * c2.dy + 0.125 * arrowTo.dy,
      );
    } else {
      path.moveTo(wps.first.x, wps.first.y);
      for (final p in wps.skip(1)) {
        path.lineTo(p.x, p.y);
      }
      arrowFrom = Offset(wps[wps.length - 2].x, wps[wps.length - 2].y);
      final midIdx = (wps.length - 1) ~/ 2;
      labelMid = Offset(
        (wps[midIdx].x + wps[midIdx + 1].x) / 2,
        (wps[midIdx].y + wps[midIdx + 1].y) / 2,
      );
    }

    final paint = Paint()
      ..color = fcTheme.strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = lineStyle == FlowchartEdgeStyle.thick ? 2.6 : 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (lineStyle == FlowchartEdgeStyle.dotted) {
      _drawDashedPath(canvas, path, paint, dash: 6, gap: 4);
    } else {
      canvas.drawPath(path, paint);
    }

    final ang = math.atan2(arrowTo.dy - arrowFrom.dy, arrowTo.dx - arrowFrom.dx);
    const arrowLen = 9.5;
    final tri = Path()
      ..moveTo(arrowTo.dx, arrowTo.dy)
      ..lineTo(
        arrowTo.dx - arrowLen * math.cos(ang - 0.45),
        arrowTo.dy - arrowLen * math.sin(ang - 0.45),
      )
      ..lineTo(
        arrowTo.dx - arrowLen * math.cos(ang + 0.45),
        arrowTo.dy - arrowLen * math.sin(ang + 0.45),
      )
      ..close();
    canvas.drawPath(tri, Paint()..color = fcTheme.strokeColor);

    final label = (connection.metadata['name'] as String?) ??
        (bo is FlowchartEdge ? (bo.label.isNotEmpty ? bo.label : (bo.condition ?? '')) : '');
    if (label.isNotEmpty) {
      final pillW = math.max(30.0, math.min(140.0, label.length * 6.5 + 14));
      final pillRect = Rect.fromCenter(center: labelMid, width: pillW, height: 18);
      final pillRr = RRect.fromRectAndRadius(pillRect, const Radius.circular(4));
      canvas.drawRRect(
        pillRr,
        Paint()..color = fcTheme.diagramTheme.backgroundColor.withValues(alpha: 0.94),
      );
      canvas.drawRRect(
        pillRr,
        Paint()
          ..color = fcTheme.strokeColor.withValues(alpha: 0.3)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.75,
      );
      _text(canvas, label, pillRect.deflate(2), fontSize: 10);
    }
  }

  static Path _documentPath(Rect r) => Path()
    ..moveTo(r.left, r.top)
    ..lineTo(r.right, r.top)
    ..lineTo(r.right, r.bottom - 10)
    ..quadraticBezierTo(r.left + r.width * 0.75, r.bottom - 22, r.center.dx, r.bottom - 10)
    ..quadraticBezierTo(r.left + r.width * 0.25, r.bottom + 4, r.left, r.bottom - 10)
    ..close();

  static Offset? _readPoint(Object? raw) {
    if (raw is Map) {
      final x = raw['x'];
      final y = raw['y'];
      if (x is num && y is num) {
        return Offset(x.toDouble(), y.toDouble());
      }
    }
    return null;
  }

  static void _drawDashedPath(
    Canvas canvas,
    Path source,
    Paint paint, {
    double dash = 6,
    double gap = 4,
  }) {
    for (final metric in source.computeMetrics()) {
      var dist = 0.0;
      while (dist < metric.length) {
        final next = math.min(dist + dash, metric.length);
        canvas.drawPath(metric.extractPath(dist, next), paint);
        dist += dash + gap;
      }
    }
  }

  /// Parses `#RGB`, `#RRGGBB`, or `#AARRGGBB` hex colors safely.
  static Color? parseHexColor(String? raw) {
    if (raw == null) return null;
    final clean = raw.trim().replaceFirst('#', '');
    if (clean.length == 3) {
      final expanded = clean.split('').map((c) => '$c$c').join();
      final val = int.tryParse('FF$expanded', radix: 16);
      return val == null ? null : Color(val);
    }
    if (clean.length == 6) {
      final val = int.tryParse('FF$clean', radix: 16);
      return val == null ? null : Color(val);
    }
    if (clean.length == 8) {
      final val = int.tryParse(clean, radix: 16);
      return val == null ? null : Color(val);
    }
    return null;
  }

  void _text(
    Canvas canvas,
    String text,
    Rect rect, {
    TextAlign align = TextAlign.center,
    bool bold = false,
    double fontSize = 11.5,
    Color? color,
  }) {
    if (text.isEmpty) return;
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color ?? fcTheme.textColor,
          fontSize: fontSize,
          fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
      textAlign: align,
      textDirection: TextDirection.ltr,
      maxLines: 3,
      ellipsis: '…',
    )..layout(maxWidth: math.max(8, rect.width));
    final dx = align == TextAlign.left
        ? rect.left
        : rect.left + (rect.width - tp.width) / 2;
    tp.paint(canvas, Offset(dx, rect.top + (rect.height - tp.height) / 2));
  }
}
