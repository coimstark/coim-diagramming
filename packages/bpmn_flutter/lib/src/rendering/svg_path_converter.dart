import 'package:bpmn_modeler/bpmn_modeler.dart';
import 'package:flutter/painting.dart';

/// Converts a BPMN/SVG path `d` string via [parseSvgPath] into a Flutter [Path].
Path svgPathToFlutterPath(String d) {
  final commands = parseSvgPath(d);
  final path = Path();
  for (final cmd in commands) {
    switch (cmd.kind) {
      case SvgPathCommandKind.moveTo:
        path.moveTo(cmd.x, cmd.y);
      case SvgPathCommandKind.lineTo:
        path.lineTo(cmd.x, cmd.y);
      case SvgPathCommandKind.cubicTo:
        path.cubicTo(cmd.x1, cmd.y1, cmd.x2, cmd.y2, cmd.x, cmd.y);
      case SvgPathCommandKind.quadTo:
        path.quadraticBezierTo(cmd.x1, cmd.y1, cmd.x, cmd.y);
      case SvgPathCommandKind.arcTo:
        path.arcToPoint(
          Offset(cmd.x, cmd.y),
          radius: Radius.elliptical(cmd.rx, cmd.ry),
          rotation: cmd.xAxisRotation,
          largeArc: cmd.largeArc,
          clockwise: cmd.sweep,
        );
      case SvgPathCommandKind.close:
        path.close();
    }
  }
  return path;
}

/// Converts a polyline/dashed path into dashed segments without extra packages.
Path buildDashedPath(Path source, double dashLength, double gapLength) {
  return buildDashPatternPath(source, <double>[dashLength, gapLength]);
}

/// Converts [source] into a repeating [pattern] of alternating `[dash, gap, ...]`.
Path buildDashPatternPath(Path source, List<double> pattern) {
  if (pattern.isEmpty) return source;
  final out = Path();
  for (final metric in source.computeMetrics()) {
    var dist = 0.0;
    var index = 0;
    while (dist < metric.length) {
      final segLen = pattern[index % pattern.length];
      final next = (dist + segLen).clamp(0.0, metric.length).toDouble();
      if (index.isEven && segLen > 0) {
        out.addPath(metric.extractPath(dist, next), Offset.zero);
      }
      if (segLen <= 0) {
        index++;
        if (index > pattern.length * 4) break;
        continue;
      }
      dist = next;
      index++;
    }
  }
  return out;
}

/// Parses CSS hex (`#RGB`, `#RRGGBB`, `#AARRGGBB`), `rgb(r,g,b)`,
/// `rgba(r,g,b,a)`, or named colors from BPMN-in-Color (`color:*` / `bioc:*`)
/// attributes.
Color? parseCssColor(String? value) {
  if (value == null) return null;
  final s = value.trim().toLowerCase();
  if (s.isEmpty || s == 'none') return null;
  if (s == 'transparent') return const Color(0x00000000);

  const named = <String, int>{
    'white': 0xFFFFFFFF,
    'black': 0xFF000000,
    'red': 0xFFDC2626,
    'green': 0xFF16A34A,
    'blue': 0xFF2563EB,
    'orange': 0xFFEA580C,
    'yellow': 0xFFCA8A04,
    'purple': 0xFF9333EA,
    'gray': 0xFF64748B,
    'grey': 0xFF64748B,
  };
  final namedHex = named[s];
  if (namedHex != null) return Color(namedHex);

  if (s.startsWith('#')) {
    final hex = s.substring(1);
    if (hex.length == 3) {
      final r = hex[0] * 2;
      final g = hex[1] * 2;
      final b = hex[2] * 2;
      final parsed = int.tryParse('FF$r$g$b', radix: 16);
      return parsed != null ? Color(parsed) : null;
    }
    if (hex.length == 6) {
      final parsed = int.tryParse('FF$hex', radix: 16);
      return parsed != null ? Color(parsed) : null;
    }
    if (hex.length == 8) {
      final parsed = int.tryParse(hex, radix: 16);
      return parsed != null ? Color(parsed) : null;
    }
  }

  final rgbMatch = RegExp(
    r'^rgb\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*\)$',
  ).firstMatch(s);
  if (rgbMatch != null) {
    final r = int.parse(rgbMatch.group(1)!).clamp(0, 255);
    final g = int.parse(rgbMatch.group(2)!).clamp(0, 255);
    final b = int.parse(rgbMatch.group(3)!).clamp(0, 255);
    return Color.fromARGB(255, r, g, b);
  }

  final rgbaMatch = RegExp(
    r'^rgba\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*,\s*([0-9]*\.?[0-9]+)\s*\)$',
  ).firstMatch(s);
  if (rgbaMatch != null) {
    final r = int.parse(rgbaMatch.group(1)!).clamp(0, 255);
    final g = int.parse(rgbaMatch.group(2)!).clamp(0, 255);
    final b = int.parse(rgbaMatch.group(3)!).clamp(0, 255);
    final a = (double.parse(rgbaMatch.group(4)!).clamp(0.0, 1.0) * 255).round();
    return Color.fromARGB(a, r, g, b);
  }

  return null;
}
