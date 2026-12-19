import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:flutter/foundation.dart' show mapEquals;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Visual theme for native CMMN 1.1 rendering.
final class CmmnThemeData {
  const CmmnThemeData({
    required this.diagramTheme,
    required this.casePlanFill,
    required this.stageFill,
    required this.taskFill,
    required this.milestoneFill,
    required this.caseFileFill,
    required this.strokeColor,
    required this.textColor,
    required this.badgeColor,
  });

  final DiagramThemeData diagramTheme;
  final Color casePlanFill;
  final Color stageFill;
  final Color taskFill;
  final Color milestoneFill;
  final Color caseFileFill;
  final Color strokeColor;
  final Color textColor;
  final Color badgeColor;

  factory CmmnThemeData.light() => CmmnThemeData(
    diagramTheme: DiagramThemeData.light(),
    casePlanFill: const Color(0xFFF8FAFC),
    stageFill: const Color(0xFFFFFFFF),
    taskFill: const Color(0xFFEFF6FF),
    milestoneFill: const Color(0xFFECFDF5),
    caseFileFill: const Color(0xFFFFFBEB),
    strokeColor: const Color(0xFF334155),
    textColor: const Color(0xFF0F172A),
    badgeColor: const Color(0xFF2563EB),
  );

  factory CmmnThemeData.dark() => CmmnThemeData(
    diagramTheme: DiagramThemeData.dark(),
    casePlanFill: const Color(0xFF0F172A),
    stageFill: const Color(0xFF1E293B),
    taskFill: const Color(0xFF172554),
    milestoneFill: const Color(0xFF064E3B),
    caseFileFill: const Color(0xFF451A03),
    strokeColor: const Color(0xFF94A3B8),
    textColor: const Color(0xFFF1F5F9),
    badgeColor: const Color(0xFF3B82F6),
  );

  static bool _diagramThemeEquals(DiagramThemeData a, DiagramThemeData b) =>
      identical(a, b) ||
      (a.backgroundColor == b.backgroundColor &&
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
          mapEquals(a.markerColors, b.markerColors));

  static int _diagramThemeHash(DiagramThemeData t) => Object.hash(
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
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CmmnThemeData &&
          _diagramThemeEquals(diagramTheme, other.diagramTheme) &&
          casePlanFill == other.casePlanFill &&
          stageFill == other.stageFill &&
          taskFill == other.taskFill &&
          milestoneFill == other.milestoneFill &&
          caseFileFill == other.caseFileFill &&
          strokeColor == other.strokeColor &&
          textColor == other.textColor &&
          badgeColor == other.badgeColor);

  @override
  int get hashCode => Object.hash(
    _diagramThemeHash(diagramTheme),
    casePlanFill,
    stageFill,
    taskFill,
    milestoneFill,
    caseFileFill,
    strokeColor,
    textColor,
    badgeColor,
  );
}
