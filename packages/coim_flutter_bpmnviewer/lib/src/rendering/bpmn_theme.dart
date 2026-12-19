import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:flutter/widgets.dart';

import '../controller/bpmn_status.dart';

/// Visual styling configuration for [CoimBpmnViewer], `CoimBpmnEditor`, and
/// [BpmnElementRenderer].
@immutable
class BpmnThemeData {
  const BpmnThemeData({
    required this.diagramTheme,
    required this.defaultFill,
    required this.defaultStroke,
    required this.defaultLabelColor,
    this.taskBorderRadius = 10.0,
    this.poolHeaderWidth = 30.0,
    this.drilldownBadgeColor = const Color(0xFF2563EB),
    this.simulationTokenColor = const Color(0xFF0EA5E9),
    required this.statusColors,
  });

  factory BpmnThemeData.light() {
    return BpmnThemeData(
      diagramTheme: DiagramThemeData.light().copyWith(
        defaultStrokeColor: const Color(0xFF22242A),
        defaultFillColor: const Color(0xFFFFFFFF),
      ),
      defaultFill: const Color(0xFFFFFFFF),
      defaultStroke: const Color(0xFF22242A),
      defaultLabelColor: const Color(0xFF111827),
      statusColors: const <BpmnElementStatus, Color>{
        BpmnElementStatus.active: Color(0xFF2563EB),
        BpmnElementStatus.completed: Color(0xFF16A34A),
        BpmnElementStatus.error: Color(0xFFDC2626),
        BpmnElementStatus.warning: Color(0xFFD97706),
        BpmnElementStatus.pending: Color(0xFF64748B),
        BpmnElementStatus.skipped: Color(0xFF94A3B8),
      },
    );
  }

  factory BpmnThemeData.dark() {
    return BpmnThemeData(
      diagramTheme: DiagramThemeData.dark().copyWith(
        defaultStrokeColor: const Color(0xFFE2E8F0),
        defaultFillColor: const Color(0xFF1E293B),
      ),
      defaultFill: const Color(0xFF1E293B),
      defaultStroke: const Color(0xFFE2E8F0),
      defaultLabelColor: const Color(0xFFF8FAFC),
      drilldownBadgeColor: const Color(0xFF60A5FA),
      simulationTokenColor: const Color(0xFF38BDF8),
      statusColors: const <BpmnElementStatus, Color>{
        BpmnElementStatus.active: Color(0xFF60A5FA),
        BpmnElementStatus.completed: Color(0xFF4ADE80),
        BpmnElementStatus.error: Color(0xFFF87171),
        BpmnElementStatus.warning: Color(0xFFFBBF24),
        BpmnElementStatus.pending: Color(0xFF94A3B8),
        BpmnElementStatus.skipped: Color(0xFF64748B),
      },
    );
  }

  final DiagramThemeData diagramTheme;
  final Color defaultFill;
  final Color defaultStroke;
  final Color defaultLabelColor;
  final double taskBorderRadius;
  final double poolHeaderWidth;
  final Color drilldownBadgeColor;
  final Color simulationTokenColor;
  final Map<BpmnElementStatus, Color> statusColors;

  BpmnThemeData copyWith({
    DiagramThemeData? diagramTheme,
    Color? defaultFill,
    Color? defaultStroke,
    Color? defaultLabelColor,
    double? taskBorderRadius,
    double? poolHeaderWidth,
    Color? drilldownBadgeColor,
    Color? simulationTokenColor,
    Map<BpmnElementStatus, Color>? statusColors,
  }) {
    return BpmnThemeData(
      diagramTheme: diagramTheme ?? this.diagramTheme,
      defaultFill: defaultFill ?? this.defaultFill,
      defaultStroke: defaultStroke ?? this.defaultStroke,
      defaultLabelColor: defaultLabelColor ?? this.defaultLabelColor,
      taskBorderRadius: taskBorderRadius ?? this.taskBorderRadius,
      poolHeaderWidth: poolHeaderWidth ?? this.poolHeaderWidth,
      drilldownBadgeColor: drilldownBadgeColor ?? this.drilldownBadgeColor,
      simulationTokenColor: simulationTokenColor ?? this.simulationTokenColor,
      statusColors: statusColors ?? this.statusColors,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! BpmnThemeData) return false;
    if (diagramTheme != other.diagramTheme ||
        defaultFill != other.defaultFill ||
        defaultStroke != other.defaultStroke ||
        defaultLabelColor != other.defaultLabelColor ||
        taskBorderRadius != other.taskBorderRadius ||
        poolHeaderWidth != other.poolHeaderWidth ||
        drilldownBadgeColor != other.drilldownBadgeColor ||
        simulationTokenColor != other.simulationTokenColor ||
        statusColors.length != other.statusColors.length) {
      return false;
    }
    for (final entry in statusColors.entries) {
      if (other.statusColors[entry.key] != entry.value) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    diagramTheme,
    defaultFill,
    defaultStroke,
    defaultLabelColor,
    taskBorderRadius,
    poolHeaderWidth,
    drilldownBadgeColor,
    simulationTokenColor,
    Object.hashAllUnordered(
      statusColors.entries.map((e) => Object.hash(e.key, e.value)),
    ),
  );
}
