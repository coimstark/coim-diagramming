import 'dart:convert';
import 'dart:typed_data';

import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_uml_core/coim_uml_core.dart';

import 'uml_modeling.dart';
import 'uml_rules.dart';

/// Pure-Dart headless UML 2.5 modeler over a shared [UmlModel] supporting all
/// 14 diagram types.
class HeadlessUmlModeler {
  HeadlessUmlModeler({int maxHistoryLength = 500})
    : diagram = Diagram(maxHistoryLength: maxHistoryLength) {
    umlRules = const UmlRules();
    umlModeling = UmlModeling(
      commandStack: diagram.commandStack,
      diagram: diagram,
      rules: umlRules,
      getModel: () => _model,
      setModel: (next) => _model = next,
      getActiveDiagramId: () => _activeDiagramId,
      setActiveDiagramId: (id) => _activeDiagramId = id,
    );
    _subs.add(
      diagram.eventBus.onMany(
        const <String>[
          'commandStack.shape.move.executed',
          'commandStack.shape.move.reverted',
          'commandStack.shape.resize.executed',
          'commandStack.shape.resize.reverted',
          'commandStack.elements.move.executed',
          'commandStack.elements.move.reverted',
        ],
        (event) {
          final ctx = event['context'] as Map<String, Object?>? ?? const {};
          final el = ctx['shape'];
          if (el is DiagramElement) umlModeling.syncBoundsFromScene(el);
          final shapes = ctx['shapes'];
          if (shapes is Iterable) {
            for (final s in shapes.whereType<DiagramElement>()) {
              umlModeling.syncBoundsFromScene(s);
            }
          }
          return null;
        },
        priority: 1500,
      ),
    );
  }

  final Diagram diagram;
  late final UmlRules umlRules;
  late final UmlModeling umlModeling;
  UmlModel? _model;
  String? _activeDiagramId;
  final List<void Function()> _subs = <void Function()>[];

  UmlModel? get model => _model;
  String? get activeDiagramId => _activeDiagramId;
  UmlDiagram? get activeDiagram =>
      _model == null || _activeDiagramId == null ? null : _model!.diagramById(_activeDiagramId!);
  EventBus get eventBus => diagram.eventBus;
  CommandStack get commandStack => diagram.commandStack;
  ElementRegistry get elementRegistry => diagram.elementRegistry;
  DiagramCanvas get canvas => diagram.canvas;
  Selection get selection => diagram.selection;
  bool get canUndo => commandStack.canUndo;
  bool get canRedo => commandStack.canRedo;

  void createBlankModel({
    String name = 'UML Model',
    UmlDiagramKind initialKind = UmlDiagramKind.classDiagram,
  }) {
    final diag = UmlDiagram(id: 'diag_1', name: initialKind.displayName, kind: initialKind);
    _model = UmlModel(id: 'Model_1', name: name, diagrams: <UmlDiagram>[diag]);
    _activeDiagramId = diag.id;
    commandStack.clear();
    umlModeling.rebuildScene();
    eventBus.fire('import.done', {'model': _model, 'diagramId': _activeDiagramId});
  }

  void selectDiagram(String diagramId) {
    if (_model?.diagramById(diagramId) == null) return;
    _activeDiagramId = diagramId;
    umlModeling.rebuildScene();
    eventBus.fire('diagram.switched', {'diagramId': diagramId});
  }

  UmlModel importJson(String json) {
    final m = const UmlJsonCodec().decode(json);
    importModel(m);
    return m;
  }

  UmlModel importXmi(String xmi) {
    final m = const UmlXmiCodec().decode(xmi);
    importModel(m);
    return m;
  }

  UmlModel importBytes(Uint8List bytes) {
    final text = utf8.decode(bytes);
    return text.trimLeft().startsWith('<') ? importXmi(text) : importJson(text);
  }

  void importModel(UmlModel model, {String? diagramId}) {
    _model = model;
    _activeDiagramId = diagramId ?? model.diagrams.firstOrNull?.id;
    commandStack.clear();
    umlModeling.rebuildScene();
    eventBus.fire('import.done', {'model': model, 'diagramId': _activeDiagramId});
  }

  List<UmlValidationIssue> validate() =>
      _model == null ? const <UmlValidationIssue>[] : const UmlValidator().validate(_model!);

  void undo() => commandStack.undo();
  void redo() => commandStack.redo();

  String exportJson({bool pretty = true}) =>
      _model == null ? '' : const UmlJsonCodec().encode(_model!, pretty: pretty);

  String exportXmi({bool pretty = true}) =>
      _model == null ? '' : const UmlXmiCodec().encode(_model!, pretty: pretty);

  String exportSvg({bool dark = false}) {
    final m = _model;
    final d = activeDiagram;
    return m == null || d == null ? '' : const UmlSvgExporter().export(m, d, dark: dark);
  }

  void dispose() {
    for (final u in _subs) {
      u();
    }
    _subs.clear();
    diagram.dispose();
  }
}
