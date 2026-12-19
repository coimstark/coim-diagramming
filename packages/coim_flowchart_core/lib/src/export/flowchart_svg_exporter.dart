import 'dart:math' as math;

import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../model/flowchart_model.dart';
import '../scene/flowchart_scene_builder.dart';

final class FlowchartSvgExporter {
  const FlowchartSvgExporter();

  String export(
    FlowchartDocument doc, {
    bool dark = false,
    FlowchartNodeCatalog? catalog,
  }) {
    final bg = dark ? '#0F172A' : '#FFFFFF';
    final fg = dark ? '#E2E8F0' : '#0F172A';
    final nodeFillDefault = dark ? '#1E293B' : '#F8FAFC';
    final decisionFillDefault = dark ? '#78350F' : '#FEF3C7';
    final terminatorFillDefault = dark ? '#064E3B' : '#DCFCE7';
    final laneFill = dark ? '#172033' : '#F1F5F9';
    final groupFill = dark ? '#1E293B80' : '#F8FAFC99';
    final strokeDefault = dark ? '#94A3B8' : '#334155';

    final view = _computeBounds(doc);
    final sb = StringBuffer()
      ..writeln(
        '<svg xmlns="http://www.w3.org/2000/svg" '
        'viewBox="${_fmt(view.x)} ${_fmt(view.y)} ${_fmt(view.width)} ${_fmt(view.height)}" '
        'width="${_fmt(view.width)}" height="${_fmt(view.height)}">',
      )
      ..writeln('<defs>')
      ..writeln(
        '<marker id="fc-arrow" viewBox="0 0 10 10" refX="9" refY="5" '
        'markerWidth="7" markerHeight="7" orient="auto-start-reverse">',
      )
      ..writeln('<path d="M 0 0 L 10 5 L 0 10 z" fill="$strokeDefault"/>')
      ..writeln('</marker>')
      ..writeln('</defs>')
      ..writeln(
        '<rect x="${_fmt(view.x)}" y="${_fmt(view.y)}" '
        'width="${_fmt(view.width)}" height="${_fmt(view.height)}" fill="$bg"/>',
      );

    // 1. Swimlanes
    for (final lane in doc.swimlanes) {
      sb
        ..writeln(
          '<rect x="${_fmt(lane.x)}" y="${_fmt(lane.y)}" '
          'width="${_fmt(lane.width)}" height="${_fmt(lane.height)}" '
          'fill="$laneFill" stroke="$strokeDefault" stroke-width="1.3"/>',
        )
        ..writeln(
          '<line x1="${_fmt(lane.x + 28)}" y1="${_fmt(lane.y)}" '
          'x2="${_fmt(lane.x + 28)}" y2="${_fmt(lane.y + lane.height)}" '
          'stroke="$strokeDefault" stroke-width="1.1"/>',
        )
        ..writeln(
          '<text x="${_fmt(lane.x + 36)}" y="${_fmt(lane.y + 19)}" '
          'fill="$fg" font-family="sans-serif" font-size="12" font-weight="600">'
          '${_xml(lane.name)}</text>',
        );
    }

    // 2. Groups
    for (final g in doc.groups) {
      sb
        ..writeln(
          '<rect x="${_fmt(g.x)}" y="${_fmt(g.y)}" '
          'width="${_fmt(g.width)}" height="${_fmt(g.height)}" rx="10" '
          'fill="$groupFill" stroke="$strokeDefault" stroke-width="1.2" '
          'stroke-dasharray="6,4"/>',
        )
        ..writeln(
          '<text x="${_fmt(g.x + 12)}" y="${_fmt(g.y + 18)}" '
          'fill="$fg" font-family="sans-serif" font-size="12" font-weight="600">'
          '${_xml(g.name)}</text>',
        );
    }

    // 3. Connectors / Edges
    final nodeMap = <String, FlowchartNode>{for (final n in doc.nodes) n.id: n};
    for (final e in doc.edges) {
      final src = nodeMap[e.sourceId];
      final tgt = nodeMap[e.targetId];
      if (src == null || tgt == null) continue;
      final geom = FlowchartEdgeGeometry.compute(
        src: DiagramRect(src.x, src.y, src.width, src.height),
        tgt: DiagramRect(tgt.x, tgt.y, tgt.width, tgt.height),
        routing: e.routing,
        direction: doc.direction,
      );
      final dash = e.lineStyle == FlowchartEdgeStyle.dotted
          ? ' stroke-dasharray="5,4"'
          : '';
      final width = e.lineStyle == FlowchartEdgeStyle.thick ? '2.6' : '1.5';
      final pathData = _edgePathData(geom);
      if (pathData.isNotEmpty) {
        sb.writeln(
          '<path d="$pathData" fill="none" stroke="$strokeDefault" '
          'stroke-width="$width"$dash marker-end="url(#fc-arrow)"/>',
        );
      }
      final label = e.label.isNotEmpty ? e.label : (e.condition ?? '');
      if (label.isNotEmpty) {
        final mid = geom.labelMidpoint;
        final pillW = math.max(28.0, label.length * 6.8 + 12);
        sb
          ..writeln(
            '<rect x="${_fmt(mid.x - pillW / 2)}" y="${_fmt(mid.y - 9)}" '
            'width="${_fmt(pillW)}" height="18" rx="4" fill="$bg" '
            'stroke="$strokeDefault" stroke-width="0.6"/>',
          )
          ..writeln(
            '<text x="${_fmt(mid.x)}" y="${_fmt(mid.y + 4)}" '
            'text-anchor="middle" fill="$fg" font-family="sans-serif" '
            'font-size="10.5">${_xml(label)}</text>',
          );
      }
    }

    // 4. Nodes
    for (final n in doc.nodes) {
      final def = n.customTypeKey == null ? null : catalog?.get(n.customTypeKey!);
      final fill =
          n.fillHex ??
          def?.defaultFillHex ??
          switch (n.kind) {
            FlowchartNodeKind.terminator => terminatorFillDefault,
            FlowchartNodeKind.decision => decisionFillDefault,
            _ => nodeFillDefault,
          };
      final stroke = n.strokeHex ?? def?.defaultStrokeHex ?? strokeDefault;
      _writeNodeShape(sb, n, fill: fill, stroke: stroke);
      final textColor = _contrastTextColor(fill, fallback: fg);
      sb.writeln(
        '<text x="${_fmt(n.x + n.width / 2)}" y="${_fmt(n.y + n.height / 2 + 4)}" '
        'text-anchor="middle" fill="$textColor" font-family="sans-serif" '
        'font-size="12">${_xml(n.label)}</text>',
      );
    }

    sb.writeln('</svg>');
    return sb.toString();
  }

  static void _writeNodeShape(
    StringBuffer sb,
    FlowchartNode n, {
    required String fill,
    required String stroke,
  }) {
    final x = n.x;
    final y = n.y;
    final w = n.width;
    final h = n.height;
    final cx = x + w / 2;
    final cy = y + h / 2;
    final r = x + w;
    final b = y + h;

    switch (n.kind) {
      case FlowchartNodeKind.terminator:
        sb.writeln(
          '<rect x="${_fmt(x)}" y="${_fmt(y)}" width="${_fmt(w)}" '
          'height="${_fmt(h)}" rx="${_fmt(h / 2)}" fill="$fill" '
          'stroke="$stroke" stroke-width="1.5"/>',
        );
      case FlowchartNodeKind.decision:
        sb.writeln(
          '<polygon points="${_fmt(cx)},${_fmt(y)} ${_fmt(r)},${_fmt(cy)} '
          '${_fmt(cx)},${_fmt(b)} ${_fmt(x)},${_fmt(cy)}" '
          'fill="$fill" stroke="$stroke" stroke-width="1.5"/>',
        );
      case FlowchartNodeKind.subprocess:
        sb
          ..writeln(
            '<rect x="${_fmt(x)}" y="${_fmt(y)}" width="${_fmt(w)}" '
            'height="${_fmt(h)}" fill="$fill" stroke="$stroke" stroke-width="1.5"/>',
          )
          ..writeln(
            '<line x1="${_fmt(x + 10)}" y1="${_fmt(y)}" '
            'x2="${_fmt(x + 10)}" y2="${_fmt(b)}" stroke="$stroke" stroke-width="1.2"/>',
          )
          ..writeln(
            '<line x1="${_fmt(r - 10)}" y1="${_fmt(y)}" '
            'x2="${_fmt(r - 10)}" y2="${_fmt(b)}" stroke="$stroke" stroke-width="1.2"/>',
          );
      case FlowchartNodeKind.io:
        const sk = 14.0;
        sb.writeln(
          '<polygon points="${_fmt(x + sk)},${_fmt(y)} ${_fmt(r)},${_fmt(y)} '
          '${_fmt(r - sk)},${_fmt(b)} ${_fmt(x)},${_fmt(b)}" '
          'fill="$fill" stroke="$stroke" stroke-width="1.5"/>',
        );
      case FlowchartNodeKind.document:
        sb.writeln(_documentPath(x, y, w, h, fill, stroke));
      case FlowchartNodeKind.multiDocument:
        sb
          ..writeln(_documentPath(x + 6, y - 6, w, h, fill, stroke))
          ..writeln(_documentPath(x, y, w, h, fill, stroke));
      case FlowchartNodeKind.database:
        final rx = w / 2;
        sb
          ..writeln(
            '<path d="M ${_fmt(x)} ${_fmt(y + 8)} '
            'L ${_fmt(x)} ${_fmt(b - 8)} '
            'A ${_fmt(rx)} 8 0 0 0 ${_fmt(r)} ${_fmt(b - 8)} '
            'L ${_fmt(r)} ${_fmt(y + 8)} z" '
            'fill="$fill" stroke="$stroke" stroke-width="1.5"/>',
          )
          ..writeln(
            '<ellipse cx="${_fmt(cx)}" cy="${_fmt(y + 8)}" '
            'rx="${_fmt(rx)}" ry="8" fill="$fill" stroke="$stroke" stroke-width="1.5"/>',
          );
      case FlowchartNodeKind.manualOperation:
        const sk = 12.0;
        sb.writeln(
          '<polygon points="${_fmt(x)},${_fmt(y)} ${_fmt(r)},${_fmt(y)} '
          '${_fmt(r - sk)},${_fmt(b)} ${_fmt(x + sk)},${_fmt(b)}" '
          'fill="$fill" stroke="$stroke" stroke-width="1.5"/>',
        );
      case FlowchartNodeKind.manualInput:
        sb.writeln(
          '<polygon points="${_fmt(x)},${_fmt(y + 12)} ${_fmt(r)},${_fmt(y)} '
          '${_fmt(r)},${_fmt(b)} ${_fmt(x)},${_fmt(b)}" '
          'fill="$fill" stroke="$stroke" stroke-width="1.5"/>',
        );
      case FlowchartNodeKind.delay:
        final rad = h / 2;
        sb.writeln(
          '<path d="M ${_fmt(x)} ${_fmt(y)} L ${_fmt(r - rad)} ${_fmt(y)} '
          'A ${_fmt(rad)} ${_fmt(rad)} 0 0 1 ${_fmt(r - rad)} ${_fmt(b)} '
          'L ${_fmt(x)} ${_fmt(b)} z" '
          'fill="$fill" stroke="$stroke" stroke-width="1.5"/>',
        );
      case FlowchartNodeKind.preparation:
        const cut = 14.0;
        sb.writeln(
          '<polygon points="${_fmt(x + cut)},${_fmt(y)} ${_fmt(r - cut)},${_fmt(y)} '
          '${_fmt(r)},${_fmt(cy)} ${_fmt(r - cut)},${_fmt(b)} '
          '${_fmt(x + cut)},${_fmt(b)} ${_fmt(x)},${_fmt(cy)}" '
          'fill="$fill" stroke="$stroke" stroke-width="1.5"/>',
        );
      case FlowchartNodeKind.onPageConnector:
        sb.writeln(
          '<ellipse cx="${_fmt(cx)}" cy="${_fmt(cy)}" '
          'rx="${_fmt(w / 2)}" ry="${_fmt(h / 2)}" '
          'fill="$fill" stroke="$stroke" stroke-width="1.5"/>',
        );
      case FlowchartNodeKind.offPageConnector:
        sb.writeln(
          '<polygon points="${_fmt(x)},${_fmt(y)} ${_fmt(r)},${_fmt(y)} '
          '${_fmt(r)},${_fmt(b - 14)} ${_fmt(cx)},${_fmt(b)} '
          '${_fmt(x)},${_fmt(b - 14)}" '
          'fill="$fill" stroke="$stroke" stroke-width="1.5"/>',
        );
      case FlowchartNodeKind.display:
        final tip = math.min(20.0, w * 0.18);
        final rad = h / 2;
        sb.writeln(
          '<path d="M ${_fmt(x + tip)} ${_fmt(y)} L ${_fmt(r - rad)} ${_fmt(y)} '
          'A ${_fmt(rad)} ${_fmt(rad)} 0 0 1 ${_fmt(r - rad)} ${_fmt(b)} '
          'L ${_fmt(x + tip)} ${_fmt(b)} L ${_fmt(x)} ${_fmt(cy)} z" '
          'fill="$fill" stroke="$stroke" stroke-width="1.5"/>',
        );
      case FlowchartNodeKind.process:
        sb.writeln(
          '<rect x="${_fmt(x)}" y="${_fmt(y)}" width="${_fmt(w)}" '
          'height="${_fmt(h)}" rx="6" fill="$fill" stroke="$stroke" stroke-width="1.5"/>',
        );
      case FlowchartNodeKind.custom:
        sb.writeln(
          '<rect x="${_fmt(x)}" y="${_fmt(y)}" width="${_fmt(w)}" '
          'height="${_fmt(h)}" rx="8" fill="$fill" stroke="$stroke" stroke-width="2.0"/>',
        );
    }
  }

  static String _documentPath(
    double x,
    double y,
    double w,
    double h,
    String fill,
    String stroke,
  ) {
    final r = x + w;
    final b = y + h;
    return '<path d="M ${_fmt(x)} ${_fmt(y)} L ${_fmt(r)} ${_fmt(y)} '
        'L ${_fmt(r)} ${_fmt(b - 10)} '
        'Q ${_fmt(x + w * 0.75)} ${_fmt(b - 22)} ${_fmt(x + w / 2)} ${_fmt(b - 10)} '
        'Q ${_fmt(x + w * 0.25)} ${_fmt(b + 4)} ${_fmt(x)} ${_fmt(b - 10)} z" '
        'fill="$fill" stroke="$stroke" stroke-width="1.5"/>';
  }

  static String _edgePathData(FlowchartEdgeGeometry geom) {
    if (geom.waypoints.length < 2) return '';
    if (geom.routing == FlowchartRoutingStyle.curved &&
        geom.curveCp1 != null &&
        geom.curveCp2 != null) {
      final p0 = geom.waypoints.first;
      final c1 = geom.curveCp1!;
      final c2 = geom.curveCp2!;
      final p3 = geom.waypoints.last;
      return 'M ${_fmt(p0.x)} ${_fmt(p0.y)} '
          'C ${_fmt(c1.x)} ${_fmt(c1.y)} ${_fmt(c2.x)} ${_fmt(c2.y)} '
          '${_fmt(p3.x)} ${_fmt(p3.y)}';
    }
    final buf = StringBuffer(
      'M ${_fmt(geom.waypoints.first.x)} ${_fmt(geom.waypoints.first.y)}',
    );
    for (final pt in geom.waypoints.skip(1)) {
      buf.write(' L ${_fmt(pt.x)} ${_fmt(pt.y)}');
    }
    return buf.toString();
  }

  static DiagramRect _computeBounds(FlowchartDocument doc) {
    var has = false;
    var minX = 0.0;
    var minY = 0.0;
    var maxX = 0.0;
    var maxY = 0.0;

    void include(double x, double y, double w, double h) {
      if (!has) {
        has = true;
        minX = x;
        minY = y;
        maxX = x + w;
        maxY = y + h;
      } else {
        minX = math.min(minX, x);
        minY = math.min(minY, y);
        maxX = math.max(maxX, x + w);
        maxY = math.max(maxY, y + h);
      }
    }

    for (final l in doc.swimlanes) {
      include(l.x, l.y, l.width, l.height);
    }
    for (final g in doc.groups) {
      include(g.x, g.y, g.width, g.height);
    }
    for (final n in doc.nodes) {
      include(n.x, n.y, n.width, n.height);
    }
    if (!has) return const DiagramRect(0, 0, 900, 600);
    const pad = 40.0;
    return DiagramRect(
      minX - pad,
      minY - pad,
      math.max(240.0, (maxX - minX) + pad * 2),
      math.max(160.0, (maxY - minY) + pad * 2),
    );
  }

  static String _contrastTextColor(String hex, {required String fallback}) {
    final clean = hex.replaceFirst('#', '').trim();
    if (clean.length != 6 && clean.length != 8) return fallback;
    final rgb = clean.length == 8 ? clean.substring(2) : clean;
    final val = int.tryParse(rgb, radix: 16);
    if (val == null) return fallback;
    final r = (val >> 16) & 0xFF;
    final g = (val >> 8) & 0xFF;
    final b = val & 0xFF;
    final lum = 0.2126 * r + 0.7152 * g + 0.0722 * b;
    return lum < 128 ? '#F8FAFC' : '#0F172A';
  }

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  static String _xml(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');
}
