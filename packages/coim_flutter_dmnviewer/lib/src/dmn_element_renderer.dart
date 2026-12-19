import 'dart:math' as math;

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_dmn_core/coim_dmn_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'dmn_theme.dart';

/// Native Flutter Canvas renderer for OMG DMN 1.3 DRD elements.
final class DmnElementRenderer extends DiagramElementRenderer {
  const DmnElementRenderer({required this.dmnTheme});

  final DmnThemeData dmnTheme;

  @override
  int get priority => 1000;

  @override
  bool canRender(DiagramElement element) => element.type.startsWith('dmn:');

  @override
  void paintShape(
    Canvas canvas,
    DiagramShape shape,
    DiagramPaintContext context,
  ) {
    final b = shape.bounds;
    final rect = Rect.fromLTWH(b.x, b.y, b.width, b.height);
    final bo = shape.businessObject;
    final markers = context.markers;
    final strokeColor = markers.contains('error')
        ? const Color(0xFFDC2626)
        : (markers.contains('completed')
              ? const Color(0xFF16A34A)
              : (markers.contains('active')
                    ? dmnTheme.badgeColor
                    : dmnTheme.strokeColor));
    final strokeWidth = markers.contains('active') || markers.contains('completed')
        ? 2.4
        : 1.6;
    final strokePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    switch (bo) {
      case final DmnDecisionService ds:
        final rr = RRect.fromRectAndRadius(rect, const Radius.circular(12));
        canvas.drawRRect(
          rr,
          Paint()
            ..color = dmnTheme.serviceStroke.withValues(alpha: 0.05)
            ..style = PaintingStyle.fill,
        );
        canvas.drawRRect(
          rr,
          Paint()
            ..color = dmnTheme.serviceStroke
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
        final divY = (ds.dividerY ?? (b.y + b.height * 0.5))
            .clamp(b.y + 24.0, b.y + b.height - 24.0);
        canvas.drawLine(
          Offset(b.x, divY),
          Offset(b.x + b.width, divY),
          Paint()
            ..color = dmnTheme.serviceStroke
            ..strokeWidth = 1.5,
        );
        _drawLabel(
          canvas,
          ds.name,
          Rect.fromLTWH(b.x + 12, b.y + 6, b.width - 24, 20),
          align: TextAlign.left,
          weight: FontWeight.w600,
          size: 12,
        );

      case final DmnDecision dec:
        final rr = RRect.fromRectAndRadius(rect, const Radius.circular(6));
        canvas.drawRRect(rr, Paint()..color = dmnTheme.decisionFill);
        canvas.drawRRect(rr, strokePaint);
        _drawLogicGlyph(canvas, dec.decisionLogic, Offset(b.x + 8, b.y + 8));
        _drawLabel(
          canvas,
          dec.name,
          rect.deflate(14),
          weight: FontWeight.w600,
        );

      case final DmnInputData inp:
        final rr = RRect.fromRectAndRadius(
          rect,
          Radius.circular(b.height / 2),
        );
        canvas.drawRRect(rr, Paint()..color = dmnTheme.inputDataFill);
        canvas.drawRRect(rr, strokePaint);
        _drawLabel(canvas, inp.name, rect.deflate(12), size: 12);

      case final DmnBusinessKnowledgeModel bkm:
        const cut = 12.0;
        final path = Path()
          ..moveTo(b.x + cut, b.y)
          ..lineTo(b.x + b.width, b.y)
          ..lineTo(b.x + b.width, b.y + b.height - cut)
          ..lineTo(b.x + b.width - cut, b.y + b.height)
          ..lineTo(b.x, b.y + b.height)
          ..lineTo(b.x, b.y + cut)
          ..close();
        canvas.drawPath(path, Paint()..color = dmnTheme.bkmFill);
        canvas.drawPath(path, strokePaint);
        _drawLabel(canvas, bkm.name, rect.deflate(10), size: 12);

      case final DmnKnowledgeSource ks:
        final path = Path()
          ..moveTo(b.x, b.y)
          ..lineTo(b.x + b.width, b.y)
          ..lineTo(b.x + b.width, b.y + b.height - 8)
          ..quadraticBezierTo(
            b.x + b.width * 0.75,
            b.y + b.height + 4,
            b.x + b.width * 0.5,
            b.y + b.height - 8,
          )
          ..quadraticBezierTo(
            b.x + b.width * 0.25,
            b.y + b.height - 18,
            b.x,
            b.y + b.height - 8,
          )
          ..close();
        canvas.drawPath(path, Paint()..color = dmnTheme.knowledgeSourceFill);
        canvas.drawPath(path, strokePaint);
        _drawLabel(
          canvas,
          ks.name,
          Rect.fromLTWH(b.x + 8, b.y + 6, b.width - 16, b.height - 20),
          size: 12,
        );

      case final DmnTextAnnotation ann:
        final bracket = Path()
          ..moveTo(b.x + 12, b.y)
          ..lineTo(b.x, b.y)
          ..lineTo(b.x, b.y + b.height)
          ..lineTo(b.x + 12, b.y + b.height);
        canvas.drawPath(bracket, strokePaint);
        _drawLabel(
          canvas,
          ann.text,
          rect.deflate(8),
          align: TextAlign.left,
          size: 11,
        );

      default:
        break;
    }
  }

  void _drawLogicGlyph(Canvas canvas, DmnDecisionLogic? logic, Offset topLeft) {
    final p = Paint()
      ..color = dmnTheme.mutedTextColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    final box = Rect.fromLTWH(topLeft.dx, topLeft.dy, 14, 11);
    canvas.drawRect(box, p);
    if (logic is DmnDecisionTable) {
      canvas.drawLine(
        Offset(box.left, box.top + 4),
        Offset(box.right, box.top + 4),
        p,
      );
      canvas.drawLine(
        Offset(box.left + 6, box.top + 4),
        Offset(box.left + 6, box.bottom),
        p,
      );
    } else {
      canvas.drawLine(
        Offset(box.left + 2, box.top + 3.5),
        Offset(box.right - 2, box.top + 3.5),
        p,
      );
      canvas.drawLine(
        Offset(box.left + 2, box.top + 7.5),
        Offset(box.right - 5, box.top + 7.5),
        p,
      );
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
    final bo = connection.businessObject;
    final kind = bo is DmnRequirement ? bo.kind : DmnRequirementKind.information;
    final paint = Paint()
      ..color = dmnTheme.strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final path = Path()..moveTo(wps.first.x, wps.first.y);
    for (final wp in wps.skip(1)) {
      path.lineTo(wp.x, wp.y);
    }

    if (kind == DmnRequirementKind.information) {
      canvas.drawPath(path, paint);
    } else {
      _drawDashed(
        canvas,
        path,
        paint,
        dash: kind == DmnRequirementKind.association ? 3 : 6,
        gap: 4,
      );
    }

    final from = wps[wps.length - 2];
    final to = wps.last;
    final angle = math.atan2(to.y - from.y, to.x - from.x);
    if (kind == DmnRequirementKind.information) {
      _drawArrowhead(canvas, to, angle, filled: true);
    } else if (kind == DmnRequirementKind.knowledge) {
      _drawArrowhead(canvas, to, angle, filled: false);
    } else if (kind == DmnRequirementKind.authority) {
      canvas.drawCircle(
        Offset(to.x, to.y),
        4,
        Paint()..color = dmnTheme.strokeColor,
      );
    }
  }

  void _drawArrowhead(
    Canvas canvas,
    DiagramPoint tip,
    double angle, {
    required bool filled,
  }) {
    const len = 10.0;
    const spread = 0.48;
    final p1 = Offset(
      tip.x - len * math.cos(angle - spread),
      tip.y - len * math.sin(angle - spread),
    );
    final p2 = Offset(
      tip.x - len * math.cos(angle + spread),
      tip.y - len * math.sin(angle + spread),
    );
    final path = Path()
      ..moveTo(p1.dx, p1.dy)
      ..lineTo(tip.x, tip.y)
      ..lineTo(p2.dx, p2.dy);
    if (filled) {
      path.close();
      canvas.drawPath(path, Paint()..color = dmnTheme.strokeColor);
    } else {
      canvas.drawPath(
        path,
        Paint()
          ..color = dmnTheme.strokeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }
  }

  void _drawDashed(
    Canvas canvas,
    Path source,
    Paint paint, {
    required double dash,
    required double gap,
  }) {
    for (final metric in source.computeMetrics()) {
      var dist = 0.0;
      while (dist < metric.length) {
        final end = math.min(dist + dash, metric.length);
        canvas.drawPath(metric.extractPath(dist, end), paint);
        dist += dash + gap;
      }
    }
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Rect rect, {
    TextAlign align = TextAlign.center,
    FontWeight weight = FontWeight.w500,
    double size = 13,
  }) {
    if (text.trim().isEmpty) return;
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: dmnTheme.textColor,
          fontSize: size,
          fontWeight: weight,
        ),
      ),
      textAlign: align,
      textDirection: TextDirection.ltr,
      maxLines: 3,
      ellipsis: '…',
    )..layout(maxWidth: rect.width);
    final dy = align == TextAlign.left
        ? rect.top
        : rect.top + (rect.height - tp.height) / 2;
    tp.paint(canvas, Offset(rect.left, dy));
  }
}
