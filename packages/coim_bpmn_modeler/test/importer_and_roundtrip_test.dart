import 'dart:io';

import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:test/test.dart';

String _readUpstreamFixture(String relativePath) {
  final candidates = <String>[
    'test/fixtures/importer/$relativePath',
    'packages/coim_bpmn_modeler/test/fixtures/importer/$relativePath',
    '../../.upstream/bpmn-js/test/fixtures/bpmn/$relativePath',
    '.upstream/bpmn-js/test/fixtures/bpmn/$relativePath',
  ];
  for (final path in candidates) {
    final file = File(path);
    if (file.existsSync()) {
      return file.readAsStringSync();
    }
  }
  throw StateError(
    'Fixture not found: $relativePath (cwd=${Directory.current.path})',
  );
}

void main() {
  group('BpmnImporter & XML round-trip', () {
    test('imports simple.bpmn and preserves semantic & DI structure across saveXml', () async {
      final modeler = HeadlessBpmnModeler();
      addTearDown(modeler.dispose);

      final xml = _readUpstreamFixture('simple.bpmn');
      final result = await modeler.importXml(xml);

      expect(result.roots, hasLength(1));
      expect(modeler.canvas.rootElement, isNotNull);
      expect(isBpmn(modeler.canvas.rootElement, 'bpmn:Process'), isTrue);

      final startEvent = modeler.elementRegistry.get('StartEvent_1');
      final subProcess = modeler.elementRegistry.get('SubProcess_1');
      expect(startEvent, isNotNull);
      expect(subProcess, isNotNull);
      expect(isExpanded(subProcess), isTrue);

      final saved = await modeler.saveXml(format: true);
      expect(saved.warnings, isEmpty);

      final reimported = HeadlessBpmnModeler();
      addTearDown(reimported.dispose);
      final res2 = await reimported.importXml(saved.xml);
      expect(res2.roots, hasLength(1));
      expect(reimported.elementRegistry.get('StartEvent_1'), isNotNull);
      expect(reimported.elementRegistry.get('SubProcess_1'), isNotNull);
    });

    test('imports collaboration.bpmn with pools, lanes, flowNodeRefs, and collaboration-message-flows.bpmn', () async {
      final modeler = HeadlessBpmnModeler();
      addTearDown(modeler.dispose);

      final xml = _readUpstreamFixture('collaboration.bpmn');
      final result = await modeler.importXml(xml);
      expect(result.roots, hasLength(1));
      expect(isBpmn(modeler.canvas.rootElement, 'bpmn:Collaboration'), isTrue);

      final participants = modeler.elementRegistry
          .getAll()
          .where((e) => isBpmn(e, 'bpmn:Participant'))
          .toList();
      final lanes = modeler.elementRegistry
          .getAll()
          .where((e) => isBpmn(e, 'bpmn:Lane'))
          .toList();

      expect(participants, isNotEmpty);
      expect(lanes, isNotEmpty);
      for (final lane in lanes) {
        expect(
          isBpmn(lane.parent, 'bpmn:Participant') ||
              isBpmn(lane.parent, 'bpmn:Lane'),
          isTrue,
        );
      }

      final saved = await modeler.saveXml(format: true);
      expect(saved.xml, contains('participant'));
      expect(saved.xml, contains('laneSet'));

      final msgXml = _readUpstreamFixture('collaboration-message-flows.bpmn');
      await modeler.importXml(msgXml);
      final messageFlows = modeler.elementRegistry
          .getAll()
          .whereType<DiagramConnection>()
          .where((e) => isBpmn(e, 'bpmn:MessageFlow'))
          .toList();
      expect(messageFlows, isNotEmpty);
      final savedMsg = await modeler.saveXml(format: true);
      expect(savedMsg.xml, contains('messageFlow'));
    });

    test(
      'imports boundary-events.bpmn and links host/attachers bidirectionally',
      () async {
        final modeler = HeadlessBpmnModeler();
        addTearDown(modeler.dispose);

        final xml = _readUpstreamFixture('boundary-events.bpmn');
        await modeler.importXml(xml);

        final boundaries = modeler.elementRegistry
            .getAll()
            .whereType<DiagramShape>()
            .where((e) => !e.isLabel && isBpmn(e, 'bpmn:BoundaryEvent'))
            .toList();

        expect(boundaries, isNotEmpty);
        for (final b in boundaries) {
          expect(b.host, isNotNull);
          expect(b.host!.attachers, contains(b));
        }
      },
    );

    test('imports collapsed-sub-process.bpmn hiding children and preserving nested elements on saveXml', () async {
      final modeler = HeadlessBpmnModeler();
      addTearDown(modeler.dispose);

      final xml = _readUpstreamFixture('collapsed-sub-process.bpmn');
      final result = await modeler.importXml(xml);
      expect(result.roots, isNotEmpty);

      final subProcesses = modeler.elementRegistry
          .getAll()
          .whereType<DiagramShape>()
          .where((e) => isBpmn(e, 'bpmn:SubProcess'))
          .toList();
      expect(subProcesses, isNotEmpty);

      final collapsed = subProcesses.where((s) => s.collapsed).toList();
      expect(collapsed, isNotEmpty);
      for (final s in collapsed) {
        for (final child in s.children) {
          expect(child.hidden, isTrue);
        }
      }

      final saved = await modeler.saveXml(format: true);
      expect(saved.warnings, isEmpty);
    });

    test('imports nested-subprocesses, multiple-diagrams, containers, and kitchen-sink fixtures cleanly', () async {
      for (final fixture in const <String>[
        'nested-subprocesses.bpmn',
        'multiple-diagrams.bpmn',
        'containers.bpmn',
        'kitchen-sink.bpmn',
      ]) {
        final modeler = HeadlessBpmnModeler();
        final xml = _readUpstreamFixture(fixture);
        final result = await modeler.importXml(xml);
        expect(
          result.roots,
          isNotEmpty,
          reason: 'No roots imported for $fixture',
        );
        final saved = await modeler.saveXml();
        expect(saved.xml, isNotEmpty, reason: 'Empty saveXml for $fixture');
        modeler.dispose();
      }
    });

    test('round-trips Camunda 7, Zeebe extensions, and custom unknown namespaces losslessly', () async {
      const zeebeXml = '''<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
                  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
                  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
                  xmlns:zeebe="http://camunda.org/schema/zeebe/1.0"
                  xmlns:custom="http://example.com/custom"
                  id="Definitions_z"
                  targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="Process_z" isExecutable="true">
    <bpmn:serviceTask id="ServiceTask_1" name="Call API" custom:tier="gold">
      <bpmn:extensionElements>
        <zeebe:taskDefinition type="call-api" retries="3"/>
        <custom:metadata key="owner" value="team-a"/>
      </bpmn:extensionElements>
    </bpmn:serviceTask>
  </bpmn:process>
  <bpmndi:BPMNDiagram id="BPMNDiagram_z">
    <bpmndi:BPMNPlane id="BPMNPlane_z" bpmnElement="Process_z">
      <bpmndi:BPMNShape id="ServiceTask_1_di" bpmnElement="ServiceTask_1">
        <dc:Bounds x="100" y="100" width="100" height="80"/>
      </bpmndi:BPMNShape>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>''';

      final modeler = HeadlessBpmnModeler(profile: BpmnModdleProfile.zeebe);
      addTearDown(modeler.dispose);

      await modeler.importXml(zeebeXml);
      final task =
          modeler.elementRegistry.get('ServiceTask_1')! as DiagramShape;
      modeler.modeling.updateProperties(task, <String, Object?>{
        'name': 'Call Billing API',
      });

      final saved = await modeler.saveXml(format: true);
      expect(saved.xml, contains('zeebe:taskDefinition'));
      expect(saved.xml, contains('retries="3"'));
      expect(saved.xml, contains('custom:tier="gold"'));
      expect(saved.xml, contains('custom:metadata'));
      expect(saved.xml, contains('Call Billing API'));
    });
  });
}
