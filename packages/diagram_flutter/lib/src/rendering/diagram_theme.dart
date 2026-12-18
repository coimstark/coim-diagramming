import 'package:flutter/widgets.dart';

/// Background grid pattern style for [DiagramThemeData].
enum DiagramGridStyle {
  none,
  dots,
  lines,
}

/// Visual styling tokens for diagram canvas rendering and interactive handles.
@immutable
class DiagramThemeData {
  const DiagramThemeData({
    required this.backgroundColor,
    required this.gridStyle,
    required this.gridSpacing,
    required this.gridColor,
    required this.defaultStrokeColor,
    required this.defaultFillColor,
    required this.selectionColor,
    required this.hoverColor,
    required this.handleFillColor,
    required this.handleStrokeColor,
    required this.snapGuideColor,
    required this.lassoFillColor,
    required this.lassoStrokeColor,
    required this.allowedHighlightColor,
    required this.disallowedHighlightColor,
    required this.labelStyle,
    required this.markerColors,
  });

  factory DiagramThemeData.light() {
    return const DiagramThemeData(
      backgroundColor: Color(0xFFF8FAFC),
      gridStyle: DiagramGridStyle.dots,
      gridSpacing: 20.0,
      gridColor: Color(0xFFCBD5E1),
      defaultStrokeColor: Color(0xFF1E293B),
      defaultFillColor: Color(0xFFFFFFFF),
      selectionColor: Color(0xFF2563EB),
      hoverColor: Color(0xFF60A5FA),
      handleFillColor: Color(0xFFFFFFFF),
      handleStrokeColor: Color(0xFF2563EB),
      snapGuideColor: Color(0xFFEC4899),
      lassoFillColor: Color(0x222563EB),
      lassoStrokeColor: Color(0xFF2563EB),
      allowedHighlightColor: Color(0xFF16A34A),
      disallowedHighlightColor: Color(0xFFDC2626),
      labelStyle: TextStyle(
        color: Color(0xFF0F172A),
        fontSize: 12.0,
        height: 1.25,
      ),
      markerColors: <String, Color>{
        'active': Color(0xFF2563EB),
        'completed': Color(0xFF16A34A),
        'error': Color(0xFFDC2626),
        'warning': Color(0xFFD97706),
        'diff-added': Color(0xFF16A34A),
        'diff-removed': Color(0xFFDC2626),
        'diff-changed': Color(0xFF2563EB),
        'diff-layout': Color(0xFF7C3AED),
        'simulation-token': Color(0xFF0EA5E9),
      },
    );
  }

  factory DiagramThemeData.dark() {
    return const DiagramThemeData(
      backgroundColor: Color(0xFF0F172A),
      gridStyle: DiagramGridStyle.dots,
      gridSpacing: 20.0,
      gridColor: Color(0xFF334155),
      defaultStrokeColor: Color(0xFFE2E8F0),
      defaultFillColor: Color(0xFF1E293B),
      selectionColor: Color(0xFF3B82F6),
      hoverColor: Color(0xFF93C5FD),
      handleFillColor: Color(0xFF0F172A),
      handleStrokeColor: Color(0xFF60A5FA),
      snapGuideColor: Color(0xFFF472B6),
      lassoFillColor: Color(0x2A3B82F6),
      lassoStrokeColor: Color(0xFF60A5FA),
      allowedHighlightColor: Color(0xFF22C55E),
      disallowedHighlightColor: Color(0xFFEF4444),
      labelStyle: TextStyle(
        color: Color(0xFFF1F5F9),
        fontSize: 12.0,
        height: 1.25,
      ),
      markerColors: <String, Color>{
        'active': Color(0xFF3B82F6),
        'completed': Color(0xFF22C55E),
        'error': Color(0xFFEF4444),
        'warning': Color(0xFFF59E0B),
        'diff-added': Color(0xFF22C55E),
        'diff-removed': Color(0xFFEF4444),
        'diff-changed': Color(0xFF60A5FA),
        'diff-layout': Color(0xFFA78BFA),
        'simulation-token': Color(0xFF38BDF8),
      },
    );
  }

  final Color backgroundColor;
  final DiagramGridStyle gridStyle;
  final double gridSpacing;
  final Color gridColor;
  final Color defaultStrokeColor;
  final Color defaultFillColor;
  final Color selectionColor;
  final Color hoverColor;
  final Color handleFillColor;
  final Color handleStrokeColor;
  final Color snapGuideColor;
  final Color lassoFillColor;
  final Color lassoStrokeColor;
  final Color allowedHighlightColor;
  final Color disallowedHighlightColor;
  final TextStyle labelStyle;
  final Map<String, Color> markerColors;

  DiagramThemeData copyWith({
    Color? backgroundColor,
    DiagramGridStyle? gridStyle,
    double? gridSpacing,
    Color? gridColor,
    Color? defaultStrokeColor,
    Color? defaultFillColor,
    Color? selectionColor,
    Color? hoverColor,
    Color? handleFillColor,
    Color? handleStrokeColor,
    Color? snapGuideColor,
    Color? lassoFillColor,
    Color? lassoStrokeColor,
    Color? allowedHighlightColor,
    Color? disallowedHighlightColor,
    TextStyle? labelStyle,
    Map<String, Color>? markerColors,
  }) {
    return DiagramThemeData(
      backgroundColor: backgroundColor ?? this.backgroundColor,
      gridStyle: gridStyle ?? this.gridStyle,
      gridSpacing: gridSpacing ?? this.gridSpacing,
      gridColor: gridColor ?? this.gridColor,
      defaultStrokeColor: defaultStrokeColor ?? this.defaultStrokeColor,
      defaultFillColor: defaultFillColor ?? this.defaultFillColor,
      selectionColor: selectionColor ?? this.selectionColor,
      hoverColor: hoverColor ?? this.hoverColor,
      handleFillColor: handleFillColor ?? this.handleFillColor,
      handleStrokeColor: handleStrokeColor ?? this.handleStrokeColor,
      snapGuideColor: snapGuideColor ?? this.snapGuideColor,
      lassoFillColor: lassoFillColor ?? this.lassoFillColor,
      lassoStrokeColor: lassoStrokeColor ?? this.lassoStrokeColor,
      allowedHighlightColor:
          allowedHighlightColor ?? this.allowedHighlightColor,
      disallowedHighlightColor:
          disallowedHighlightColor ?? this.disallowedHighlightColor,
      labelStyle: labelStyle ?? this.labelStyle,
      markerColors: markerColors ?? this.markerColors,
    );
  }
}
