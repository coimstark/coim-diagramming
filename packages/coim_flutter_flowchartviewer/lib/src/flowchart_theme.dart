import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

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
}
