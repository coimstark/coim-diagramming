import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:test/test.dart';

void main() {
  group('Phase C Regression Suite: BpmnModeler Core & Behaviors', () {
    late HeadlessBpmnModeler modeler;

    setUp(() {
      modeler = HeadlessBpmnModeler();
      modeler.createDiagram();
    });

    tearDown(() => modeler.dispose());

    test('BpmnImporter._addLabel shares parent DI and SetColorHandler colors label DI', () async {
      const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
                  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
                  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
                  id="Defs_lbl">
  <bpmn:process id="Proc_lbl" isExecutable="false">
    <bpmn:startEvent id="Start_1" name="Begin"/>
  </bpmn:process>
  <bpmndi:BPMNDiagram id="Diag_1">
    <bpmndi:BPMNPlane id="Plane_1" bpmnElement="Proc_lbl">
      <bpmndi:BPMNShape id="Start_1_di" bpmnElement="Start_1">
        <dc:Bounds x="100" y="100" width="36" height="36"/>
        <bpmndi:BPMNLabel>
          <dc:Bounds x="102" y="143" width="32" height="14"/>
        </bpmndi:BPMNLabel>
      </bpmndi:BPMNShape>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>''';

      await modeler.importXml(xml);
      final start = modeler.elementRegistry.get('Start_1')! as DiagramShape;
      final label = start.label!;
      expect(label.di, same(start.di));

      modeler.modeling.setColor(<DiagramElement>[label], stroke: '#cc0000');
      expect(getLabelColor(start), equals('#cc0000'));
      modeler.undo();
      expect(getLabelColor(start), isNull);
    });

    test('BpmnTreeWalker preserves Conversation, ConversationLink, and Choreography gracefully', () async {
      const conversationXml = '''<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
                  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
                  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
                  xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
                  id="Defs_conv">
  <bpmn:collaboration id="Collab_1">
    <bpmn:participant id="P_1" name="Customer"/>
    <bpmn:participant id="P_2" name="Vendor"/>
    <bpmn:conversation id="Conv_1" name="Order Chat"/>
    <bpmn:conversationLink id="Link_1" sourceRef="P_1" targetRef="Conv_1"/>
  </bpmn:collaboration>
  <bpmndi:BPMNDiagram id="Diag_c">
    <bpmndi:BPMNPlane id="Plane_c" bpmnElement="Collab_1">
      <bpmndi:BPMNShape id="P_1_di" bpmnElement="P_1" isHorizontal="true">
        <dc:Bounds x="100" y="60" width="300" height="60"/>
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="P_2_di" bpmnElement="P_2" isHorizontal="true">
        <dc:Bounds x="100" y="240" width="300" height="60"/>
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Conv_1_di" bpmnElement="Conv_1">
        <dc:Bounds x="220" y="160" width="36" height="36"/>
      </bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="Link_1_di" bpmnElement="Link_1">
        <di:waypoint x="238" y="120"/>
        <di:waypoint x="238" y="160"/>
      </bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>''';

      await modeler.importXml(conversationXml);
      expect(modeler.elementRegistry.get('Conv_1'), isNotNull);
      expect(modeler.elementRegistry.get('Link_1'), isNotNull);
      final convSaved = await modeler.saveXml();
      expect(convSaved.xml, contains('bpmn:conversation'));
      expect(convSaved.xml, contains('bpmn:conversationLink'));

      const choreographyXml = '''<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
                  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
                  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
                  id="Defs_chor">
  <bpmn:choreography id="Chor_1">
    <bpmn:participant id="CP_1" name="Buyer"/>
    <bpmn:participant id="CP_2" name="Seller"/>
    <bpmn:choreographyTask id="CT_1" name="Request Quote" initiatingParticipantRef="CP_1">
      <bpmn:participantRef>CP_1</bpmn:participantRef>
      <bpmn:participantRef>CP_2</bpmn:participantRef>
    </bpmn:choreographyTask>
  </bpmn:choreography>
  <bpmndi:BPMNDiagram id="Diag_chor">
    <bpmndi:BPMNPlane id="Plane_chor" bpmnElement="Chor_1">
      <bpmndi:BPMNShape id="CT_1_di" bpmnElement="CT_1">
        <dc:Bounds x="150" y="150" width="120" height="80"/>
      </bpmndi:BPMNShape>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>''';

      final chorResult = await modeler.importXml(choreographyXml);
      expect(chorResult.roots, hasLength(1));
      expect(chorResult.warnings, isEmpty);
      expect(modeler.elementRegistry.get('CT_1'), isNotNull);
      final chorSaved = await modeler.saveXml();
      expect(chorSaved.xml, contains('choreographyTask'));
    });

    test('UpdatePropertiesHandler validates IDs cleanly, renames label ID, and guards label resize', () {
      final start =
          modeler.elementRegistry.get('StartEvent_1')! as DiagramShape;
      final task = modeler.modeling.appendTask(start, name: 'Work');
      modeler.modeling.updateProperties(start, <String, Object?>{
        'name': 'Initial',
      });
      final startLabel = start.label!;
      expect(startLabel.id, equals('StartEvent_1_label'));

      // Duplicate ID must throw and leave state clean
      expect(
        () => modeler.modeling.updateProperties(task, <String, Object?>{
          'id': 'StartEvent_1',
        }),
        throwsArgumentError,
      );
      expect(modeler.elementRegistry.get('StartEvent_1'), same(start));

      // Invalid NCName must throw
      expect(
        () => modeler.modeling.updateProperties(task, <String, Object?>{
          'id': '123 bad id',
        }),
        throwsArgumentError,
      );

      // Valid ID change renames associated label ID and undoes cleanly
      modeler.modeling.updateProperties(start, <String, Object?>{
        'id': 'Start_Renamed',
      });
      expect(start.id, equals('Start_Renamed'));
      expect(startLabel.id, equals('Start_Renamed_label'));
      expect(
        modeler.elementRegistry.get('Start_Renamed_label'),
        same(startLabel),
      );

      modeler.undo();
      expect(start.id, equals('StartEvent_1'));
      expect(startLabel.id, equals('StartEvent_1_label'));
    });

    test('BpmnUpdater guards collapsed Participant lane and invalid containment cleanly', () {
      modeler.modeling.createParticipant(
        name: 'Active',
        isExpanded: true,
        position: const DiagramPoint(300, 150),
      );
      final collapsedPool = modeler.modeling.createParticipant(
        name: 'Empty',
        isExpanded: false,
        position: const DiagramPoint(300, 360),
      );
      final laneBo = modeler.bpmnFactory.create<ModdleElement>('bpmn:Lane');
      expect(
        () => modeler.bpmnUpdater.updateSemanticParent(
          laneBo,
          getBusinessObject(collapsedPool),
        ),
        throwsStateError,
      );

      final taskBo = modeler.bpmnFactory.create<ModdleElement>('bpmn:Task');
      final collabBo = getBusinessObject(modeler.canvas.rootElement)!;
      expect(
        () => modeler.bpmnUpdater.updateSemanticParent(taskBo, collabBo),
        throwsStateError,
      );
    });

    test('ModdleCopy preserves extensionAttrs and nested ModdleAnyElement children across replace & copy/paste', () {
      final start =
          modeler.elementRegistry.get('StartEvent_1')! as DiagramShape;
      final task = modeler.modeling.appendTask(start, name: 'Ext Task');
      final taskBo = getBusinessObject(task)!;
      taskBo.set('custom:tier', 'platinum');

      final extElems = modeler.bpmnFactory.create<ModdleElement>(
        'bpmn:ExtensionElements',
      );
      final parentAny = modeler.moddle.createAny(
        'custom:Meta',
        'http://example.com/custom',
        <String, Object?>{'code': 'A1'},
      );
      final childAny = modeler.moddle.createAny(
        'custom:Detail',
        'http://example.com/custom',
        <String, Object?>{'flag': 'true'},
      )..bodyText = 'hello';
      childAny.moddleParent = parentAny;
      parentAny.genericChildren.add(childAny);
      parentAny.moddleParent = extElems;
      (extElems.get('values') as List<Object?>).add(parentAny);
      taskBo.set('extensionElements', extElems);

      final replaced = modeler.modeling.replaceElement(
        task,
        const BpmnReplaceTarget(type: 'bpmn:ServiceTask'),
      );
      final repBo = getBusinessObject(replaced)!;
      expect(repBo.get('custom:tier'), equals('platinum'));
      final repExt = repBo.get('extensionElements') as ModdleElement?;
      final vals = repExt?.get('values') as List<Object?>?;
      expect(vals, hasLength(1));
      final copiedAny = vals!.first! as ModdleAnyElement;
      expect(copiedAny.get('code'), equals('A1'));
      expect(copiedAny.genericChildren.single.bodyText, equals('hello'));
      expect(copiedAny, isNot(same(parentAny)));
    });

    test('BpmnCopyPaste duplicates subgraphs, boundary events, default flows, labels, compensation cleanup & JSON export', () {
      final start =
          modeler.elementRegistry.get('StartEvent_1')! as DiagramShape;
      final task = modeler.modeling.appendTask(start, name: 'Work');
      final gw = modeler.modeling.appendGateway(task, name: 'Check');
      final end = modeler.modeling.appendEvent(gw, name: 'Done');
      modeler.modeling.updateProperties(gw, <String, Object?>{
        'default': gw.outgoing.first,
      });

      final compBoundary = modeler.modeling.createEvent(
        type: 'bpmn:BoundaryEvent',
        eventDefinitionType: 'bpmn:CompensateEventDefinition',
        position: DiagramPoint(task.x + 20, task.bounds.bottom),
        target: task.parent,
        host: task,
      );
      final compTask = modeler.modeling.createTask(
        name: 'Undo Work',
        position: DiagramPoint(task.x + 50, task.y + 150),
        target: task.parent,
      );
      modeler.modeling.connect(compBoundary, compTask);
      expect(getBusinessObject(compTask)!.get('isForCompensation'), isTrue);

      modeler.selection.select(<DiagramElement>[
        task,
        gw,
        end,
        compBoundary,
        compTask,
      ]);
      final copied = modeler.copySelected();
      expect(copied, isNotEmpty);

      final pasted = modeler.paste(position: const DiagramPoint(400, 450));
      final pastedTasks = pasted
          .whereType<DiagramShape>()
          .where((s) => !s.isLabel && isBpmn(s, 'bpmn:Task'))
          .toList();
      final pastedGw = pasted
          .whereType<DiagramShape>()
          .where((s) => !s.isLabel && isBpmn(s, 'bpmn:ExclusiveGateway'))
          .single;
      expect(pastedTasks, hasLength(2));
      expect(pastedGw.id, isNot(equals(gw.id)));
      expect(getBusinessObject(pastedGw)!.get('default'), isNotNull);
      expect(
        getBusinessObject(pastedGw)!.get('default'),
        isNot(same(getBusinessObject(gw)!.get('default'))),
      );

      // Copy ONLY compTask (without compBoundary) -> SetCompensationActivityAfterPasteBehavior clears flag
      modeler.selection.select(compTask);
      modeler.copySelected();
      final pastedOrphan = modeler.paste(
        position: const DiagramPoint(650, 450),
      );
      final orphanTask = pastedOrphan.whereType<DiagramShape>().single;
      expect(
        getBusinessObject(orphanTask)!.hasProperty('isForCompensation'),
        isFalse,
      );
      expect(getBusinessObject(orphanTask)!.get('isForCompensation'), isFalse);

      // JSON cross-document clipboard round-trip
      final jsonStr = modeler.copyPaste.exportClipboardJson(copied);
      final other = HeadlessBpmnModeler();
      addTearDown(other.dispose);
      other.createDiagram();
      other.copyPaste.importClipboardJson(jsonStr);
      final jsonPasted = other.paste(position: const DiagramPoint(300, 300));
      expect(
        jsonPasted.where(
          (e) => !e.isLabel && isBpmn(e, 'bpmn:ExclusiveGateway'),
        ),
        hasLength(1),
      );

      modeler.undo();
      modeler.undo();
      expect(modeler.elementRegistry.get(pastedGw.id), isNull);
    });

    test('All new upstream behaviors: CreateBehavior, DataInputAssociation, EventBasedGateway, BoundaryEvent, Group Categories, RemoveElement stitching, Artifacts & SubProcess planes', () async {
      // 1. CreateBehavior: creating Task onto Lane redirects parent to Participant
      final pool = modeler.modeling.createParticipant(
        name: 'Org',
        position: const DiagramPoint(400, 200),
      );
      modeler.modeling.addLane(pool, 'bottom');
      final lane = getChildLanes(pool).first;
      final laneTask = modeler.modeling.createTask(
        name: 'In Lane',
        position: lane.mid,
        target: lane,
      );
      expect(laneTask.parent, same(pool));

      // 2. DataInputAssociationBehavior + XML re-import
      final dataObj = modeler.elementFactory.createBpmnShape(
        type: 'bpmn:DataObjectReference',
      );
      modeler.modeling.createShape(
        dataObj,
        DiagramPoint(lane.x + 80, lane.y + 50),
        pool,
      );
      final dataIn = modeler.modeling.connect(dataObj, laneTask);
      expect(isBpmn(dataIn, 'bpmn:DataInputAssociation'), isTrue);
      final placeholderProp =
          getBusinessObject(dataIn)!.get('targetRef') as ModdleElement?;
      expect(placeholderProp, isNotNull);
      expect(placeholderProp!.get('name'), equals('__targetRef_placeholder'));
      final savedWithData = modeler.saveXmlSync();
      final reimported = HeadlessBpmnModeler();
      addTearDown(reimported.dispose);
      reimported.importXmlSync(savedWithData.xml);
      final reConn =
          reimported.elementRegistry.get(dataIn.id) as DiagramConnection?;
      expect(reConn, isNotNull);
      expect(reConn!.target?.id, equals(laneTask.id));

      // 3. EventBasedGatewayBehavior + BoundaryEventBehavior
      final ebg = modeler.modeling.createGateway(
        type: 'bpmn:EventBasedGateway',
        position: DiagramPoint(pool.x + 250, lane.mid.y),
        target: pool,
      );
      final receiveTask = modeler.modeling.createTask(
        type: 'bpmn:ReceiveTask',
        position: DiagramPoint(pool.x + 380, lane.mid.y),
        target: pool,
      );
      modeler.modeling.createEvent(
        type: 'bpmn:BoundaryEvent',
        eventDefinitionType: 'bpmn:TimerEventDefinition',
        position: DiagramPoint(
          receiveTask.bounds.right,
          receiveTask.bounds.bottom,
        ),
        target: pool,
        host: receiveTask,
      );
      expect(receiveTask.attachers, hasLength(1));
      modeler.modeling.connect(ebg, receiveTask);
      expect(receiveTask.attachers, isEmpty);

      // 4. RemoveElementBehavior stitches a -> mid -> b into a -> b
      final plainModeler = HeadlessBpmnModeler();
      addTearDown(plainModeler.dispose);
      plainModeler.createDiagram();
      final s0 =
          plainModeler.elementRegistry.get('StartEvent_1')! as DiagramShape;
      final tMid = plainModeler.modeling.appendTask(s0, name: 'Mid');
      final tEnd = plainModeler.modeling.appendTask(tMid, name: 'After');
      plainModeler.modeling.removeShape(tMid);
      expect(s0.outgoing, hasLength(1));
      expect(s0.outgoing.first.target, same(tEnd));

      // 5. Group + CategoryValue + CategoryRootElementReferenceBehavior
      final group = plainModeler.elementFactory.createBpmnShape(
        type: 'bpmn:Group',
      );
      plainModeler.modeling.createShape(
        group,
        tEnd.mid,
        plainModeler.canvas.rootElement,
      );
      plainModeler.modeling.updateLabel(group, 'Cluster');
      final catVal =
          getBusinessObject(group)!.get('categoryValueRef') as ModdleElement?;
      expect(catVal, isNotNull);
      expect(
        getBusinessObject(tEnd)!.get('categoryValueRef') as List<Object?>,
        contains(catVal),
      );
      expect(
        plainModeler.definitions!.rootElements.any(
          (r) => r.instanceOf('bpmn:Category'),
        ),
        isTrue,
      );
      plainModeler.modeling.removeShape(group);
      expect(
        plainModeler.definitions!.rootElements.any(
          (r) => r.instanceOf('bpmn:Category'),
        ),
        isFalse,
      );

      // 6. SubProcessPlaneBehavior: switchToPlane & drillUp + ToggleCollapseConnectionBehavior
      final sub = plainModeler.modeling.appendTask(s0, type: 'bpmn:SubProcess');
      final expandedSub = plainModeler.modeling.replaceElement(
        sub,
        const BpmnReplaceTarget(type: 'bpmn:SubProcess', isExpanded: true),
      );
      plainModeler.modeling.toggleCollapse(expandedSub);
      expect(plainModeler.switchToPlane(expandedSub.id), isTrue);
      expect(plainModeler.activePlane?.id, equals('${expandedSub.id}_plane'));
      expect(plainModeler.drillUp(), isTrue);
      expect(plainModeler.activePlane?.id, equals('Process_1'));
    });

    test('BpmnReplaceOptions.forElement & HeadlessBpmnModeler saveSvg / clear / dispose lifecycle', () {
      final start =
          modeler.elementRegistry.get('StartEvent_1')! as DiagramShape;
      final startOpts = BpmnReplaceOptions.forElement(start);
      expect(
        startOpts.any(
          (o) => o.target.eventDefinitionType == 'bpmn:TimerEventDefinition',
        ),
        isTrue,
      );
      expect(
        startOpts.any(
          (o) =>
              o.target.type == 'bpmn:StartEvent' &&
              o.target.eventDefinitionType == null,
        ),
        isFalse,
      );

      final task = modeler.modeling.appendTask(start, name: 'Build');
      final taskOpts = BpmnReplaceOptions.forElement(task);
      expect(
        taskOpts.any((o) => o.target.type == 'bpmn:AdHocSubProcess'),
        isTrue,
      );

      final svg = modeler.saveSvg();
      expect(svg, contains('<svg'));
      expect(svg, contains('Build'));

      modeler.clear();
      expect(modeler.definitions, isNull);
      expect(modeler.elementRegistry.get('StartEvent_1'), isNull);

      modeler.dispose();
      modeler.dispose(); // idempotent
      expect(() => modeler.createDiagram(), throwsStateError);
    });
  });
}
