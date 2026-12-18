import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_erd_core/coim_erd_core.dart';

import 'erd_auto_layout.dart';
import 'erd_layouter.dart';
import 'erd_modeling.dart';
import 'erd_rules.dart';
import 'erd_updater.dart';

/// Pure-Dart headless ERD modeling engine wrapping [Diagram], [ErdRules],
/// [ErdLayouter], [ErdUpdater], [ErdModeling], [ErdAutoLayout], [ErdValidator],
/// SQL DDL import/export, lossless JSON interchange, and Crow's Foot SVG export.
class HeadlessErdModeler {
  HeadlessErdModeler({
    int maxHistoryLength = 500,
    List<DiagramModule> modules = const <DiagramModule>[],
  }) {
    diagram = Diagram(
      maxHistoryLength: maxHistoryLength,
      layouter: ErdLayouter(),
      modules: modules,
    );
    erdRules = ErdRules(diagram.eventBus);
    erdUpdater = ErdUpdater(
      eventBus: diagram.eventBus,
      elementRegistry: diagram.elementRegistry,
      getDocument: () => _document,
    );
    erdModeling = ErdModeling(
      diagram: diagram,
      getDocument: () => _document,
      replaceDocumentAndRebuild: _replaceDocumentAndRebuild,
    );
    diagram.services
      ..register<HeadlessErdModeler>(this)
      ..register<ErdRules>(erdRules)
      ..register<ErdUpdater>(erdUpdater)
      ..register<ErdModeling>(erdModeling);
  }

  late final Diagram diagram;
  late final ErdRules erdRules;
  late final ErdUpdater erdUpdater;
  late final ErdModeling erdModeling;

  ErdSchemaDocument? _document;
  List<ErdParseDiagnostic> _lastDiagnostics = const <ErdParseDiagnostic>[];

  ErdSchemaDocument? get document => _document;
  List<ErdParseDiagnostic> get lastDiagnostics =>
      List<ErdParseDiagnostic>.unmodifiable(_lastDiagnostics);
  EventBus get eventBus => diagram.eventBus;
  DiagramCanvas get canvas => diagram.canvas;
  ElementRegistry get elementRegistry => diagram.elementRegistry;
  CommandStack get commandStack => diagram.commandStack;
  Selection get selection => diagram.selection;
  DiagramSearch get search => diagram.search;
  bool get canUndo => commandStack.canUndo;
  bool get canRedo => commandStack.canRedo;
  bool get isDisposed => diagram.isDisposed;

  void createBlankSchema({
    String id = 'erd_schema_1',
    String name = 'New Schema',
    ErdDialect dialect = ErdDialect.postgresql,
  }) {
    final doc = ErdSchemaDocument(id: id, name: name, dialect: dialect);
    importSchema(doc);
  }

  ErdSqlParseResult importSql(
    String sql, {
    ErdDialect dialect = ErdDialect.postgresql,
    String documentName = 'Imported Schema',
    bool autoLayout = true,
  }) {
    final res = const ErdSqlParser().parse(
      sql,
      dialect: dialect,
      documentName: documentName,
    );
    _lastDiagnostics = res.diagnostics;
    if (autoLayout) {
      const ErdAutoLayout().layout(res.document);
    }
    importSchema(res.document);
    return res;
  }

  ErdSchemaDocument importJson(String jsonStr) {
    final doc = const ErdJsonCodec().decode(jsonStr);
    _lastDiagnostics = const <ErdParseDiagnostic>[];
    importSchema(doc);
    return doc;
  }

  void importSchema(ErdSchemaDocument doc) {
    commandStack.clear();
    _replaceDocumentAndRebuild(doc);
  }

  void _replaceDocumentAndRebuild(ErdSchemaDocument next) {
    _document = next;
    eventBus.fire('import.render.start', <String, Object?>{'document': next});
    const ErdSceneBuilder().syncInto(next, diagram);
    eventBus.fire('import.render.complete', <String, Object?>{
      'document': next,
    });
    eventBus.fire('import.done', <String, Object?>{'document': next});
  }

  void runAutoLayout() {
    erdModeling.mutate('layout.auto', (doc) {
      const ErdAutoLayout().layout(doc);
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

  void undo() {
    if (canUndo) commandStack.undo();
  }

  void redo() {
    if (canRedo) commandStack.redo();
  }

  void dispose() {
    if (isDisposed) return;
    _document = null;
    diagram.dispose();
  }
}
