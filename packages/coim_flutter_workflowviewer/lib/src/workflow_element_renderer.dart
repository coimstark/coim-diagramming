import 'dart:math' as math;

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_workflow_core/coim_workflow_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'workflow_theme.dart';

final class WorkflowElementRenderer extends DiagramElementRenderer {
  const WorkflowElementRenderer({
    required this.wfTheme,
    this.pendingSourceNodeId,
    this.pendingSourcePortId,
    this.compatibleTargetPorts = const <String>{},
    this.incompatibleTargetPorts = const <String>{},
  });

  final WorkflowThemeData wfTheme;
  final String? pendingSourceNodeId;
  final String? pendingSourcePortId;
  final Set<String> compatibleTargetPorts;
  final Set<String> incompatibleTargetPorts;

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
      canvas.drawRRect(
        rr,
        Paint()
          ..color = context.isSelected ? const Color(0xFF2563EB) : wfTheme.strokeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = context.isSelected ? 2.2 : 1.4,
      );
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
    canvas.drawRect(
      Rect.fromLTWH(r.left, r.top, r.width, WorkflowPortGeometry.headerHeight),
      Paint()..color = headerColor,
    );
    canvas.restore();
    _text(canvas, bo.title, Rect.fromLTWH(r.left + 10, r.top + 4, r.width - 20, 18), color: Colors.white, bold: true, fontSize: 11);

    // Typed input/output port pins positioned via shared WorkflowPortGeometry.
    final ins = def?.inputPorts ?? const <WorkflowPortDefinition>[];
    final outs = def?.outputPorts ?? const <WorkflowPortDefinition>[];
    for (final port in ins) {
      final off = WorkflowPortGeometry.portOffset(bo, def, port.id);
      if (off == null) continue;
      final center = Offset(r.left + off.x, r.top + off.y);
      _paintPortPin(canvas, bo.id, port, center);
      _text(
        canvas,
        port.name,
        Rect.fromLTWH(r.left + 9, center.dy - 8, math.max(24, r.width / 2 - 14), 16),
        color: wfTheme.mutedColor,
        fontSize: 10,
      );
    }
    for (final port in outs) {
      final off = WorkflowPortGeometry.portOffset(bo, def, port.id);
      if (off == null) continue;
      final center = Offset(r.left + off.x, r.top + off.y);
      _paintPortPin(canvas, bo.id, port, center);
      final labelW = math.max(24.0, r.width / 2 - 14);
      _text(
        canvas,
        port.name,
        Rect.fromLTWH(r.right - 9 - labelW, center.dy - 8, labelW, 16),
        align: TextAlign.right,
        color: wfTheme.mutedColor,
        fontSize: 10,
      );
    }
  }

  void _paintPortPin(Canvas canvas, String nodeId, WorkflowPortDefinition port, Offset center) {
    final key = WorkflowPortGeometry.portKey(nodeId, port.id);
    final isPending = nodeId == pendingSourceNodeId && port.id == pendingSourcePortId;
    final isCompatible = compatibleTargetPorts.contains(key);
    final isIncompatible = incompatibleTargetPorts.contains(key);

    if (isPending) {
      canvas.drawCircle(
        center,
        WorkflowPortGeometry.portRadius + 5.5,
        Paint()..color = const Color(0xFF2563EB).withValues(alpha: 0.22),
      );
      canvas.drawCircle(
        center,
        WorkflowPortGeometry.portRadius + 4.0,
        Paint()
          ..color = const Color(0xFF2563EB)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );
    } else if (isCompatible) {
      canvas.drawCircle(
        center,
        WorkflowPortGeometry.portRadius + 5.5,
        Paint()..color = const Color(0xFF16A34A).withValues(alpha: 0.22),
      );
      canvas.drawCircle(
        center,
        WorkflowPortGeometry.portRadius + 4.0,
        Paint()
          ..color = const Color(0xFF16A34A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );
    } else if (isIncompatible) {
      canvas.drawCircle(
        center,
        WorkflowPortGeometry.portRadius + 3.5,
        Paint()
          ..color = const Color(0xFFDC2626).withValues(alpha: 0.62)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
    }

    canvas.drawCircle(
      center,
      WorkflowPortGeometry.portRadius,
      Paint()..color = _portColor(port.dataType),
    );
    canvas.drawCircle(
      center,
      WorkflowPortGeometry.portRadius,
      Paint()
        ..color = wfTheme.cardFill
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  void paintConnection(Canvas canvas, DiagramConnection connection, DiagramPaintContext context) {
    final wps = connection.waypoints;
    if (wps.length < 2) return;

    Offset a = Offset(wps.first.x, wps.first.y);
    Offset b = Offset(wps.last.x, wps.last.y);

    final bo = connection.businessObject;
    if (bo is WorkflowEdge) {
      final srcShape = connection.source;
      final tgtShape = connection.target;
      if (srcShape is DiagramShape && srcShape.businessObject is WorkflowNode) {
        final sn = srcShape.businessObject! as WorkflowNode;
        final sd = srcShape.metadata['definition'] as WorkflowNodeDefinition?;
        final live = WorkflowNode(
          id: sn.id,
          definitionId: sn.definitionId,
          title: sn.title,
          x: srcShape.x,
          y: srcShape.y,
          width: srcShape.width,
          height: srcShape.height,
        );
        final pt = WorkflowPortGeometry.portCenter(live, sd, bo.sourcePortId);
        if (pt != null) a = Offset(pt.x, pt.y);
      }
      if (tgtShape is DiagramShape && tgtShape.businessObject is WorkflowNode) {
        final tn = tgtShape.businessObject! as WorkflowNode;
        final td = tgtShape.metadata['definition'] as WorkflowNodeDefinition?;
        final live = WorkflowNode(
          id: tn.id,
          definitionId: tn.definitionId,
          title: tn.title,
          x: tgtShape.x,
          y: tgtShape.y,
          width: tgtShape.width,
          height: tgtShape.height,
        );
        final pt = WorkflowPortGeometry.portCenter(live, td, bo.targetPortId);
        if (pt != null) b = Offset(pt.x, pt.y);
      }
    }

    final bend = math.max(40.0, (b.dx - a.dx).abs() * 0.45);
    final c1 = Offset(a.dx + bend, a.dy);
    final c2 = Offset(b.dx - bend, b.dy);

    final Color color;
    if (context.isSelected || context.markers.contains('running')) {
      color = const Color(0xFF2563EB);
    } else if (context.markers.contains('failed')) {
      color = const Color(0xFFDC2626);
    } else if (context.markers.contains('succeeded')) {
      color = const Color(0xFF16A34A);
    } else {
      color = const Color(0xFF64748B);
    }

    final path = Path()
      ..moveTo(a.dx, a.dy)
      ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, b.dx, b.dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = context.isSelected ? 2.6 : 2.0,
    );

    // Directional filled arrowhead aligned to the end tangent of the bezier.
    var tx = b.dx - c2.dx;
    var ty = b.dy - c2.dy;
    var len = math.sqrt(tx * tx + ty * ty);
    if (len < 1e-4) {
      tx = b.dx - a.dx;
      ty = b.dy - a.dy;
      len = math.sqrt(tx * tx + ty * ty);
    }
    if (len >= 1e-4) {
      final ux = tx / len;
      final uy = ty / len;
      const arrowLen = 9.0;
      const arrowHalfW = 4.5;
      final px = -uy;
      final py = ux;
      final tip = b;
      final left = Offset(b.dx - ux * arrowLen + px * arrowHalfW, b.dy - uy * arrowLen + py * arrowHalfW);
      final right = Offset(b.dx - ux * arrowLen - px * arrowHalfW, b.dy - uy * arrowLen - py * arrowHalfW);
      final arrow = Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(left.dx, left.dy)
        ..lineTo(right.dx, right.dy)
        ..close();
      canvas.drawPath(arrow, Paint()..color = color..style = PaintingStyle.fill);
    }

    // Label / condition pill badge at the cubic bezier midpoint (t = 0.5).
    final label = bo is WorkflowEdge
        ? (bo.label.trim().isNotEmpty ? bo.label.trim() : (bo.condition?.trim() ?? ''))
        : ((connection.metadata['name'] as String?)?.trim() ?? '');
    if (label.isNotEmpty) {
      final mid = Offset(
        0.125 * a.dx + 0.375 * c1.dx + 0.375 * c2.dx + 0.125 * b.dx,
        0.125 * a.dy + 0.375 * c1.dy + 0.375 * c2.dy + 0.125 * b.dy,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: wfTheme.textColor,
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: 140);
      final badgeRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: mid, width: tp.width + 12, height: tp.height + 6),
        const Radius.circular(9),
      );
      canvas.drawRRect(badgeRect, Paint()..color = wfTheme.cardFill);
      canvas.drawRRect(
        badgeRect,
        Paint()
          ..color = context.isSelected ? const Color(0xFF2563EB) : wfTheme.strokeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
      tp.paint(canvas, Offset(mid.dx - tp.width / 2, mid.dy - tp.height / 2));
    }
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
