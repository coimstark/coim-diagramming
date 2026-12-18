import 'dart:math' as math;

import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../model/erd_model.dart';
import '../scene/erd_layout_metrics.dart';

/// Rendering customization options for [ErdSvgExporter].
final class ErdSvgExportOptions {
  const ErdSvgExportOptions({
    this.padding = 32.0,
    this.backgroundColor = '#f8fafc',
    this.cardFill = '#ffffff',
    this.headerFill = '#1e293b',
    this.headerTextColor = '#f8fafc',
    this.strokeColor = '#334155',
    this.textColor = '#0f172a',
    this.mutedColor = '#64748b',
  });

  final double padding;
  final String backgroundColor;
  final String cardFill;
  final String headerFill;
  final String headerTextColor;
  final String strokeColor;
  final String textColor;
  final String mutedColor;
}

/// Pure-Dart standalone Crow's Foot SVG exporter for [ErdSchemaDocument].
class ErdSvgExporter {
  const ErdSvgExporter();

  String export(
    ErdSchemaDocument doc, {
    ErdSvgExportOptions options = const ErdSvgExportOptions(),
  }) {
    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = double.negativeInfinity;
    var maxY = double.negativeInfinity;

    void includeRect(double x, double y, double w, double h) {
      minX = math.min(minX, x);
      minY = math.min(minY, y);
      maxX = math.max(maxX, x + w);
      maxY = math.max(maxY, y + h);
    }

    for (final g in doc.groups) {
      includeRect(g.x, g.y, g.width, g.height);
    }
    for (final t in doc.tables) {
      includeRect(
        t.x,
        t.y,
        math.max(t.width, ErdLayoutMetrics.minTableWidth),
        ErdLayoutMetrics.tableHeight(t),
      );
    }
    for (final n in doc.notes) {
      includeRect(n.x, n.y, n.width, n.height);
    }
    if (!minX.isFinite) {
      minX = 0;
      minY = 0;
      maxX = 400;
      maxY = 240;
    }

    final pad = options.padding;
    final vbX = minX - pad;
    final vbY = minY - pad;
    final vbW = (maxX - minX) + pad * 2;
    final vbH = (maxY - minY) + pad * 2;

    final out = StringBuffer()
      ..writeln(
        '<svg xmlns="http://www.w3.org/2000/svg" '
        'viewBox="${vbX.toStringAsFixed(1)} ${vbY.toStringAsFixed(1)} ${vbW.toStringAsFixed(1)} ${vbH.toStringAsFixed(1)}" '
        'width="${vbW.toStringAsFixed(0)}" height="${vbH.toStringAsFixed(0)}" '
        'font-family="Inter, Arial, sans-serif">',
      )
      ..writeln(
        '  <rect x="$vbX" y="$vbY" width="$vbW" height="$vbH" fill="${options.backgroundColor}"/>',
      );

    // 1. Groups
    for (final g in doc.groups) {
      out.writeln(
        '  <rect x="${g.x}" y="${g.y}" width="${g.width}" height="${g.height}" rx="10" '
        'fill="#e2e8f0" fill-opacity="0.35" stroke="#94a3b8" stroke-dasharray="6,4" stroke-width="1.5"/>',
      );
      out.writeln(
        '  <text x="${g.x + 12}" y="${g.y + 20}" font-size="12" font-weight="600" fill="${options.mutedColor}">${_esc(g.name)}</text>',
      );
    }

    // 2. Relationships (Crow's Foot)
    for (final rel in doc.relationships) {
      final src = doc.tableById(rel.sourceTableId);
      final tgt = doc.tableById(rel.targetTableId);
      if (src == null || tgt == null) continue;
      final srcShape = DiagramShape(
        id: src.id,
        x: src.x,
        y: src.y,
        width: math.max(src.width, ErdLayoutMetrics.minTableWidth),
        height: ErdLayoutMetrics.tableHeight(src),
        collapsed: src.collapsed,
        businessObject: src,
      );
      final tgtShape = DiagramShape(
        id: tgt.id,
        x: tgt.x,
        y: tgt.y,
        width: math.max(tgt.width, ErdLayoutMetrics.minTableWidth),
        height: ErdLayoutMetrics.tableHeight(tgt),
        collapsed: tgt.collapsed,
        businessObject: tgt,
      );
      final pts = rel.waypoints.length >= 2
          ? rel.waypoints.map((p) => DiagramPoint(p.x, p.y)).toList()
          : ErdLayoutMetrics.computeRelationshipWaypoints(
              srcShape: srcShape,
              tgtShape: tgtShape,
              rel: rel,
              srcTable: src,
              tgtTable: tgt,
            );
      if (pts.length < 2) continue;
      final d = StringBuffer()
        ..write(
          'M ${pts.first.x.toStringAsFixed(1)} ${pts.first.y.toStringAsFixed(1)}',
        );
      for (var i = 1; i < pts.length; i++) {
        d.write(
          ' L ${pts[i].x.toStringAsFixed(1)} ${pts[i].y.toStringAsFixed(1)}',
        );
      }
      final dash = rel.identifying ? '' : ' stroke-dasharray="6,4"';
      out.writeln(
        '  <path d="$d" fill="none" stroke="${options.strokeColor}" stroke-width="1.6"$dash/>',
      );
      _writeCrowsFootSvg(
        out,
        pts[1],
        pts[0],
        rel.sourceCardinality,
        options.strokeColor,
      );
      _writeCrowsFootSvg(
        out,
        pts[pts.length - 2],
        pts.last,
        rel.targetCardinality,
        options.strokeColor,
      );
      if (rel.name != null && rel.name!.isNotEmpty) {
        final mid = pts[pts.length ~/ 2];
        out.writeln(
          '  <text x="${mid.x.toStringAsFixed(1)}" y="${(mid.y - 6).toStringAsFixed(1)}" '
          'text-anchor="middle" font-size="10" fill="${options.mutedColor}">${_esc(rel.name!)}</text>',
        );
      }
    }

    // 3. Tables
    for (final table in doc.tables) {
      final w = math.max(table.width, ErdLayoutMetrics.minTableWidth);
      final h = ErdLayoutMetrics.tableHeight(table);
      final headerBg = table.colorHex ?? options.headerFill;
      out
        ..writeln('  <g id="${_esc(table.id)}">')
        ..writeln(
          '    <rect x="${table.x}" y="${table.y}" width="$w" height="$h" rx="8" '
          'fill="${options.cardFill}" stroke="${options.strokeColor}" stroke-width="1.2"/>',
        )
        ..writeln(
          '    <path d="M ${table.x} ${table.y + 8} Q ${table.x} ${table.y} ${table.x + 8} ${table.y} '
          'L ${table.x + w - 8} ${table.y} Q ${table.x + w} ${table.y} ${table.x + w} ${table.y + 8} '
          'L ${table.x + w} ${table.y + ErdLayoutMetrics.headerHeight} L ${table.x} ${table.y + ErdLayoutMetrics.headerHeight} Z" '
          'fill="$headerBg"/>',
        )
        ..writeln(
          '    <text x="${table.x + 12}" y="${table.y + 23}" font-size="13" font-weight="700" '
          'fill="${options.headerTextColor}">${_esc(table.displayName(doc.modelingMode))}</text>',
        );
      if (!table.collapsed) {
        for (var i = 0; i < table.columns.length; i++) {
          final col = table.columns[i];
          final ry =
              table.y +
              ErdLayoutMetrics.headerHeight +
              i * ErdLayoutMetrics.columnRowHeight +
              17;
          final badge = col.isPrimaryKey
              ? 'PK'
              : (col.isForeignKey ? 'FK' : (col.isUnique ? 'UK' : ''));
          if (badge.isNotEmpty) {
            out.writeln(
              '    <text x="${table.x + 10}" y="$ry" font-size="9" font-weight="700" '
              'fill="${col.isPrimaryKey ? '#d97706' : '#2563eb'}">$badge</text>',
            );
          }
          out.writeln(
            '    <text x="${table.x + 32}" y="$ry" font-size="11.5" fill="${options.textColor}">'
            '${_esc(col.displayName(doc.modelingMode))}${col.isNullable ? '' : '*'}</text>',
          );
          out.writeln(
            '    <text x="${table.x + w - 10}" y="$ry" text-anchor="end" font-size="10.5" '
            'fill="${options.mutedColor}">${_esc(col.dataType)}</text>',
          );
        }
      }
      out.writeln('  </g>');
    }

    // 4. Notes
    for (final note in doc.notes) {
      out
        ..writeln(
          '  <rect x="${note.x}" y="${note.y}" width="${note.width}" height="${note.height}" rx="4" '
          'fill="${note.colorHex ?? '#fef9c3'}" stroke="#ca8a04" stroke-width="1"/>',
        )
        ..writeln(
          '  <text x="${note.x + 10}" y="${note.y + 22}" font-size="11" fill="#422006">${_esc(note.text)}</text>',
        );
    }

    out.writeln('</svg>');
    return out.toString();
  }

  void _writeCrowsFootSvg(
    StringBuffer out,
    DiagramPoint from,
    DiagramPoint end,
    ErdCardinality card,
    String color,
  ) {
    final dx = end.x - from.x;
    final dy = end.y - from.y;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len < 0.001) return;
    final ux = dx / len;
    final uy = dy / len;
    final px = -uy;
    final py = ux;

    void line(double x1, double y1, double x2, double y2) {
      out.writeln(
        '  <line x1="${x1.toStringAsFixed(1)}" y1="${y1.toStringAsFixed(1)}" '
        'x2="${x2.toStringAsFixed(1)}" y2="${y2.toStringAsFixed(1)}" '
        'stroke="$color" stroke-width="1.5"/>',
      );
    }

    switch (card) {
      case ErdCardinality.exactlyOne:
        final b1x = end.x - ux * 6;
        final b1y = end.y - uy * 6;
        final b2x = end.x - ux * 11;
        final b2y = end.y - uy * 11;
        line(b1x - px * 6, b1y - py * 6, b1x + px * 6, b1y + py * 6);
        line(b2x - px * 6, b2y - py * 6, b2x + px * 6, b2y + py * 6);
      case ErdCardinality.zeroOrOne:
        final bx = end.x - ux * 6;
        final by = end.y - uy * 6;
        line(bx - px * 6, by - py * 6, bx + px * 6, by + py * 6);
        final cx = end.x - ux * 14;
        final cy = end.y - uy * 14;
        out.writeln(
          '  <circle cx="${cx.toStringAsFixed(1)}" cy="${cy.toStringAsFixed(1)}" r="4" '
          'fill="#ffffff" stroke="$color" stroke-width="1.4"/>',
        );
      case ErdCardinality.oneOrMany:
        final tipX = end.x - ux * 10;
        final tipY = end.y - uy * 10;
        line(tipX, tipY, end.x - px * 6, end.y - py * 6);
        line(tipX, tipY, end.x + px * 6, end.y + py * 6);
        line(tipX - px * 6, tipY - py * 6, tipX + px * 6, tipY + py * 6);
      case ErdCardinality.zeroOrMany:
        final tipX = end.x - ux * 10;
        final tipY = end.y - uy * 10;
        line(tipX, tipY, end.x - px * 6, end.y - py * 6);
        line(tipX, tipY, end.x + px * 6, end.y + py * 6);
        final cx = end.x - ux * 15;
        final cy = end.y - uy * 15;
        out.writeln(
          '  <circle cx="${cx.toStringAsFixed(1)}" cy="${cy.toStringAsFixed(1)}" r="4" '
          'fill="#ffffff" stroke="$color" stroke-width="1.4"/>',
        );
    }
  }

  String _esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');
}
