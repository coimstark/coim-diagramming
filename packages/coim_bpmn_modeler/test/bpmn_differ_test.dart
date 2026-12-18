import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:test/test.dart';

void main() {
  group('BpmnDiffer', () {
    const baseXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
  xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
  id="Definitions_1"
  targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="Process_1" isExecutable="true">
    <bpmn:startEvent id="StartEvent_1" name="Start">
      <bpmn:outgoing>Flow_1</bpmn:outgoing>
    </bpmn:startEvent>
    <bpmn:task id="Task_1" name="First">
      <bpmn:incoming>Flow_1</bpmn:incoming>
      <bpmn:outgoing>Flow_2</bpmn:outgoing>
    </bpmn:task>
    <bpmn:endEvent id="EndEvent_1" name="End">
      <bpmn:incoming>Flow_2</bpmn:incoming>
    </bpmn:endEvent>
    <bpmn:sequenceFlow id="Flow_1" sourceRef="StartEvent_1" targetRef="Task_1" />
    <bpmn:sequenceFlow id="Flow_2" sourceRef="Task_1" targetRef="EndEvent_1" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="BPMNDiagram_1">
    <bpmndi:BPMNPlane id="BPMNPlane_1" bpmnElement="Process_1">
      <bpmndi:BPMNShape id="StartEvent_1_di" bpmnElement="StartEvent_1">
        <dc:Bounds x="100" y="100" width="36" height="36" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Task_1_di" bpmnElement="Task_1">
        <dc:Bounds x="200" y="78" width="100" height="80" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="EndEvent_1_di" bpmnElement="EndEvent_1">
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
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';

    test('returns empty diff for identical documents', () {
      const differ = BpmnDiffer();
      final result = differ.diffXml(baseXml, baseXml);
      expect(result.isEmpty, isTrue);
      expect(result.added, isEmpty);
      expect(result.removed, isEmpty);
      expect(result.changed, isEmpty);
      expect(result.layoutChanged, isEmpty);
    });

    test('detects added, removed, and attribute-changed elements', () async {
      final modeler = HeadlessBpmnModeler();
      await modeler.importXml(baseXml);

      final task1 = modeler.elementRegistry.get('Task_1')! as DiagramShape;
      modeler.modeling.updateLabel(task1, 'Renamed First');

      final end1 = modeler.elementRegistry.get('EndEvent_1')!;
      final newShape = modeler.elementFactory.createShape(
        type: 'bpmn:UserTask',
        businessObject: modeler.bpmnFactory.create<ModdleElement>(
          'bpmn:UserTask',
          <String, Object?>{'id': 'UserTask_New', 'name': 'Review'},
        ),
      );
      final addedTask = modeler.modeling.appendShape(
        task1,
        newShape,
        const DiagramPoint(360, 220),
      );
      modeler.modeling.removeElements(<DiagramElement>[end1]);

      final updatedXml = modeler.saveXmlSync().xml;
      final result = const BpmnDiffer().diffXml(baseXml, updatedXml);

      expect(result.isEmpty, isFalse);
      expect(result.added.containsKey(addedTask.id), isTrue);
      expect(result.removed.containsKey('EndEvent_1'), isTrue);
      expect(result.removed.containsKey('Flow_2'), isTrue);
      expect(result.changed.containsKey('Task_1'), isTrue);
      expect(result.changed['Task_1']!.attrs['name']?.oldValue, 'First');
      expect(
        result.changed['Task_1']!.attrs['name']?.newValue,
        'Renamed First',
      );
    });

    test(
      'detects layout-only changes in layoutChanged without semantic changed',
      () async {
        final modeler = HeadlessBpmnModeler();
        await modeler.importXml(baseXml);

        final task1 = modeler.elementRegistry.get('Task_1')!;
        modeler.modeling.moveElements(<DiagramElement>[
          task1,
        ], const DiagramPoint(40, 25));

        final updatedXml = modeler.saveXmlSync().xml;
        final result = const BpmnDiffer().diffXml(baseXml, updatedXml);

        expect(result.added, isEmpty);
        expect(result.removed, isEmpty);
        expect(result.changed, isEmpty);
        expect(result.layoutChanged.containsKey('Task_1'), isTrue);
        expect(result.layoutChanged.containsKey('Flow_1'), isTrue);
        expect(result.layoutChanged.containsKey('Flow_2'), isTrue);
      },
    );

    test(
      'diffs collaborations, referenced processes, and custom extensions',
      () {
        const collabBefore = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:custom="http://example.com/custom"
  id="Defs_1" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:collaboration id="Collab_1">
    <bpmn:participant id="Participant_1" name="Team A" processRef="Proc_A" />
  </bpmn:collaboration>
  <bpmn:process id="Proc_A" isExecutable="true">
    <bpmn:task id="Task_A" name="Original">
      <bpmn:extensionElements>
        <custom:meta owner="alice" />
      </bpmn:extensionElements>
    </bpmn:task>
  </bpmn:process>
  <bpmndi:BPMNDiagram id="Diag_1">
    <bpmndi:BPMNPlane id="Plane_1" bpmnElement="Collab_1">
      <bpmndi:BPMNShape id="Participant_1_di" bpmnElement="Participant_1" isHorizontal="true">
        <dc:Bounds x="80" y="60" width="400" height="200" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Task_A_di" bpmnElement="Task_A">
        <dc:Bounds x="160" y="110" width="100" height="80" />
      </bpmndi:BPMNShape>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';

        const collabAfter = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:custom="http://example.com/custom"
  id="Defs_1" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:collaboration id="Collab_1">
    <bpmn:participant id="Participant_1" name="Team A" processRef="Proc_A" />
  </bpmn:collaboration>
  <bpmn:process id="Proc_A" isExecutable="true">
    <bpmn:task id="Task_A" name="Updated">
      <bpmn:extensionElements>
        <custom:meta owner="bob" />
      </bpmn:extensionElements>
    </bpmn:task>
    <bpmn:endEvent id="End_A" name="Done" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="Diag_1">
    <bpmndi:BPMNPlane id="Plane_1" bpmnElement="Collab_1">
      <bpmndi:BPMNShape id="Participant_1_di" bpmnElement="Participant_1" isHorizontal="true">
        <dc:Bounds x="80" y="60" width="400" height="200" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Task_A_di" bpmnElement="Task_A">
        <dc:Bounds x="160" y="110" width="100" height="80" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="End_A_di" bpmnElement="End_A">
        <dc:Bounds x="320" y="132" width="36" height="36" />
      </bpmndi:BPMNShape>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';

        final result = const BpmnDiffer().diffXml(collabBefore, collabAfter);
        expect(result.added.containsKey('End_A'), isTrue);
        expect(result.changed.containsKey('Task_A'), isTrue);
        expect(result.changed['Task_A']!.attrs['name']?.oldValue, 'Original');
        expect(result.changed['Task_A']!.attrs['name']?.newValue, 'Updated');
        expect(result.allChangedIds, containsAll(<String>['End_A', 'Task_A']));

        // Extension-only mutation also flags Task_A in `changed`
        final extOnlyAfter = collabAfter.replaceFirst(
          'name="Updated"',
          'name="Original"',
        );
        final extOnlyResult = const BpmnDiffer().diffXml(
          collabBefore,
          extOnlyAfter,
        );
        expect(extOnlyResult.changed.containsKey('Task_A'), isTrue);
      },
    );

    test(
      'custom BpmnDiffChangeHandler tracks DataObject and Zeebe extensions',
      () {
        const before = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:zeebe="http://camunda.org/schema/zeebe/1.0"
  id="D1" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="P1" isExecutable="true">
    <bpmn:dataObject id="DO_Unchanged" />
    <bpmn:dataObject id="DO_Removed" />
    <bpmn:serviceTask id="Svc_1" name="Worker">
      <bpmn:extensionElements>
        <zeebe:taskDefinition type="job-a" />
      </bpmn:extensionElements>
    </bpmn:serviceTask>
  </bpmn:process>
</bpmn:definitions>
''';
        const after = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:zeebe="http://camunda.org/schema/zeebe/1.0"
  id="D1" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="P1" isExecutable="true">
    <bpmn:dataObject id="DO_Unchanged" />
    <bpmn:dataObject id="DO_Added" />
    <bpmn:serviceTask id="Svc_1" name="Worker">
      <bpmn:extensionElements>
        <zeebe:taskDefinition type="job-b" />
        <zeebe:ioMapping>
          <zeebe:input source="=a" target="b" />
        </zeebe:ioMapping>
      </bpmn:extensionElements>
    </bpmn:serviceTask>
  </bpmn:process>
</bpmn:definitions>
''';
        final customModdle = BpmnModdle.withZeebe();
        final handler = _CustomExtensionChangeHandler();
        final result = const BpmnDiffer().diffXml(
          before,
          after,
          moddle: customModdle,
          handler: handler,
        );

        expect(result.added.keys, contains('DO_Added'));
        expect(result.removed.keys, contains('DO_Removed'));
        expect(result.added.keys, anyElement(startsWith('_syn_')));
        expect(result.removed.keys, anyElement(startsWith('_syn_')));
      },
    );

    test('mixed keyed and unkeyed list items produce zero false positives', () {
      const before = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:custom="http://example.com/custom"
  id="D1" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="P1" isExecutable="true">
    <bpmn:task id="T1" name="Same">
      <bpmn:extensionElements>
        <custom:tag label="same-unkeyed" />
        <custom:named id="Named_1" value="one" />
      </bpmn:extensionElements>
    </bpmn:task>
  </bpmn:process>
</bpmn:definitions>
''';
      final result = const BpmnDiffer().diffXml(before, before);
      expect(result.isEmpty, isTrue);

      final reorderedOrEdited = before.replaceFirst(
        'value="one"',
        'value="two"',
      );
      final mod = BpmnModdle();
      final customHandler = _TrackAllElementsChangeHandler();
      final diffEdited = const BpmnDiffer().diffXml(
        before,
        reorderedOrEdited,
        moddle: mod,
        handler: customHandler,
      );
      expect(diffEdited.added, isEmpty);
      expect(diffEdited.removed, isEmpty);
    });
  });
}

final class _CustomExtensionChangeHandler extends BpmnDiffChangeHandler {
  int _next = 0;
  final Map<ModdleElement, String> _ids = Map<ModdleElement, String>.identity();

  @override
  void reset() {
    super.reset();
    _next = 0;
    _ids.clear();
  }

  @override
  ({ModdleElement element, String property})? isTracked(Object? el) {
    if (el is ModdleElement &&
        (el.instanceOf('bpmn:DataObject') ||
            el.moddleType.startsWith('zeebe:'))) {
      return (element: el, property: '');
    }
    return super.isTracked(el);
  }

  @override
  String? computeChangeId(ModdleElement element) {
    final existing = _ids[element];
    if (existing != null) return existing;
    final id = super.computeChangeId(element) ?? '_syn_${_next++}';
    _ids[element] = id;
    return id;
  }
}

final class _TrackAllElementsChangeHandler extends BpmnDiffChangeHandler {
  @override
  ({ModdleElement element, String property})? isTracked(Object? el) {
    if (el is ModdleElement && el.moddleType == 'custom:tag') {
      return (element: el, property: '');
    }
    return super.isTracked(el);
  }
}
