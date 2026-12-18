import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:test/test.dart';

String _wrapProcess(
  String body, {
  String diShapes = '',
  String extraRoot = '',
  bool includeDiagram = true,
}) {
  final diagramXml = includeDiagram
      ? '''
  <bpmndi:BPMNDiagram id="BPMNDiagram_1">
    <bpmndi:BPMNPlane id="BPMNPlane_1" bpmnElement="Process_1">
      $diShapes
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>'''
      : '';

  return '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
  xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
  id="Definitions_1"
  targetNamespace="http://bpmn.io/schema/bpmn">
  $extraRoot
  <bpmn:process id="Process_1" isExecutable="true">
    $body
  </bpmn:process>
  $diagramXml
</bpmn:definitions>
''';
}

Set<String> _ruleIds(BpmnLintResult res) =>
    res.issues.map((i) => i.ruleId).toSet();

final class _NoServiceWithoutImplRule extends BpmnLintRule {
  const _NoServiceWithoutImplRule();

  @override
  String get id => 'custom/service-impl-required';

  @override
  BpmnLintCategory get category => BpmnLintCategory.organizational;

  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.error;

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext context,
  ) {
    if (node.instanceOf('bpmn:ServiceTask') && node.get('name') == null) {
      reporter.report(
        node.get('id') as String?,
        'ServiceTask must declare a descriptive name.',
        property: 'name',
      );
    }
  }
}

void main() {
  group('BpmnLinter', () {
    final linter = BpmnLinter();

    test('valid canonical process produces zero errors and zero warnings', () {
      final xml = _wrapProcess(
        '''
        <bpmn:startEvent id="Start_1" name="Start">
          <bpmn:outgoing>Flow_1</bpmn:outgoing>
        </bpmn:startEvent>
        <bpmn:task id="Task_1" name="Work">
          <bpmn:incoming>Flow_1</bpmn:incoming>
          <bpmn:outgoing>Flow_2</bpmn:outgoing>
        </bpmn:task>
        <bpmn:endEvent id="End_1" name="End">
          <bpmn:incoming>Flow_2</bpmn:incoming>
        </bpmn:endEvent>
        <bpmn:sequenceFlow id="Flow_1" sourceRef="Start_1" targetRef="Task_1" />
        <bpmn:sequenceFlow id="Flow_2" sourceRef="Task_1" targetRef="End_1" />
        ''',
        diShapes: '''
        <bpmndi:BPMNShape id="Start_1_di" bpmnElement="Start_1">
          <dc:Bounds x="100" y="100" width="36" height="36" />
        </bpmndi:BPMNShape>
        <bpmndi:BPMNShape id="Task_1_di" bpmnElement="Task_1">
          <dc:Bounds x="200" y="78" width="100" height="80" />
        </bpmndi:BPMNShape>
        <bpmndi:BPMNShape id="End_1_di" bpmnElement="End_1">
          <dc:Bounds x="360" y="100" width="36" height="36" />
        </bpmndi:BPMNShape>
        <bpmndi:BPMNEdge id="Flow_1_di" bpmnElement="Flow_1">
          <di:waypoint x="136" y="118" />
          <di:waypoint x="200" y="118" />
        </bpmndi:BPMNEdge>
        <bpmndi:BPMNEdge id="Flow_2_di" bpmnElement="Flow_2">
          <di:waypoint x="300" y="118" />
          <di:waypoint x="360" y="118" />
        </bpmndi:BPMNEdge>
        ''',
      );

      final res = linter.lintXml(xml);
      expect(res.isValid, isTrue);
      expect(res.issues, isEmpty);
    });

    test('ad-hoc-sub-process, start-event-required, end-event-required', () {
      final adHocXml = _wrapProcess('''
        <bpmn:adHocSubProcess id="AdHoc_1">
          <bpmn:startEvent id="AdHoc_Start" />
          <bpmn:task id="Task_Inner" name="Inside" />
        </bpmn:adHocSubProcess>
      ''');
      expect(
        _ruleIds(linter.lintXml(adHocXml)),
        contains('ad-hoc-sub-process'),
      );

      final emptyProc = _wrapProcess('<bpmn:task id="Task_Lonely" name="A" />');
      final emptyRules = _ruleIds(linter.lintXml(emptyProc));
      expect(emptyRules, contains('start-event-required'));
      expect(emptyRules, contains('end-event-required'));
    });

    test('conditional-flows, no-implicit-split, no-gateway-join-fork', () {
      final xorMissingCond = _wrapProcess('''
        <bpmn:startEvent id="S1"><bpmn:outgoing>F1</bpmn:outgoing></bpmn:startEvent>
        <bpmn:exclusiveGateway id="GW1" name="Check" default="F2">
          <bpmn:incoming>F1</bpmn:incoming>
          <bpmn:outgoing>F2</bpmn:outgoing>
          <bpmn:outgoing>F3</bpmn:outgoing>
        </bpmn:exclusiveGateway>
        <bpmn:endEvent id="E1"><bpmn:incoming>F2</bpmn:incoming></bpmn:endEvent>
        <bpmn:endEvent id="E2"><bpmn:incoming>F3</bpmn:incoming></bpmn:endEvent>
        <bpmn:sequenceFlow id="F1" sourceRef="S1" targetRef="GW1" />
        <bpmn:sequenceFlow id="F2" sourceRef="GW1" targetRef="E1" />
        <bpmn:sequenceFlow id="F3" sourceRef="GW1" targetRef="E2" />
      ''');
      expect(
        _ruleIds(linter.lintXml(xorMissingCond)),
        contains('conditional-flows'),
      );

      final implicitSplit = _wrapProcess('''
        <bpmn:startEvent id="S1"><bpmn:outgoing>F1</bpmn:outgoing></bpmn:startEvent>
        <bpmn:task id="T1" name="Split">
          <bpmn:incoming>F1</bpmn:incoming>
          <bpmn:outgoing>F2</bpmn:outgoing>
          <bpmn:outgoing>F3</bpmn:outgoing>
        </bpmn:task>
        <bpmn:endEvent id="E1"><bpmn:incoming>F2</bpmn:incoming></bpmn:endEvent>
        <bpmn:endEvent id="E2"><bpmn:incoming>F3</bpmn:incoming></bpmn:endEvent>
        <bpmn:sequenceFlow id="F1" sourceRef="S1" targetRef="T1" />
        <bpmn:sequenceFlow id="F2" sourceRef="T1" targetRef="E1" />
        <bpmn:sequenceFlow id="F3" sourceRef="T1" targetRef="E2" />
      ''');
      expect(
        _ruleIds(linter.lintXml(implicitSplit)),
        contains('no-implicit-split'),
      );

      final joinFork = _wrapProcess('''
        <bpmn:startEvent id="S1"><bpmn:outgoing>F1</bpmn:outgoing></bpmn:startEvent>
        <bpmn:startEvent id="S2"><bpmn:outgoing>F2</bpmn:outgoing></bpmn:startEvent>
        <bpmn:exclusiveGateway id="GW1">
          <bpmn:incoming>F1</bpmn:incoming>
          <bpmn:incoming>F2</bpmn:incoming>
          <bpmn:outgoing>F3</bpmn:outgoing>
          <bpmn:outgoing>F4</bpmn:outgoing>
        </bpmn:exclusiveGateway>
        <bpmn:endEvent id="E1"><bpmn:incoming>F3</bpmn:incoming></bpmn:endEvent>
        <bpmn:endEvent id="E2"><bpmn:incoming>F4</bpmn:incoming></bpmn:endEvent>
        <bpmn:sequenceFlow id="F1" sourceRef="S1" targetRef="GW1" />
        <bpmn:sequenceFlow id="F2" sourceRef="S2" targetRef="GW1" />
        <bpmn:sequenceFlow id="F3" sourceRef="GW1" targetRef="E1" />
        <bpmn:sequenceFlow id="F4" sourceRef="GW1" targetRef="E2" />
      ''');
      expect(
        _ruleIds(linter.lintXml(joinFork)),
        contains('no-gateway-join-fork'),
      );
    });

    test('event-based-gateway, event-sub-process-typed-start-event, sub-process-blank-start-event', () {
      final invalidEbg = _wrapProcess('''
        <bpmn:startEvent id="S1"><bpmn:outgoing>F1</bpmn:outgoing></bpmn:startEvent>
        <bpmn:eventBasedGateway id="EBG_1">
          <bpmn:incoming>F1</bpmn:incoming>
          <bpmn:outgoing>F2</bpmn:outgoing>
        </bpmn:eventBasedGateway>
        <bpmn:userTask id="UT_1" name="Bad">
          <bpmn:incoming>F2</bpmn:incoming>
          <bpmn:outgoing>F3</bpmn:outgoing>
        </bpmn:userTask>
        <bpmn:endEvent id="E1"><bpmn:incoming>F3</bpmn:incoming></bpmn:endEvent>
        <bpmn:sequenceFlow id="F1" sourceRef="S1" targetRef="EBG_1" />
        <bpmn:sequenceFlow id="F2" sourceRef="EBG_1" targetRef="UT_1" />
        <bpmn:sequenceFlow id="F3" sourceRef="UT_1" targetRef="E1" />
      ''');
      expect(
        _ruleIds(linter.lintXml(invalidEbg)),
        contains('event-based-gateway'),
      );

      final blankEventSub = _wrapProcess('''
        <bpmn:startEvent id="S1"><bpmn:outgoing>F1</bpmn:outgoing></bpmn:startEvent>
        <bpmn:endEvent id="E1"><bpmn:incoming>F1</bpmn:incoming></bpmn:endEvent>
        <bpmn:sequenceFlow id="F1" sourceRef="S1" targetRef="E1" />
        <bpmn:subProcess id="EventSub_1" triggeredByEvent="true">
          <bpmn:startEvent id="EventSubStart" />
        </bpmn:subProcess>
      ''');
      expect(
        _ruleIds(linter.lintXml(blankEventSub)),
        contains('event-sub-process-typed-start-event'),
      );

      final typedNormalSubStart = _wrapProcess('''
        <bpmn:startEvent id="S1"><bpmn:outgoing>F1</bpmn:outgoing></bpmn:startEvent>
        <bpmn:subProcess id="Sub_1" name="Normal Sub">
          <bpmn:incoming>F1</bpmn:incoming>
          <bpmn:outgoing>F2</bpmn:outgoing>
          <bpmn:startEvent id="SubStart">
            <bpmn:timerEventDefinition id="Timer_1" />
          </bpmn:startEvent>
        </bpmn:subProcess>
        <bpmn:endEvent id="E1"><bpmn:incoming>F2</bpmn:incoming></bpmn:endEvent>
        <bpmn:sequenceFlow id="F1" sourceRef="S1" targetRef="Sub_1" />
        <bpmn:sequenceFlow id="F2" sourceRef="Sub_1" targetRef="E1" />
      ''');
      expect(
        _ruleIds(linter.lintXml(typedNormalSubStart)),
        contains('sub-process-blank-start-event'),
      );
    });

    test('fake-join, superfluous-gateway, no-duplicate-sequence-flows, no-disconnected', () {
      final xml = _wrapProcess('''
        <bpmn:startEvent id="S1"><bpmn:outgoing>F1</bpmn:outgoing></bpmn:startEvent>
        <bpmn:startEvent id="S2"><bpmn:outgoing>F2</bpmn:outgoing></bpmn:startEvent>
        <bpmn:task id="T1" name="Joiner">
          <bpmn:incoming>F1</bpmn:incoming>
          <bpmn:incoming>F2</bpmn:incoming>
          <bpmn:outgoing>F3</bpmn:outgoing>
        </bpmn:task>
        <bpmn:exclusiveGateway id="GW_Superfluous">
          <bpmn:incoming>F3</bpmn:incoming>
          <bpmn:outgoing>F4</bpmn:outgoing>
        </bpmn:exclusiveGateway>
        <bpmn:endEvent id="E1">
          <bpmn:incoming>F4</bpmn:incoming>
          <bpmn:incoming>F_Dup1</bpmn:incoming>
          <bpmn:incoming>F_Dup2</bpmn:incoming>
        </bpmn:endEvent>
        <bpmn:task id="T_Disconnected" name="Isolated" />
        <bpmn:task id="T_Dup" name="DupSource">
          <bpmn:outgoing>F_Dup1</bpmn:outgoing>
          <bpmn:outgoing>F_Dup2</bpmn:outgoing>
        </bpmn:task>
        <bpmn:sequenceFlow id="F1" sourceRef="S1" targetRef="T1" />
        <bpmn:sequenceFlow id="F2" sourceRef="S2" targetRef="T1" />
        <bpmn:sequenceFlow id="F3" sourceRef="T1" targetRef="GW_Superfluous" />
        <bpmn:sequenceFlow id="F4" sourceRef="GW_Superfluous" targetRef="E1" />
        <bpmn:sequenceFlow id="F_Dup1" sourceRef="T_Dup" targetRef="E1" />
        <bpmn:sequenceFlow id="F_Dup2" sourceRef="T_Dup" targetRef="E1" />
      ''');

      final ids = _ruleIds(linter.lintXml(xml));
      expect(
        ids,
        containsAll(<String>[
          'fake-join',
          'superfluous-gateway',
          'no-disconnected',
          'no-duplicate-sequence-flows',
          'single-blank-start-event',
          'no-implicit-start',
        ]),
      );
    });

    test(
      'no-implicit-start, no-implicit-end, label-required, superfluous-label',
      () {
        final xml = _wrapProcess('''
        <bpmn:task id="T_Unnamed" />
        <bpmn:task id="T1" name="Middle">
          <bpmn:outgoing>F1</bpmn:outgoing>
        </bpmn:task>
        <bpmn:intermediateCatchEvent id="Catch_Labeled" name="Wait">
          <bpmn:incoming>F1</bpmn:incoming>
          <bpmn:outgoing>F2</bpmn:outgoing>
          <bpmn:timerEventDefinition id="TD_1" />
        </bpmn:intermediateCatchEvent>
        <bpmn:parallelGateway id="PG_Labeled" name="Useless">
          <bpmn:incoming>F2</bpmn:incoming>
        </bpmn:parallelGateway>
        <bpmn:sequenceFlow id="F1" name="Superfluous" sourceRef="T1" targetRef="Catch_Labeled" />
        <bpmn:sequenceFlow id="F2" sourceRef="Catch_Labeled" targetRef="PG_Labeled" />
      ''');

        final ids = _ruleIds(linter.lintXml(xml));
        expect(
          ids,
          containsAll(<String>[
            'label-required',
            'superfluous-label',
            'no-implicit-start',
            'no-implicit-end',
          ]),
        );
      },
    );

    test('link-event, global, single-event-definition', () {
      final xml = _wrapProcess('''
        <bpmn:startEvent id="S1">
          <bpmn:outgoing>F1</bpmn:outgoing>
          <bpmn:messageEventDefinition id="MD_1" />
          <bpmn:signalEventDefinition id="SD_1" />
        </bpmn:startEvent>
        <bpmn:intermediateThrowEvent id="LinkThrow">
          <bpmn:incoming>F1</bpmn:incoming>
          <bpmn:linkEventDefinition id="LED_1" name="Go" />
        </bpmn:intermediateThrowEvent>
        <bpmn:sequenceFlow id="F1" sourceRef="S1" targetRef="LinkThrow" />
        ''', extraRoot: '<bpmn:signal id="UnusedSignal" name="Orphan" />');

      final ids = _ruleIds(linter.lintXml(xml));
      expect(
        ids,
        containsAll(<String>[
          'single-event-definition',
          'link-event',
          'global',
        ]),
      );
    });

    test('no-bpmndi, no-overlapping-elements, no-complex-gateway, no-inclusive-gateway', () {
      final noDi = _wrapProcess(
        '<bpmn:startEvent id="S1" /><bpmn:endEvent id="E1" />',
        includeDiagram: false,
      );
      expect(_ruleIds(linter.lintXml(noDi)), contains('no-bpmndi'));

      final gatewaysAndOverlap = _wrapProcess(
        '''
        <bpmn:startEvent id="S1"><bpmn:outgoing>F1</bpmn:outgoing></bpmn:startEvent>
        <bpmn:complexGateway id="CGW_1">
          <bpmn:incoming>F1</bpmn:incoming>
          <bpmn:outgoing>F2</bpmn:outgoing>
        </bpmn:complexGateway>
        <bpmn:inclusiveGateway id="IGW_1">
          <bpmn:incoming>F2</bpmn:incoming>
          <bpmn:outgoing>F3</bpmn:outgoing>
        </bpmn:inclusiveGateway>
        <bpmn:endEvent id="E1"><bpmn:incoming>F3</bpmn:incoming></bpmn:endEvent>
        <bpmn:sequenceFlow id="F1" sourceRef="S1" targetRef="CGW_1" />
        <bpmn:sequenceFlow id="F2" sourceRef="CGW_1" targetRef="IGW_1" />
        <bpmn:sequenceFlow id="F3" sourceRef="IGW_1" targetRef="E1" />
        ''',
        diShapes: '''
        <bpmndi:BPMNShape id="S1_di" bpmnElement="S1">
          <dc:Bounds x="100" y="100" width="36" height="36" />
        </bpmndi:BPMNShape>
        <bpmndi:BPMNShape id="CGW_1_di" bpmnElement="CGW_1">
          <dc:Bounds x="110" y="100" width="50" height="50" />
        </bpmndi:BPMNShape>
        ''',
      );

      final ids = _ruleIds(linter.lintXml(gatewaysAndOverlap));
      expect(
        ids,
        containsAll(<String>[
          'no-complex-gateway',
          'no-inclusive-gateway',
          'no-overlapping-elements',
        ]),
      );
    });

    test('superfluous-termination & no-multi-instance-termination', () {
      final superfluousTerm = _wrapProcess('''
        <bpmn:startEvent id="S1"><bpmn:outgoing>F1</bpmn:outgoing></bpmn:startEvent>
        <bpmn:endEvent id="E_Term">
          <bpmn:incoming>F1</bpmn:incoming>
          <bpmn:terminateEventDefinition id="Term_1" />
        </bpmn:endEvent>
        <bpmn:sequenceFlow id="F1" sourceRef="S1" targetRef="E_Term" />
      ''');
      expect(
        _ruleIds(linter.lintXml(superfluousTerm)),
        contains('superfluous-termination'),
      );

      final miTerm = _wrapProcess('''
        <bpmn:startEvent id="S1"><bpmn:outgoing>F1</bpmn:outgoing></bpmn:startEvent>
        <bpmn:subProcess id="MI_Sub" name="Batch">
          <bpmn:incoming>F1</bpmn:incoming>
          <bpmn:outgoing>F2</bpmn:outgoing>
          <bpmn:multiInstanceLoopCharacteristics />
          <bpmn:startEvent id="SubS"><bpmn:outgoing>SF1</bpmn:outgoing></bpmn:startEvent>
          <bpmn:endEvent id="SubEndTerm">
            <bpmn:incoming>SF1</bpmn:incoming>
            <bpmn:terminateEventDefinition id="Term_2" />
          </bpmn:endEvent>
          <bpmn:sequenceFlow id="SF1" sourceRef="SubS" targetRef="SubEndTerm" />
        </bpmn:subProcess>
        <bpmn:endEvent id="E_Out"><bpmn:incoming>F2</bpmn:incoming></bpmn:endEvent>
        <bpmn:sequenceFlow id="F1" sourceRef="S1" targetRef="MI_Sub" />
        <bpmn:sequenceFlow id="F2" sourceRef="MI_Sub" targetRef="E_Out" />
      ''');
      expect(
        _ruleIds(linter.lintXml(miTerm)),
        contains('no-multi-instance-termination'),
      );
    });

    test(
      'optional conditional-event rule, severity overrides, and custom rule',
      () {
        final xml = _wrapProcess('''
        <bpmn:startEvent id="S1">
          <bpmn:outgoing>F1</bpmn:outgoing>
          <bpmn:conditionalEventDefinition id="Cond_1" />
        </bpmn:startEvent>
        <bpmn:serviceTask id="Svc_1">
          <bpmn:incoming>F1</bpmn:incoming>
          <bpmn:outgoing>F2</bpmn:outgoing>
        </bpmn:serviceTask>
        <bpmn:endEvent id="E1"><bpmn:incoming>F2</bpmn:incoming></bpmn:endEvent>
        <bpmn:sequenceFlow id="F1" sourceRef="S1" targetRef="Svc_1" />
        <bpmn:sequenceFlow id="F2" sourceRef="Svc_1" targetRef="E1" />
      ''');

        final customLinter = BpmnLinter(
          config: BpmnLintConfig.recommended.withOverrides(
            const <String, BpmnLintSeverity>{
              'conditional-event': BpmnLintSeverity.error,
              'label-required': BpmnLintSeverity.off,
            },
          ),
          customRules: const <BpmnLintRule>[_NoServiceWithoutImplRule()],
        );

        final result = customLinter.lintXml(xml);
        final ids = _ruleIds(result);
        expect(ids, contains('conditional-event'));
        expect(ids, contains('custom/service-impl-required'));
        expect(ids, isNot(contains('label-required')));
        expect(
          result.issuesByRule['custom/service-impl-required']!.single.category,
          BpmnLintCategory.organizational,
        );
      },
    );

    test('optional standard-size rule flags non-standard task bounds', () {
      final xml = _wrapProcess(
        '''
        <bpmn:startEvent id="S1" name="Start"><bpmn:outgoing>F1</bpmn:outgoing></bpmn:startEvent>
        <bpmn:task id="T_Big" name="Big Task">
          <bpmn:incoming>F1</bpmn:incoming>
          <bpmn:outgoing>F2</bpmn:outgoing>
        </bpmn:task>
        <bpmn:endEvent id="E1" name="End"><bpmn:incoming>F2</bpmn:incoming></bpmn:endEvent>
        <bpmn:sequenceFlow id="F1" sourceRef="S1" targetRef="T_Big" />
        <bpmn:sequenceFlow id="F2" sourceRef="T_Big" targetRef="E1" />
        ''',
        diShapes: '''
        <bpmndi:BPMNShape id="S1_di" bpmnElement="S1"><dc:Bounds x="100" y="100" width="36" height="36" /></bpmndi:BPMNShape>
        <bpmndi:BPMNShape id="T_Big_di" bpmnElement="T_Big"><dc:Bounds x="200" y="78" width="140" height="90" /></bpmndi:BPMNShape>
        <bpmndi:BPMNShape id="E1_di" bpmnElement="E1"><dc:Bounds x="400" y="100" width="36" height="36" /></bpmndi:BPMNShape>
        ''',
      );

      final sizeLinter = BpmnLinter(
        config: BpmnLintConfig.recommended.withOverrides(
          const <String, BpmnLintSeverity>{
            'standard-size': BpmnLintSeverity.warning,
          },
        ),
      );

      final result = sizeLinter.lintXml(xml);
      expect(_ruleIds(result), contains('standard-size'));
      expect(result.issuesByRule['standard-size']!.single.elementId, 'T_Big');
      expect(
        result.issuesByRule['standard-size']!.single.documentationUrl,
        'https://github.com/bpmn-io/bpmnlint/blob/main/docs/rules/standard-size.md',
      );
    });

    test('conditional-event respects isExecutable process guard', () {
      const nonExecXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  id="D1" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="P_NonExec" isExecutable="false">
    <bpmn:startEvent id="SE_Cond" name="Cond">
      <bpmn:conditionalEventDefinition id="CE_1" />
    </bpmn:startEvent>
  </bpmn:process>
</bpmn:definitions>
''';
      final condLinter = BpmnLinter(
        config: BpmnLintConfig.recommended.withOverrides(
          const <String, BpmnLintSeverity>{
            'conditional-event': BpmnLintSeverity.error,
          },
        ),
      );
      expect(
        _ruleIds(condLinter.lintXml(nonExecXml)),
        isNot(contains('conditional-event')),
      );
    });

    test(
      'standard-size supports ruleOptions overrides and null suppression',
      () {
        final xml = _wrapProcess(
          '''
        <bpmn:startEvent id="S1" name="Start"><bpmn:outgoing>F1</bpmn:outgoing></bpmn:startEvent>
        <bpmn:task id="T1" name="Custom"><bpmn:incoming>F1</bpmn:incoming><bpmn:outgoing>F2</bpmn:outgoing></bpmn:task>
        <bpmn:endEvent id="E1" name="End"><bpmn:incoming>F2</bpmn:incoming></bpmn:endEvent>
        <bpmn:sequenceFlow id="F1" sourceRef="S1" targetRef="T1" />
        <bpmn:sequenceFlow id="F2" sourceRef="T1" targetRef="E1" />
        ''',
          diShapes: '''
        <bpmndi:BPMNShape id="S1_di" bpmnElement="S1"><dc:Bounds x="100" y="100" width="36" height="36" /></bpmndi:BPMNShape>
        <bpmndi:BPMNShape id="T1_di" bpmnElement="T1"><dc:Bounds x="200" y="78" width="120" height="80" /></bpmndi:BPMNShape>
        <bpmndi:BPMNShape id="E1_di" bpmnElement="E1"><dc:Bounds x="400" y="100" width="36" height="36" /></bpmndi:BPMNShape>
        ''',
        );

        final customWidthLinter = BpmnLinter(
          config: BpmnLintConfig.recommended.withOverrides(
            const <String, BpmnLintSeverity>{
              'standard-size': BpmnLintSeverity.warning,
            },
            optionOverrides: const <String, Object?>{
              'standard-size': <String, Object?>{
                'bpmn:Task': <String, Object?>{'width': 120, 'height': 80},
              },
            },
          ),
        );
        expect(
          _ruleIds(customWidthLinter.lintXml(xml)),
          isNot(contains('standard-size')),
        );

        final nullSuppressed = BpmnLinter(
          config: BpmnLintConfig.recommended.withOverrides(
            const <String, BpmnLintSeverity>{
              'standard-size': BpmnLintSeverity.warning,
            },
            optionOverrides: const <String, Object?>{
              'standard-size': <String, Object?>{'bpmn:Task': null},
            },
          ),
        );
        expect(
          _ruleIds(nullSuppressed.lintXml(xml)),
          isNot(contains('standard-size')),
        );
      },
    );

    test(
      'BpmnLintQuickFixProvider applies undoable fixes for reported issues',
      () {
        const brokenXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
  id="D_Fix" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="P_1" isExecutable="true">
    <bpmn:startEvent id="S1"><bpmn:outgoing>F1</bpmn:outgoing></bpmn:startEvent>
    <bpmn:complexGateway id="CG_1" name="BadLabel">
      <bpmn:incoming>F1</bpmn:incoming>
      <bpmn:outgoing>F2</bpmn:outgoing>
    </bpmn:complexGateway>
    <bpmn:endEvent id="E1"><bpmn:incoming>F2</bpmn:incoming></bpmn:endEvent>
    <bpmn:sequenceFlow id="F1" sourceRef="S1" targetRef="CG_1" />
    <bpmn:sequenceFlow id="F2" sourceRef="CG_1" targetRef="E1" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="Diag1">
    <bpmndi:BPMNPlane id="Plane1" bpmnElement="P_1">
      <bpmndi:BPMNShape id="S1_di" bpmnElement="S1"><dc:Bounds x="100" y="100" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="CG_1_di" bpmnElement="CG_1"><dc:Bounds x="200" y="93" width="50" height="50" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="E1_di" bpmnElement="E1"><dc:Bounds x="320" y="100" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="F1_di" bpmnElement="F1"><di:waypoint x="136" y="118" /><di:waypoint x="200" y="118" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="F2_di" bpmnElement="F2"><di:waypoint x="250" y="118" /><di:waypoint x="320" y="118" /></bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';
        final modeler = HeadlessBpmnModeler()..importXmlSync(brokenXml);
        const fixProvider = BpmnLintQuickFixProvider();
        final initial = linter.lint(modeler.definitions!);
        final supIssue = initial.issuesByRule['superfluous-gateway']!.single;
        final fixes = fixProvider.fixesFor(supIssue, modeler);
        expect(fixes, isNotEmpty);

        fixes.first.apply(modeler);
        expect(modeler.elementRegistry.get('CG_1'), isNull);
        expect(
          _ruleIds(linter.lint(modeler.definitions!)),
          isNot(contains('superfluous-gateway')),
        );

        modeler.undo();
        expect(modeler.elementRegistry.get('CG_1'), isNotNull);
        modeler.dispose();
      },
    );
  });
}
