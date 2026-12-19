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
}
