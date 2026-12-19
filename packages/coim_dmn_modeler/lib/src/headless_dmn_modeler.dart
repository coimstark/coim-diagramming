import 'dart:convert';
import 'dart:typed_data';

import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_dmn_core/coim_dmn_core.dart';

import 'dmn_evaluator.dart';
import 'dmn_modeling.dart';
import 'dmn_rules.dart';

/// Pure-Dart headless DMN 1.3 modeler integrating [Diagram], [CommandStack],
/// [DmnRules], [DmnModeling], and [DmnEvaluator].
class HeadlessDmnModeler {
  HeadlessDmnModeler({int maxHistoryLength = 500})
    : diagram = Diagram(maxHistoryLength: maxHistoryLength) {
    dmnRules = DmnRules(() => _definitions);
    dmnModeling = DmnModeling(
      commandStack: diagram.commandStack,
      diagram: diagram,
      rules: dmnRules,
      getDefinitions: () => _definitions,
      setDefinitions: (next) => _definitions = next,
    );
    _subs.add(
      diagram.eventBus.onMany(
        const <String>[
          'commandStack.shape.move.executed',
          'commandStack.shape.move.postExecuted',
          'commandStack.shape.move.reverted',
          'commandStack.shape.resize.executed',
          'commandStack.shape.resize.postExecuted',
          'commandStack.shape.resize.reverted',
          'commandStack.elements.move.executed',
          'commandStack.elements.move.postExecuted',
          'commandStack.elements.move.reverted',
        ],
        (event) {
          final ctx = event['context'] as Map<String, Object?>? ?? const {};
          final movedIds = <String>{};
          final el = ctx['shape'];
          if (el is DiagramElement) {
            dmnModeling.syncBoundsFromScene(el);
            movedIds.add(el.id);
          }
          final shapes = ctx['shapes'];
          if (shapes is Iterable) {
            for (final s in shapes.whereType<DiagramElement>()) {
              dmnModeling.syncBoundsFromScene(s);
              movedIds.add(s.id);
            }
          }
          if (movedIds.isNotEmpty) {
            dmnModeling.rerouteRequirementsFor(movedIds);
          }
          return null;
        },
        priority: 1500,
      ),
    );
  }

  final Diagram diagram;
  late final DmnRules dmnRules;
  late final DmnModeling dmnModeling;
  DmnDefinitions? _definitions;
  final List<void Function()> _subs = <void Function()>[];

  DmnDefinitions? get definitions => _definitions;
  EventBus get eventBus => diagram.eventBus;
  CommandStack get commandStack => diagram.commandStack;
  ElementRegistry get elementRegistry => diagram.elementRegistry;
  DiagramCanvas get canvas => diagram.canvas;
  Selection get selection => diagram.selection;
  DiagramSearch get search => diagram.search;
  bool get canUndo => diagram.commandStack.canUndo;
  bool get canRedo => diagram.commandStack.canRedo;

  void createBlankDiagram({String name = 'Decision Model'}) {
    _definitions = DmnDefinitions(id: 'Definitions_1', name: name);
    commandStack.clear();
    dmnModeling.rebuildScene();
    eventBus.fire('import.done', {'definitions': _definitions});
  }

  DmnDefinitions importXml(String xml) {
    final defs = const DmnXmlCodec().decode(xml);
    importDefinitions(defs);
    return defs;
  }

  DmnDefinitions importBytes(Uint8List bytes) {
    final text = utf8.decode(bytes);
    return text.trimLeft().startsWith('{') ? importJson(text) : importXml(text);
  }

  DmnDefinitions importJson(String json) {
    final defs = const DmnJsonCodec().decode(json);
    importDefinitions(defs);
    return defs;
  }

  void importDefinitions(DmnDefinitions definitions) {
    _definitions = definitions;
    commandStack.clear();
    dmnModeling.rebuildScene();
    eventBus.fire('import.done', {'definitions': definitions});
  }

  DmnEvaluationResult evaluate(
    Map<String, Object?> inputs, {
    String? targetDecisionId,
    String? decisionServiceId,
  }) {
    final defs = _definitions;
    if (defs == null) {
      return const DmnEvaluationResult(
        outputs: <String, Object?>{},
        traces: <String, DmnDecisionTrace>{},
        diagnostics: <String>['No DMN definitions loaded.'],
      );
    }
    return const DmnEvaluator().evaluate(
      defs,
      inputs,
      targetDecisionId: targetDecisionId,
      decisionServiceId: decisionServiceId,
    );
  }

  List<DmnValidationIssue> validate() => _definitions == null
      ? const <DmnValidationIssue>[]
      : const DmnValidator().validate(_definitions!);

  void undo() => commandStack.undo();
  void redo() => commandStack.redo();

  String exportXml({bool pretty = true}) => _definitions == null
      ? ''
      : const DmnXmlCodec().encode(_definitions!, pretty: pretty);

  String exportJson({bool pretty = true}) => _definitions == null
      ? ''
      : const DmnJsonCodec().encode(_definitions!, pretty: pretty);

  String exportSvg({bool dark = false}) => _definitions == null
      ? ''
      : const DmnSvgExporter().export(_definitions!, dark: dark);

  void dispose() {
    for (final unsub in _subs) {
      unsub();
    }
    _subs.clear();
    diagram.dispose();
  }
}
