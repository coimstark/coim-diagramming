import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_dmn_core/coim_dmn_core.dart';

import 'dmn_auto_layout.dart';
import 'dmn_rules.dart';

/// Transactional undo/redo modeling API for OMG DMN 1.3 DRDs, decision tables,
/// and boxed expressions.
final class DmnModeling {
  DmnModeling({
    required this.commandStack,
    required this.diagram,
    required this.rules,
    required DmnDefinitions? Function() getDefinitions,
    required void Function(DmnDefinitions) setDefinitions,
  }) : _getDefs = getDefinitions,
       _setDefs = setDefinitions {
    commandStack.register(
      'dmn.model.mutate',
      _DmnMutateHandler(
        getDefinitions: _getDefs,
        setDefinitions: _setDefs,
        rebuild: rebuildScene,
      ),
    );
  }

  final CommandStack commandStack;
  final Diagram diagram;
  final DmnRules rules;
  final DmnDefinitions? Function() _getDefs;
  final void Function(DmnDefinitions) _setDefs;

  int _seq = 0;

  String _nextId(String prefix) {
    final defs = _getDefs();
    final existing = defs?.allIds ?? const <String>{};
    while (true) {
      final candidate = '${prefix}_${++_seq}';
      if (!existing.contains(candidate)) return candidate;
    }
  }

  void rebuildScene() {
    final defs = _getDefs();
    if (defs == null) return;
    const DmnSceneBuilder().build(defs, diagram);
  }

  /// Runs an atomic, undoable mutation on a cloned [DmnDefinitions].
  void mutate(
    String action,
    void Function(DmnDefinitions draft) apply, {
    String? elementId,
  }) {
    final before = _getDefs();
    if (before == null) {
      throw StateError('No DMN definitions loaded.');
    }
    final after = before.copy();
    apply(after);
    commandStack.execute('dmn.model.mutate', <String, Object?>{
      'action': action,
      'elementId': ?elementId,
      '__before': before,
      '__after': after,
    });
  }

  /// Syncs a shape move or resize back into DMNDI bounds in the semantic model.
  void syncBoundsFromScene(DiagramElement element) {
    final defs = _getDefs();
    if (defs == null || element is! DiagramShape) return;
    final b = element.bounds;
    defs.setBounds(element.id, DmnBounds(x: b.x, y: b.y, width: b.width, height: b.height));
  }

  /// Recomputes edge waypoints for every requirement incident to [nodeIds]
  /// and syncs both the semantic model and live scene connections.
  void rerouteRequirementsFor(Set<String> nodeIds) {
    final defs = _getDefs();
    if (defs == null || nodeIds.isEmpty) return;
    for (final req in defs.requirements) {
      if (!nodeIds.contains(req.sourceId) && !nodeIds.contains(req.targetId)) {
        continue;
      }
      final srcBounds = _effectiveBoundsOf(defs, req.sourceId);
      final tgtBounds = _effectiveBoundsOf(defs, req.targetId);
      if (srcBounds == null || tgtBounds == null) continue;
      final wps = DmnSceneBuilder.autoWaypoints(srcBounds, tgtBounds);
      req.waypoints
        ..clear()
        ..addAll(wps.map((p) => DmnWaypoint(p.x, p.y)));
      final conn = diagram.elementRegistry.get(req.id);
      if (conn is DiagramConnection) {
        conn.waypoints = wps;
        diagram.eventBus.fire('connection.changed', <String, Object?>{
          'element': conn,
        });
      }
    }
  }

  DiagramRect? _effectiveBoundsOf(DmnDefinitions defs, String id) {
    final live = diagram.elementRegistry.get(id);
    if (live is DiagramShape) return live.bounds;
    final b = defs.boundsOf(id);
    if (b == null) return null;
    return DiagramRect(b.x, b.y, b.width, b.height);
  }

  // ---- DRD Node Operations ----

  DmnDecision createDecision({
    String? id,
    String name = 'Decision',
    double x = 160,
    double y = 120,
    double width = 180,
    double height = 80,
    DmnDecisionLogic? logic,
  }) {
    final dec = DmnDecision(
      id: id ?? _nextId('Decision'),
      name: name,
      variable: DmnInformationItem(name: _toVarName(name)),
      decisionLogic: logic ??
          DmnDecisionTable(
            id: _nextId('DecisionTable'),
            hitPolicy: DmnHitPolicy.unique,
            inputs: [
              DmnInputClause(
                id: _nextId('Input'),
                label: 'Input',
                expression: 'input',
                typeRef: 'string',
              ),
            ],
            outputs: [
              DmnOutputClause(
                id: _nextId('Output'),
                label: 'Output',
                name: 'result',
                typeRef: 'string',
              ),
            ],
            rules: [
              DmnDecisionRule(
                id: _nextId('Rule'),
                inputEntries: [''],
                outputEntries: ['""'],
              ),
            ],
          ),
      bounds: DmnBounds(x: x, y: y, width: width, height: height),
    );
    mutate('createDecision', (d) => d.decisions.add(dec.copy()), elementId: dec.id);
    return dec;
  }

  DmnInputData createInputData({
    String? id,
    String name = 'Input Data',
    double x = 160,
    double y = 280,
    double width = 140,
    double height = 48,
  }) {
    final inp = DmnInputData(
      id: id ?? _nextId('InputData'),
      name: name,
      variable: DmnInformationItem(name: _toVarName(name)),
      bounds: DmnBounds(x: x, y: y, width: width, height: height),
    );
    mutate('createInputData', (d) => d.inputData.add(inp.copy()), elementId: inp.id);
    return inp;
  }

  DmnBusinessKnowledgeModel createBkm({
    String? id,
    String name = 'Knowledge Model',
    double x = 160,
    double y = 380,
    double width = 150,
    double height = 52,
  }) {
    final bkm = DmnBusinessKnowledgeModel(
      id: id ?? _nextId('BKM'),
      name: name,
      variable: DmnInformationItem(name: _toVarName(name)),
      encapsulatedLogic: DmnFunctionDefinition(
        id: _nextId('Fn'),
        formalParameters: [DmnInformationItem(name: 'x', typeRef: 'number')],
        body: DmnLiteralExpression(id: _nextId('Lit'), text: 'x'),
      ),
      bounds: DmnBounds(x: x, y: y, width: width, height: height),
    );
    mutate(
      'createBkm',
      (d) => d.businessKnowledgeModels.add(bkm.copy()),
      elementId: bkm.id,
    );
    return bkm;
  }

  DmnKnowledgeSource createKnowledgeSource({
    String? id,
    String name = 'Knowledge Source',
    double x = 420,
    double y = 260,
    double width = 120,
    double height = 68,
  }) {
    final ks = DmnKnowledgeSource(
      id: id ?? _nextId('KS'),
      name: name,
      bounds: DmnBounds(x: x, y: y, width: width, height: height),
    );
    mutate(
      'createKnowledgeSource',
      (d) => d.knowledgeSources.add(ks.copy()),
      elementId: ks.id,
    );
    return ks;
  }

  DmnDecisionService createDecisionService({
    String? id,
    String name = 'Decision Service',
    double x = 100,
    double y = 60,
    double width = 360,
    double height = 240,
  }) {
    final ds = DmnDecisionService(
      id: id ?? _nextId('DecisionService'),
      name: name,
      dividerY: y + height * 0.5,
      bounds: DmnBounds(x: x, y: y, width: width, height: height),
    );
    mutate(
      'createDecisionService',
      (d) => d.decisionServices.add(ds.copy()),
      elementId: ds.id,
    );
    return ds;
  }

  DmnTextAnnotation createAnnotation({
    String? id,
    String text = 'Annotation',
    double x = 420,
    double y = 120,
  }) {
    final ann = DmnTextAnnotation(
      id: id ?? _nextId('Annotation'),
      text: text,
      bounds: DmnBounds(x: x, y: y, width: 150, height: 56),
    );
    mutate(
      'createAnnotation',
      (d) => d.textAnnotations.add(ann.copy()),
      elementId: ann.id,
    );
    return ann;
  }

  void updateNode(
    String id, {
    String? name,
    String? variableName,
    String? description,
    String? typeRef,
    String? text,
  }) {
    mutate('updateNode', (d) {
      final el = d.elementById(id);
      if (el is DmnDecision) {
        if (name != null) el.name = name;
        if (variableName != null) el.variable.name = variableName;
        if (description != null) el.description = description;
        if (typeRef != null) el.variable.typeRef = typeRef;
      } else if (el is DmnInputData) {
        if (name != null) el.name = name;
        if (variableName != null) el.variable.name = variableName;
        if (description != null) el.description = description;
        if (typeRef != null) el.variable.typeRef = typeRef;
      } else if (el is DmnBusinessKnowledgeModel) {
        if (name != null) el.name = name;
        if (variableName != null) el.variable.name = variableName;
        if (description != null) el.description = description;
        if (typeRef != null) el.variable.typeRef = typeRef;
      } else if (el is DmnKnowledgeSource) {
        if (name != null) el.name = name;
        if (description != null) el.description = description;
      } else if (el is DmnDecisionService) {
        if (name != null) el.name = name;
        if (description != null) el.description = description;
      } else if (el is DmnTextAnnotation && (text != null || name != null)) {
        el.text = text ?? name!;
      }
    }, elementId: id);
  }

  /// Convenience helper updating metadata fields across all DRD node types.
  void updateNodeDetails(
    String id, {
    String? name,
    String? variableName,
    String? typeRef,
    String? description,
  }) {
    updateNode(
      id,
      name: name,
      variableName: variableName,
      typeRef: typeRef,
      description: description,
      text: name,
    );
  }

  void deleteElement(String id) {
    mutate('deleteElement', (d) {
      d.decisions.removeWhere((e) => e.id == id);
      d.inputData.removeWhere((e) => e.id == id);
      d.businessKnowledgeModels.removeWhere((e) => e.id == id);
      d.knowledgeSources.removeWhere((e) => e.id == id);
      d.decisionServices.removeWhere((e) => e.id == id);
      d.textAnnotations.removeWhere((e) => e.id == id);
      d.requirements.removeWhere(
        (r) => r.id == id || r.sourceId == id || r.targetId == id,
      );
      for (final ds in d.decisionServices) {
        ds.outputDecisionIds.remove(id);
        ds.encapsulatedDecisionIds.remove(id);
        ds.inputDecisionIds.remove(id);
        ds.inputDataIds.remove(id);
      }
    }, elementId: id);
  }

  DmnRequirement? connect(String sourceId, String targetId, {String? id}) {
    final kind = rules.allowedRequirementKind(sourceId, targetId);
    if (kind == null) return null;
    final req = DmnRequirement(
      id: id ?? _nextId('Req'),
      kind: kind,
      sourceId: sourceId,
      targetId: targetId,
    );
    mutate('connect', (d) => d.requirements.add(req.copy()), elementId: req.id);
    return req;
  }

  void runAutoLayout() {
    mutate('autoLayout', (d) => const DmnAutoLayout().layout(d));
  }

  // ---- Decision Logic Switching ----

  void setDecisionLogic(String decisionId, DmnDecisionLogic logic) {
    mutate('setDecisionLogic', (d) {
      _setLogicOf(d, decisionId, logic);
    }, elementId: decisionId);
  }

  /// Updates the encapsulated function body (and optionally parameters/kind)
  /// of a Business Knowledge Model.
  void updateBkmLogic(
    String bkmId,
    DmnDecisionLogic body, {
    List<DmnInformationItem>? formalParameters,
    String? kind,
  }) {
    mutate('updateBkmLogic', (d) {
      final bkm = d.bkmById(bkmId);
      if (bkm == null) return;
      final fn = bkm.encapsulatedLogic ??= DmnFunctionDefinition(
        id: _nextId('Fn'),
        formalParameters: formalParameters?.map((p) => p.copy()).toList(),
        kind: kind ?? 'FEEL',
      );
      if (formalParameters != null) {
        fn.formalParameters
          ..clear()
          ..addAll(formalParameters.map((p) => p.copy()));
      }
      if (kind != null) fn.kind = kind;
      fn.body = body.copy();
    }, elementId: bkmId);
  }

  // ---- Decision Table Operations ----

  void setHitPolicy(
    String decisionId,
    DmnHitPolicy hitPolicy, {
    DmnBuiltinAggregator? aggregation,
  }) {
    mutate('setHitPolicy', (d) {
      final dt = _tableOf(d, decisionId);
      if (dt == null) return;
      dt.hitPolicy = hitPolicy;
      if (aggregation != null) {
        dt.aggregation = aggregation;
      } else if (hitPolicy != DmnHitPolicy.collect) {
        dt.aggregation = DmnBuiltinAggregator.none;
      }
    }, elementId: decisionId);
  }

  void addInputClause(
    String decisionId, {
    String label = 'Input',
    String expression = '',
    String? typeRef = 'string',
  }) {
    mutate('addInputClause', (d) {
      final dt = _tableOf(d, decisionId);
      if (dt == null) return;
      dt.inputs.add(
        DmnInputClause(
          id: _nextId('Input'),
          label: label,
          expression: expression,
          typeRef: typeRef,
        ),
      );
      for (final r in dt.rules) {
        r.inputEntries.add('');
      }
    }, elementId: decisionId);
  }

  void updateInputClause(
    String decisionId,
    int index, {
    String? label,
    String? expression,
    String? typeRef,
    String? inputValues,
  }) {
    mutate('updateInputClause', (d) {
      final dt = _tableOf(d, decisionId);
      if (dt == null || index < 0 || index >= dt.inputs.length) return;
      final c = dt.inputs[index];
      if (label != null) c.label = label;
      if (expression != null) c.expression = expression;
      if (typeRef != null) c.typeRef = typeRef;
      if (inputValues != null) c.inputValues = inputValues;
    }, elementId: decisionId);
  }

  void removeInputClause(String decisionId, int index) {
    mutate('removeInputClause', (d) {
      final dt = _tableOf(d, decisionId);
      if (dt == null || index < 0 || index >= dt.inputs.length) return;
      dt.inputs.removeAt(index);
      for (final r in dt.rules) {
        if (index < r.inputEntries.length) r.inputEntries.removeAt(index);
      }
    }, elementId: decisionId);
  }

  void addOutputClause(
    String decisionId, {
    String label = 'Output',
    String name = 'result',
    String? typeRef = 'string',
    String? outputValues,
  }) {
    mutate('addOutputClause', (d) {
      final dt = _tableOf(d, decisionId);
      if (dt == null) return;
      dt.outputs.add(
        DmnOutputClause(
          id: _nextId('Output'),
          label: label,
          name: name,
          typeRef: typeRef,
          outputValues: outputValues,
        ),
      );
      for (final r in dt.rules) {
        r.outputEntries.add('');
      }
    }, elementId: decisionId);
  }

  void updateOutputClause(
    String decisionId,
    int index, {
    String? label,
    String? name,
    String? typeRef,
    String? outputValues,
    String? defaultOutputEntry,
  }) {
    mutate('updateOutputClause', (d) {
      final dt = _tableOf(d, decisionId);
      if (dt == null || index < 0 || index >= dt.outputs.length) return;
      final c = dt.outputs[index];
      if (label != null) c.label = label;
      if (name != null) c.name = name;
      if (typeRef != null) c.typeRef = typeRef;
      if (outputValues != null) c.outputValues = outputValues;
      if (defaultOutputEntry != null) c.defaultOutputEntry = defaultOutputEntry;
    }, elementId: decisionId);
  }

  void removeOutputClause(String decisionId, int index) {
    mutate('removeOutputClause', (d) {
      final dt = _tableOf(d, decisionId);
      if (dt == null || index < 0 || index >= dt.outputs.length) return;
      dt.outputs.removeAt(index);
      for (final r in dt.rules) {
        if (index < r.outputEntries.length) r.outputEntries.removeAt(index);
      }
    }, elementId: decisionId);
  }

  void addRule(
    String decisionId, {
    List<String>? inputEntries,
    List<String>? outputEntries,
    String? description,
  }) {
    mutate('addRule', (d) {
      final dt = _tableOf(d, decisionId);
      if (dt == null) return;
      final ins = List<String>.generate(
        dt.inputs.length,
        (i) => inputEntries != null && i < inputEntries.length
            ? inputEntries[i]
            : '',
      );
      final outs = List<String>.generate(
        dt.outputs.length,
        (i) => outputEntries != null && i < outputEntries.length
            ? outputEntries[i]
            : '',
      );
      dt.rules.add(
        DmnDecisionRule(
          id: _nextId('Rule'),
          description: description,
          inputEntries: ins,
          outputEntries: outs,
        ),
      );
    }, elementId: decisionId);
  }

  void removeRule(String decisionId, int ruleIndex) {
    mutate('removeRule', (d) {
      final dt = _tableOf(d, decisionId);
      if (dt == null || ruleIndex < 0 || ruleIndex >= dt.rules.length) return;
      dt.rules.removeAt(ruleIndex);
    }, elementId: decisionId);
  }

  void reorderRule(String decisionId, int oldIndex, int newIndex) {
    mutate('reorderRule', (d) {
      final dt = _tableOf(d, decisionId);
      if (dt == null) return;
      if (oldIndex < 0 ||
          oldIndex >= dt.rules.length ||
          newIndex < 0 ||
          newIndex >= dt.rules.length) {
        return;
      }
      final moved = dt.rules.removeAt(oldIndex);
      dt.rules.insert(newIndex, moved);
    }, elementId: decisionId);
  }

  void setRuleCell(
    String decisionId, {
    required int ruleIndex,
    required bool isInput,
    required int columnIndex,
    required String expression,
  }) {
    mutate('setRuleCell', (d) {
      final dt = _tableOf(d, decisionId);
      if (dt == null || ruleIndex < 0 || ruleIndex >= dt.rules.length) return;
      final rule = dt.rules[ruleIndex];
      final target = isInput ? rule.inputEntries : rule.outputEntries;
      while (target.length <= columnIndex) {
        target.add('');
      }
      target[columnIndex] = expression;
    }, elementId: decisionId);
  }

  void setRuleDescription(String decisionId, int ruleIndex, String? desc) {
    mutate('setRuleDescription', (d) {
      final dt = _tableOf(d, decisionId);
      if (dt == null || ruleIndex < 0 || ruleIndex >= dt.rules.length) return;
      dt.rules[ruleIndex].description = desc;
    }, elementId: decisionId);
  }

  // ---- Literal & Boxed Expressions ----

  void setLiteralExpression(String decisionId, String text) {
    mutate('setLiteralExpression', (d) {
      final current = _logicOf(d, decisionId);
      if (current is DmnLiteralExpression) {
        current.text = text;
      } else {
        _setLogicOf(
          d,
          decisionId,
          DmnLiteralExpression(id: _nextId('Lit'), text: text),
        );
      }
    }, elementId: decisionId);
  }

  void setContextEntry(
    String decisionId, {
    required int index,
    required String name,
    required String expression,
  }) {
    mutate('setContextEntry', (d) {
      final current = _logicOf(d, decisionId);
      final DmnContext ctx;
      if (current is DmnContext) {
        ctx = current;
      } else {
        final created = DmnContext(id: _nextId('Ctx'));
        if (!_setLogicOf(d, decisionId, created)) return;
        ctx = _logicOf(d, decisionId)! as DmnContext;
      }
      while (ctx.entries.length <= index) {
        ctx.entries.add(
          DmnContextEntry(
            variable: DmnInformationItem(name: 'entry_${ctx.entries.length + 1}'),
            value: DmnLiteralExpression(id: _nextId('Lit')),
          ),
        );
      }
      ctx.entries[index] = DmnContextEntry(
        variable: name.isEmpty ? null : DmnInformationItem(name: name),
        value: DmnLiteralExpression(id: _nextId('Lit'), text: expression),
      );
    }, elementId: decisionId);
  }

  /// Removes the entry at [index] from a Decision or BKM boxed context.
  void removeContextEntry(String decisionId, int index) {
    mutate('removeContextEntry', (d) {
      final ctx = _contextOf(d, decisionId);
      if (ctx == null || index < 0 || index >= ctx.entries.length) return;
      ctx.entries.removeAt(index);
    }, elementId: decisionId);
  }

  DmnDecisionLogic? _logicOf(DmnDefinitions d, String ownerId) {
    final dec = d.decisionById(ownerId);
    if (dec != null) return dec.decisionLogic;
    return d.bkmById(ownerId)?.encapsulatedLogic?.body;
  }

  bool _setLogicOf(DmnDefinitions d, String ownerId, DmnDecisionLogic logic) {
    final dec = d.decisionById(ownerId);
    if (dec != null) {
      dec.decisionLogic = logic.copy();
      return true;
    }
    final bkm = d.bkmById(ownerId);
    if (bkm != null) {
      final fn = bkm.encapsulatedLogic ??= DmnFunctionDefinition(
        id: _nextId('Fn'),
      );
      fn.body = logic.copy();
      return true;
    }
    return false;
  }

  DmnContext? _contextOf(DmnDefinitions d, String ownerId) {
    final logic = _logicOf(d, ownerId);
    return logic is DmnContext ? logic : null;
  }

  DmnDecisionTable? _tableOf(DmnDefinitions d, String ownerId) {
    final logic = _logicOf(d, ownerId);
    return logic is DmnDecisionTable ? logic : null;
  }

  String _toVarName(String name) {
    final clean = name.trim().replaceAll(RegExp(r'[^A-Za-z0-9_]+'), '_');
    if (clean.isEmpty) return 'decision';
    return clean[0].toLowerCase() + clean.substring(1);
  }
}

final class _DmnMutateHandler implements CommandHandler {
  _DmnMutateHandler({
    required this.getDefinitions,
    required this.setDefinitions,
    required this.rebuild,
  });

  final DmnDefinitions? Function() getDefinitions;
  final void Function(DmnDefinitions) setDefinitions;
  final void Function() rebuild;

  @override
  void preExecute(CommandContext context) {}

  @override
  List<DiagramElement> execute(CommandContext context) {
    final after = context['__after']! as DmnDefinitions;
    setDefinitions(after);
    rebuild();
    return const <DiagramElement>[];
  }

  @override
  void postExecute(CommandContext context) {}

  @override
  List<DiagramElement> revert(CommandContext context) {
    final before = context['__before']! as DmnDefinitions;
    setDefinitions(before);
    rebuild();
    return const <DiagramElement>[];
  }

  @override
  bool? canExecute(CommandContext context) => true;
}
