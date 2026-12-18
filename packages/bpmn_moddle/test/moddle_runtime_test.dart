import 'package:bpmn_moddle/bpmn_moddle.dart';
import 'package:test/test.dart';

void main() {
  group('Moddle runtime & generated typed models', () {
    test('creates strongly typed BPMN, DI, Camunda, and Zeebe elements', () {
      final camundaModdle = BpmnModdle.withCamunda();
      final zeebeModdle = BpmnModdle.withZeebe();

      final defs = camundaModdle.create<BpmnDefinitions>('bpmn:Definitions', {
        'id': 'Definitions_1',
        'targetNamespace': 'http://bpmn.io/schema/bpmn',
      });
      final process = camundaModdle.create<BpmnProcess>('bpmn:Process', {
        'id': 'Process_1',
        'isExecutable': true,
      });
      final userTask = camundaModdle.create<BpmnUserTask>('bpmn:UserTask', {
        'id': 'Activity_1',
        'name': 'Review Invoice',
      });
      final shape = camundaModdle.create<BpmndiBpmnShape>('bpmndi:BPMNShape', {
        'id': 'Activity_1_di',
        'bpmnElement': userTask,
      });
      final bounds = camundaModdle.create<DcBounds>('dc:Bounds', {
        'x': 100.0,
        'y': 80.0,
        'width': 100.0,
        'height': 80.0,
      });
      shape.bounds = bounds;

      final camundaIo = camundaModdle.create<CamundaInputOutput>(
        'camunda:InputOutput',
      );
      expect(camundaIo, isA<CamundaInputOutput>());

      final zeebeTaskDef = zeebeModdle.create<ZeebeTaskDefinition>(
        'zeebe:TaskDefinition',
        {'type': 'worker'},
      );
      expect(zeebeTaskDef.elementType, 'worker');

      process.flowElements.add(userTask);
      defs.rootElements.add(process);

      expect(defs, isA<BpmnDefinitions>());
      expect(process, isA<BpmnFlowElementsContainer>());
      expect(process, isA<BpmnCallableElement>());
      expect(userTask, isA<BpmnTask>());
      expect(userTask, isA<BpmnActivity>());
      expect(userTask, isA<BpmnFlowNode>());
      expect(userTask, isA<BpmnInteractionNode>());
      expect(userTask.instanceOf('bpmn:BaseElement'), isTrue);
      expect(userTask.instanceOf('bpmn:FlowElement'), isTrue);
      expect(shape.bpmnElement, same(userTask));
      expect(shape.modelElement, same(userTask));
      expect(shape.bounds?.width, 100.0);
      expect(process.flowElements, hasLength(1));
    });

    test('supports multiple inheritance on SubProcess and Process', () {
      final moddle = BpmnModdle();
      final subProcess = moddle.create<BpmnSubProcess>('bpmn:SubProcess', {
        'id': 'Sub_1',
      });
      expect(subProcess, isA<BpmnActivity>());
      expect(subProcess, isA<BpmnFlowElementsContainer>());
      expect(subProcess, isA<BpmnInteractionNode>());
      expect(subProcess.instanceOf('bpmn:FlowElementsContainer'), isTrue);
      expect(subProcess.instanceOf('bpmn:InteractionNode'), isTrue);
    });

    test('supports trait extensions for bioc, color, camunda, and zeebe', () {
      final camundaModdle = BpmnModdle.withCamunda();
      final task = camundaModdle.create<BpmnUserTask>('bpmn:UserTask', {
        'id': 'Task_1',
      });
      task.camundaAssignee = 'alice';
      task.camundaAsyncBefore = true;
      expect(task.get('camunda:assignee'), 'alice');
      expect(task.get('camunda:asyncBefore'), isTrue);

      final zeebeModdle = BpmnModdle.withZeebe();
      final zTask = zeebeModdle.create<BpmnUserTask>('bpmn:UserTask', {
        'id': 'Task_2',
      });
      zTask.zeebeModelerTemplate = 'my-template';
      expect(zTask.get('zeebe:modelerTemplate'), 'my-template');

      final shape = camundaModdle.create<BpmndiBpmnShape>('bpmndi:BPMNShape', {
        'id': 'Shape_1',
      });
      shape.biocStroke = '#1e88e5';
      shape.colorBackgroundColor = '#bbdefb';
      expect(shape.biocStroke, '#1e88e5');
      expect(shape.colorBackgroundColor, '#bbdefb');
    });

    test('supports enum properties with lossless XML string storage', () {
      final moddle = BpmnModdle();
      final process = moddle.create<BpmnProcess>('bpmn:Process', {
        'id': 'P_1',
      });
      process.processType = BpmnProcessType.public;
      expect(process.processType, BpmnProcessType.public);
      expect(process.get('processType'), 'Public');

      final gw = moddle.create<BpmnExclusiveGateway>('bpmn:ExclusiveGateway', {
        'id': 'GW_1',
      });
      expect(gw.gatewayDirection, BpmnGatewayDirection.unspecified);
      expect(gw.hasProperty('gatewayDirection'), isFalse);
      gw.gatewayDirection = BpmnGatewayDirection.diverging;
      expect(gw.hasProperty('gatewayDirection'), isTrue);
    });

    test('registers dynamic custom vendor JSON descriptors at runtime', () {
      final vendorPkg = ModdlePackageDescriptor.fromJson(<String, dynamic>{
        'name': 'AcmeWorkflow',
        'prefix': 'acme',
        'uri': 'http://acme.example.com/bpmn',
        'xml': <String, dynamic>{'tagAlias': 'lowerCase'},
        'types': <dynamic>[
          <String, dynamic>{
            'name': 'TaskMetadata',
            'extends': <String>['bpmn:Task'],
            'properties': <dynamic>[
              <String, dynamic>{
                'name': 'slaMinutes',
                'isAttr': true,
                'type': 'Integer',
              },
            ],
          },
          <String, dynamic>{
            'name': 'PolicyRule',
            'superClass': <String>['Element'],
            'properties': <dynamic>[
              <String, dynamic>{
                'name': 'code',
                'isAttr': true,
                'type': 'String',
              },
            ],
          },
        ],
      });

      final moddle = BpmnModdle(additionalPackages: [vendorPkg]);
      final task = moddle.create<BpmnTask>('bpmn:Task', {'id': 'T_1'});
      task.set('acme:slaMinutes', 45);
      expect(task.get('acme:slaMinutes'), 45);

      final rule = moddle.create<ModdleElement>('acme:PolicyRule', {
        'code': 'SEC-01',
      });
      expect(rule.moddleType, 'acme:PolicyRule');
      expect(rule.get('code'), 'SEC-01');
    });

    test('IdGenerator tracks claims, prefixes, and unclaims', () {
      final ids = IdGenerator();
      final id1 = ids.nextPrefixed('Activity_');
      expect(id1, startsWith('Activity_'));
      expect(ids.assigned(id1), isTrue);

      ids.claim('Custom_1', 'payload');
      expect(ids.assigned('Custom_1'), isTrue);
      expect(ids['Custom_1'], 'payload');

      ids.unclaim('Custom_1');
      expect(ids.assigned('Custom_1'), isFalse);

      ids.clear();
      expect(ids.assigned(id1), isFalse);
    });

    test('hardens Real int coercion, typed list variance, atomic registry, and default-prefix type normalization',
        () {
      final moddle = BpmnModdle();

      // Real property coercion with int initial value
      final bounds = moddle.create<DcBounds>('dc:Bounds', {
        'x': 100,
        'y': 50,
        'width': 120,
        'height': 80,
      });
      expect(bounds.x, 100.0);
      expect(bounds.y, 50.0);
      expect(bounds.width, 120.0);
      expect(bounds.height, 80.0);

      // Typed list assignment normalized to List<Object?>
      final start = moddle.create<BpmnStartEvent>('bpmn:StartEvent', {
        'id': 'S_1',
      });
      final task = moddle.create<BpmnTask>('bpmn:Task', {'id': 'T_1'});
      final proc = moddle.create<BpmnProcess>('bpmn:Process', {
        'id': 'P_1',
        'flowElements': <BpmnTask>[task],
      });
      proc.flowElements.add(start);
      expect(proc.flowElements, hasLength(2));

      // Atomic registerPackage rollback on unknown extends target
      final badPkg = ModdlePackageDescriptor.fromJson(<String, dynamic>{
        'name': 'BadExt',
        'prefix': 'bad',
        'uri': 'http://bad.example.com',
        'types': <dynamic>[
          <String, dynamic>{
            'name': 'ValidFirst',
            'superClass': <String>['Element'],
          },
          <String, dynamic>{
            'name': 'BrokenSecond',
            'extends': <String>['nonexistent:BaseType'],
          },
        ],
      });
      expect(() => moddle.registerPackage(badPkg), throwsStateError);
      expect(moddle.getPackage('bad'), isNull);
      expect(moddle.hasTypeDescriptor('bad:ValidFirst'), isFalse);

      // Default xmlns=".../MODEL" + xmlns:bpmn="http://other" xsi:type normalization
      const defaultNsCollisionXml = '''<?xml version="1.0" encoding="UTF-8"?>
<definitions xmlns="http://www.omg.org/spec/BPMN/20100524/MODEL"
             xmlns:bpmn="http://custom.example.com/bpmn"
             xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
             id="D_1">
  <process id="P_1">
    <sequenceFlow id="F_1" sourceRef="S_1" targetRef="T_1">
      <conditionExpression xsi:type="tFormalExpression">x &gt; 0</conditionExpression>
    </sequenceFlow>
    <startEvent id="S_1" />
    <task id="T_1" />
  </process>
</definitions>''';
      final parsed = moddle.fromXmlSync(defaultNsCollisionXml, lax: false);
      final flow = parsed.elementsById['F_1']! as BpmnSequenceFlow;
      expect(flow.conditionExpression, isA<BpmnFormalExpression>());
      expect((flow.conditionExpression! as BpmnFormalExpression).body, 'x > 0');
    });
  });
}
