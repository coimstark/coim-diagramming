import 'dart:math' as math;

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_workflow_core/coim_workflow_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'workflow_theme.dart';

final class WorkflowElementRenderer extends DiagramElementRenderer {
  const WorkflowElementRenderer({required this.wfTheme});
  final WorkflowThemeData wfTheme;

  @override
  int get priority => 1000;

  @override
  bool canRender(DiagramElement element) => element.type.startsWith('wf:');

  @override
  void paintShape(Canvas canvas, DiagramShape shape, DiagramPaintContext context) {
    final r = Rect.fromLTWH(shape.x, shape.y, shape.width, shape.height);
    final bo = shape.businessObject;
    if (bo is WorkflowGroup) {
      final rr = RRect.fromRectAndRadius(r, const Radius.circular(12));
      canvas.drawRRect(rr, Paint()..color = const Color(0xFF64748B).withValues(alpha: 0.08));
      canvas.drawRRect(rr, Paint()..color = wfTheme.strokeColor..style = PaintingStyle.stroke..strokeWidth = 1.4);
      _text(canvas, bo.name, Rect.fromLTWH(r.left + 10, r.top + 4, r.width - 20, 18), bold: true, fontSize: 11);
      return;
    }
    if (bo is! WorkflowNode) return;
    final def = shape.metadata['definition'] as WorkflowNodeDefinition?;
    final headerColor = _parseHex(def?.colorHex ?? '#2563EB');
    final statusColor = _statusColor(context.markers);

    final rr = RRect.fromRectAndRadius(r, const Radius.circular(10));
    canvas.drawRRect(rr, Paint()..color = wfTheme.cardFill);
    canvas.drawRRect(
      rr,
      Paint()
        ..color = statusColor ?? (context.isSelected ? const Color(0xFF2563EB) : wfTheme.strokeColor)
        ..style = PaintingStyle.stroke
        ..strokeWidth = statusColor != null || context.isSelected ? 2.4 : 1.3,
    );

    // Colored header bar.
    canvas.save();
    canvas.clipRRect(rr);
    canvas.drawRect(Rect.fromLTWH(r.left, r.top, r.width, 26), Paint()..color = headerColor);
    canvas.restore();
    _text(canvas, bo.title, Rect.fromLTWH(r.left + 10, r.top + 4, r.width - 20, 18), color: Colors.white, bold: true, fontSize: 11);

    // Typed input/output port pins.
    final ins = def?.inputPorts ?? const <WorkflowPortDefinition>[];
    final outs = def?.outputPorts ?? const <WorkflowPortDefinition>[];
    for (var i = 0; i < ins.length; i++) {
      final py = r.top + 38 + i * 18;
      canvas.drawCircle(Offset(r.left, py), 5, Paint()..color = _portColor(ins[i].dataType));
      _text(canvas, ins[i].name, Rect.fromLTWH(r.left + 9, py - 8, 76, 16), color: wfTheme.mutedColor, fontSize: 10);
    }
    for (var i = 0; i < outs.length; i++) {
      final py = r.top + 38 + i * 18;
      canvas.drawCircle(Offset(r.right, py), 5, Paint()..color = _portColor(outs[i].dataType));
      _text(canvas, outs[i].name, Rect.fromLTWH(r.right - 85, py - 8, 76, 16), align: TextAlign.right, color: wfTheme.mutedColor, fontSize: 10);
    }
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
    canvas.drawPath(
      path,
      Paint()
        ..color = context.markers.contains('running') ? const Color(0xFF2563EB) : const Color(0xFF64748B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  Color _parseHex(String hex) {
    final h = hex.replaceFirst('#', '');
    final val = int.tryParse(h.length == 6 ? 'FF$h' : h, radix: 16);
    return Color(val ?? 0xFF2563EB);
  }

  Color _portColor(String dataType) => switch (dataType.toLowerCase()) {
    'json' => const Color(0xFF059669),
    'number' => const Color(0xFFD97706),
    'boolean' => const Color(0xFF7C3AED),
    'string' => const Color(0xFF2563EB),
    _ => const Color(0xFF64748B),
  };

  Color? _statusColor(Set<String> markers) {
    if (markers.contains('failed')) return const Color(0xFFDC2626);
    if (markers.contains('running')) return const Color(0xFF2563EB);
    if (markers.contains('succeeded')) return const Color(0xFF16A34A);
    if (markers.contains('queued')) return const Color(0xFFF59E0B);
    return null;
  }

  void _text(Canvas canvas, String text, Rect rect, {TextAlign align = TextAlign.left, Color? color, bool bold = false, double fontSize = 11}) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color ?? wfTheme.textColor, fontSize: fontSize, fontWeight: bold ? FontWeight.w600 : FontWeight.w400),
      ),
      textAlign: align,
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: math.max(8, rect.width));
    final dx = align == TextAlign.right ? rect.right - tp.width : rect.left;
    tp.paint(canvas, Offset(dx, rect.top + (rect.height - tp.height) / 2));
  }
}
