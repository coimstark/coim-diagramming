import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:flutter/widgets.dart';

/// Visual styling tokens for [CoimErdViewer], `CoimErdEditor`, and
/// [ErdElementRenderer].
@immutable
class ErdThemeData {
  const ErdThemeData({
    required this.diagramTheme,
    required this.cardFill,
    required this.cardBorder,
    required this.headerFill,
    required this.headerTextColor,
    required this.rowDividerColor,
    required this.columnTextColor,
    required this.typeTextColor,
    required this.pkBadgeColor,
    required this.fkBadgeColor,
    required this.ukBadgeColor,
    required this.relationshipColor,
    required this.selectedColumnFill,
    required this.groupFill,
    required this.groupBorder,
    required this.noteFill,
    required this.noteBorder,
    required this.noteTextColor,
  });

  factory ErdThemeData.light() => ErdThemeData(
    diagramTheme: DiagramThemeData.light(),
    cardFill: const Color(0xFFFFFFFF),
    cardBorder: const Color(0xFFCBD5E1),
    headerFill: const Color(0xFF1E293B),
    headerTextColor: const Color(0xFFF8FAFC),
    rowDividerColor: const Color(0xFFE2E8F0),
    columnTextColor: const Color(0xFF0F172A),
    typeTextColor: const Color(0xFF64748B),
    pkBadgeColor: const Color(0xFFD97706),
    fkBadgeColor: const Color(0xFF2563EB),
    ukBadgeColor: const Color(0xFF7C3AED),
    relationshipColor: const Color(0xFF334155),
    selectedColumnFill: const Color(0x1A2563EB),
    groupFill: const Color(0x33CBD5E1),
    groupBorder: const Color(0xFF94A3B8),
    noteFill: const Color(0xFFFEF9C3),
    noteBorder: const Color(0xFFCA8A04),
    noteTextColor: const Color(0xFF422006),
  );

  factory ErdThemeData.dark() => ErdThemeData(
    diagramTheme: DiagramThemeData.dark(),
    cardFill: const Color(0xFF1E293B),
    cardBorder: const Color(0xFF475569),
    headerFill: const Color(0xFF0F172A),
    headerTextColor: const Color(0xFFF8FAFC),
    rowDividerColor: const Color(0xFF334155),
    columnTextColor: const Color(0xFFF1F5F9),
    typeTextColor: const Color(0xFF94A3B8),
    pkBadgeColor: const Color(0xFFFBBF24),
    fkBadgeColor: const Color(0xFF60A5FA),
    ukBadgeColor: const Color(0xFFA78BFA),
    relationshipColor: const Color(0xFFCBD5E1),
    selectedColumnFill: const Color(0x3360A5FA),
    groupFill: const Color(0x28334155),
    groupBorder: const Color(0xFF64748B),
    noteFill: const Color(0xFF422006),
    noteBorder: const Color(0xFFEAB308),
    noteTextColor: const Color(0xFFFEF9C3),
  );

  final DiagramThemeData diagramTheme;
  final Color cardFill;
  final Color cardBorder;
  final Color headerFill;
  final Color headerTextColor;
  final Color rowDividerColor;
  final Color columnTextColor;
  final Color typeTextColor;
  final Color pkBadgeColor;
  final Color fkBadgeColor;
  final Color ukBadgeColor;
  final Color relationshipColor;
  final Color selectedColumnFill;
  final Color groupFill;
  final Color groupBorder;
  final Color noteFill;
  final Color noteBorder;
  final Color noteTextColor;

  ErdThemeData copyWith({
    DiagramThemeData? diagramTheme,
    Color? cardFill,
    Color? cardBorder,
    Color? headerFill,
    Color? headerTextColor,
    Color? rowDividerColor,
    Color? columnTextColor,
    Color? typeTextColor,
    Color? pkBadgeColor,
    Color? fkBadgeColor,
    Color? ukBadgeColor,
    Color? relationshipColor,
    Color? selectedColumnFill,
    Color? groupFill,
    Color? groupBorder,
    Color? noteFill,
    Color? noteBorder,
    Color? noteTextColor,
  }) {
    return ErdThemeData(
      diagramTheme: diagramTheme ?? this.diagramTheme,
      cardFill: cardFill ?? this.cardFill,
      cardBorder: cardBorder ?? this.cardBorder,
      headerFill: headerFill ?? this.headerFill,
      headerTextColor: headerTextColor ?? this.headerTextColor,
      rowDividerColor: rowDividerColor ?? this.rowDividerColor,
      columnTextColor: columnTextColor ?? this.columnTextColor,
      typeTextColor: typeTextColor ?? this.typeTextColor,
      pkBadgeColor: pkBadgeColor ?? this.pkBadgeColor,
      fkBadgeColor: fkBadgeColor ?? this.fkBadgeColor,
      ukBadgeColor: ukBadgeColor ?? this.ukBadgeColor,
      relationshipColor: relationshipColor ?? this.relationshipColor,
      selectedColumnFill: selectedColumnFill ?? this.selectedColumnFill,
      groupFill: groupFill ?? this.groupFill,
      groupBorder: groupBorder ?? this.groupBorder,
      noteFill: noteFill ?? this.noteFill,
      noteBorder: noteBorder ?? this.noteBorder,
      noteTextColor: noteTextColor ?? this.noteTextColor,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ErdThemeData &&
        diagramTheme == other.diagramTheme &&
        cardFill == other.cardFill &&
        cardBorder == other.cardBorder &&
        headerFill == other.headerFill &&
        headerTextColor == other.headerTextColor &&
        rowDividerColor == other.rowDividerColor &&
        columnTextColor == other.columnTextColor &&
        typeTextColor == other.typeTextColor &&
        pkBadgeColor == other.pkBadgeColor &&
        fkBadgeColor == other.fkBadgeColor &&
        ukBadgeColor == other.ukBadgeColor &&
        relationshipColor == other.relationshipColor &&
        selectedColumnFill == other.selectedColumnFill &&
        groupFill == other.groupFill &&
        groupBorder == other.groupBorder &&
        noteFill == other.noteFill &&
        noteBorder == other.noteBorder &&
        noteTextColor == other.noteTextColor;
  }

  @override
  int get hashCode => Object.hash(
    diagramTheme,
    cardFill,
    cardBorder,
    headerFill,
    headerTextColor,
    rowDividerColor,
    columnTextColor,
    typeTextColor,
    pkBadgeColor,
    fkBadgeColor,
    ukBadgeColor,
    relationshipColor,
    selectedColumnFill,
    groupFill,
    groupBorder,
    noteFill,
    noteBorder,
    noteTextColor,
  );
}
