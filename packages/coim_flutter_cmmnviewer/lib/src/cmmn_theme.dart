import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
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
}
