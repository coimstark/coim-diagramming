import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:flutter/widgets.dart';

/// Visual styling tokens for DMN 1.3 DRD canvases.
@immutable
class DmnThemeData {
  const DmnThemeData({
    required this.diagramTheme,
    required this.decisionFill,
    required this.inputDataFill,
    required this.bkmFill,
    required this.knowledgeSourceFill,
    required this.serviceStroke,
    required this.strokeColor,
    required this.textColor,
    required this.mutedTextColor,
    required this.badgeColor,
  });

  final DiagramThemeData diagramTheme;
  final Color decisionFill;
  final Color inputDataFill;
  final Color bkmFill;
  final Color knowledgeSourceFill;
  final Color serviceStroke;
  final Color strokeColor;
  final Color textColor;
  final Color mutedTextColor;
  final Color badgeColor;

  factory DmnThemeData.light() => DmnThemeData(
    diagramTheme: DiagramThemeData.light(),
    decisionFill: const Color(0xFFFFFFFF),
    inputDataFill: const Color(0xFFF0FDF4),
    bkmFill: const Color(0xFFFFFBEB),
    knowledgeSourceFill: const Color(0xFFF8FAFC),
    serviceStroke: const Color(0xFF0284C7),
    strokeColor: const Color(0xFF1E293B),
    textColor: const Color(0xFF0F172A),
    mutedTextColor: const Color(0xFF64748B),
    badgeColor: const Color(0xFF0284C7),
  );

  factory DmnThemeData.dark() => DmnThemeData(
    diagramTheme: DiagramThemeData.dark(),
    decisionFill: const Color(0xFF1E293B),
    inputDataFill: const Color(0xFF052E16),
    bkmFill: const Color(0xFF451A03),
    knowledgeSourceFill: const Color(0xFF0F172A),
    serviceStroke: const Color(0xFF38BDF8),
    strokeColor: const Color(0xFFCBD5E1),
    textColor: const Color(0xFFF1F5F9),
    mutedTextColor: const Color(0xFF94A3B8),
    badgeColor: const Color(0xFF38BDF8),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DmnThemeData &&
          other.diagramTheme == diagramTheme &&
          other.decisionFill == decisionFill &&
          other.inputDataFill == inputDataFill &&
          other.bkmFill == bkmFill &&
          other.knowledgeSourceFill == knowledgeSourceFill &&
          other.serviceStroke == serviceStroke &&
          other.strokeColor == strokeColor &&
          other.textColor == textColor &&
          other.mutedTextColor == mutedTextColor &&
          other.badgeColor == badgeColor;

  @override
  int get hashCode => Object.hash(
    diagramTheme,
    decisionFill,
    inputDataFill,
    bkmFill,
    knowledgeSourceFill,
    serviceStroke,
    strokeColor,
    textColor,
    mutedTextColor,
    badgeColor,
  );
}
