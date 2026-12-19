import 'dart:math' as math;

import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_uml_core/coim_uml_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'uml_theme.dart';

/// Native Flutter Canvas renderer implementing distinct UML 2.5 notation for
/// ALL 14 diagram types.
final class UmlElementRenderer extends DiagramElementRenderer {
  const UmlElementRenderer({required this.umlTheme});
  final UmlThemeData umlTheme;

  @override
  int get priority => 1000;

  @override
  bool canRender(DiagramElement element) => element.type.startsWith('uml:');

  @override
  void paintShape(Canvas canvas, DiagramShape shape, DiagramPaintContext context) {
    final el = shape.businessObject;
    if (el is! UmlElement) return;
    final r = Rect.fromLTWH(shape.x, shape.y, shape.width, shape.height);
    final stroke = Paint()
      ..color = context.isSelected ? umlTheme.accentColor : umlTheme.strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = context.isSelected ? 2.2 : 1.5;

    switch (el.kind) {
      case UmlElementKind.umlClass ||
          UmlElementKind.abstractClass ||
          UmlElementKind.umlInterface ||
          UmlElementKind.enumeration ||
          UmlElementKind.dataType ||
          UmlElementKind.objectInstance ||
          UmlElementKind.stereotype ||
          UmlElementKind.metaclass ||
          UmlElementKind.part ||
          UmlElementKind.collaboration:
        canvas.drawRect(r, Paint()..color = umlTheme.classifierFill);
        canvas.drawRect(r, stroke);
        final stereo = el.stereotype ?? switch (el.kind) {
          UmlElementKind.umlInterface => 'interface',
          UmlElementKind.enumeration => 'enumeration',
          UmlElementKind.dataType => 'dataType',
          UmlElementKind.stereotype => 'stereotype',
          UmlElementKind.metaclass => 'metaclass',
          UmlElementKind.collaboration => 'collaboration',
          _ => null,
        };
        var y = r.top + 6;
        if (stereo != null) {
          _text(canvas, '«$stereo»', Rect.fromLTWH(r.left + 4, y, r.width - 8, 14), fontSize: 9.5);
          y += 14;
        }
        _text(
          canvas,
          el.name,
          Rect.fromLTWH(r.left + 6, y, r.width - 12, 18),
          bold: true,
          italic: el.kind == UmlElementKind.abstractClass,
          underline: el.kind == UmlElementKind.objectInstance,
        );
        y += 22;
        if (el.attributes.isNotEmpty || el.literals.isNotEmpty) {
          canvas.drawLine(Offset(r.left, y), Offset(r.right, y), stroke);
          y += 4;
          for (final a in el.attributes.take(4)) {
            _text(canvas, a.format(), Rect.fromLTWH(r.left + 6, y, r.width - 12, 14), align: TextAlign.left, fontSize: 10);
            y += 14;
          }
          for (final lit in el.literals.take(4)) {
            _text(canvas, lit, Rect.fromLTWH(r.left + 6, y, r.width - 12, 14), align: TextAlign.left, fontSize: 10);
            y += 14;
          }
        }
        if (el.operations.isNotEmpty && y + 18 < r.bottom) {
          canvas.drawLine(Offset(r.left, y), Offset(r.right, y), stroke);
          y += 4;
          for (final op in el.operations.take(4)) {
            _text(canvas, op.format(), Rect.fromLTWH(r.left + 6, y, r.width - 12, 14), align: TextAlign.left, fontSize: 10);
            y += 14;
          }
        }

      case UmlElementKind.umlPackage || UmlElementKind.profile:
        final tab = Rect.fromLTWH(r.left, r.top, math.min(110, r.width * 0.45), 20);
        final body = Rect.fromLTWH(r.left, r.top + 20, r.width, r.height - 20);
        canvas.drawRect(tab, Paint()..color = umlTheme.containerFill);
        canvas.drawRect(tab, stroke);
        canvas.drawRect(body, Paint()..color = umlTheme.containerFill.withValues(alpha: 0.65));
        canvas.drawRect(body, stroke);
        _text(canvas, el.kind == UmlElementKind.profile ? '«profile» ${el.name}' : el.name, tab.deflate(2), fontSize: 10, bold: true);

      case UmlElementKind.component || UmlElementKind.artifact:
        canvas.drawRect(r, Paint()..color = umlTheme.classifierFill);
        canvas.drawRect(r, stroke);
        // Component icon tabs on upper right.
        final ico = Rect.fromLTWH(r.right - 22, r.top + 8, 14, 18);
        canvas.drawRect(ico, stroke);
        canvas.drawRect(Rect.fromLTWH(ico.left - 4, ico.top + 3, 8, 4), Paint()..color = umlTheme.classifierFill);
        canvas.drawRect(Rect.fromLTWH(ico.left - 4, ico.top + 3, 8, 4), stroke);
        canvas.drawRect(Rect.fromLTWH(ico.left - 4, ico.top + 11, 8, 4), Paint()..color = umlTheme.classifierFill);
        canvas.drawRect(Rect.fromLTWH(ico.left - 4, ico.top + 11, 8, 4), stroke);
        _text(canvas, '«${el.kind.name}»', Rect.fromLTWH(r.left + 6, r.top + 26, r.width - 12, 14), fontSize: 9.5);
        _text(canvas, el.name, Rect.fromLTWH(r.left + 6, r.top + 42, r.width - 12, 22), bold: true);

      case UmlElementKind.node || UmlElementKind.device || UmlElementKind.executionEnvironment:
        const d = 14.0;
        final front = Rect.fromLTWH(r.left, r.top + d, r.width - d, r.height - d);
        final top = Path()
          ..moveTo(front.left, front.top)
          ..lineTo(front.left + d, r.top)
          ..lineTo(r.right, r.top)
          ..lineTo(front.right, front.top)
          ..close();
        final side = Path()
          ..moveTo(front.right, front.top)
          ..lineTo(r.right, r.top)
          ..lineTo(r.right, r.bottom - d)
          ..lineTo(front.right, front.bottom)
          ..close();
        canvas.drawPath(top, Paint()..color = umlTheme.containerFill);
        canvas.drawPath(side, Paint()..color = umlTheme.containerFill);
        canvas.drawRect(front, Paint()..color = umlTheme.classifierFill);
        canvas.drawPath(top, stroke);
        canvas.drawPath(side, stroke);
        canvas.drawRect(front, stroke);
        _text(canvas, el.name, Rect.fromLTWH(front.left + 8, front.top + 8, front.width - 16, 22), bold: true);

      case UmlElementKind.actor:
        final cx = r.center.dx;
        canvas.drawCircle(Offset(cx, r.top + 14), 10, stroke);
        canvas.drawLine(Offset(cx, r.top + 24), Offset(cx, r.top + 52), stroke);
        canvas.drawLine(Offset(cx - 16, r.top + 34), Offset(cx + 16, r.top + 34), stroke);
        canvas.drawLine(Offset(cx, r.top + 52), Offset(cx - 14, r.top + 70), stroke);
        canvas.drawLine(Offset(cx, r.top + 52), Offset(cx + 14, r.top + 70), stroke);
        _text(canvas, el.name, Rect.fromLTWH(r.left - 16, r.bottom - 18, r.width + 32, 18), fontSize: 10.5);

      case UmlElementKind.useCase:
        canvas.drawOval(r, Paint()..color = umlTheme.behavioralFill);
        canvas.drawOval(r, stroke);
        _text(canvas, el.name, r.deflate(10), fontSize: 11);

      case UmlElementKind.activityInitial || UmlElementKind.stateInitial:
        canvas.drawCircle(r.center, r.shortestSide / 2, Paint()..color = umlTheme.strokeColor);

      case UmlElementKind.activityFinal || UmlElementKind.stateFinal:
        canvas.drawCircle(r.center, r.shortestSide / 2, stroke);
        canvas.drawCircle(r.center, r.shortestSide / 2 - 4, Paint()..color = umlTheme.strokeColor);

      case UmlElementKind.flowFinal:
        canvas.drawCircle(r.center, r.shortestSide / 2, stroke);
        final o = r.shortestSide * 0.3;
        canvas.drawLine(r.center + Offset(-o, -o), r.center + Offset(o, o), stroke);
        canvas.drawLine(r.center + Offset(-o, o), r.center + Offset(o, -o), stroke);

      case UmlElementKind.decisionNode || UmlElementKind.mergeNode || UmlElementKind.stateChoice:
        final p = Path()
          ..moveTo(r.center.dx, r.top)
          ..lineTo(r.right, r.center.dy)
          ..lineTo(r.center.dx, r.bottom)
          ..lineTo(r.left, r.center.dy)
          ..close();
        canvas.drawPath(p, Paint()..color = umlTheme.classifierFill);
        canvas.drawPath(p, stroke);

      case UmlElementKind.forkNode || UmlElementKind.joinNode:
        canvas.drawRect(r, Paint()..color = umlTheme.strokeColor);

      case UmlElementKind.action || UmlElementKind.state || UmlElementKind.compositeState:
        final rr = RRect.fromRectAndRadius(r, const Radius.circular(14));
        canvas.drawRRect(rr, Paint()..color = umlTheme.behavioralFill);
        canvas.drawRRect(rr, stroke);
        _text(canvas, el.name, Rect.fromLTWH(r.left + 8, r.top + 8, r.width - 16, 22), bold: true);
        if (el.entryAction != null || el.doActivity != null || el.exitAction != null) {
          canvas.drawLine(Offset(r.left, r.top + 32), Offset(r.right, r.top + 32), stroke);
          final lines = <String>[
            if (el.entryAction != null) 'entry / ${el.entryAction}',
            if (el.doActivity != null) 'do / ${el.doActivity}',
            if (el.exitAction != null) 'exit / ${el.exitAction}',
          ];
          _text(canvas, lines.join('\n'), Rect.fromLTWH(r.left + 8, r.top + 36, r.width - 16, r.height - 40), align: TextAlign.left, fontSize: 10);
        }

      case UmlElementKind.lifeline:
        final head = Rect.fromLTWH(r.left, r.top, r.width, 40);
        canvas.drawRect(head, Paint()..color = umlTheme.behavioralFill);
        canvas.drawRect(head, stroke);
        _text(canvas, el.name, head.deflate(4), bold: true, underline: true, fontSize: 11);
        _drawDashedLine(canvas, Offset(r.center.dx, head.bottom), Offset(r.center.dx, r.bottom), stroke);

      case UmlElementKind.combinedFragment || UmlElementKind.interactionUse:
        canvas.drawRect(r, stroke);
        final op = el.kind == UmlElementKind.interactionUse ? 'ref' : (el.fragmentOperator ?? 'alt');
        final tab = Path()
          ..moveTo(r.left, r.top)
          ..lineTo(r.left + 58, r.top)
          ..lineTo(r.left + 58, r.top + 16)
          ..lineTo(r.left + 48, r.top + 24)
          ..lineTo(r.left, r.top + 24)
          ..close();
        canvas.drawPath(tab, Paint()..color = umlTheme.containerFill);
        canvas.drawPath(tab, stroke);
        _text(canvas, op, Rect.fromLTWH(r.left + 4, r.top + 2, 48, 18), fontSize: 10, bold: true);
        if (el.kind == UmlElementKind.interactionUse) _text(canvas, el.name, r.deflate(12));

      case UmlElementKind.timingTimeline:
        canvas.drawRect(r, Paint()..color = umlTheme.containerFill.withValues(alpha: 0.4));
        canvas.drawRect(r, stroke);
        _text(canvas, el.name, Rect.fromLTWH(r.left + 8, r.top + 6, 110, r.height - 12), bold: true, fontSize: 11);
        final chart = Rect.fromLTWH(r.left + 124, r.top + 18, r.width - 140, r.height - 42);
        // Time ruler ticks.
        canvas.drawLine(chart.bottomLeft, chart.bottomRight, stroke);
        for (var i = 0; i <= 5; i++) {
          final x = chart.left + chart.width * (i / 5);
          canvas.drawLine(Offset(x, chart.bottom), Offset(x, chart.bottom + 5), stroke);
          _text(canvas, '${i}t', Rect.fromLTWH(x - 14, chart.bottom + 6, 28, 14), fontSize: 9);
        }
        // Stepped state waveform.
        final intervals = el.timingIntervals;
        if (intervals.isNotEmpty) {
          final maxT = intervals.map((i) => i.endTick).reduce(math.max).clamp(1.0, 1e6);
          final states = intervals.map((i) => i.stateName).toSet().toList();
          final wave = Path();
          for (var i = 0; i < intervals.length; i++) {
            final iv = intervals[i];
            final x1 = chart.left + (iv.startTick / maxT) * chart.width;
            final x2 = chart.left + (iv.endTick / maxT) * chart.width;
            final sIdx = states.indexOf(iv.stateName);
            final y = chart.bottom - 12 - (states.length <= 1 ? 0.5 : sIdx / (states.length - 1)) * (chart.height - 24);
            if (i == 0) {
              wave.moveTo(x1, y);
            } else {
              wave.lineTo(x1, y);
            }
            wave.lineTo(x2, y);
            _text(canvas, iv.stateName, Rect.fromLTWH(x1, y - 16, math.max(40, x2 - x1), 14), fontSize: 9);
          }
          canvas.drawPath(
            wave,
            Paint()
              ..color = umlTheme.accentColor
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.0,
          );
        }

      default:
        canvas.drawRect(r, Paint()..color = umlTheme.containerFill.withValues(alpha: 0.45));
        canvas.drawRect(r, stroke);
        _text(canvas, el.name, r.deflate(6), fontSize: 11);
    }
  }

  @override
  void paintConnection(Canvas canvas, DiagramConnection connection, DiagramPaintContext context) {
    final wps = connection.waypoints;
    if (wps.length < 2) return;
    final rel = connection.businessObject;
    final kind = rel is UmlRelationship ? rel.kind : UmlRelationshipKind.association;
    final dashed = const <UmlRelationshipKind>{
      UmlRelationshipKind.dependency,
      UmlRelationshipKind.realization,
      UmlRelationshipKind.include,
      UmlRelationshipKind.extend,
      UmlRelationshipKind.replyMessage,
      UmlRelationshipKind.packageImport,
      UmlRelationshipKind.packageMerge,
      UmlRelationshipKind.noteLink,
    }.contains(kind);

    final path = Path()..moveTo(wps.first.x, wps.first.y);
    for (final p in wps.skip(1)) {
      path.lineTo(p.x, p.y);
    }
    final paint = Paint()
      ..color = umlTheme.strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    if (dashed) {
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

    final a = Offset(wps[wps.length - 2].x, wps[wps.length - 2].y);
    final b = Offset(wps.last.x, wps.last.y);
    final angle = math.atan2(b.dy - a.dy, b.dx - a.dx);
    if (kind == UmlRelationshipKind.generalization || kind == UmlRelationshipKind.realization) {
      final tri = Path()
        ..moveTo(b.dx, b.dy)
        ..lineTo(b.dx - 11 * math.cos(angle - 0.45), b.dy - 11 * math.sin(angle - 0.45))
        ..lineTo(b.dx - 11 * math.cos(angle + 0.45), b.dy - 11 * math.sin(angle + 0.45))
        ..close();
      canvas.drawPath(tri, Paint()..color = umlTheme.classifierFill);
      canvas.drawPath(tri, paint);
    } else if (kind != UmlRelationshipKind.association && kind != UmlRelationshipKind.link) {
      final head = Path()
        ..moveTo(b.dx - 9 * math.cos(angle - 0.45), b.dy - 9 * math.sin(angle - 0.45))
        ..lineTo(b.dx, b.dy)
        ..lineTo(b.dx - 9 * math.cos(angle + 0.45), b.dy - 9 * math.sin(angle + 0.45));
      canvas.drawPath(head, paint);
    }

    final label = (connection.metadata['name'] as String?) ?? '';
    if (label.isNotEmpty) {
      final mid = Offset((wps.first.x + wps.last.x) / 2, (wps.first.y + wps.last.y) / 2 - 12);
      _text(canvas, label, Rect.fromCenter(center: mid, width: 120, height: 18), fontSize: 10);
    }
  }

  void _drawDashedLine(Canvas canvas, Offset a, Offset b, Paint paint) {
    final len = (b - a).distance;
    if (len < 1) return;
    final dir = (b - a) / len;
    var d = 0.0;
    while (d < len) {
      canvas.drawLine(a + dir * d, a + dir * math.min(d + 6, len), paint);
      d += 10;
    }
  }

  void _text(
    Canvas canvas,
    String text,
    Rect rect, {
    TextAlign align = TextAlign.center,
    bool bold = false,
    bool italic = false,
    bool underline = false,
    double fontSize = 11.5,
  }) {
    if (text.isEmpty) return;
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: umlTheme.textColor,
          fontSize: fontSize,
          fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
          fontStyle: italic ? FontStyle.italic : FontStyle.normal,
          decoration: underline ? TextDecoration.underline : TextDecoration.none,
        ),
      ),
      textAlign: align,
      textDirection: TextDirection.ltr,
      maxLines: 3,
      ellipsis: '…',
    )..layout(maxWidth: math.max(8, rect.width));
    final dx = align == TextAlign.left ? rect.left : rect.left + (rect.width - tp.width) / 2;
    final dy = rect.top + (rect.height - tp.height) / 2;
    tp.paint(canvas, Offset(dx, dy));
  }
}
