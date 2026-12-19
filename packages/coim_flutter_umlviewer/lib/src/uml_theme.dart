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
}
