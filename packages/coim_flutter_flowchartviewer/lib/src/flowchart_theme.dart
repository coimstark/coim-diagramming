import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

@immutable
final class FlowchartThemeData {
  const FlowchartThemeData({
    required this.diagramTheme,
    required this.nodeFill,
    required this.decisionFill,
    required this.terminatorFill,
    required this.laneFill,
    required this.strokeColor,
    required this.textColor,
  });

  final DiagramThemeData diagramTheme;
  final Color nodeFill;
  final Color decisionFill;
  final Color terminatorFill;
  final Color laneFill;
  final Color strokeColor;
  final Color textColor;

  factory FlowchartThemeData.light() => FlowchartThemeData(
    diagramTheme: DiagramThemeData.light(),
    nodeFill: const Color(0xFFFFFFFF),
    decisionFill: const Color(0xFFFEF3C7),
    terminatorFill: const Color(0xFFDCFCE7),
    laneFill: const Color(0xFFF1F5F9),
    strokeColor: const Color(0xFF334155),
    textColor: const Color(0xFF0F172A),
  );

  factory FlowchartThemeData.dark() => FlowchartThemeData(
    diagramTheme: DiagramThemeData.dark(),
    nodeFill: const Color(0xFF1E293B),
    decisionFill: const Color(0xFF78350F),
    terminatorFill: const Color(0xFF064E3B),
    laneFill: const Color(0xFF0F172A),
    strokeColor: const Color(0xFF94A3B8),
    textColor: const Color(0xFFF1F5F9),
  );

  FlowchartThemeData copyWith({
    DiagramThemeData? diagramTheme,
    Color? nodeFill,
    Color? decisionFill,
    Color? terminatorFill,
    Color? laneFill,
    Color? strokeColor,
    Color? textColor,
  }) => FlowchartThemeData(
    diagramTheme: diagramTheme ?? this.diagramTheme,
    nodeFill: nodeFill ?? this.nodeFill,
    decisionFill: decisionFill ?? this.decisionFill,
    terminatorFill: terminatorFill ?? this.terminatorFill,
    laneFill: laneFill ?? this.laneFill,
    strokeColor: strokeColor ?? this.strokeColor,
    textColor: textColor ?? this.textColor,
  );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FlowchartThemeData &&
        _diagramThemeEquals(diagramTheme, other.diagramTheme) &&
        nodeFill == other.nodeFill &&
        decisionFill == other.decisionFill &&
        terminatorFill == other.terminatorFill &&
        laneFill == other.laneFill &&
        strokeColor == other.strokeColor &&
        textColor == other.textColor;
  }

  @override
  int get hashCode => Object.hash(
    _diagramThemeHash(diagramTheme),
    nodeFill,
    decisionFill,
    terminatorFill,
    laneFill,
    strokeColor,
    textColor,
  );

  static bool _diagramThemeEquals(DiagramThemeData a, DiagramThemeData b) {
    if (identical(a, b)) return true;
    return a.backgroundColor == b.backgroundColor &&
        a.gridStyle == b.gridStyle &&
        a.gridSpacing == b.gridSpacing &&
        a.gridColor == b.gridColor &&
        a.defaultStrokeColor == b.defaultStrokeColor &&
        a.defaultFillColor == b.defaultFillColor &&
        a.selectionColor == b.selectionColor &&
        a.hoverColor == b.hoverColor &&
        a.handleFillColor == b.handleFillColor &&
        a.handleStrokeColor == b.handleStrokeColor &&
        a.snapGuideColor == b.snapGuideColor &&
        a.lassoFillColor == b.lassoFillColor &&
        a.lassoStrokeColor == b.lassoStrokeColor &&
        a.allowedHighlightColor == b.allowedHighlightColor &&
        a.disallowedHighlightColor == b.disallowedHighlightColor &&
        a.labelStyle == b.labelStyle &&
        mapEquals(a.markerColors, b.markerColors);
  }

  static int _diagramThemeHash(DiagramThemeData t) => Object.hashAll(<Object?>[
    t.backgroundColor,
    t.gridStyle,
    t.gridSpacing,
    t.gridColor,
    t.defaultStrokeColor,
    t.defaultFillColor,
    t.selectionColor,
    t.hoverColor,
    t.handleFillColor,
    t.handleStrokeColor,
    t.snapGuideColor,
    t.lassoFillColor,
    t.lassoStrokeColor,
    t.allowedHighlightColor,
    t.disallowedHighlightColor,
    t.labelStyle,
    Object.hashAllUnordered(
      t.markerColors.entries.map((e) => Object.hash(e.key, e.value)),
    ),
  ]);
}
