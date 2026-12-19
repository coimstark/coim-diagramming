import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

@immutable
final class MindMapThemeData {
  const MindMapThemeData({
    required this.diagramTheme,
    required this.rootFill,
    required this.rootTextColor,
    required this.topicFill,
    required this.textColor,
    required this.palette,
  });

  final DiagramThemeData diagramTheme;
  final Color rootFill;
  final Color rootTextColor;
  final Color topicFill;
  final Color textColor;
  final List<Color> palette;

  Color branchColor(int index) => palette[index.abs() % palette.length];

  MindMapThemeData copyWith({
    DiagramThemeData? diagramTheme,
    Color? rootFill,
    Color? rootTextColor,
    Color? topicFill,
    Color? textColor,
    List<Color>? palette,
  }) => MindMapThemeData(
    diagramTheme: diagramTheme ?? this.diagramTheme,
    rootFill: rootFill ?? this.rootFill,
    rootTextColor: rootTextColor ?? this.rootTextColor,
    topicFill: topicFill ?? this.topicFill,
    textColor: textColor ?? this.textColor,
    palette: palette ?? this.palette,
  );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MindMapThemeData &&
        other.diagramTheme == diagramTheme &&
        other.rootFill == rootFill &&
        other.rootTextColor == rootTextColor &&
        other.topicFill == topicFill &&
        other.textColor == textColor &&
        listEquals(other.palette, palette);
  }

  @override
  int get hashCode => Object.hash(
    diagramTheme,
    rootFill,
    rootTextColor,
    topicFill,
    textColor,
    Object.hashAll(palette),
  );

  factory MindMapThemeData.light() => MindMapThemeData(
    diagramTheme: DiagramThemeData.light(),
    rootFill: const Color(0xFF1E293B),
    rootTextColor: const Color(0xFFFFFFFF),
    topicFill: const Color(0xFFFFFFFF),
    textColor: const Color(0xFF0F172A),
    palette: const [
      Color(0xFF2563EB),
      Color(0xFF059669),
      Color(0xFFD97706),
      Color(0xFF7C3AED),
      Color(0xFFDB2777),
      Color(0xFF0891B2),
    ],
  );

  factory MindMapThemeData.dark() => MindMapThemeData(
    diagramTheme: DiagramThemeData.dark(),
    rootFill: const Color(0xFF3B82F6),
    rootTextColor: const Color(0xFFFFFFFF),
    topicFill: const Color(0xFF1E293B),
    textColor: const Color(0xFFF1F5F9),
    palette: const [
      Color(0xFF60A5FA),
      Color(0xFF34D399),
      Color(0xFFFBBF24),
      Color(0xFFA78BFA),
      Color(0xFFF472B6),
      Color(0xFF22D3EE),
    ],
  );
}
