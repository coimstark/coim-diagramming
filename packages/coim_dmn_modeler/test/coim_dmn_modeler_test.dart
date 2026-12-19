import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_dmn_modeler/coim_dmn_modeler.dart';
import 'package:test/test.dart';

void main() {
  test('DmnModeling supports undo/redo, rules, and auto-layout', () {
    final m = HeadlessDmnModeler()..createBlankDiagram();
    final inp = m.dmnModeling.createInputData(name: 'Credit Score');
    final dec = m.dmnModeling.createDecision(name: 'Risk Tier');
    final req = m.dmnModeling.connect(inp.id, dec.id);
    expect(req, isNotNull);
    expect(req!.kind, DmnRequirementKind.information);
    // Reverse Decision -> InputData is invalid in DMN.
    expect(m.dmnRules.allowedRequirementKind(dec.id, inp.id), isNull);

    m.dmnModeling.updateInputClause(dec.id, 0, label: 'Score', expression: 'score', typeRef: 'number');
    m.dmnModeling.setRuleCell(dec.id, ruleIndex: 0, isInput: true, columnIndex: 0, expression: '>= 700');
    m.dmnModeling.setRuleCell(dec.id, ruleIndex: 0, isInput: false, columnIndex: 0, expression: '"low"');
    m.dmnModeling.runAutoLayout();
    expect(m.definitions!.boundsOf(inp.id)!.y, greaterThan(m.definitions!.boundsOf(dec.id)!.y));

    m.undo(); // revert autoLayout
    m.undo(); // revert cell
    expect(
      (m.definitions!.decisionById(dec.id)!.decisionLogic! as DmnDecisionTable).rules.first.outputEntries.first,
      isNot('"low"'),
    );
    m.redo();
    expect(
      (m.definitions!.decisionById(dec.id)!.decisionLogic! as DmnDecisionTable).rules.first.outputEntries.first,
      '"low"',
    );
    m.dispose();
  });

  test('DmnEvaluator handles all 7 hit policies and multi-hop DRD + BKM + Context', () {
    final m = HeadlessDmnModeler()..createBlankDiagram();
    final bkm = m.dmnModeling.createBkm(name: 'Multiplier');
    bkm.encapsulatedLogic = DmnFunctionDefinition(
      id: 'fn_mul',
      formalParameters: [DmnInformationItem(name: 'x', typeRef: 'number')],
      body: DmnLiteralExpression(id: 'le_mul', text: 'x * 10'),
    );
    m.dmnModeling.mutate('setBkm', (d) => d.businessKnowledgeModels.first.encapsulatedLogic = bkm.encapsulatedLogic!.copy());

    // Priority / Collect / RuleOrder / OutputOrder / First / Unique / Any
    DmnEvaluationResult evalPolicy(DmnHitPolicy policy, {DmnBuiltinAggregator agg = DmnBuiltinAggregator.none}) {
      final dm = HeadlessDmnModeler()..createBlankDiagram();
      final d = dm.dmnModeling.createDecision(
        name: 'Tier',
        logic: DmnDecisionTable(
          id: 'dt_p',
          hitPolicy: policy,
          aggregation: agg,
          inputs: [DmnInputClause(id: 'i1', expression: 'score', typeRef: 'number')],
          outputs: [
            DmnOutputClause(
              id: 'o1',
              name: 'tier',
              typeRef: 'string',
              outputValues: '"critical", "high", "low"',
            ),
          ],
          rules: [
            DmnDecisionRule(id: 'r1', inputEntries: ['>= 50'], outputEntries: [policy == DmnHitPolicy.collect && agg != DmnBuiltinAggregator.none ? '10' : '"low"']),
            DmnDecisionRule(id: 'r2', inputEntries: ['>= 70'], outputEntries: [policy == DmnHitPolicy.collect && agg != DmnBuiltinAggregator.none ? '20' : '"high"']),
            DmnDecisionRule(id: 'r3', inputEntries: ['>= 90'], outputEntries: [policy == DmnHitPolicy.collect && agg != DmnBuiltinAggregator.none ? '30' : '"critical"']),
          ],
        ),
      );
      final res = dm.evaluate({'score': 95}, targetDecisionId: d.id);
      dm.dispose();
      return res;
    }

    expect(evalPolicy(DmnHitPolicy.unique).diagnostics, isNotEmpty);
    expect(evalPolicy(DmnHitPolicy.first).outputs['tier'], 'low');
    expect(evalPolicy(DmnHitPolicy.priority).outputs['tier'], 'critical');
    expect(evalPolicy(DmnHitPolicy.ruleOrder).outputs['tier'], ['low', 'high', 'critical']);
    expect(evalPolicy(DmnHitPolicy.outputOrder).outputs['tier'], ['critical', 'high', 'low']);
    expect(evalPolicy(DmnHitPolicy.any).diagnostics, isNotEmpty);
    expect(evalPolicy(DmnHitPolicy.collect, agg: DmnBuiltinAggregator.sum).outputs['tier'], 60);
    expect(evalPolicy(DmnHitPolicy.collect, agg: DmnBuiltinAggregator.count).outputs['tier'], 3);
    expect(evalPolicy(DmnHitPolicy.collect, agg: DmnBuiltinAggregator.min).outputs['tier'], 10);
    expect(evalPolicy(DmnHitPolicy.collect, agg: DmnBuiltinAggregator.max).outputs['tier'], 30);

    // Boxed Context + BKM call
    final ctxDec = m.dmnModeling.createDecision(
      name: 'ScoreCalc',
      logic: DmnContext(
        id: 'ctx_1',
        entries: [
          DmnContextEntry(
            variable: DmnInformationItem(name: 'base'),
            value: DmnLiteralExpression(id: 'l1', text: 'Multiplier(amount)'),
          ),
          DmnContextEntry(
            value: DmnLiteralExpression(id: 'l2', text: 'base + 5'),
          ),
        ],
      ),
    );
    final res = m.evaluate({'amount': 4}, targetDecisionId: ctxDec.id);
    expect(res.outputs['scoreCalc'], 45);
    expect(res.traces[ctxDec.id]!.explanation, isNotEmpty);
    m.dispose();
  });

  test('DmnModeling supports removeContextEntry, updateNodeDetails, updateBkmLogic, and reroutes requirements on move/resize', () {
    final m = HeadlessDmnModeler()..createBlankDiagram();
    final inp = m.dmnModeling.createInputData(id: 'inp_1', name: 'Income', x: 100, y: 300);
    final dec = m.dmnModeling.createDecision(id: 'dec_1', name: 'Loan', x: 100, y: 100);
    final bkm = m.dmnModeling.createBkm(id: 'bkm_1', name: 'Rate', x: 340, y: 300);
    final ks = m.dmnModeling.createKnowledgeSource(id: 'ks_1', name: 'Policy');
    final ds = m.dmnModeling.createDecisionService(id: 'ds_1', name: 'Service');
    final ann = m.dmnModeling.createAnnotation(id: 'ann_1', text: 'Note');
    final req = m.dmnModeling.connect(inp.id, dec.id, id: 'req_1')!;

    // updateNodeDetails across all 6 node types
    m.dmnModeling.updateNodeDetails(dec.id, name: 'Loan Tier', variableName: 'loanTier', typeRef: 'string', description: 'Main');
    m.dmnModeling.updateNodeDetails(inp.id, name: 'Annual Income', variableName: 'annualIncome', typeRef: 'number', description: 'Gross');
    m.dmnModeling.updateNodeDetails(bkm.id, name: 'Tax Rate', variableName: 'taxRate', typeRef: 'number', description: 'Calc');
    m.dmnModeling.updateNodeDetails(ks.id, name: 'Act', description: 'Law');
    m.dmnModeling.updateNodeDetails(ds.id, name: 'Loan API', description: 'SVC');
    m.dmnModeling.updateNodeDetails(ann.id, name: 'Updated Note');

    expect(m.definitions!.decisionById(dec.id)!.variable.typeRef, 'string');
    expect(m.definitions!.decisionById(dec.id)!.description, 'Main');
    expect(m.definitions!.inputDataById(inp.id)!.variable.name, 'annualIncome');
    expect(m.definitions!.bkmById(bkm.id)!.variable.typeRef, 'number');
    expect(m.definitions!.knowledgeSourceById(ks.id)!.description, 'Law');
    expect(m.definitions!.decisionServiceById(ds.id)!.description, 'SVC');
    expect(m.definitions!.annotationById(ann.id)!.text, 'Updated Note');

    // removeContextEntry
    m.dmnModeling.setContextEntry(dec.id, index: 0, name: 'a', expression: '1');
    m.dmnModeling.setContextEntry(dec.id, index: 1, name: 'b', expression: '2');
    m.dmnModeling.removeContextEntry(dec.id, 0);
    final ctx = m.definitions!.decisionById(dec.id)!.decisionLogic! as DmnContext;
    expect(ctx.entries, hasLength(1));
    expect(ctx.entries.single.variable!.name, 'b');

    // updateBkmLogic
    m.dmnModeling.updateBkmLogic(
      bkm.id,
      DmnLiteralExpression(id: 'le_bkm', text: 'base * 1.2'),
      formalParameters: [DmnInformationItem(name: 'base', typeRef: 'number')],
    );
    expect(m.definitions!.bkmById(bkm.id)!.encapsulatedLogic!.formalParameters.single.name, 'base');
    expect((m.definitions!.bkmById(bkm.id)!.encapsulatedLogic!.body! as DmnLiteralExpression).text, 'base * 1.2');

    // Waypoint rerouting on move & resize & undo
    final beforeWps = (m.elementRegistry.get(req.id)! as DiagramConnection).waypoints.map((p) => (p.x, p.y)).toList();
    final decShape = m.elementRegistry.get(dec.id)! as DiagramShape;
    m.commandStack.execute('elements.move', <String, Object?>{
      'shapes': <DiagramElement>[decShape],
      'delta': const DiagramPoint(120, 0),
    });
    final movedWps = (m.elementRegistry.get(req.id)! as DiagramConnection).waypoints.map((p) => (p.x, p.y)).toList();
    expect(movedWps, isNot(equals(beforeWps)));
    expect(m.definitions!.requirementById(req.id)!.waypoints, isNotEmpty);

    m.commandStack.execute('shape.resize', <String, Object?>{
      'shape': decShape,
      'newBounds': const DiagramRect(220, 100, 260, 120),
    });
    final resizedWps = (m.elementRegistry.get(req.id)! as DiagramConnection).waypoints.map((p) => (p.x, p.y)).toList();
    expect(resizedWps, isNot(equals(movedWps)));

    m.undo();
    final revertedResizeWps = (m.elementRegistry.get(req.id)! as DiagramConnection).waypoints.map((p) => (p.x, p.y)).toList();
    expect(revertedResizeWps, equals(movedWps));
    m.dispose();
  });
}
