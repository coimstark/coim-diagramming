import 'package:flutter/widgets.dart';

/// Lightweight localization strings for Coim ERD viewers and editors.
class ErdLocalizations {
  const ErdLocalizations();

  static const ErdLocalizations fallback = ErdLocalizations();

  static ErdLocalizations of(BuildContext context) =>
      Localizations.of<ErdLocalizations>(context, ErdLocalizations) ?? fallback;

  String get search => 'Search schema';
  String get findHint => 'Find table, column, or relationship...';
  String get noMatches => 'No matching tables or columns';
  String get zoomIn => 'Zoom in';
  String get zoomOut => 'Zoom out';
  String get zoomToFit => 'Fit schema';
  String get close => 'Close';
  String get logicalMode => 'Logical';
  String get physicalMode => 'Physical';
  String get tables => 'Tables';
  String get columns => 'Columns';
  String get relationships => 'Relationships';
  String get indexes => 'Indexes';
  String get checks => 'Checks';
  String get validation => 'Validation';
  String get autoLayout => 'Auto layout';
  String get addTable => 'Table';
  String get addNote => 'Note';
  String get addGroup => 'Group';
  String get importSql => 'Import SQL';
  String get exportSql => 'Export SQL';
}
