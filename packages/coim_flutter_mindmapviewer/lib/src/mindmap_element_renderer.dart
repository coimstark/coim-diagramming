import 'dart:math' as math;

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_mindmap_core/coim_mindmap_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'mindmap_theme.dart';

final class MindMapElementRenderer extends DiagramElementRenderer {
  const MindMapElementRenderer({required this.mmTheme});
  final MindMapThemeData mmTheme;

  @override
  int get priority => 1000;

  @override
  bool canRender(DiagramElement element) => element.type.startsWith('mm:');

  @override
  void paintShape(Canvas canvas, DiagramShape shape, DiagramPaintContext context) {
    final bo = shape.businessObject;
    if (bo is! MindMapTopic) return;
    final r = Rect.fromLTWH(shape.x, shape.y, shape.width, shape.height);
    final isRoot = shape.type == 'mm:RootTopic';
    final accent = mmTheme.branchColor((shape.metadata['colorIndex'] as int?) ?? 0);
    final rr = RRect.fromRectAndRadius(r, Radius.circular(isRoot ? 26 : 18));
    canvas.drawRRect(rr, Paint()..color = isRoot ? mmTheme.rootFill : mmTheme.topicFill);
    canvas.drawRRect(
      rr,
      Paint()
        ..color = context.isSelected ? const Color(0xFF2563EB) : (isRoot ? mmTheme.rootFill : accent)
        ..style = PaintingStyle.stroke
        ..strokeWidth = context.isSelected ? 2.6 : 1.8,
    );
    final tp = TextPainter(
      text: TextSpan(
        text: bo.collapsed && bo.descendantCount > 0
            ? '${bo.title} (+${bo.descendantCount})'
            : bo.title,
        style: TextStyle(
          color: isRoot ? mmTheme.rootTextColor : mmTheme.textColor,
          fontWeight: isRoot ? FontWeight.w700 : FontWeight.w500,
          fontSize: isRoot ? 13.5 : 11.5,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 2,
      ellipsis: '…',
    )..layout(maxWidth: math.max(12, r.width - 16));
    tp.paint(canvas, Offset(r.left + (r.width - tp.width) / 2, r.top + (r.height - tp.height) / 2));
  }

  @override
  void paintConnection(Canvas canvas, DiagramConnection connection, DiagramPaintContext context) {
    final wps = connection.waypoints;
    if (wps.length < 2) return;
    final a = Offset(wps.first.x, wps.first.y);
    final b = Offset(wps.last.x, wps.last.y);
    final mx = (a.dx + b.dx) / 2;
    final path = Path()
      ..moveTo(a.dx, a.dy)
      ..cubicTo(mx, a.dy, mx, b.dy, b.dx, b.dy);
    final isRel = connection.type == 'mm:Relationship';
    final color = isRel
        ? const Color(0xFF64748B)
        : mmTheme.branchColor((connection.metadata['colorIndex'] as int?) ?? 0);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = isRel ? 1.4 : 2.2;
    if (isRel) {
      for (final m in path.computeMetrics()) {
        var d = 0.0;
        while (d < m.length) {
          canvas.drawPath(m.extractPath(d, math.min(d + 6, m.length)), paint);
          d += 10;
        }
      }
    } else {
      canvas.drawPath(path, paint);
    }
  }
}
