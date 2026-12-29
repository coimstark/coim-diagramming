import 'dart:math' as math;

import '../layout/mindmap_layout_engine.dart';
import '../model/mindmap_model.dart';

final class MindMapSvgExporter {
  const MindMapSvgExporter();

  static const _lightPalette = <String>[
    '#2563EB',
    '#059669',
    '#D97706',
    '#7C3AED',
    '#DB2777',
    '#0891B2',
  ];
  static const _darkPalette = <String>[
    '#60A5FA',
    '#34D399',
    '#FBBF24',
    '#A78BFA',
    '#F472B6',
    '#22D3EE',
  ];

  String export(MindMapDocument doc, {bool dark = false}) {
    const MindMapLayoutEngine().layout(doc);
    final bg = dark ? '#0F172A' : '#FFFFFF';
    final fg = dark ? '#F1F5F9' : '#0F172A';
    final rootFill = dark ? '#3B82F6' : '#1E293B';
    final topicFill = dark ? '#1E293B' : '#FFFFFF';
    final relColor = dark ? '#94A3B8' : '#64748B';
    final badgeBg = dark ? '#334155' : '#E2E8F0';
    final palette = dark ? _darkPalette : _lightPalette;

    final visible = <String, MindMapTopic>{};
    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = double.negativeInfinity;
    var maxY = double.negativeInfinity;

    void collect(MindMapTopic t) {
      visible[t.id] = t;
      minX = math.min(minX, t.layoutX);
      minY = math.min(minY, t.layoutY);
      maxX = math.max(maxX, t.layoutX + t.layoutWidth);
      maxY = math.max(maxY, t.layoutY + t.layoutHeight + 22);
      if (!t.collapsed) {
        for (final c in t.children) {
          collect(c);
        }
      }
    }

    collect(doc.root);
    if (!minX.isFinite) {
      minX = -200;
      minY = -150;
      maxX = 200;
      maxY = 150;
    }
    const pad = 60.0;
    final vx = minX - pad;
    final vy = minY - pad;
    final vw = math.max(320.0, (maxX - minX) + pad * 2);
    final vh = math.max(240.0, (maxY - minY) + pad * 2);
    final isOrgChart = doc.layoutMode == MindMapLayoutMode.orgChart;

    String branchColor(MindMapTopic t) =>
        _normalizeHexColor(t.colorHex) ??
        palette[t.branchColorIndex.abs() % palette.length];

    final sb = StringBuffer()
      ..writeln(
        '<svg xmlns="http://www.w3.org/2000/svg" '
        'width="${vw.round()}" height="${vh.round()}" '
        'viewBox="${_fmt(vx)} ${_fmt(vy)} ${_fmt(vw)} ${_fmt(vh)}">',
      )
      ..writeln(
        '<defs>'
        '<marker id="mm-arrow" viewBox="0 0 10 10" refX="9" refY="5" '
        'markerWidth="7" markerHeight="7" orient="auto-start-reverse">'
        '<path d="M 0 1 L 10 5 L 0 9 z" fill="$relColor"/>'
        '</marker>'
        '</defs>',
      )
      ..writeln(
        '<rect x="${_fmt(vx)}" y="${_fmt(vy)}" width="${_fmt(vw)}" height="${_fmt(vh)}" fill="$bg"/>',
      );

    // 1. Curved hierarchical branches.
    void drawBranches(MindMapTopic parent) {
      if (parent.collapsed) return;
      for (final child in parent.children) {
        final double sx, sy, ex, ey, c1x, c1y, c2x, c2y;
        if (isOrgChart) {
          sx = parent.layoutX + parent.layoutWidth / 2;
          sy = parent.layoutY + parent.layoutHeight;
          ex = child.layoutX + child.layoutWidth / 2;
          ey = child.layoutY;
          final my = (sy + ey) / 2;
          c1x = sx;
          c1y = my;
          c2x = ex;
          c2y = my;
        } else {
          final goRight = child.layoutX >= parent.layoutX;
          sx = goRight ? parent.layoutX + parent.layoutWidth : parent.layoutX;
          sy = parent.layoutY + parent.layoutHeight / 2;
          ex = goRight ? child.layoutX : child.layoutX + child.layoutWidth;
          ey = child.layoutY + child.layoutHeight / 2;
          final mx = (sx + ex) / 2;
          c1x = mx;
          c1y = sy;
          c2x = mx;
          c2y = ey;
        }
        final stroke = branchColor(child);
        sb.writeln(
          '<path d="M ${_fmt(sx)} ${_fmt(sy)} C ${_fmt(c1x)} ${_fmt(c1y)}, '
          '${_fmt(c2x)} ${_fmt(c2y)}, ${_fmt(ex)} ${_fmt(ey)}" '
          'fill="none" stroke="$stroke" stroke-width="2.2" stroke-linecap="round"/>',
        );
        drawBranches(child);
      }
    }

    drawBranches(doc.root);

    // 2. Cross-topic relationships with arrowheads and labels.
    for (final rel in doc.relationships) {
      final a = visible[rel.sourceId];
      final b = visible[rel.targetId];
      if (a == null || b == null) continue;
      final sx = a.layoutX + a.layoutWidth / 2;
      final sy = a.layoutY + a.layoutHeight / 2;
      final ex = b.layoutX + b.layoutWidth / 2;
      final ey = b.layoutY + b.layoutHeight / 2;
      final dx = ex - sx;
      final dy = ey - sy;
      final dist = math.sqrt(dx * dx + dy * dy);
      final arch = dist > 0 ? math.min(60.0, dist * 0.25) : 24.0;
      final nx = dist > 0 ? -dy / dist : 0.0;
      final ny = dist > 0 ? dx / dist : -1.0;
      final cx = (sx + ex) / 2 + nx * arch;
      final cy = (sy + ey) / 2 + ny * arch;
      sb.writeln(
        '<path d="M ${_fmt(sx)} ${_fmt(sy)} Q ${_fmt(cx)} ${_fmt(cy)}, '
        '${_fmt(ex)} ${_fmt(ey)}" fill="none" stroke="$relColor" '
        'stroke-width="1.5" stroke-dasharray="6 4" marker-end="url(#mm-arrow)"/>',
      );
      if (rel.label.isNotEmpty) {
        final lx = 0.25 * sx + 0.5 * cx + 0.25 * ex;
        final ly = 0.25 * sy + 0.5 * cy + 0.25 * ey;
        final lw = math.max(36.0, rel.label.length * 6.8 + 14);
        sb
          ..writeln(
            '<rect x="${_fmt(lx - lw / 2)}" y="${_fmt(ly - 9)}" '
            'width="${_fmt(lw)}" height="18" rx="9" fill="$bg" '
            'stroke="$relColor" stroke-width="0.9"/>',
          )
          ..writeln(
            '<text x="${_fmt(lx)}" y="${_fmt(ly + 3.5)}" text-anchor="middle" '
            'fill="$relColor" font-family="sans-serif" font-size="10">${_esc(rel.label)}</text>',
          );
      }
    }

    // 3. Topic nodes, colors, badges, icons, notes, and collapsed (+N) counts.
    void drawNodes(MindMapTopic t, {required bool isRoot}) {
      final accent = branchColor(t);
      final customColor = _normalizeHexColor(t.colorHex);
      final fill = isRoot ? (customColor ?? rootFill) : topicFill;
      final stroke = isRoot ? (customColor ?? rootFill) : accent;
      final textColor = isRoot ? '#FFFFFF' : fg;
      final rx = isRoot ? 26 : 18;
      final fontSize = isRoot ? 13.5 : 11.5;
      final fontWeight = isRoot ? '700' : '500';
      sb
        ..writeln(
          '<rect x="${_fmt(t.layoutX)}" y="${_fmt(t.layoutY)}" '
          'width="${_fmt(t.layoutWidth)}" height="${_fmt(t.layoutHeight)}" '
          'rx="$rx" fill="$fill" stroke="$stroke" stroke-width="1.8"/>',
        )
        ..writeln(
          '<text x="${_fmt(t.layoutX + t.layoutWidth / 2)}" '
          'y="${_fmt(t.layoutY + t.layoutHeight / 2 + 4)}" '
          'text-anchor="middle" fill="$textColor" font-family="sans-serif" '
          'font-size="$fontSize" font-weight="$fontWeight">${_esc(t.title)}</text>',
        );

      // Collapsed (+N) count pill.
      if (t.collapsed && t.descendantCount > 0) {
        final label = '+${t.descendantCount}';
        final pw = math.max(26.0, label.length * 6.5 + 12);
        final px = t.layoutX + t.layoutWidth - pw / 2 + 4;
        final py = t.layoutY - 8;
        sb
          ..writeln(
            '<rect x="${_fmt(px)}" y="${_fmt(py)}" width="${_fmt(pw)}" height="16" '
            'rx="8" fill="$accent"/>',
          )
          ..writeln(
            '<text x="${_fmt(px + pw / 2)}" y="${_fmt(py + 11.5)}" '
            'text-anchor="middle" fill="#FFFFFF" font-family="sans-serif" '
            'font-size="9.5" font-weight="700">${_esc(label)}</text>',
          );
      }

      // Compact badges row: notes indicator, icons, priority, progress, tags.
      final chips = <(String label, String bgColor, String fgColor)>[];
      if (t.notes.isNotEmpty) {
        chips.add(('note', badgeBg, fg));
      }
      for (final icon in t.icons.take(3)) {
        chips.add((icon, badgeBg, fg));
      }
      if (t.priority != null) {
        final p = t.priority!;
        final pColor = p <= 1
            ? '#DC2626'
            : (p == 2 ? '#D97706' : (p == 3 ? '#2563EB' : '#64748B'));
        chips.add(('P$p', pColor, '#FFFFFF'));
      }
      if (t.progress != null) {
        chips.add(('${t.progress!.clamp(0, 100)}%', '#059669', '#FFFFFF'));
      }
      for (final tag in t.tags.take(3)) {
        chips.add(('#$tag', badgeBg, accent));
      }
      if (chips.isNotEmpty) {
        var chipX = t.layoutX + 6;
        final chipY = t.layoutY + t.layoutHeight + 3;
        for (final (label, cBg, cFg) in chips) {
          final cw = math.max(24.0, label.length * 5.8 + 10);
          sb
            ..writeln(
              '<rect x="${_fmt(chipX)}" y="${_fmt(chipY)}" width="${_fmt(cw)}" '
              'height="14" rx="7" fill="$cBg"/>',
            )
            ..writeln(
              '<text x="${_fmt(chipX + cw / 2)}" y="${_fmt(chipY + 10)}" '
              'text-anchor="middle" fill="$cFg" font-family="sans-serif" '
              'font-size="8.5" font-weight="600">${_esc(label)}</text>',
            );
          chipX += cw + 4;
        }
      }

      if (!t.collapsed) {
        for (final c in t.children) {
          drawNodes(c, isRoot: false);
        }
      }
    }

    drawNodes(doc.root, isRoot: true);
    sb.writeln('</svg>');
    return sb.toString();
  }

  static String _fmt(double v) => v.toStringAsFixed(1);

  static String? _normalizeHexColor(String? raw) {
    if (raw == null) return null;
    final hex = raw.trim().replaceFirst('#', '');
    if (hex.length == 6 && RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(hex)) {
      return '#${hex.toUpperCase()}';
    }
    if (hex.length == 8 && RegExp(r'^[0-9a-fA-F]{8}$').hasMatch(hex)) {
      return '#${hex.substring(2).toUpperCase()}';
    }
    return null;
  }

  static String _esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');
}
