import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../model/cmmn_model.dart';
import '../scene/cmmn_scene_builder.dart';

/// Pure-Dart SVG exporter for CMMN 1.1 diagrams.
final class CmmnSvgExporter {
  const CmmnSvgExporter();

  String export(CmmnDefinitions defs, {bool dark = false, double padding = 28}) {
    final scene = DiagramScene();
    const CmmnSceneBuilder().build(defs, scene);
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
    final fg = dark ? '#E2E8F0' : '#1E293B';
    final fill = dark ? '#1E293B' : '#F8FAFC';
    final w = bounds.width + padding * 2;
    final h = bounds.height + padding * 2;
    final sb = StringBuffer()
      ..writeln(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="${bounds.x - padding} ${bounds.y - padding} $w $h" width="$w" height="$h">',
      )
      ..writeln('<rect x="${bounds.x - padding}" y="${bounds.y - padding}" width="$w" height="$h" fill="$bg"/>');

    for (final s in items.whereType<DiagramShape>()) {
      final bo = s.businessObject;
      final dash = bo is CmmnPlanItem && bo.isDiscretionary ? ' stroke-dasharray="6,4"' : '';
      if (bo is CmmnCriterion) {
        final cx = s.x + s.width / 2;
        final cy = s.y + s.height / 2;
        final cf = bo.kind == CmmnCriterionKind.exit ? fg : bg;
        sb.writeln(
          '<polygon points="$cx,${s.y} ${s.x + s.width},$cy $cx,${s.y + s.height} ${s.x},$cy" fill="$cf" stroke="$fg" stroke-width="1.4"/>',
        );
      } else if (bo is CmmnPlanItem && bo.kind == CmmnPlanItemKind.eventListener) {
        final cx = s.x + s.width / 2;
        final cy = s.y + s.height / 2;
        final r = s.width / 2;
        sb.writeln('<circle cx="$cx" cy="$cy" r="$r" fill="$fill" stroke="$fg" stroke-width="1.4"/>');
        sb.writeln('<circle cx="$cx" cy="$cy" r="${r - 4}" fill="none" stroke="$fg" stroke-width="1"/>');
      } else if (bo is CmmnPlanItem && bo.kind == CmmnPlanItemKind.milestone) {
        sb.writeln(
          '<rect x="${s.x}" y="${s.y}" width="${s.width}" height="${s.height}" rx="${s.height / 2}" fill="$fill" stroke="$fg" stroke-width="1.4"$dash/>',
        );
      } else {
        sb.writeln(
          '<rect x="${s.x}" y="${s.y}" width="${s.width}" height="${s.height}" rx="8" fill="$fill" stroke="$fg" stroke-width="1.4"$dash/>',
        );
      }
      final label = (s.metadata['name'] as String?) ?? '';
      if (label.isNotEmpty && bo is! CmmnCriterion) {
        final ly = bo is CmmnCasePlanModel || (bo is CmmnPlanItem && bo.kind == CmmnPlanItemKind.stage)
            ? s.y + 18
            : s.y + s.height / 2 + 4;
        sb.writeln(
          '<text x="${s.x + s.width / 2}" y="$ly" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="12">${_esc(label)}</text>',
        );
      }
    }

    for (final c in items.whereType<DiagramConnection>()) {
      if (c.waypoints.length < 2) continue;
      final pts = c.waypoints.map((p) => '${p.x},${p.y}').join(' ');
      sb.writeln(
        '<polyline points="$pts" fill="none" stroke="$fg" stroke-width="1.2" stroke-dasharray="5,4"/>',
      );
    }

    sb.writeln('</svg>');
    scene.dispose();
    return sb.toString();
  }

  String _esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
}
