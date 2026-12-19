import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_dmn_core/coim_dmn_core.dart';
import 'package:test/test.dart';

const _sampleDmnXml = '''<?xml version="1.0" encoding="UTF-8"?>
<definitions xmlns="https://www.omg.org/spec/DMN/20191111/MODEL/"
  xmlns:dmndi="https://www.omg.org/spec/DMN/20191111/DMNDI/"
  xmlns:dc="http://www.omg.org/spec/DMN/20180521/DC/"
  xmlns:di="http://www.omg.org/spec/DMN/20180521/DI/"
  id="defs_dish" name="Dish Decision" namespace="http://coim.uk/dmn">
  <inputData id="input_season" name="Season">
    <variable name="season" typeRef="string" />
  </inputData>
  <inputData id="input_guests" name="Guest Count">
    <variable name="guestCount" typeRef="number" />
  </inputData>
  <businessKnowledgeModel id="bkm_bonus" name="Bonus Calc">
    <variable name="bonusCalc" />
    <encapsulatedLogic id="fn_bonus" kind="FEEL">
      <formalParameter name="x" typeRef="number" />
      <literalExpression id="le_bonus"><text>x * 2</text></literalExpression>
    </encapsulatedLogic>
  </businessKnowledgeModel>
  <knowledgeSource id="ks_policy" name="Chef Guide" />
  <decision id="dec_dish" name="Dish">
    <variable name="dish" typeRef="string" />
    <informationRequirement id="ir_1"><requiredInput href="#input_season" /></informationRequirement>
    <informationRequirement id="ir_2"><requiredInput href="#input_guests" /></informationRequirement>
    <knowledgeRequirement id="kr_1"><requiredKnowledge href="#bkm_bonus" /></knowledgeRequirement>
    <authorityRequirement id="ar_1"><requiredAuthority href="#ks_policy" /></authorityRequirement>
    <decisionTable id="dt_dish" hitPolicy="UNIQUE">
      <input id="in_1" label="Season"><inputExpression id="ie_1" typeRef="string"><text>season</text></inputExpression></input>
      <input id="in_2" label="Guests"><inputExpression id="ie_2" typeRef="number"><text>guestCount</text></inputExpression></input>
      <output id="out_1" label="Dish" name="dish" typeRef="string" />
      <rule id="r1">
        <inputEntry id="ie1"><text>"Fall"</text></inputEntry>
        <inputEntry id="ie2"><text>&lt;= 8</text></inputEntry>
        <outputEntry id="oe1"><text>"Spareribs"</text></outputEntry>
      </rule>
      <rule id="r2">
        <inputEntry id="ie3"><text>"Winter"</text></inputEntry>
        <inputEntry id="ie4"><text>-</text></inputEntry>
        <outputEntry id="oe2"><text>"Roastbeef"</text></outputEntry>
      </rule>
    </decisionTable>
  </decision>
  <decisionService id="ds_main" name="Dinner Service">
    <outputDecision href="#dec_dish" />
  </decisionService>
  <dmndi:DMNDI>
    <dmndi:DMNDiagram id="DMNDiagram_1">
      <dmndi:DMNShape id="ds_main_di" dmnElementRef="ds_main">
        <dc:Bounds x="80" y="60" width="320" height="200" />
        <dmndi:DMNDecisionServiceDividerLine>
          <di:waypoint x="80" y="180" />
          <di:waypoint x="400" y="180" />
        </dmndi:DMNDecisionServiceDividerLine>
      </dmndi:DMNShape>
      <dmndi:DMNShape id="dec_dish_di" dmnElementRef="dec_dish">
        <dc:Bounds x="150" y="90" width="180" height="80" />
      </dmndi:DMNShape>
      <dmndi:DMNShape id="input_season_di" dmnElementRef="input_season">
        <dc:Bounds x="80" y="290" width="140" height="48" />
      </dmndi:DMNShape>
      <dmndi:DMNShape id="input_guests_di" dmnElementRef="input_guests">
        <dc:Bounds x="250" y="290" width="140" height="48" />
      </dmndi:DMNShape>
    </dmndi:DMNDiagram>
  </dmndi:DMNDI>
</definitions>''';

void main() {
  test('DMN 1.3 XML decodes, validates, builds scene, exports SVG, and round-trips', () {
    final viewer = HeadlessDmnViewer();
    final defs = viewer.importXml(_sampleDmnXml);

    expect(defs.decisions, hasLength(1));
    expect(defs.inputData, hasLength(2));
    expect(defs.businessKnowledgeModels, hasLength(1));
    expect(defs.knowledgeSources, hasLength(1));
    expect(defs.decisionServices, hasLength(1));
    expect(defs.decisionServices.first.dividerY, 180);
    expect(defs.requirements, hasLength(4));
    expect(viewer.validate().where((i) => i.severity == DmnValidationSeverity.error), isEmpty);

    final xmlOut = viewer.exportXml();
    final reparsed = const DmnXmlCodec().decode(xmlOut);
    expect(reparsed.decisions.first.name, 'Dish');
    final dt = reparsed.decisions.first.decisionLogic! as DmnDecisionTable;
    expect(dt.hitPolicy, DmnHitPolicy.unique);
    expect(dt.rules, hasLength(2));
    expect(dt.rules.first.inputEntries[1], '<= 8');

    final jsonRoundTrip = const DmnJsonCodec().decode(viewer.exportJson());
    expect(jsonRoundTrip.decisionById('dec_dish'), isNotNull);

    final svg = viewer.exportSvg();
    expect(svg, contains('<svg'));
    expect(svg, contains('Dish'));
    expect(svg, contains('Chef Guide'));
    expect(viewer.elementRegistry.length, greaterThanOrEqualTo(9));
    viewer.dispose();
  });

  test('DmnValidator catches cycles, invalid aggregation, and broken refs', () {
    final defs = DmnDefinitions(
      id: 'd1',
      decisions: [
        DmnDecision(
          id: 'A',
          name: 'A',
          decisionLogic: DmnDecisionTable(
            id: 'dt_a',
            hitPolicy: DmnHitPolicy.unique,
            aggregation: DmnBuiltinAggregator.sum,
          ),
        ),
        DmnDecision(id: 'B', name: 'B'),
      ],
      requirements: [
        DmnRequirement(id: 'r1', kind: DmnRequirementKind.information, sourceId: 'B', targetId: 'A'),
        DmnRequirement(id: 'r2', kind: DmnRequirementKind.information, sourceId: 'A', targetId: 'B'),
        DmnRequirement(id: 'r3', kind: DmnRequirementKind.information, sourceId: 'MISSING', targetId: 'A'),
      ],
    );
    final rules = const DmnValidator().validate(defs).map((i) => i.ruleId).toSet();
    expect(rules, containsAll(['dmn-table-no-outputs', 'dmn-invalid-aggregation', 'dmn-cycle', 'dmn-broken-ref']));
  });

  test('DmnSceneBuilder.build preserves selection for IDs still in the model', () {
    final viewer = HeadlessDmnViewer();
    final defs = viewer.importXml(_sampleDmnXml);
    final dec = viewer.elementRegistry.get('dec_dish')!;
    final inp = viewer.elementRegistry.get('input_season')!;
    viewer.selection.select(<DiagramElement>[dec, inp]);
    expect(viewer.selection.selectedElements.map((e) => e.id).toSet(), {'dec_dish', 'input_season'});

    // Rebuild with input_season removed -> dec_dish stays selected, input_season dropped.
    final next = defs.copy()..inputData.removeWhere((i) => i.id == 'input_season');
    const DmnSceneBuilder().build(next, viewer.diagramScene);
    expect(viewer.selection.selectedElements.map((e) => e.id).toList(), ['dec_dish']);
    viewer.dispose();
  });
}
