import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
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
}
