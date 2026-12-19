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

  static Color? parseHexColor(String? raw) {
    if (raw == null) return null;
    final hex = raw.trim().replaceFirst('#', '');
    if (hex.length == 6 && RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(hex)) {
      return Color(int.parse('FF$hex', radix: 16));
    }
    if (hex.length == 8 && RegExp(r'^[0-9a-fA-F]{8}$').hasMatch(hex)) {
      return Color(int.parse(hex, radix: 16));
    }
    return null;
  }

  @override
  void paintShape(Canvas canvas, DiagramShape shape, DiagramPaintContext context) {
    final bo = shape.businessObject;
    if (bo is! MindMapTopic) return;
    final r = Rect.fromLTWH(shape.x, shape.y, shape.width, shape.height);
    final isRoot = shape.type == 'mm:RootTopic';
    final customColor = parseHexColor(bo.colorHex);
    final branchAccent =
        customColor ?? mmTheme.branchColor((shape.metadata['colorIndex'] as int?) ?? 0);
    final rr = RRect.fromRectAndRadius(r, Radius.circular(isRoot ? 26 : 18));

    final fillColor = isRoot
        ? (customColor ?? mmTheme.rootFill)
        : (customColor != null
              ? Color.alphaBlend(
                  customColor.withValues(alpha: 0.10),
                  mmTheme.topicFill,
                )
              : mmTheme.topicFill);
    canvas.drawRRect(rr, Paint()..color = fillColor);
    canvas.drawRRect(
      rr,
      Paint()
        ..color = context.isSelected
            ? mmTheme.diagramTheme.selectionColor
            : (isRoot ? (customColor ?? mmTheme.rootFill) : branchAccent)
        ..style = PaintingStyle.stroke
        ..strokeWidth = context.isSelected ? 2.6 : 1.8,
    );

    // Optional mini progress bar clipped along the bottom inside border.
    if (bo.progress != null && context.lod != DiagramLodLevel.overview) {
      final frac = (bo.progress!.clamp(0, 100)) / 100.0;
      canvas.save();
      canvas.clipRRect(rr);
      final barRect = Rect.fromLTWH(r.left, r.bottom - 3.5, r.width * frac, 3.5);
      canvas.drawRect(
        barRect,
        Paint()..color = const Color(0xFF059669).withValues(alpha: 0.85),
      );
      canvas.restore();
    }

    // Topic title.
    final tp = TextPainter(
      text: TextSpan(
        text: bo.title,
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
    )..layout(maxWidth: math.max(12, r.width - 18));
    tp.paint(
      canvas,
      Offset(r.left + (r.width - tp.width) / 2, r.top + (r.height - tp.height) / 2),
    );

    if (context.lod == DiagramLodLevel.overview) return;

    // Collapsed (+N) badge pill on trailing top corner.
    if (bo.collapsed && bo.descendantCount > 0) {
      final countLabel = '+${bo.descendantCount}';
      final cp = TextPainter(
        text: TextSpan(
          text: countLabel,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final bw = math.max(22.0, cp.width + 10);
      final bh = 16.0;
      final badgeRect = Rect.fromLTWH(r.right - bw / 2 - 4, r.top - bh / 2, bw, bh);
      canvas.drawRRect(
        RRect.fromRectAndRadius(badgeRect, const Radius.circular(8)),
        Paint()..color = branchAccent,
      );
      cp.paint(
        canvas,
        Offset(
          badgeRect.left + (bw - cp.width) / 2,
          badgeRect.top + (bh - cp.height) / 2,
        ),
      );
    }

    // Notes indicator vector icon on top-left corner when topic has notes.
    if (bo.notes.isNotEmpty) {
      final nRect = Rect.fromLTWH(r.left - 3, r.top - 7, 14, 15);
      canvas.drawRRect(
        RRect.fromRectAndRadius(nRect, const Radius.circular(3)),
        Paint()..color = const Color(0xFFFEF3C7),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(nRect, const Radius.circular(3)),
        Paint()
          ..color = const Color(0xFFD97706)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
      final linePaint = Paint()
        ..color = const Color(0xFFB45309)
        ..strokeWidth = 1.0
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(nRect.left + 3, nRect.top + 4.5),
        Offset(nRect.right - 3, nRect.top + 4.5),
        linePaint,
      );
      canvas.drawLine(
        Offset(nRect.left + 3, nRect.top + 7.5),
        Offset(nRect.right - 3, nRect.top + 7.5),
        linePaint,
      );
      canvas.drawLine(
        Offset(nRect.left + 3, nRect.top + 10.5),
        Offset(nRect.right - 5, nRect.top + 10.5),
        linePaint,
      );
    }

    // Compact chip row below topic: icons, priority, progress, tags.
    final chips = <(String label, Color bg, Color fg)>[];
    final chipNeutralBg = isRoot
        ? const Color(0xFF334155)
        : Color.alphaBlend(
            mmTheme.textColor.withValues(alpha: 0.08),
            mmTheme.topicFill,
          );
    final chipNeutralFg = isRoot ? Colors.white : mmTheme.textColor;
    for (final icon in bo.icons.take(3)) {
      chips.add((icon, chipNeutralBg, chipNeutralFg));
    }
    if (bo.icons.length > 3) {
      chips.add(('+${bo.icons.length - 3}', chipNeutralBg, chipNeutralFg));
    }
    if (bo.priority != null) {
      final p = bo.priority!;
      final pBg = p <= 1
          ? const Color(0xFFDC2626)
          : (p == 2
                ? const Color(0xFFD97706)
                : (p == 3 ? const Color(0xFF2563EB) : const Color(0xFF64748B)));
      chips.add(('P$p', pBg, Colors.white));
    }
    if (bo.progress != null) {
      chips.add(('${bo.progress!.clamp(0, 100)}%', const Color(0xFF059669), Colors.white));
    }
    for (final tag in bo.tags.take(3)) {
      chips.add(('#$tag', chipNeutralBg, branchAccent));
    }
    if (bo.tags.length > 3) {
      chips.add(('+${bo.tags.length - 3}', chipNeutralBg, branchAccent));
    }

    if (chips.isNotEmpty) {
      var cx = r.left + 6;
      final cy = r.bottom + 3;
      for (final (label, bg, fg) in chips) {
        final cp = TextPainter(
          text: TextSpan(
            text: label,
            style: TextStyle(color: fg, fontSize: 8.5, fontWeight: FontWeight.w600),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final cw = math.max(20.0, cp.width + 8);
        const ch = 14.0;
        final cRect = Rect.fromLTWH(cx, cy, cw, ch);
        canvas.drawRRect(
          RRect.fromRectAndRadius(cRect, const Radius.circular(7)),
          Paint()..color = bg,
        );
        cp.paint(canvas, Offset(cx + (cw - cp.width) / 2, cy + (ch - cp.height) / 2));
        cx += cw + 3;
      }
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
    final a = Offset(wps.first.x, wps.first.y);
    final b = Offset(wps.last.x, wps.last.y);
    final isRel = connection.type == 'mm:Relationship';
    final isOrgChart = (connection.metadata['orgChart'] as bool?) ?? false;

    final Path path;
    final Offset tangent;
    final Offset midPoint;
    final Offset endForArrow;

    if (isRel) {
      final deltaRaw = b - a;
      final distRaw = deltaRaw.distance;
      final arch = distRaw > 0 ? math.min(56.0, distRaw * 0.25) : 24.0;
      final nx = distRaw > 0 ? -deltaRaw.dy / distRaw : 0.0;
      final ny = distRaw > 0 ? deltaRaw.dx / distRaw : -1.0;
      final ctrl = Offset(
        (a.dx + b.dx) / 2 + nx * arch,
        (a.dy + b.dy) / 2 + ny * arch,
      );
      final tgt = connection.target;
      final endPt = tgt is DiagramShape
          ? _clipToRectEdge(
              from: ctrl,
              center: b,
              rect: Rect.fromLTWH(tgt.x, tgt.y, tgt.width, tgt.height),
            )
          : b;
      final src = connection.source;
      final startPt = src is DiagramShape
          ? _clipToRectEdge(
              from: ctrl,
              center: a,
              rect: Rect.fromLTWH(src.x, src.y, src.width, src.height),
            )
          : a;
      path = Path()
        ..moveTo(startPt.dx, startPt.dy)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy, endPt.dx, endPt.dy);
      tangent = (endPt - ctrl).distance > 0.001 ? (endPt - ctrl) : deltaRaw;
      midPoint = Offset(
        0.25 * startPt.dx + 0.5 * ctrl.dx + 0.25 * endPt.dx,
        0.25 * startPt.dy + 0.5 * ctrl.dy + 0.25 * endPt.dy,
      );
      endForArrow = endPt;
    } else if (isOrgChart) {
      final my = (a.dy + b.dy) / 2;
      path = Path()
        ..moveTo(a.dx, a.dy)
        ..cubicTo(a.dx, my, b.dx, my, b.dx, b.dy);
      tangent = Offset(0, b.dy - my);
      midPoint = Offset((a.dx + b.dx) / 2, my);
      endForArrow = b;
    } else {
      final mx = (a.dx + b.dx) / 2;
      path = Path()
        ..moveTo(a.dx, a.dy)
        ..cubicTo(mx, a.dy, mx, b.dy, b.dx, b.dy);
      tangent = Offset(b.dx - mx, 0);
      midPoint = Offset(mx, (a.dy + b.dy) / 2);
      endForArrow = b;
    }

    final customColor = parseHexColor(connection.metadata['colorHex'] as String?);
    final color = isRel
        ? (context.isSelected
              ? mmTheme.diagramTheme.selectionColor
              : const Color(0xFF64748B))
        : (customColor ??
              mmTheme.branchColor((connection.metadata['colorIndex'] as int?) ?? 0));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = isRel ? (context.isSelected ? 2.2 : 1.5) : 2.2
      ..strokeCap = StrokeCap.round;

    if (isRel) {
      for (final m in path.computeMetrics()) {
        var d = 0.0;
        while (d < m.length) {
          canvas.drawPath(m.extractPath(d, math.min(d + 6, m.length)), paint);
          d += 10;
        }
      }
      // Arrowhead at target end.
      final len = tangent.distance;
      if (len > 0.001) {
        final ux = tangent.dx / len;
        final uy = tangent.dy / len;
        const arrowLen = 9.0;
        const arrowHalfW = 4.5;
        final tip = endForArrow;
        final base = Offset(tip.dx - ux * arrowLen, tip.dy - uy * arrowLen);
        final left = Offset(base.dx - uy * arrowHalfW, base.dy + ux * arrowHalfW);
        final right = Offset(base.dx + uy * arrowHalfW, base.dy - ux * arrowHalfW);
        final arrowPath = Path()
          ..moveTo(tip.dx, tip.dy)
          ..lineTo(left.dx, left.dy)
          ..lineTo(right.dx, right.dy)
          ..close();
        canvas.drawPath(arrowPath, Paint()..color = color);
      }
      // Relationship label pill.
      final label = switch (connection.businessObject) {
        final MindMapRelationship rel => rel.label,
        _ => (connection.metadata['name'] as String?) ?? '',
      };
      if (label.isNotEmpty && context.lod != DiagramLodLevel.overview) {
        final lp = TextPainter(
          text: TextSpan(
            text: label,
            style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final pw = lp.width + 12;
        final ph = lp.height + 6;
        final pill = Rect.fromCenter(center: midPoint, width: pw, height: ph);
        canvas.drawRRect(
          RRect.fromRectAndRadius(pill, Radius.circular(ph / 2)),
          Paint()..color = mmTheme.diagramTheme.backgroundColor,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(pill, Radius.circular(ph / 2)),
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.9,
        );
        lp.paint(canvas, Offset(pill.left + 6, pill.top + 3));
      }
    } else {
      canvas.drawPath(path, paint);
    }
  }

  static Offset _clipToRectEdge({
    required Offset from,
    required Offset center,
    required Rect rect,
  }) {
    final dx = from.dx - center.dx;
    final dy = from.dy - center.dy;
    if (dx.abs() < 0.001 && dy.abs() < 0.001) return center;
    final halfW = rect.width / 2;
    final halfH = rect.height / 2;
    final tx = dx.abs() > 0.001 ? halfW / dx.abs() : double.infinity;
    final ty = dy.abs() > 0.001 ? halfH / dy.abs() : double.infinity;
    final t = math.min(tx, ty);
    return Offset(center.dx + dx * t, center.dy + dy * t);
  }
}
