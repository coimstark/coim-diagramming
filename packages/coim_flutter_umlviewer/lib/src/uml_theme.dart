import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

final class UmlThemeData {
  const UmlThemeData({
    required this.diagramTheme,
    required this.classifierFill,
    required this.containerFill,
    required this.behavioralFill,
    required this.strokeColor,
    required this.textColor,
    required this.accentColor,
  });

  final DiagramThemeData diagramTheme;
  final Color classifierFill;
  final Color containerFill;
  final Color behavioralFill;
  final Color strokeColor;
  final Color textColor;
  final Color accentColor;

  factory UmlThemeData.light() => UmlThemeData(
    diagramTheme: DiagramThemeData.light(),
    classifierFill: const Color(0xFFFFFFFF),
    containerFill: const Color(0xFFF1F5F9),
    behavioralFill: const Color(0xFFEFF6FF),
    strokeColor: const Color(0xFF334155),
    textColor: const Color(0xFF0F172A),
    accentColor: const Color(0xFF2563EB),
  );

  factory UmlThemeData.dark() => UmlThemeData(
    diagramTheme: DiagramThemeData.dark(),
    classifierFill: const Color(0xFF1E293B),
    containerFill: const Color(0xFF0F172A),
    behavioralFill: const Color(0xFF172554),
    strokeColor: const Color(0xFF94A3B8),
    textColor: const Color(0xFFF1F5F9),
    accentColor: const Color(0xFF60A5FA),
  );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UmlThemeData &&
        classifierFill == other.classifierFill &&
        containerFill == other.containerFill &&
        behavioralFill == other.behavioralFill &&
        strokeColor == other.strokeColor &&
        textColor == other.textColor &&
        accentColor == other.accentColor &&
        _diagramThemeEquals(diagramTheme, other.diagramTheme);
  }

  @override
  int get hashCode => Object.hash(
    classifierFill,
    containerFill,
    behavioralFill,
    strokeColor,
    textColor,
    accentColor,
    diagramTheme.backgroundColor,
    diagramTheme.gridStyle,
    diagramTheme.gridSpacing,
    diagramTheme.gridColor,
    diagramTheme.defaultStrokeColor,
    diagramTheme.defaultFillColor,
    diagramTheme.selectionColor,
    diagramTheme.hoverColor,
  );

  static bool _diagramThemeEquals(DiagramThemeData a, DiagramThemeData b) {
    if (identical(a, b)) return true;
    if (a.backgroundColor != b.backgroundColor ||
        a.gridStyle != b.gridStyle ||
        a.gridSpacing != b.gridSpacing ||
        a.gridColor != b.gridColor ||
        a.defaultStrokeColor != b.defaultStrokeColor ||
        a.defaultFillColor != b.defaultFillColor ||
        a.selectionColor != b.selectionColor ||
        a.hoverColor != b.hoverColor ||
        a.handleFillColor != b.handleFillColor ||
        a.handleStrokeColor != b.handleStrokeColor ||
        a.snapGuideColor != b.snapGuideColor ||
        a.lassoFillColor != b.lassoFillColor ||
        a.lassoStrokeColor != b.lassoStrokeColor ||
        a.allowedHighlightColor != b.allowedHighlightColor ||
        a.disallowedHighlightColor != b.disallowedHighlightColor ||
        a.labelStyle != b.labelStyle ||
        a.markerColors.length != b.markerColors.length) {
      return false;
    }
    for (final entry in a.markerColors.entries) {
      if (b.markerColors[entry.key] != entry.value) return false;
    }
    return true;
  }
}
