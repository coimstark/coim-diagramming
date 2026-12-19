import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

final class WorkflowThemeData {
  const WorkflowThemeData({
    required this.diagramTheme,
    required this.cardFill,
    required this.strokeColor,
    required this.textColor,
    required this.mutedColor,
  });

  final DiagramThemeData diagramTheme;
  final Color cardFill;
  final Color strokeColor;
  final Color textColor;
  final Color mutedColor;

  factory WorkflowThemeData.light() => WorkflowThemeData(
    diagramTheme: DiagramThemeData.light(),
    cardFill: const Color(0xFFFFFFFF),
    strokeColor: const Color(0xFFCBD5E1),
    textColor: const Color(0xFF0F172A),
    mutedColor: const Color(0xFF64748B),
  );

  factory WorkflowThemeData.dark() => WorkflowThemeData(
    diagramTheme: DiagramThemeData.dark(),
    cardFill: const Color(0xFF1E293B),
    strokeColor: const Color(0xFF475569),
    textColor: const Color(0xFFF1F5F9),
    mutedColor: const Color(0xFF94A3B8),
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

  static int _diagramThemeHash(DiagramThemeData d) => Object.hash(
    d.backgroundColor,
    d.gridStyle,
    d.gridSpacing,
    d.gridColor,
    d.defaultStrokeColor,
    d.defaultFillColor,
    d.selectionColor,
    d.hoverColor,
    d.handleFillColor,
    d.handleStrokeColor,
    d.snapGuideColor,
    d.lassoFillColor,
    d.lassoStrokeColor,
    d.allowedHighlightColor,
    d.disallowedHighlightColor,
    d.labelStyle,
    Object.hashAllUnordered(
      d.markerColors.entries.map((e) => Object.hash(e.key, e.value)),
    ),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkflowThemeData &&
          other.cardFill == cardFill &&
          other.strokeColor == strokeColor &&
          other.textColor == textColor &&
          other.mutedColor == mutedColor &&
          _diagramThemeEquals(other.diagramTheme, diagramTheme));

  @override
  int get hashCode => Object.hash(
    cardFill,
    strokeColor,
    textColor,
    mutedColor,
    _diagramThemeHash(diagramTheme),
  );
}
