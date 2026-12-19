import 'dart:math' as math;

import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../model/cmmn_model.dart';
import '../scene/cmmn_scene_builder.dart';

/// Pure-Dart SVG exporter for CMMN 1.1 diagrams.
final class CmmnSvgExporter {
  const CmmnSvgExporter();

  String export(CmmnDefinitions defs, {bool dark = false, double padding = 28}) {
    final scene = DiagramScene();
    const CmmnSceneBuilder().build(defs, scene);
    final items = scene.elementRegistry
        .getAll()
        .where((e) => !e.isRoot && !e.hidden)
        .toList();
    if (items.isEmpty) {
      scene.dispose();
      return '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64"/>';
    }
    var bounds = items.first.bounds;
    for (final e in items.skip(1)) {
      bounds = bounds.union(e.bounds);
    }

    final bg = dark ? '#0F172A' : '#FFFFFF';
    final fg = dark ? '#E2E8F0' : '#1E293B';
    final stroke = dark ? '#94A3B8' : '#334155';
    final casePlanFill = dark ? '#0F172A' : '#F8FAFC';
    final stageFill = dark ? '#1E293B' : '#FFFFFF';
    final taskFill = dark ? '#172554' : '#EFF6FF';
    final milestoneFill = dark ? '#064E3B' : '#ECFDF5';
    final caseFileFill = dark ? '#451A03' : '#FFFBEB';
    final labelBg = dark ? '#0F172A' : '#FFFFFF';

    final w = bounds.width + padding * 2;
    final h = bounds.height + padding * 2;
    final vx = bounds.x - padding;
    final vy = bounds.y - padding;
    final sb = StringBuffer()
      ..writeln(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="${_n(vx)} ${_n(vy)} ${_n(w)} ${_n(h)}" width="${_n(w)}" height="${_n(h)}">',
      )
      ..writeln('<defs>')
      ..writeln(
        '  <marker id="cmmn-sentry-arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">',
      )
      ..writeln('    <path d="M 1 1 L 9 5 L 1 9" fill="none" stroke="$stroke" stroke-width="1.4"/>')
      ..writeln('  </marker>')
      ..writeln('</defs>')
      ..writeln('<rect x="${_n(vx)}" y="${_n(vy)}" width="${_n(w)}" height="${_n(h)}" fill="$bg"/>');

    final shapes = items.whereType<DiagramShape>().toList();
    final connections = items.whereType<DiagramConnection>().toList();

    int depthOf(DiagramElement el) {
      var depth = 0;
      var cur = el.parent;
      while (cur is DiagramElement && depth < 32) {
        final node = cur as DiagramElement;
        if (node.isRoot) break;
        depth++;
        cur = node.parent;
      }
      return depth;
    }

    final casePlans = shapes.where((s) => s.businessObject is CmmnCasePlanModel).toList();
    final stages = shapes
        .where((s) => s.businessObject is CmmnPlanItem && (s.businessObject! as CmmnPlanItem).kind == CmmnPlanItemKind.stage)
        .toList()
      ..sort((a, b) => depthOf(a).compareTo(depthOf(b)));
    final leafShapes = shapes
        .where((s) => s.businessObject is! CmmnCasePlanModel && s.businessObject is! CmmnCriterion && !(s.businessObject is CmmnPlanItem && (s.businessObject! as CmmnPlanItem).kind == CmmnPlanItemKind.stage))
        .toList();
    final criteria = shapes.where((s) => s.businessObject is CmmnCriterion).toList();

    for (final s in casePlans) {
      _renderCasePlan(sb, s, casePlanFill, stroke, fg);
    }
    for (final s in stages) {
      _renderStage(sb, s, stageFill, stroke, fg);
    }
    for (final s in leafShapes) {
      final bo = s.businessObject;
      if (bo is CmmnPlanItem && bo.kind == CmmnPlanItemKind.task) {
        _renderTask(sb, s, bo, taskFill, stroke, fg);
      } else if (bo is CmmnPlanItem && bo.kind == CmmnPlanItemKind.milestone) {
        _renderMilestone(sb, s, bo, milestoneFill, stroke, fg);
      } else if (bo is CmmnPlanItem && bo.kind == CmmnPlanItemKind.eventListener) {
        _renderEventListener(sb, s, bo, stageFill, stroke, fg);
      } else if (bo is CmmnCaseFileItem) {
        _renderCaseFileItem(sb, s, bo, caseFileFill, stroke, fg);
      } else if (bo is CmmnTextAnnotation) {
        _renderTextAnnotation(sb, s, bo, stroke, fg);
      }
    }

    for (final c in connections) {
      if (c.waypoints.length < 2) continue;
      final pts = c.waypoints.map((p) => '${_n(p.x)},${_n(p.y)}').join(' ');
      final isSentryLink = c.type == CmmnSceneBuilder.onPartType;
      final marker = isSentryLink ? ' marker-end="url(#cmmn-sentry-arrow)"' : '';
      final dash = isSentryLink ? '5,4' : '2,3';
      sb.writeln(
        '<polyline points="$pts" fill="none" stroke="$stroke" stroke-width="1.3" stroke-dasharray="$dash"$marker/>',
      );
      final label = (c.metadata['name'] as String?) ?? '';
      if (isSentryLink && label.isNotEmpty) {
        final mid = _midpoint(c.waypoints);
        final lw = math.max(36.0, label.length * 6.0 + 10.0);
        sb.writeln(
          '<rect x="${_n(mid.x - lw / 2)}" y="${_n(mid.y - 16)}" width="${_n(lw)}" height="14" rx="4" fill="$labelBg" fill-opacity="0.88"/>',
        );
        sb.writeln(
          '<text x="${_n(mid.x)}" y="${_n(mid.y - 6)}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="9.5">${_esc(label)}</text>',
        );
      }
    }

    for (final s in criteria) {
      final cr = s.businessObject! as CmmnCriterion;
      final cx = s.x + s.width / 2;
      final cy = s.y + s.height / 2;
      final cf = cr.kind == CmmnCriterionKind.exit ? stroke : stageFill;
      sb.writeln(
        '<polygon points="${_n(cx)},${_n(s.y)} ${_n(s.x + s.width)},${_n(cy)} ${_n(cx)},${_n(s.y + s.height)} ${_n(s.x)},${_n(cy)}" fill="$cf" stroke="$stroke" stroke-width="1.4"/>',
      );
    }

    sb.writeln('</svg>');
    scene.dispose();
    return sb.toString();
  }

  void _renderCasePlan(
    StringBuffer sb,
    DiagramShape s,
    String fill,
    String stroke,
    String fg,
  ) {
    final tabW = math.min(200.0, s.width * 0.48);
    final tabSlope = math.min(214.0, s.width * 0.52);
    final d =
        'M ${_n(s.x)} ${_n(s.y + 22)} '
        'L ${_n(s.x)} ${_n(s.y + 4)} '
        'Q ${_n(s.x)} ${_n(s.y)} ${_n(s.x + 6)} ${_n(s.y)} '
        'L ${_n(s.x + tabW)} ${_n(s.y)} '
        'L ${_n(s.x + tabSlope)} ${_n(s.y + 22)} Z';
    sb.writeln('<path d="$d" fill="$fill" stroke="$stroke" stroke-width="1.5"/>');
    sb.writeln(
      '<rect x="${_n(s.x)}" y="${_n(s.y + 22)}" width="${_n(s.width)}" height="${_n(math.max(0.0, s.height - 22))}" fill="$fill" fill-opacity="0.72" stroke="$stroke" stroke-width="1.5"/>',
    );
    final label = (s.metadata['name'] as String?) ?? '';
    if (label.isNotEmpty) {
      sb.writeln(
        '<text x="${_n(s.x + 10)}" y="${_n(s.y + 15)}" text-anchor="start" fill="$fg" font-family="sans-serif" font-size="11" font-weight="600">${_esc(label)}</text>',
      );
    }
  }

  void _renderStage(
    StringBuffer sb,
    DiagramShape s,
    String fill,
    String stroke,
    String fg,
  ) {
    final p = s.businessObject! as CmmnPlanItem;
    final ch = math.min(12.0, math.min(s.width, s.height) / 4);
    final pts = [
      '${_n(s.x + ch)},${_n(s.y)}',
      '${_n(s.x + s.width - ch)},${_n(s.y)}',
      '${_n(s.x + s.width)},${_n(s.y + ch)}',
      '${_n(s.x + s.width)},${_n(s.y + s.height - ch)}',
      '${_n(s.x + s.width - ch)},${_n(s.y + s.height)}',
      '${_n(s.x + ch)},${_n(s.y + s.height)}',
      '${_n(s.x)},${_n(s.y + s.height - ch)}',
      '${_n(s.x)},${_n(s.y + ch)}',
    ].join(' ');
    final dash = p.isDiscretionary ? ' stroke-dasharray="6,4"' : '';
    sb.writeln(
      '<polygon points="$pts" fill="$fill" fill-opacity="0.92" stroke="$stroke" stroke-width="1.5"$dash/>',
    );
    final label = (s.metadata['name'] as String?) ?? p.name;
    if (label.isNotEmpty) {
      sb.writeln(
        '<text x="${_n(s.x + s.width / 2)}" y="${_n(s.y + 20)}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="11.5" font-weight="600">${_esc(label)}</text>',
      );
    }
    if (s.collapsed || p.collapsed) {
      final bx = s.x + s.width / 2 - 7;
      final by = s.y + s.height - 18;
      sb.writeln(
        '<rect x="${_n(bx)}" y="${_n(by)}" width="14" height="14" rx="2" fill="$fill" stroke="$stroke" stroke-width="1.2"/>',
      );
      sb.writeln(
        '<path d="M ${_n(bx + 7)} ${_n(by + 3)} V ${_n(by + 11)} M ${_n(bx + 3)} ${_n(by + 7)} H ${_n(bx + 11)}" stroke="$stroke" stroke-width="1.3"/>',
      );
    }
    _renderItemControls(sb, s, p, fg, shiftForCollapse: s.collapsed || p.collapsed);
  }

  void _renderTask(
    StringBuffer sb,
    DiagramShape s,
    CmmnPlanItem p,
    String fill,
    String stroke,
    String fg,
  ) {
    final dash = p.isDiscretionary ? ' stroke-dasharray="6,4"' : '';
    sb.writeln(
      '<rect x="${_n(s.x)}" y="${_n(s.y)}" width="${_n(s.width)}" height="${_n(s.height)}" rx="10" fill="$fill" stroke="$stroke" stroke-width="1.5"$dash/>',
    );
    _renderTaskIcon(sb, s.x + 8, s.y + 7, p.taskKind, stroke);
    final label = (s.metadata['name'] as String?) ?? p.name;
    if (label.isNotEmpty) {
      sb.writeln(
        '<text x="${_n(s.x + s.width / 2)}" y="${_n(s.y + s.height / 2 + 4)}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="11.5">${_esc(label)}</text>',
      );
    }
    _renderItemControls(sb, s, p, fg);
  }

  void _renderTaskIcon(
    StringBuffer sb,
    double ox,
    double oy,
    CmmnTaskKind kind,
    String stroke,
  ) {
    switch (kind) {
      case CmmnTaskKind.human:
        sb.writeln(
          '<circle cx="${_n(ox + 6)}" cy="${_n(oy + 4)}" r="2.8" fill="none" stroke="$stroke" stroke-width="1.2"/>',
        );
        sb.writeln(
          '<path d="M ${_n(ox + 1)} ${_n(oy + 12)} C ${_n(ox + 1)} ${_n(oy + 8)} ${_n(ox + 11)} ${_n(oy + 8)} ${_n(ox + 11)} ${_n(oy + 12)}" fill="none" stroke="$stroke" stroke-width="1.2"/>',
        );
      case CmmnTaskKind.process:
        sb.writeln(
          '<path d="M ${_n(ox + 1)} ${_n(oy + 2)} L ${_n(ox + 9)} ${_n(oy + 2)} L ${_n(ox + 12)} ${_n(oy + 6)} L ${_n(ox + 9)} ${_n(oy + 10)} L ${_n(ox + 1)} ${_n(oy + 10)} L ${_n(ox + 4)} ${_n(oy + 6)} Z" fill="none" stroke="$stroke" stroke-width="1.2"/>',
        );
      case CmmnTaskKind.decision:
        sb.writeln(
          '<rect x="${_n(ox + 1)}" y="${_n(oy + 1)}" width="11" height="10" fill="none" stroke="$stroke" stroke-width="1.2"/>',
        );
        sb.writeln(
          '<path d="M ${_n(ox + 1)} ${_n(oy + 4.5)} H ${_n(ox + 12)} M ${_n(ox + 5)} ${_n(oy + 4.5)} V ${_n(oy + 11)}" stroke="$stroke" stroke-width="1"/>',
        );
      case CmmnTaskKind.caseTask:
        sb.writeln(
          '<path d="M ${_n(ox + 1)} ${_n(oy + 3)} H ${_n(ox + 5)} L ${_n(ox + 6.5)} ${_n(oy + 1.5)} H ${_n(ox + 11)} V ${_n(oy + 11)} H ${_n(ox + 1)} Z" fill="none" stroke="$stroke" stroke-width="1.2"/>',
        );
      case CmmnTaskKind.generic:
        break;
    }
  }

  void _renderMilestone(
    StringBuffer sb,
    DiagramShape s,
    CmmnPlanItem p,
    String fill,
    String stroke,
    String fg,
  ) {
    final dash = p.isDiscretionary ? ' stroke-dasharray="6,4"' : '';
    sb.writeln(
      '<rect x="${_n(s.x)}" y="${_n(s.y)}" width="${_n(s.width)}" height="${_n(s.height)}" rx="${_n(s.height / 2)}" fill="$fill" stroke="$stroke" stroke-width="1.5"$dash/>',
    );
    final label = (s.metadata['name'] as String?) ?? p.name;
    if (label.isNotEmpty) {
      sb.writeln(
        '<text x="${_n(s.x + s.width / 2)}" y="${_n(s.y + s.height / 2 + 4)}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="11.5">${_esc(label)}</text>',
      );
    }
    _renderItemControls(sb, s, p, fg);
  }

  void _renderEventListener(
    StringBuffer sb,
    DiagramShape s,
    CmmnPlanItem p,
    String fill,
    String stroke,
    String fg,
  ) {
    final cx = s.x + s.width / 2;
    final cy = s.y + s.height / 2;
    final r = math.min(s.width, s.height) / 2;
    sb.writeln(
      '<circle cx="${_n(cx)}" cy="${_n(cy)}" r="${_n(r)}" fill="$fill" stroke="$stroke" stroke-width="1.5"/>',
    );
    sb.writeln(
      '<circle cx="${_n(cx)}" cy="${_n(cy)}" r="${_n(math.max(1.0, r - 4))}" fill="none" stroke="$stroke" stroke-width="1.1"/>',
    );
    switch (p.eventListenerKind) {
      case CmmnEventListenerKind.timer:
        final tr = math.max(3.0, r - 9);
        sb.writeln(
          '<circle cx="${_n(cx)}" cy="${_n(cy)}" r="${_n(tr)}" fill="none" stroke="$stroke" stroke-width="1.1"/>',
        );
        sb.writeln(
          '<path d="M ${_n(cx)} ${_n(cy - tr + 2.5)} V ${_n(cy)} L ${_n(cx + tr - 3)} ${_n(cy + 2)}" fill="none" stroke="$stroke" stroke-width="1.1"/>',
        );
      case CmmnEventListenerKind.user:
        sb.writeln(
          '<circle cx="${_n(cx)}" cy="${_n(cy - 3.5)}" r="3" fill="none" stroke="$stroke" stroke-width="1.1"/>',
        );
        sb.writeln(
          '<path d="M ${_n(cx - 5.5)} ${_n(cy + 6)} C ${_n(cx - 5.5)} ${_n(cy + 1)} ${_n(cx + 5.5)} ${_n(cy + 1)} ${_n(cx + 5.5)} ${_n(cy + 6)}" fill="none" stroke="$stroke" stroke-width="1.1"/>',
        );
      case CmmnEventListenerKind.generic:
        break;
    }
    final label = (s.metadata['name'] as String?) ?? p.name;
    if (label.isNotEmpty) {
      sb.writeln(
        '<text x="${_n(cx)}" y="${_n(s.y + s.height + 13)}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="10">${_esc(label)}</text>',
      );
    }
  }

  void _renderCaseFileItem(
    StringBuffer sb,
    DiagramShape s,
    CmmnCaseFileItem f,
    String fill,
    String stroke,
    String fg,
  ) {
    final fold = math.min(14.0, math.min(s.width, s.height) / 3);
    final pts = [
      '${_n(s.x)},${_n(s.y)}',
      '${_n(s.x + s.width - fold)},${_n(s.y)}',
      '${_n(s.x + s.width)},${_n(s.y + fold)}',
      '${_n(s.x + s.width)},${_n(s.y + s.height)}',
      '${_n(s.x)},${_n(s.y + s.height)}',
    ].join(' ');
    sb.writeln('<polygon points="$pts" fill="$fill" stroke="$stroke" stroke-width="1.4"/>');
    sb.writeln(
      '<path d="M ${_n(s.x + s.width - fold)} ${_n(s.y)} V ${_n(s.y + fold)} H ${_n(s.x + s.width)}" fill="none" stroke="$stroke" stroke-width="1.2"/>',
    );
    final label = (s.metadata['name'] as String?) ?? f.name;
    if (label.isNotEmpty) {
      sb.writeln(
        '<text x="${_n(s.x + s.width / 2)}" y="${_n(s.y + s.height / 2 + 4)}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="10.5">${_esc(label)}</text>',
      );
    }
  }

  void _renderTextAnnotation(
    StringBuffer sb,
    DiagramShape s,
    CmmnTextAnnotation a,
    String stroke,
    String fg,
  ) {
    final arm = math.min(14.0, s.width / 3);
    sb.writeln(
      '<path d="M ${_n(s.x + arm)} ${_n(s.y)} H ${_n(s.x)} V ${_n(s.y + s.height)} H ${_n(s.x + arm)}" fill="none" stroke="$stroke" stroke-width="1.4"/>',
    );
    final label = (s.metadata['name'] as String?) ?? a.text;
    if (label.isNotEmpty) {
      sb.writeln(
        '<text x="${_n(s.x + 8)}" y="${_n(s.y + s.height / 2 + 4)}" text-anchor="start" fill="$fg" font-family="sans-serif" font-size="11">${_esc(label)}</text>',
      );
    }
  }

  void _renderItemControls(
    StringBuffer sb,
    DiagramShape s,
    CmmnPlanItem p,
    String fg, {
    bool shiftForCollapse = false,
  }) {
    final chars = <String>[
      if (p.itemControl.requiredRule) '!',
      if (p.itemControl.repetitionRule) '#',
      if (p.itemControl.manualActivationRule) '▷',
      if (p.itemControl.autoComplete) '■',
    ];
    if (chars.isEmpty) return;
    final tx = shiftForCollapse ? s.x + s.width - 14 : s.x + s.width / 2;
    final anchor = shiftForCollapse ? 'end' : 'middle';
    sb.writeln(
      '<text x="${_n(tx)}" y="${_n(s.y + s.height - 6)}" text-anchor="$anchor" fill="$fg" font-family="sans-serif" font-size="10" font-weight="700">${_esc(chars.join(' '))}</text>',
    );
  }

  DiagramPoint _midpoint(List<DiagramPoint> wps) {
    if (wps.length == 2) {
      return DiagramPoint((wps[0].x + wps[1].x) / 2, (wps[0].y + wps[1].y) / 2);
    }
    return wps[wps.length ~/ 2];
  }

  String _n(double v) => v.toStringAsFixed(1);

  String _esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
}
