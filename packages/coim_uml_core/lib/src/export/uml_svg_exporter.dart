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
    final fill = dark ? '#1E293B' : '#F8FAFC';
    final w = bounds.width + padding * 2;
    final h = bounds.height + padding * 2;
    final sb = StringBuffer()
      ..writeln('<svg xmlns="http://www.w3.org/2000/svg" viewBox="${bounds.x - padding} ${bounds.y - padding} $w $h" width="$w" height="$h">')
      ..writeln('<rect x="${bounds.x - padding}" y="${bounds.y - padding}" width="$w" height="$h" fill="$bg"/>');

    for (final s in items.whereType<DiagramShape>()) {
      final bo = s.businessObject;
      if (bo is! UmlElement) continue;
      if (bo.kind == UmlElementKind.useCase) {
        sb.writeln('<ellipse cx="${s.x + s.width / 2}" cy="${s.y + s.height / 2}" rx="${s.width / 2}" ry="${s.height / 2}" fill="$fill" stroke="$fg" stroke-width="1.4"/>');
      } else {
        sb.writeln('<rect x="${s.x}" y="${s.y}" width="${s.width}" height="${s.height}" rx="6" fill="$fill" stroke="$fg" stroke-width="1.4"/>');
      }
      sb.writeln('<text x="${s.x + s.width / 2}" y="${s.y + 20}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="12">${_esc(bo.name)}</text>');
    }
    for (final c in items.whereType<DiagramConnection>()) {
      if (c.waypoints.length < 2) continue;
      final pts = c.waypoints.map((p) => '${p.x},${p.y}').join(' ');
      sb.writeln('<polyline points="$pts" fill="none" stroke="$fg" stroke-width="1.3"/>');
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
