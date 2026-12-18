/// Public Coim ERD full SDK entrypoint (`package:coim_flutter_erd/erd.dart`).
///
/// Re-exports `package:coim_flutter_erdviewer/erdviewer.dart` plus the full
/// headless and Flutter ERD editing, validation, SQL dialect import/export,
/// M:N junction materialization, and schema-clustered auto-layout SDK.
library;

export 'package:coim_diagram_core/coim_diagram_core.dart';
export 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
export 'package:coim_erd_modeler/coim_erd_modeler.dart';
export 'package:coim_flutter_erdviewer/erdviewer.dart';

export 'src/coim_erd_controller.dart';
export 'src/coim_erd_editor.dart';
export 'src/erd_inspector_panel.dart';
