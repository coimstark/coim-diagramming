import 'dart:convert';
import 'dart:typed_data';

import 'package:coim_cmmn_core/coim_cmmn_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

import 'cmmn_modeling.dart';
import 'cmmn_rules.dart';

/// Pure-Dart headless CMMN 1.1 modeler integrating [Diagram], [CommandStack],
/// [CmmnRules], and [CmmnModeling].
class HeadlessCmmnModeler {
  HeadlessCmmnModeler({int maxHistoryLength = 500})
    : diagram = Diagram(maxHistoryLength: maxHistoryLength) {
    cmmnRules = CmmnRules(() => _definitions);
    cmmnModeling = CmmnModeling(
      commandStack: diagram.commandStack,
      diagram: diagram,
      rules: cmmnRules,
      getDefinitions: () => _definitions,
      setDefinitions: (next) => _definitions = next,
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
          if (el is DiagramElement) cmmnModeling.syncBoundsFromScene(el);
          final shapes = ctx['shapes'];
          if (shapes is Iterable) {
            for (final s in shapes.whereType<DiagramElement>()) {
              cmmnModeling.syncBoundsFromScene(s);
            }
          }
          return null;
        },
        priority: 1500,
      ),
    );
  }

  final Diagram diagram;
  late final CmmnRules cmmnRules;
  late final CmmnModeling cmmnModeling;
  CmmnDefinitions? _definitions;
  final List<void Function()> _subs = <void Function()>[];

  CmmnDefinitions? get definitions => _definitions;
  EventBus get eventBus => diagram.eventBus;
  CommandStack get commandStack => diagram.commandStack;
  ElementRegistry get elementRegistry => diagram.elementRegistry;
  DiagramCanvas get canvas => diagram.canvas;
  Selection get selection => diagram.selection;
  DiagramSearch get search => diagram.search;
  bool get canUndo => commandStack.canUndo;
  bool get canRedo => commandStack.canRedo;

  void createBlankCase({String name = 'Case Plan'}) {
    _definitions = CmmnDefinitions(
      id: 'Definitions_1',
      name: name,
      cases: <CmmnCase>[CmmnCase(id: 'Case_1', name: name)],
    );
    commandStack.clear();
    cmmnModeling.rebuildScene();
    eventBus.fire('import.done', {'definitions': _definitions});
  }

  CmmnDefinitions importXml(String xml) {
    final defs = const CmmnXmlCodec().decode(xml);
    importDefinitions(defs);
    return defs;
  }

  CmmnDefinitions importJson(String json) {
    final defs = const CmmnJsonCodec().decode(json);
    importDefinitions(defs);
    return defs;
  }

  CmmnDefinitions importBytes(Uint8List bytes) {
    final text = utf8.decode(bytes);
    return text.trimLeft().startsWith('{') ? importJson(text) : importXml(text);
  }

  void importDefinitions(CmmnDefinitions definitions) {
    _definitions = definitions;
    commandStack.clear();
    cmmnModeling.rebuildScene();
    eventBus.fire('import.done', {'definitions': definitions});
  }

  List<CmmnValidationIssue> validate() => _definitions == null
      ? const <CmmnValidationIssue>[]
      : const CmmnValidator().validate(_definitions!);

  void undo() => commandStack.undo();
  void redo() => commandStack.redo();

  String exportXml({bool pretty = true}) => _definitions == null
      ? ''
      : const CmmnXmlCodec().encode(_definitions!, pretty: pretty);

  String exportJson({bool pretty = true}) => _definitions == null
      ? ''
      : const CmmnJsonCodec().encode(_definitions!, pretty: pretty);

  String exportSvg({bool dark = false}) => _definitions == null
      ? ''
      : const CmmnSvgExporter().export(_definitions!, dark: dark);

  void dispose() {
    for (final u in _subs) {
      u();
    }
    _subs.clear();
    diagram.dispose();
  }
}
