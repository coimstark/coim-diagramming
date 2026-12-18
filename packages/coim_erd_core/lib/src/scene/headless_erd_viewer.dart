import 'dart:convert';
import 'dart:typed_data';

import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../codec/erd_json_codec.dart';
import '../export/erd_svg_exporter.dart';
import '../model/erd_model.dart';
import '../sql/erd_sql_exporter.dart';
import '../sql/erd_sql_parser.dart';
import '../validation/erd_validator.dart';
import 'erd_scene_builder.dart';

/// Lightweight pure-Dart read-only ERD viewer scene engine.
///
/// Contains zero command-stack, modeling, auto-layout, or BPMN dependencies.
class HeadlessErdViewer {
  HeadlessErdViewer({List<DiagramModule> modules = const <DiagramModule>[]}) {
    diagramScene = DiagramScene(modules: modules);
    diagramScene.services.register<HeadlessErdViewer>(this);
  }

  late final DiagramScene diagramScene;
  ErdSchemaDocument? _document;
  List<ErdParseDiagnostic> _lastDiagnostics = const <ErdParseDiagnostic>[];

  ErdSchemaDocument? get document => _document;
  List<ErdParseDiagnostic> get lastDiagnostics =>
      List<ErdParseDiagnostic>.unmodifiable(_lastDiagnostics);
  ErdModelingMode get modelingMode =>
      _document?.modelingMode ?? ErdModelingMode.physical;

  EventBus get eventBus => diagramScene.eventBus;
  DiagramCanvas get canvas => diagramScene.canvas;
  ElementRegistry get elementRegistry => diagramScene.elementRegistry;
  Selection get selection => diagramScene.selection;
  DiagramSearch get search => diagramScene.search;
  bool get isDisposed => diagramScene.isDisposed;

  ErdSqlParseResult importSql(
    String sql, {
    ErdDialect dialect = ErdDialect.postgresql,
    String documentName = 'Imported Schema',
  }) {
    final result = const ErdSqlParser().parse(
      sql,
      dialect: dialect,
      documentName: documentName,
    );
    _lastDiagnostics = result.diagnostics;
    importSchema(result.document);
    return result;
  }

  ErdSchemaDocument importJson(String jsonStr) {
    final doc = const ErdJsonCodec().decode(jsonStr);
    _lastDiagnostics = const <ErdParseDiagnostic>[];
    importSchema(doc);
    return doc;
  }

  void importBytes(
    Uint8List bytes, {
    ErdDialect dialect = ErdDialect.postgresql,
  }) {
    final content = utf8.decode(bytes);
    final trimmed = content.trimLeft();
    if (trimmed.startsWith('{')) {
      importJson(content);
    } else {
      importSql(content, dialect: dialect);
    }
  }

  void importSchema(ErdSchemaDocument doc) {
    _document = doc;
    eventBus.fire('import.render.start', <String, Object?>{'document': doc});
    const ErdSceneBuilder().buildInto(doc, diagramScene);
    eventBus.fire('import.render.complete', <String, Object?>{'document': doc});
    eventBus.fire('import.done', <String, Object?>{'document': doc});
  }

  void setModelingMode(ErdModelingMode mode) {
    final doc = _document;
    if (doc == null || doc.modelingMode == mode) return;
    doc.modelingMode = mode;
    for (final tbl in doc.tables) {
      final el = elementRegistry.get(tbl.id);
      if (el != null) {
        el.metadata['name'] = tbl.displayName(mode);
      }
    }
    eventBus.fire('elements.changed', <String, Object?>{
      'elements': elementRegistry.getAll(),
    });
  }

  List<ErdValidationIssue> validate() {
    final doc = _document;
    if (doc == null) return const <ErdValidationIssue>[];
    return const ErdValidator().validate(doc);
  }

  String exportSql({ErdDialect? dialect}) {
    final doc = _document;
    if (doc == null) return '';
    return const ErdSqlExporter().export(doc, dialect: dialect);
  }

  String exportJson({bool pretty = true}) {
    final doc = _document;
    if (doc == null) return '{}';
    return const ErdJsonCodec().encode(doc, pretty: pretty);
  }

  String exportSvg({
    ErdSvgExportOptions options = const ErdSvgExportOptions(),
  }) {
    final doc = _document;
    if (doc == null) {
      return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100"/>';
    }
    return const ErdSvgExporter().export(doc, options: options);
  }

  void clear() {
    if (isDisposed) return;
    _document = null;
    _lastDiagnostics = const <ErdParseDiagnostic>[];
    diagramScene.clear();
  }

  void dispose() {
    if (isDisposed) return;
    _document = null;
    diagramScene.dispose();
  }
}
