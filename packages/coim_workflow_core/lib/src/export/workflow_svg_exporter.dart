import 'dart:math' as math;

import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../model/workflow_model.dart';
import '../scene/workflow_port_geometry.dart';

final class WorkflowSvgExporter {
  const WorkflowSvgExporter();

  String export(
    WorkflowDocument doc, {
    WorkflowNodeCatalog? catalog,
    bool dark = false,
  }) {
    final effCatalog = catalog ?? WorkflowNodeCatalog();
    final bg = dark ? '#0F172A' : '#FFFFFF';
    final cardFill = dark ? '#1E293B' : '#FFFFFF';
    final cardStroke = dark ? '#475569' : '#CBD5E1';
    final fg = dark ? '#F1F5F9' : '#0F172A';
    final muted = dark ? '#94A3B8' : '#64748B';
    final groupFill = dark ? 'rgba(100,116,139,0.16)' : 'rgba(100,116,139,0.08)';
    final edgeStroke = dark ? '#94A3B8' : '#64748B';

    const pad = 40.0;
    var minX = 0.0;
    var minY = 0.0;
    var maxX = 640.0;
    var maxY = 360.0;
    var hasBounds = false;
    void includeRect(double x, double y, double w, double h) {
      if (!hasBounds) {
        minX = x;
        minY = y;
        maxX = x + w;
        maxY = y + h;
        hasBounds = true;
      } else {
        minX = math.min(minX, x);
        minY = math.min(minY, y);
        maxX = math.max(maxX, x + w);
        maxY = math.max(maxY, y + h);
      }
    }

    for (final g in doc.groups) {
      includeRect(g.x, g.y, g.width, g.height);
    }
    for (final n in doc.nodes) {
      includeRect(n.x, n.y, n.width, n.height);
    }

    final vx = (hasBounds ? minX : 0) - pad;
    final vy = (hasBounds ? minY : 0) - pad;
    final vw = math.max(320.0, (maxX - minX) + pad * 2);
    final vh = math.max(200.0, (maxY - minY) + pad * 2);

    final sb = StringBuffer()
      ..writeln(
        '<svg xmlns="http://www.w3.org/2000/svg" '
        'width="${_fmt(vw)}" height="${_fmt(vh)}" '
        'viewBox="${_fmt(vx)} ${_fmt(vy)} ${_fmt(vw)} ${_fmt(vh)}">',
      )
      ..writeln('<defs>')
      ..writeln(
        '<marker id="wf-arrow" viewBox="0 0 10 10" refX="9" refY="5" '
        'markerWidth="7" markerHeight="7" orient="auto-start-reverse">'
        '<path d="M 0 1 L 10 5 L 0 9 z" fill="$edgeStroke"/></marker>',
      );

    for (final n in doc.nodes) {
      final clipId = 'wf-clip-${_escId(n.id)}';
      sb.writeln(
        '<clipPath id="$clipId">'
        '<rect x="${_fmt(n.x)}" y="${_fmt(n.y)}" '
        'width="${_fmt(n.width)}" height="${_fmt(n.height)}" rx="10"/></clipPath>',
      );
    }

    sb
      ..writeln('</defs>')
      ..writeln(
        '<rect x="${_fmt(vx)}" y="${_fmt(vy)}" '
        'width="${_fmt(vw)}" height="${_fmt(vh)}" fill="$bg"/>',
      );

    // Groups
    for (final g in doc.groups) {
      sb
        ..writeln(
          '<rect x="${_fmt(g.x)}" y="${_fmt(g.y)}" '
          'width="${_fmt(g.width)}" height="${_fmt(g.height)}" rx="12" '
          'fill="$groupFill" stroke="$cardStroke" stroke-width="1.4" stroke-dasharray="6 4"/>',
        )
        ..writeln(
          '<text x="${_fmt(g.x + 12)}" y="${_fmt(g.y + 18)}" fill="$fg" '
          'font-family="sans-serif" font-size="11" font-weight="600">${_esc(g.name)}</text>',
        );
    }

    // Edges (port-to-port cubic bezier with arrowheads and labels)
    for (final e in doc.edges) {
      final src = doc.nodeById(e.sourceNodeId);
      final tgt = doc.nodeById(e.targetNodeId);
      if (src == null || tgt == null) continue;
      final sd = effCatalog.get(src.definitionId);
      final td = effCatalog.get(tgt.definitionId);
      final a =
          WorkflowPortGeometry.portCenter(src, sd, e.sourcePortId) ??
          DiagramPoint(src.x + src.width, src.y + src.height / 2);
      final b =
          WorkflowPortGeometry.portCenter(tgt, td, e.targetPortId) ??
          DiagramPoint(tgt.x, tgt.y + tgt.height / 2);
      final bend = math.max(40.0, (b.x - a.x).abs() * 0.45);
      final c1x = a.x + bend;
      final c2x = b.x - bend;
      sb.writeln(
        '<path d="M ${_fmt(a.x)} ${_fmt(a.y)} '
        'C ${_fmt(c1x)} ${_fmt(a.y)}, ${_fmt(c2x)} ${_fmt(b.y)}, '
        '${_fmt(b.x)} ${_fmt(b.y)}" fill="none" stroke="$edgeStroke" '
        'stroke-width="2" marker-end="url(#wf-arrow)"/>',
      );
      final label = e.label.trim().isNotEmpty ? e.label.trim() : (e.condition?.trim() ?? '');
      if (label.isNotEmpty) {
        final mx = 0.125 * a.x + 0.375 * c1x + 0.375 * c2x + 0.125 * b.x;
        final my = 0.5 * (a.y + b.y);
        final pw = math.max(28.0, label.length * 6.5 + 14.0);
        sb
          ..writeln(
            '<rect x="${_fmt(mx - pw / 2)}" y="${_fmt(my - 10)}" '
            'width="${_fmt(pw)}" height="20" rx="10" fill="$cardFill" '
            'stroke="$cardStroke" stroke-width="1"/>',
          )
          ..writeln(
            '<text x="${_fmt(mx)}" y="${_fmt(my + 4)}" text-anchor="middle" '
            'fill="$fg" font-family="sans-serif" font-size="10">${_esc(label)}</text>',
          );
      }
    }

    // Nodes
    for (final n in doc.nodes) {
      final def = effCatalog.get(n.definitionId);
      final headerColor = def?.colorHex ?? '#2563EB';
      final clipId = 'wf-clip-${_escId(n.id)}';
      sb
        ..writeln(
          '<rect x="${_fmt(n.x)}" y="${_fmt(n.y)}" '
          'width="${_fmt(n.width)}" height="${_fmt(n.height)}" rx="10" '
          'fill="$cardFill" stroke="$cardStroke" stroke-width="1.3"/>',
        )
        ..writeln(
          '<g clip-path="url(#$clipId)">'
          '<rect x="${_fmt(n.x)}" y="${_fmt(n.y)}" '
          'width="${_fmt(n.width)}" height="${_fmt(WorkflowPortGeometry.headerHeight)}" '
          'fill="${_esc(headerColor)}"/></g>',
        )
        ..writeln(
          '<text x="${_fmt(n.x + 10)}" y="${_fmt(n.y + 17)}" fill="#FFFFFF" '
          'font-family="sans-serif" font-size="11" font-weight="600">${_esc(n.title)}</text>',
        );

      for (final p in def?.inputPorts ?? const <WorkflowPortDefinition>[]) {
        final c = WorkflowPortGeometry.portCenter(n, def, p.id);
        if (c == null) continue;
        sb
          ..writeln(
            '<circle cx="${_fmt(c.x)}" cy="${_fmt(c.y)}" r="${_fmt(WorkflowPortGeometry.portRadius)}" '
            'fill="${_portColorHex(p.dataType)}" stroke="$cardFill" stroke-width="1.5"/>',
          )
          ..writeln(
            '<text x="${_fmt(c.x + 9)}" y="${_fmt(c.y + 3.5)}" fill="$muted" '
            'font-family="sans-serif" font-size="10">${_esc(p.name)}</text>',
          );
      }

      for (final p in def?.outputPorts ?? const <WorkflowPortDefinition>[]) {
        final c = WorkflowPortGeometry.portCenter(n, def, p.id);
        if (c == null) continue;
        sb
          ..writeln(
            '<circle cx="${_fmt(c.x)}" cy="${_fmt(c.y)}" r="${_fmt(WorkflowPortGeometry.portRadius)}" '
            'fill="${_portColorHex(p.dataType)}" stroke="$cardFill" stroke-width="1.5"/>',
          )
          ..writeln(
            '<text x="${_fmt(c.x - 9)}" y="${_fmt(c.y + 3.5)}" text-anchor="end" '
            'fill="$muted" font-family="sans-serif" font-size="10">${_esc(p.name)}</text>',
          );
      }
    }

    sb.writeln('</svg>');
    return sb.toString();
  }

  static String _portColorHex(String dataType) => switch (dataType.toLowerCase()) {
    'json' => '#059669',
    'number' => '#D97706',
    'boolean' => '#7C3AED',
    'string' => '#2563EB',
    _ => '#64748B',
  };

  static String _fmt(double v) {
    final rounded = (v * 100).round() / 100;
    return rounded == rounded.roundToDouble() ? '${rounded.toInt()}' : '$rounded';
  }

  static String _esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');

  static String _escId(String s) => s.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
}
