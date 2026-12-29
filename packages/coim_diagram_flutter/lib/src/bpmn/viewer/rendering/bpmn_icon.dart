import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Miniature crisp native BPMN icon painter replacing web icon fonts
/// (`bpmn-font`).
class BpmnSymbolIcon extends StatelessWidget {
  const BpmnSymbolIcon({
    super.key,
    required this.type,
    this.eventDefinitionType,
    this.size = 22.0,
    this.color = const Color(0xFF1E293B),
  });

  final String type;
  final String? eventDefinitionType;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _BpmnSymbolIconPainter(
        type: type,
        eventDefinitionType: eventDefinitionType,
        color: color,
      ),
    );
  }
}

class _BpmnSymbolIconPainter extends CustomPainter {
  const _BpmnSymbolIconPainter({
    required this.type,
    required this.eventDefinitionType,
    required this.color,
  });

  final String type;
  final String? eventDefinitionType;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final strokeWidth = (s * 0.08).clamp(1.2, 2.2);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final thinStroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, strokeWidth * 0.72)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final rect = Offset.zero & size;
    final center = rect.center;

    if (type.contains('StartEvent')) {
      canvas.drawCircle(center, s * 0.36, stroke);
      _paintEventGlyph(
        canvas,
        center,
        s * 0.22,
        thinStroke,
        fill,
        isThrow: false,
      );
    } else if (type.contains('EndEvent')) {
      canvas.drawCircle(
        center,
        s * 0.36,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = (s * 0.14).clamp(2.2, 3.6),
      );
      _paintEventGlyph(
        canvas,
        center,
        s * 0.2,
        thinStroke,
        fill,
        isThrow: true,
      );
    } else if (type.contains('Intermediate') || type.contains('Boundary')) {
      canvas.drawCircle(center, s * 0.38, stroke);
      canvas.drawCircle(center, s * 0.28, thinStroke);
      _paintEventGlyph(
        canvas,
        center,
        s * 0.18,
        thinStroke,
        fill,
        isThrow: type.contains('Throw'),
      );
    } else if (type.contains('Gateway')) {
      final diamond = Path()
        ..moveTo(center.dx, s * 0.1)
        ..lineTo(s * 0.9, center.dy)
        ..lineTo(center.dx, s * 0.9)
        ..lineTo(s * 0.1, center.dy)
        ..close();
      canvas.drawPath(diamond, stroke);
      if (type.contains('Exclusive')) {
        canvas.drawLine(
          Offset(s * 0.36, s * 0.36),
          Offset(s * 0.64, s * 0.64),
          stroke,
        );
        canvas.drawLine(
          Offset(s * 0.64, s * 0.36),
          Offset(s * 0.36, s * 0.64),
          stroke,
        );
      } else if (type.contains('Parallel')) {
        canvas.drawLine(
          Offset(center.dx, s * 0.3),
          Offset(center.dx, s * 0.7),
          stroke,
        );
        canvas.drawLine(
          Offset(s * 0.3, center.dy),
          Offset(s * 0.7, center.dy),
          stroke,
        );
      } else if (type.contains('Inclusive')) {
        canvas.drawCircle(center, s * 0.17, stroke);
      } else if (type.contains('Complex')) {
        for (var i = 0; i < 4; i++) {
          final a = i * math.pi / 4;
          canvas.drawLine(
            Offset(
              center.dx + math.cos(a) * s * 0.18,
              center.dy + math.sin(a) * s * 0.18,
            ),
            Offset(
              center.dx - math.cos(a) * s * 0.18,
              center.dy - math.sin(a) * s * 0.18,
            ),
            thinStroke,
          );
        }
      } else if (type.contains('EventBased')) {
        canvas.drawCircle(center, s * 0.2, thinStroke);
        final pent = Path();
        for (var i = 0; i < 5; i++) {
          final a = -math.pi / 2 + i * 2 * math.pi / 5;
          final pt = Offset(
            center.dx + math.cos(a) * s * 0.12,
            center.dy + math.sin(a) * s * 0.12,
          );
          if (i == 0) {
            pent.moveTo(pt.dx, pt.dy);
          } else {
            pent.lineTo(pt.dx, pt.dy);
          }
        }
        pent.close();
        canvas.drawPath(pent, thinStroke);
      }
    } else if (type.contains('Participant') || type.contains('Lane')) {
      final r = Rect.fromLTWH(s * 0.1, s * 0.18, s * 0.8, s * 0.64);
      canvas.drawRect(r, stroke);
      if (type.contains('Participant')) {
        canvas.drawLine(
          Offset(r.left + s * 0.18, r.top),
          Offset(r.left + s * 0.18, r.bottom),
          stroke,
        );
      } else {
        canvas.drawLine(
          Offset(r.left, r.center.dy),
          Offset(r.right, r.center.dy),
          thinStroke,
        );
      }
    } else if (type.contains('DataObject') ||
        type.contains('DataInput') ||
        type.contains('DataOutput')) {
      final p = Path()
        ..moveTo(s * 0.22, s * 0.12)
        ..lineTo(s * 0.62, s * 0.12)
        ..lineTo(s * 0.78, s * 0.30)
        ..lineTo(s * 0.78, s * 0.88)
        ..lineTo(s * 0.22, s * 0.88)
        ..close();
      canvas.drawPath(p, stroke);
      canvas.drawPath(
        Path()
          ..moveTo(s * 0.62, s * 0.12)
          ..lineTo(s * 0.62, s * 0.30)
          ..lineTo(s * 0.78, s * 0.30),
        thinStroke,
      );
      if (type.contains('DataInput') || type.contains('DataOutput')) {
        final arrow = Path()
          ..moveTo(s * 0.32, s * 0.56)
          ..lineTo(s * 0.54, s * 0.56)
          ..lineTo(s * 0.54, s * 0.46)
          ..lineTo(s * 0.68, s * 0.60)
          ..lineTo(s * 0.54, s * 0.74)
          ..lineTo(s * 0.54, s * 0.64)
          ..lineTo(s * 0.32, s * 0.64)
          ..close();
        canvas.drawPath(arrow, type.contains('DataOutput') ? fill : thinStroke);
      }
    } else if (type.contains('DataStore')) {
      final oval = Rect.fromLTWH(s * 0.16, s * 0.16, s * 0.68, s * 0.22);
      canvas.drawOval(oval, stroke);
      final body = Path()
        ..moveTo(s * 0.16, s * 0.27)
        ..lineTo(s * 0.16, s * 0.76)
        ..arcToPoint(
          Offset(s * 0.84, s * 0.76),
          radius: Radius.elliptical(s * 0.34, s * 0.11),
          clockwise: false,
        )
        ..lineTo(s * 0.84, s * 0.27);
      canvas.drawPath(body, stroke);
    } else if (type.contains('TextAnnotation')) {
      final p = Path()
        ..moveTo(s * 0.55, s * 0.2)
        ..lineTo(s * 0.3, s * 0.2)
        ..lineTo(s * 0.3, s * 0.8)
        ..lineTo(s * 0.55, s * 0.8);
      canvas.drawPath(p, stroke);
    } else if (type.contains('Group')) {
      final box = RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.14, s * 0.14, s * 0.72, s * 0.72),
        const Radius.circular(3),
      );
      canvas.drawRRect(box, thinStroke);
    } else if (type.contains('Choreography')) {
      final isCall = type.contains('CallChoreography');
      final isSub = type.contains('SubChoreography');
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.12, s * 0.12, s * 0.76, s * 0.76),
        const Radius.circular(3),
      );
      final bandPaint = Paint()
        ..color = color.withValues(alpha: 0.18)
        ..style = PaintingStyle.fill;
      canvas.save();
      canvas.clipRRect(rect);
      canvas.drawRect(
        Rect.fromLTWH(s * 0.12, s * 0.70, s * 0.76, s * 0.18),
        bandPaint,
      );
      canvas.drawLine(
        Offset(s * 0.12, s * 0.30),
        Offset(s * 0.88, s * 0.30),
        thinStroke,
      );
      canvas.drawLine(
        Offset(s * 0.12, s * 0.70),
        Offset(s * 0.88, s * 0.70),
        thinStroke,
      );
      canvas.restore();
      canvas.drawRRect(
        rect,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = isCall ? s * 0.12 : s * 0.08,
      );
      if (isSub) {
        final plusRect = Rect.fromLTWH(s * 0.42, s * 0.52, s * 0.16, s * 0.14);
        canvas.drawRect(plusRect, thinStroke);
        canvas.drawLine(
          Offset(s * 0.5, s * 0.54),
          Offset(s * 0.5, s * 0.64),
          thinStroke,
        );
        canvas.drawLine(
          Offset(s * 0.45, s * 0.59),
          Offset(s * 0.55, s * 0.59),
          thinStroke,
        );
      }
    } else if (type.contains('Conversation')) {
      final isCall = type.contains('CallConversation');
      final isSub = type.contains('SubConversation');
      final hex = Path()
        ..moveTo(s * 0.31, s * 0.18)
        ..lineTo(s * 0.69, s * 0.18)
        ..lineTo(s * 0.88, s * 0.5)
        ..lineTo(s * 0.69, s * 0.82)
        ..lineTo(s * 0.31, s * 0.82)
        ..lineTo(s * 0.12, s * 0.5)
        ..close();
      canvas.drawPath(
        hex,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = isCall ? s * 0.12 : s * 0.08
          ..strokeJoin = StrokeJoin.round,
      );
      if (isSub) {
        final plusRect = Rect.fromLTWH(s * 0.42, s * 0.64, s * 0.16, s * 0.14);
        canvas.drawRect(plusRect, thinStroke);
        canvas.drawLine(
          Offset(s * 0.5, s * 0.66),
          Offset(s * 0.5, s * 0.76),
          thinStroke,
        );
        canvas.drawLine(
          Offset(s * 0.45, s * 0.71),
          Offset(s * 0.55, s * 0.71),
          thinStroke,
        );
      }
    } else {
      // Tasks, SubProcess, Transaction, EventSubProcess, CallActivity
      final rectBox = Rect.fromLTWH(s * 0.12, s * 0.2, s * 0.76, s * 0.6);
      final r = RRect.fromRectAndRadius(rectBox, const Radius.circular(4));
      if (type.contains('CallActivity')) {
        canvas.drawRRect(
          r,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = (s * 0.13).clamp(2.2, 3.2),
        );
      } else {
        canvas.drawRRect(r, stroke);
      }
      if (type.contains('Transaction')) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            rectBox.deflate(s * 0.08),
            const Radius.circular(2.5),
          ),
          thinStroke,
        );
      }
      if (type.contains('SubProcess') ||
          type.contains('CallActivity') ||
          type.contains('Transaction')) {
        final plus = Rect.fromLTWH(s * 0.4, s * 0.56, s * 0.2, s * 0.2);
        canvas.drawRect(plus, thinStroke);
        canvas.drawLine(
          Offset(plus.center.dx, plus.top + 1),
          Offset(plus.center.dx, plus.bottom - 1),
          thinStroke,
        );
        canvas.drawLine(
          Offset(plus.left + 1, plus.center.dy),
          Offset(plus.right - 1, plus.center.dy),
          thinStroke,
        );
      } else if (type.contains('UserTask')) {
        canvas.drawCircle(Offset(s * 0.3, s * 0.36), s * 0.06, thinStroke);
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(s * 0.3, s * 0.50),
            width: s * 0.18,
            height: s * 0.14,
          ),
          math.pi,
          math.pi,
          false,
          thinStroke,
        );
      } else if (type.contains('ServiceTask')) {
        canvas.drawCircle(Offset(s * 0.28, s * 0.38), s * 0.075, thinStroke);
        canvas.drawCircle(Offset(s * 0.37, s * 0.46), s * 0.055, thinStroke);
      } else if (type.contains('SendTask') || type.contains('ReceiveTask')) {
        final env = Rect.fromLTWH(s * 0.2, s * 0.3, s * 0.28, s * 0.19);
        if (type.contains('SendTask')) {
          canvas.drawRect(env, fill);
        } else {
          canvas.drawRect(env, thinStroke);
          canvas.drawPath(
            Path()
              ..moveTo(env.left, env.top)
              ..lineTo(env.center.dx, env.center.dy + 1)
              ..lineTo(env.right, env.top),
            thinStroke,
          );
        }
      } else if (type.contains('ScriptTask')) {
        canvas.drawLine(
          Offset(s * 0.22, s * 0.34),
          Offset(s * 0.38, s * 0.34),
          thinStroke,
        );
        canvas.drawLine(
          Offset(s * 0.22, s * 0.42),
          Offset(s * 0.36, s * 0.42),
          thinStroke,
        );
        canvas.drawLine(
          Offset(s * 0.22, s * 0.50),
          Offset(s * 0.38, s * 0.50),
          thinStroke,
        );
      } else if (type.contains('BusinessRuleTask')) {
        final tbl = Rect.fromLTWH(s * 0.2, s * 0.3, s * 0.26, s * 0.2);
        canvas.drawRect(tbl, thinStroke);
        canvas.drawLine(
          Offset(tbl.left, tbl.top + s * 0.07),
          Offset(tbl.right, tbl.top + s * 0.07),
          thinStroke,
        );
        canvas.drawLine(
          Offset(tbl.left + s * 0.09, tbl.top + s * 0.07),
          Offset(tbl.left + s * 0.09, tbl.bottom),
          thinStroke,
        );
      } else if (type.contains('ManualTask')) {
        canvas.drawPath(
          Path()
            ..moveTo(s * 0.22, s * 0.44)
            ..lineTo(s * 0.42, s * 0.44)
            ..moveTo(s * 0.22, s * 0.37)
            ..lineTo(s * 0.40, s * 0.37),
          thinStroke,
        );
      }
    }
  }

  void _paintEventGlyph(
    Canvas canvas,
    Offset center,
    double r,
    Paint thinStroke,
    Paint fill, {
    required bool isThrow,
  }) {
    final def = eventDefinitionType;
    if (def == null || def.isEmpty) return;

    if (def.contains('Terminate')) {
      canvas.drawCircle(center, r * 0.85, fill);
    } else if (def.contains('Timer')) {
      canvas.drawCircle(center, r, thinStroke);
      canvas.drawLine(
        center,
        Offset(center.dx, center.dy - r * 0.65),
        thinStroke,
      );
      canvas.drawLine(
        center,
        Offset(center.dx + r * 0.55, center.dy),
        thinStroke,
      );
    } else if (def.contains('Message')) {
      final env = Rect.fromCenter(
        center: center,
        width: r * 1.9,
        height: r * 1.3,
      );
      if (isThrow) {
        canvas.drawRect(env, fill);
      } else {
        canvas.drawRect(env, thinStroke);
        canvas.drawPath(
          Path()
            ..moveTo(env.left, env.top)
            ..lineTo(center.dx, center.dy + r * 0.1)
            ..lineTo(env.right, env.top),
          thinStroke,
        );
      }
    } else if (def.contains('Signal')) {
      final tri = Path()
        ..moveTo(center.dx, center.dy - r * 0.85)
        ..lineTo(center.dx + r * 0.8, center.dy + r * 0.65)
        ..lineTo(center.dx - r * 0.8, center.dy + r * 0.65)
        ..close();
      canvas.drawPath(tri, isThrow ? fill : thinStroke);
    } else if (def.contains('Error')) {
      final bolt = Path()
        ..moveTo(center.dx - r * 0.65, center.dy + r * 0.6)
        ..lineTo(center.dx - r * 0.15, center.dy - r * 0.55)
        ..lineTo(center.dx + r * 0.15, center.dy + r * 0.25)
        ..lineTo(center.dx + r * 0.65, center.dy - r * 0.6);
      canvas.drawPath(bolt, thinStroke);
    } else if (def.contains('Escalation')) {
      final esc = Path()
        ..moveTo(center.dx, center.dy - r * 0.85)
        ..lineTo(center.dx + r * 0.65, center.dy + r * 0.7)
        ..lineTo(center.dx, center.dy + r * 0.15)
        ..lineTo(center.dx - r * 0.65, center.dy + r * 0.7)
        ..close();
      canvas.drawPath(esc, isThrow ? fill : thinStroke);
    } else if (def.contains('Conditional')) {
      final doc = Rect.fromCenter(
        center: center,
        width: r * 1.3,
        height: r * 1.5,
      );
      canvas.drawRect(doc, thinStroke);
      canvas.drawLine(
        Offset(doc.left + r * 0.25, center.dy - r * 0.25),
        Offset(doc.right - r * 0.25, center.dy - r * 0.25),
        thinStroke,
      );
      canvas.drawLine(
        Offset(doc.left + r * 0.25, center.dy + r * 0.25),
        Offset(doc.right - r * 0.25, center.dy + r * 0.25),
        thinStroke,
      );
    } else if (def.contains('Link')) {
      final arrow = Path()
        ..moveTo(center.dx - r * 0.75, center.dy - r * 0.35)
        ..lineTo(center.dx + r * 0.1, center.dy - r * 0.35)
        ..lineTo(center.dx + r * 0.1, center.dy - r * 0.75)
        ..lineTo(center.dx + r * 0.85, center.dy)
        ..lineTo(center.dx + r * 0.1, center.dy + r * 0.75)
        ..lineTo(center.dx + r * 0.1, center.dy + r * 0.35)
        ..lineTo(center.dx - r * 0.75, center.dy + r * 0.35)
        ..close();
      canvas.drawPath(arrow, isThrow ? fill : thinStroke);
    } else if (def.contains('Cancel')) {
      canvas.drawLine(
        Offset(center.dx - r * 0.6, center.dy - r * 0.6),
        Offset(center.dx + r * 0.6, center.dy + r * 0.6),
        thinStroke,
      );
      canvas.drawLine(
        Offset(center.dx + r * 0.6, center.dy - r * 0.6),
        Offset(center.dx - r * 0.6, center.dy + r * 0.6),
        thinStroke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BpmnSymbolIconPainter oldDelegate) =>
      oldDelegate.type != type ||
      oldDelegate.eventDefinitionType != eventDefinitionType ||
      oldDelegate.color != color;
}
