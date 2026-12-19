import 'dart:math' as math;

import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../model/uml_model.dart';
import '../scene/uml_scene_builder.dart';

/// Pure-Dart SVG exporter covering all 14 UML diagram types.
final class UmlSvgExporter {
  const UmlSvgExporter();

  String export(UmlModel model, UmlDiagram diagram, {bool dark = false, double padding = 28}) {
    final scene = DiagramScene();
    const UmlSceneBuilder().build(model, diagram, scene);
    final items = scene.elementRegistry.getAll().where((e) => !e.isRoot).toList();
    if (items.isEmpty) {
      scene.dispose();
      return '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64"/>';
    }
    var bounds = items.first.bounds;
    for (final e in items.skip(1)) {
      bounds = bounds.union(e.bounds);
    }
    final bg = dark ? '#0F172A' : '#FFFFFF';
    final fg = dark ? '#E2E8F0' : '#0F172A';
    final stroke = dark ? '#94A3B8' : '#334155';
    final fill = dark ? '#1E293B' : '#FFFFFF';
    final containerFill = dark ? '#0F172A' : '#F1F5F9';
    final behavioralFill = dark ? '#172554' : '#EFF6FF';
    final accent = dark ? '#60A5FA' : '#2563EB';
    final w = bounds.width + padding * 2;
    final h = bounds.height + padding * 2;
    final sb = StringBuffer()
      ..writeln(
        '<svg xmlns="http://www.w3.org/2000/svg" '
        'viewBox="${bounds.x - padding} ${bounds.y - padding} $w $h" width="$w" height="$h">',
      )
      ..writeln(
        '<rect x="${bounds.x - padding}" y="${bounds.y - padding}" width="$w" height="$h" fill="$bg"/>',
      );

    for (final s in items.whereType<DiagramShape>()) {
      final bo = s.businessObject;
      if (bo is! UmlElement) continue;
      _writeShape(sb, s, bo, fg: fg, stroke: stroke, fill: fill, containerFill: containerFill, behavioralFill: behavioralFill, accent: accent);
    }
    for (final c in items.whereType<DiagramConnection>()) {
      if (c.waypoints.length < 2) continue;
      _writeConnection(sb, c, fg: fg, stroke: stroke, bgFill: fill);
    }
    sb.writeln('</svg>');
    scene.dispose();
    return sb.toString();
  }

  void _writeShape(
    StringBuffer sb,
    DiagramShape s,
    UmlElement el, {
    required String fg,
    required String stroke,
    required String fill,
    required String containerFill,
    required String behavioralFill,
    required String accent,
  }) {
    final x = s.x;
    final y = s.y;
    final w = s.width;
    final h = s.height;
    final cx = x + w / 2;
    final cy = y + h / 2;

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
        sb.writeln('<rect x="$x" y="$y" width="$w" height="$h" fill="$fill" stroke="$stroke" stroke-width="1.5"/>');
        final stereo = el.stereotype ?? switch (el.kind) {
          UmlElementKind.umlInterface => 'interface',
          UmlElementKind.enumeration => 'enumeration',
          UmlElementKind.dataType => 'dataType',
          UmlElementKind.stereotype => 'stereotype',
          UmlElementKind.metaclass => 'metaclass',
          UmlElementKind.collaboration => 'collaboration',
          _ => null,
        };
        var curY = y + 16;
        if (stereo != null) {
          sb.writeln('<text x="$cx" y="$curY" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="9.5">&#171;${_esc(stereo)}&#187;</text>');
          curY += 14;
        }
        final fontStyle = el.kind == UmlElementKind.abstractClass ? ' font-style="italic"' : '';
        final textDec = el.kind == UmlElementKind.objectInstance ? ' text-decoration="underline"' : '';
        sb.writeln('<text x="$cx" y="$curY" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="12" font-weight="600"$fontStyle$textDec>${_esc(el.name)}</text>');
        curY += 8;
        if (el.attributes.isNotEmpty || el.literals.isNotEmpty) {
          sb.writeln('<line x1="$x" y1="$curY" x2="${x + w}" y2="$curY" stroke="$stroke" stroke-width="1.2"/>');
          curY += 14;
          for (final a in el.attributes) {
            if (curY > y + h - 4) break;
            sb.writeln('<text x="${x + 6}" y="$curY" fill="$fg" font-family="sans-serif" font-size="10">${_esc(a.format())}</text>');
            curY += 14;
          }
          for (final lit in el.literals) {
            if (curY > y + h - 4) break;
            sb.writeln('<text x="${x + 6}" y="$curY" fill="$fg" font-family="sans-serif" font-size="10">${_esc(lit)}</text>');
            curY += 14;
          }
          curY -= 8;
        }
        if (el.operations.isNotEmpty && curY + 8 < y + h) {
          sb.writeln('<line x1="$x" y1="$curY" x2="${x + w}" y2="$curY" stroke="$stroke" stroke-width="1.2"/>');
          curY += 14;
          for (final op in el.operations) {
            if (curY > y + h - 4) break;
            sb.writeln('<text x="${x + 6}" y="$curY" fill="$fg" font-family="sans-serif" font-size="10">${_esc(op.format())}</text>');
            curY += 14;
          }
        }

      case UmlElementKind.umlPackage || UmlElementKind.profile:
        final tw = math.min(110.0, w * 0.45);
        sb
          ..writeln('<rect x="$x" y="$y" width="$tw" height="20" fill="$containerFill" stroke="$stroke" stroke-width="1.4"/>')
          ..writeln('<rect x="$x" y="${y + 20}" width="$w" height="${h - 20}" fill="$containerFill" fill-opacity="0.65" stroke="$stroke" stroke-width="1.4"/>')
          ..writeln('<text x="${x + tw / 2}" y="${y + 14}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="10" font-weight="600">${_esc(el.kind == UmlElementKind.profile ? "«profile» ${el.name}" : el.name)}</text>');

      case UmlElementKind.component || UmlElementKind.artifact:
        sb
          ..writeln('<rect x="$x" y="$y" width="$w" height="$h" fill="$fill" stroke="$stroke" stroke-width="1.5"/>')
          ..writeln('<rect x="${x + w - 22}" y="${y + 8}" width="14" height="18" fill="none" stroke="$stroke" stroke-width="1.2"/>')
          ..writeln('<rect x="${x + w - 26}" y="${y + 11}" width="8" height="4" fill="$fill" stroke="$stroke" stroke-width="1.2"/>')
          ..writeln('<rect x="${x + w - 26}" y="${y + 19}" width="8" height="4" fill="$fill" stroke="$stroke" stroke-width="1.2"/>')
          ..writeln('<text x="$cx" y="${y + 38}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="9.5">&#171;${_esc(el.kind.name)}&#187;</text>')
          ..writeln('<text x="$cx" y="${y + 56}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="12" font-weight="600">${_esc(el.name)}</text>');

      case UmlElementKind.actor:
        sb
          ..writeln('<circle cx="$cx" cy="${y + 14}" r="10" fill="none" stroke="$stroke" stroke-width="1.5"/>')
          ..writeln('<line x1="$cx" y1="${y + 24}" x2="$cx" y2="${y + 52}" stroke="$stroke" stroke-width="1.5"/>')
          ..writeln('<line x1="${cx - 16}" y1="${y + 34}" x2="${cx + 16}" y2="${y + 34}" stroke="$stroke" stroke-width="1.5"/>')
          ..writeln('<line x1="$cx" y1="${y + 52}" x2="${cx - 14}" y2="${y + 70}" stroke="$stroke" stroke-width="1.5"/>')
          ..writeln('<line x1="$cx" y1="${y + 52}" x2="${cx + 14}" y2="${y + 70}" stroke="$stroke" stroke-width="1.5"/>')
          ..writeln('<text x="$cx" y="${y + h - 4}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="10.5">${_esc(el.name)}</text>');

      case UmlElementKind.useCase:
        sb
          ..writeln('<ellipse cx="$cx" cy="$cy" rx="${w / 2}" ry="${h / 2}" fill="$behavioralFill" stroke="$stroke" stroke-width="1.5"/>')
          ..writeln('<text x="$cx" y="${cy + 4}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="11">${_esc(el.name)}</text>');

      case UmlElementKind.activityInitial || UmlElementKind.stateInitial:
        sb.writeln('<circle cx="$cx" cy="$cy" r="${math.min(w, h) / 2}" fill="$stroke"/>');

      case UmlElementKind.activityFinal || UmlElementKind.stateFinal:
        final rad = math.min(w, h) / 2;
        sb
          ..writeln('<circle cx="$cx" cy="$cy" r="$rad" fill="none" stroke="$stroke" stroke-width="1.5"/>')
          ..writeln('<circle cx="$cx" cy="$cy" r="${math.max(2.0, rad - 4)}" fill="$stroke"/>');

      case UmlElementKind.flowFinal:
        final rad = math.min(w, h) / 2;
        final o = rad * 0.6;
        sb
          ..writeln('<circle cx="$cx" cy="$cy" r="$rad" fill="none" stroke="$stroke" stroke-width="1.5"/>')
          ..writeln('<line x1="${cx - o}" y1="${cy - o}" x2="${cx + o}" y2="${cy + o}" stroke="$stroke" stroke-width="1.5"/>')
          ..writeln('<line x1="${cx - o}" y1="${cy + o}" x2="${cx + o}" y2="${cy - o}" stroke="$stroke" stroke-width="1.5"/>');

      case UmlElementKind.decisionNode || UmlElementKind.mergeNode || UmlElementKind.stateChoice:
        sb.writeln('<polygon points="$cx,$y ${x + w},$cy $cx,${y + h} $x,$cy" fill="$fill" stroke="$stroke" stroke-width="1.5"/>');

      case UmlElementKind.forkNode || UmlElementKind.joinNode:
        sb.writeln('<rect x="$x" y="$y" width="$w" height="$h" fill="$stroke"/>');

      case UmlElementKind.action || UmlElementKind.state || UmlElementKind.compositeState:
        sb
          ..writeln('<rect x="$x" y="$y" width="$w" height="$h" rx="14" fill="$behavioralFill" stroke="$stroke" stroke-width="1.5"/>')
          ..writeln('<text x="$cx" y="${y + 22}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="11.5" font-weight="600">${_esc(el.name)}</text>');
        if (el.entryAction != null || el.doActivity != null || el.exitAction != null) {
          sb.writeln('<line x1="$x" y1="${y + 32}" x2="${x + w}" y2="${y + 32}" stroke="$stroke" stroke-width="1.2"/>');
          var ly = y + 46;
          if (el.entryAction != null) {
            sb.writeln('<text x="${x + 8}" y="$ly" fill="$fg" font-family="sans-serif" font-size="10">${_esc("entry / ${el.entryAction}")}</text>');
            ly += 14;
          }
          if (el.doActivity != null) {
            sb.writeln('<text x="${x + 8}" y="$ly" fill="$fg" font-family="sans-serif" font-size="10">${_esc("do / ${el.doActivity}")}</text>');
            ly += 14;
          }
          if (el.exitAction != null) {
            sb.writeln('<text x="${x + 8}" y="$ly" fill="$fg" font-family="sans-serif" font-size="10">${_esc("exit / ${el.exitAction}")}</text>');
          }
        }

      case UmlElementKind.lifeline:
        sb
          ..writeln('<rect x="$x" y="$y" width="$w" height="40" fill="$behavioralFill" stroke="$stroke" stroke-width="1.5"/>')
          ..writeln('<text x="$cx" y="${y + 24}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="11" font-weight="600" text-decoration="underline">${_esc(el.name)}</text>')
          ..writeln('<line x1="$cx" y1="${y + 40}" x2="$cx" y2="${y + h}" stroke="$stroke" stroke-width="1.4" stroke-dasharray="6,4"/>');

      case UmlElementKind.combinedFragment || UmlElementKind.interactionUse:
        final op = el.kind == UmlElementKind.interactionUse ? 'ref' : (el.fragmentOperator ?? 'alt');
        sb
          ..writeln('<rect x="$x" y="$y" width="$w" height="$h" fill="none" stroke="$stroke" stroke-width="1.5"/>')
          ..writeln('<polygon points="$x,$y ${x + 58},$y ${x + 58},${y + 16} ${x + 48},${y + 24} $x,${y + 24}" fill="$containerFill" stroke="$stroke" stroke-width="1.2"/>')
          ..writeln('<text x="${x + 26}" y="${y + 16}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="10" font-weight="600">${_esc(op)}</text>');
        if (el.kind == UmlElementKind.interactionUse) {
          sb.writeln('<text x="$cx" y="${cy + 4}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="11">${_esc(el.name)}</text>');
        }

      case UmlElementKind.timingTimeline:
        final chartX = x + 124;
        final chartY = y + 18;
        final chartW = math.max(10.0, w - 140);
        final chartH = math.max(10.0, h - 42);
        final chartBottom = chartY + chartH;
        sb
          ..writeln('<rect x="$x" y="$y" width="$w" height="$h" fill="$containerFill" fill-opacity="0.4" stroke="$stroke" stroke-width="1.4"/>')
          ..writeln('<text x="${x + 62}" y="${cy + 4}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="11" font-weight="600">${_esc(el.name)}</text>')
          ..writeln('<line x1="$chartX" y1="$chartBottom" x2="${chartX + chartW}" y2="$chartBottom" stroke="$stroke" stroke-width="1.2"/>');
        for (var i = 0; i <= 5; i++) {
          final tx = chartX + chartW * (i / 5);
          sb
            ..writeln('<line x1="$tx" y1="$chartBottom" x2="$tx" y2="${chartBottom + 5}" stroke="$stroke" stroke-width="1"/>')
            ..writeln('<text x="$tx" y="${chartBottom + 16}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="9">${i}t</text>');
        }
        final intervals = el.timingIntervals;
        if (intervals.isNotEmpty) {
          final maxT = intervals.map((i) => i.endTick).reduce(math.max).clamp(1.0, 1e6);
          final states = intervals.map((i) => i.stateName).toSet().toList();
          final pathBuf = StringBuffer();
          for (var i = 0; i < intervals.length; i++) {
            final iv = intervals[i];
            final x1 = chartX + (iv.startTick / maxT) * chartW;
            final x2 = chartX + (iv.endTick / maxT) * chartW;
            final sIdx = states.indexOf(iv.stateName);
            final wy = chartBottom - 12 - (states.length <= 1 ? 0.5 : sIdx / (states.length - 1)) * math.max(1.0, chartH - 24);
            pathBuf.write(i == 0 ? 'M$x1,$wy ' : 'L$x1,$wy ');
            pathBuf.write('L$x2,$wy ');
            sb.writeln('<text x="${(x1 + x2) / 2}" y="${wy - 6}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="9">${_esc(iv.stateName)}</text>');
          }
          sb.writeln('<path d="${pathBuf.toString().trim()}" fill="none" stroke="$accent" stroke-width="2"/>');
        }

      default:
        sb
          ..writeln('<rect x="$x" y="$y" width="$w" height="$h" rx="6" fill="$fill" stroke="$stroke" stroke-width="1.4"/>')
          ..writeln('<text x="$cx" y="${cy + 4}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="11.5">${_esc(el.name)}</text>');
    }
  }

  void _writeConnection(
    StringBuffer sb,
    DiagramConnection c, {
    required String fg,
    required String stroke,
    required String bgFill,
  }) {
    final wps = c.waypoints;
    final rel = c.businessObject;
    final kind = rel is UmlRelationship ? rel.kind : UmlRelationshipKind.association;
    final dashed = const <UmlRelationshipKind>{
      UmlRelationshipKind.dependency,
      UmlRelationshipKind.realization,
      UmlRelationshipKind.include,
      UmlRelationshipKind.extend,
      UmlRelationshipKind.asyncMessage,
      UmlRelationshipKind.replyMessage,
      UmlRelationshipKind.packageImport,
      UmlRelationshipKind.packageMerge,
      UmlRelationshipKind.noteLink,
    }.contains(kind);
    final pts = wps.map((p) => '${p.x},${p.y}').join(' ');
    final dashAttr = dashed ? ' stroke-dasharray="6,4"' : '';
    sb.writeln('<polyline points="$pts" fill="none" stroke="$stroke" stroke-width="1.4"$dashAttr/>');

    // Source diamond for aggregation (hollow) / composition (filled).
    if (kind == UmlRelationshipKind.aggregation || kind == UmlRelationshipKind.composition) {
      final p0 = wps.first;
      final p1 = wps[1];
      final sa = math.atan2(p1.y - p0.y, p1.x - p0.x);
      const len = 9.0;
      const spread = 0.45;
      final m1x = p0.x + len * math.cos(sa - spread);
      final m1y = p0.y + len * math.sin(sa - spread);
      final tipX = p0.x + (len * 1.8) * math.cos(sa);
      final tipY = p0.y + (len * 1.8) * math.sin(sa);
      final m2x = p0.x + len * math.cos(sa + spread);
      final m2y = p0.y + len * math.sin(sa + spread);
      final dFill = kind == UmlRelationshipKind.composition ? stroke : bgFill;
      sb.writeln('<polygon points="${p0.x},${p0.y} $m1x,$m1y $tipX,$tipY $m2x,$m2y" fill="$dFill" stroke="$stroke" stroke-width="1.3"/>');
    }

    // Target marker.
    final a = wps[wps.length - 2];
    final b = wps.last;
    final angle = math.atan2(b.y - a.y, b.x - a.x);
    if (kind == UmlRelationshipKind.generalization || kind == UmlRelationshipKind.realization) {
      final x1 = b.x - 11 * math.cos(angle - 0.45);
      final y1 = b.y - 11 * math.sin(angle - 0.45);
      final x2 = b.x - 11 * math.cos(angle + 0.45);
      final y2 = b.y - 11 * math.sin(angle + 0.45);
      sb.writeln('<polygon points="${b.x},${b.y} $x1,$y1 $x2,$y2" fill="$bgFill" stroke="$stroke" stroke-width="1.3"/>');
    } else if (kind == UmlRelationshipKind.syncMessage) {
      final x1 = b.x - 10 * math.cos(angle - 0.42);
      final y1 = b.y - 10 * math.sin(angle - 0.42);
      final x2 = b.x - 10 * math.cos(angle + 0.42);
      final y2 = b.y - 10 * math.sin(angle + 0.42);
      sb.writeln('<polygon points="${b.x},${b.y} $x1,$y1 $x2,$y2" fill="$stroke"/>');
    } else if (kind == UmlRelationshipKind.destroyMessage) {
      sb
        ..writeln('<line x1="${b.x - 7}" y1="${b.y - 7}" x2="${b.x + 7}" y2="${b.y + 7}" stroke="$stroke" stroke-width="1.8"/>')
        ..writeln('<line x1="${b.x - 7}" y1="${b.y + 7}" x2="${b.x + 7}" y2="${b.y - 7}" stroke="$stroke" stroke-width="1.8"/>');
    } else if (kind != UmlRelationshipKind.association &&
        kind != UmlRelationshipKind.link &&
        kind != UmlRelationshipKind.aggregation &&
        kind != UmlRelationshipKind.composition &&
        kind != UmlRelationshipKind.communicationPath &&
        kind != UmlRelationshipKind.noteLink) {
      final x1 = b.x - 9 * math.cos(angle - 0.45);
      final y1 = b.y - 9 * math.sin(angle - 0.45);
      final x2 = b.x - 9 * math.cos(angle + 0.45);
      final y2 = b.y - 9 * math.sin(angle + 0.45);
      sb.writeln('<polyline points="$x1,$y1 ${b.x},${b.y} $x2,$y2" fill="none" stroke="$stroke" stroke-width="1.3"/>');
    }

    final label = (c.metadata['name'] as String?) ?? '';
    if (label.isNotEmpty) {
      final midIdx = wps.length ~/ 2;
      final mx = (wps[midIdx - 1].x + wps[midIdx].x) / 2;
      final my = (wps[midIdx - 1].y + wps[midIdx].y) / 2 - 8;
      sb.writeln('<text x="$mx" y="$my" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="10">${_esc(label)}</text>');
    }
    if (rel is UmlRelationship) {
      final p0 = wps.first;
      final p1 = wps[1];
      final sa = math.atan2(p1.y - p0.y, p1.x - p0.x);
      final snx = -math.sin(sa);
      final sny = math.cos(sa);
      final sMult = rel.sourceMultiplicity;
      if (sMult != null && sMult.isNotEmpty) {
        sb.writeln('<text x="${p0.x + 18 * math.cos(sa) + snx * 12}" y="${p0.y + 18 * math.sin(sa) + sny * 12}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="9.5">${_esc(sMult)}</text>');
      }
      final sRole = rel.sourceRole;
      if (sRole != null && sRole.isNotEmpty) {
        sb.writeln('<text x="${p0.x + 24 * math.cos(sa) - snx * 12}" y="${p0.y + 24 * math.sin(sa) - sny * 12}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="9.5">${_esc(sRole)}</text>');
      }
      final tnx = -math.sin(angle);
      final tny = math.cos(angle);
      final tMult = rel.targetMultiplicity;
      if (tMult != null && tMult.isNotEmpty) {
        sb.writeln('<text x="${b.x - 18 * math.cos(angle) + tnx * 12}" y="${b.y - 18 * math.sin(angle) + tny * 12}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="9.5">${_esc(tMult)}</text>');
      }
      final tRole = rel.targetRole;
      if (tRole != null && tRole.isNotEmpty) {
        sb.writeln('<text x="${b.x - 24 * math.cos(angle) - tnx * 12}" y="${b.y - 24 * math.sin(angle) - tny * 12}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="9.5">${_esc(tRole)}</text>');
      }
    }
  }

  String _esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
}
