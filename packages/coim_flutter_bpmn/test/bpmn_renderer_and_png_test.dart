import 'dart:io';

import 'package:coim_flutter_bpmn/bpmn.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const String _richBpmnXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
  xmlns:bioc="http://bpmn.io/schema/bpmn/biocolor/1.0"
  xmlns:color="http://www.omg.org/spec/BPMN/non-normative/color/1.0"
  id="Defs_Rich" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:collaboration id="Collab_1">
    <bpmn:participant id="Pool_1" name="Order Fulfillment" processRef="Proc_1" />
    <bpmn:participant id="Pool_Empty" name="External Partner" />
    <bpmn:messageFlow id="MsgFlow_1" name="Ack" sourceRef="Task_Service" targetRef="Pool_Empty" />
  </bpmn:collaboration>
  <bpmn:process id="Proc_1" isExecutable="true">
    <bpmn:laneSet id="LS_1">
      <bpmn:lane id="Lane_Sales" name="Sales">
        <bpmn:flowNodeRef>Start_Msg</bpmn:flowNodeRef>
        <bpmn:flowNodeRef>Task_User</bpmn:flowNodeRef>
        <bpmn:flowNodeRef>GW_XOR</bpmn:flowNodeRef>
        <bpmn:flowNodeRef>End_Done</bpmn:flowNodeRef>
      </bpmn:lane>
      <bpmn:lane id="Lane_Tech" name="Tech">
        <bpmn:flowNodeRef>Task_Service</bpmn:flowNodeRef>
        <bpmn:flowNodeRef>Boundary_Timer</bpmn:flowNodeRef>
        <bpmn:flowNodeRef>End_Timeout</bpmn:flowNodeRef>
      </bpmn:lane>
    </bpmn:laneSet>
    <bpmn:startEvent id="Start_Msg" name="Order Received">
      <bpmn:outgoing>F1</bpmn:outgoing>
      <bpmn:messageEventDefinition id="MED_1" />
    </bpmn:startEvent>
    <bpmn:userTask id="Task_User" name="Approve Order">
      <bpmn:incoming>F1</bpmn:incoming>
      <bpmn:outgoing>F2</bpmn:outgoing>
    </bpmn:userTask>
    <bpmn:exclusiveGateway id="GW_XOR" name="OK?" default="F4">
      <bpmn:incoming>F2</bpmn:incoming>
      <bpmn:outgoing>F3</bpmn:outgoing>
      <bpmn:outgoing>F4</bpmn:outgoing>
    </bpmn:exclusiveGateway>
    <bpmn:serviceTask id="Task_Service" name="Charge Card">
      <bpmn:incoming>F3</bpmn:incoming>
      <bpmn:outgoing>F5</bpmn:outgoing>
      <bpmn:multiInstanceLoopCharacteristics isSequential="true" />
    </bpmn:serviceTask>
    <bpmn:boundaryEvent id="Boundary_Timer" cancelActivity="false" attachedToRef="Task_Service">
      <bpmn:outgoing>F6</bpmn:outgoing>
      <bpmn:timerEventDefinition id="TED_1" />
    </bpmn:boundaryEvent>
    <bpmn:endEvent id="End_Done" name="Fulfilled">
      <bpmn:incoming>F4</bpmn:incoming>
      <bpmn:incoming>F5</bpmn:incoming>
      <bpmn:terminateEventDefinition id="Term_1" />
    </bpmn:endEvent>
    <bpmn:endEvent id="End_Timeout" name="Alerted">
      <bpmn:incoming>F6</bpmn:incoming>
    </bpmn:endEvent>
    <bpmn:dataObjectReference id="Data_Order" name="OrderJSON" />
    <bpmn:textAnnotation id="Note_1"><bpmn:text>SLA 5m</bpmn:text></bpmn:textAnnotation>
    <bpmn:association id="Assoc_1" sourceRef="Task_User" targetRef="Note_1" />
    <bpmn:sequenceFlow id="F1" sourceRef="Start_Msg" targetRef="Task_User" />
    <bpmn:sequenceFlow id="F2" sourceRef="Task_User" targetRef="GW_XOR" />
    <bpmn:sequenceFlow id="F3" name="Yes" sourceRef="GW_XOR" targetRef="Task_Service" />
    <bpmn:sequenceFlow id="F4" name="Skip" sourceRef="GW_XOR" targetRef="End_Done" />
    <bpmn:sequenceFlow id="F5" sourceRef="Task_Service" targetRef="End_Done" />
    <bpmn:sequenceFlow id="F6" sourceRef="Boundary_Timer" targetRef="End_Timeout" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="D1">
    <bpmndi:BPMNPlane id="P1" bpmnElement="Collab_1">
      <bpmndi:BPMNShape id="Pool_1_di" bpmnElement="Pool_1" isHorizontal="true">
        <dc:Bounds x="20" y="20" width="760" height="300" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Lane_Sales_di" bpmnElement="Lane_Sales" isHorizontal="true">
        <dc:Bounds x="50" y="20" width="730" height="150" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Lane_Tech_di" bpmnElement="Lane_Tech" isHorizontal="true">
        <dc:Bounds x="50" y="170" width="730" height="150" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Pool_Empty_di" bpmnElement="Pool_Empty" isHorizontal="true">
        <dc:Bounds x="20" y="350" width="760" height="60" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Start_Msg_di" bpmnElement="Start_Msg">
        <dc:Bounds x="100" y="72" width="36" height="36" />
        <bpmndi:BPMNLabel><dc:Bounds x="85" y="114" width="66" height="24" /></bpmndi:BPMNLabel>
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Task_User_di" bpmnElement="Task_User" bioc:fill="#dbeafe" bioc:stroke="#1d4ed8" color:background-color="#dbeafe" color:border-color="#1d4ed8">
        <dc:Bounds x="190" y="50" width="100" height="80" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="GW_XOR_di" bpmnElement="GW_XOR" isMarkerVisible="true">
        <dc:Bounds x="345" y="65" width="50" height="50" />
        <bpmndi:BPMNLabel><dc:Bounds x="355" y="42" width="30" height="14" /></bpmndi:BPMNLabel>
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Task_Service_di" bpmnElement="Task_Service" color:background-color="#fef3c7" color:border-color="#b45309">
        <dc:Bounds x="320" y="200" width="100" height="80" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Boundary_Timer_di" bpmnElement="Boundary_Timer">
        <dc:Bounds x="380" y="262" width="36" height="36" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="End_Done_di" bpmnElement="End_Done">
        <dc:Bounds x="660" y="72" width="36" height="36" />
        <bpmndi:BPMNLabel><dc:Bounds x="655" y="114" width="46" height="16" /></bpmndi:BPMNLabel>
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="End_Timeout_di" bpmnElement="End_Timeout">
        <dc:Bounds x="520" y="262" width="36" height="36" />
        <bpmndi:BPMNLabel><dc:Bounds x="515" y="302" width="46" height="16" /></bpmndi:BPMNLabel>
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Data_Order_di" bpmnElement="Data_Order">
        <dc:Bounds x="190" y="215" width="36" height="50" />
        <bpmndi:BPMNLabel><dc:Bounds x="175" y="270" width="66" height="16" /></bpmndi:BPMNLabel>
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Note_1_di" bpmnElement="Note_1">
        <dc:Bounds x="500" y="36" width="90" height="36" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="F1_di" bpmnElement="F1"><di:waypoint x="136" y="90" /><di:waypoint x="190" y="90" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="F2_di" bpmnElement="F2"><di:waypoint x="290" y="90" /><di:waypoint x="345" y="90" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="F3_di" bpmnElement="F3"><di:waypoint x="370" y="115" /><di:waypoint x="370" y="200" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="F4_di" bpmnElement="F4"><di:waypoint x="395" y="90" /><di:waypoint x="660" y="90" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="F5_di" bpmnElement="F5"><di:waypoint x="420" y="240" /><di:waypoint x="678" y="240" /><di:waypoint x="678" y="108" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="F6_di" bpmnElement="F6"><di:waypoint x="416" y="280" /><di:waypoint x="520" y="280" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="Assoc_1_di" bpmnElement="Assoc_1"><di:waypoint x="290" y="70" /><di:waypoint x="500" y="54" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="MsgFlow_1_di" bpmnElement="MsgFlow_1"><di:waypoint x="350" y="280" /><di:waypoint x="350" y="350" /></bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';

void main() {
  group('BpmnPathMap & BpmnPngExporter', () {
    test(
      'svgPathToFlutterPath converts all BpmnPathMap definitions cleanly',
      () {
        const map = BpmnPathMap();
        for (final key in BpmnPathMap.paths.keys) {
          final d = map.getScaledPath(
            key,
            containerWidth: 100,
            containerHeight: 80,
            posMx: 0.3,
            posMy: 0.3,
          );
          final path = svgPathToFlutterPath(d);
          expect(path.computeMetrics().isNotEmpty, isTrue, reason: key);
        }
      },
    );

    testWidgets('exports valid PNG bytes and matches golden visual baseline', (
      tester,
    ) async {
      final ctrl = CoimBpmnController();
      ctrl.importXmlSync(_richBpmnXml);

      final pngBytes = await tester.runAsync(() => ctrl.exportPng());
      expect(pngBytes, isNotNull);
      expect(pngBytes!.length, greaterThan(1000));
      expect(pngBytes.sublist(0, 8), <int>[
        0x89,
        0x50,
        0x4E,
        0x47,
        0x0D,
        0x0A,
        0x1A,
        0x0A,
      ]);

      tester.view.physicalSize = const Size(860, 460);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(
            body: RepaintBoundary(
              key: const ValueKey<String>('golden_canvas'),
              child: CoimBpmnViewer.xml(
                _richBpmnXml,
                showMinimap: false,
                showZoomControls: false,
                showSearch: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await expectLater(
        find.byKey(const ValueKey<String>('golden_canvas')),
        matchesGoldenFile('goldens/rich_bpmn_diagram.png'),
      );

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(
            body: RepaintBoundary(
              key: const ValueKey<String>('golden_canvas_dark'),
              child: CoimBpmnViewer.xml(
                _richBpmnXml,
                theme: BpmnThemeData.dark(),
                showMinimap: false,
                showZoomControls: false,
                showSearch: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await expectLater(
        find.byKey(const ValueKey<String>('golden_canvas_dark')),
        matchesGoldenFile('goldens/rich_bpmn_diagram_dark.png'),
      );

      ctrl.dispose();
    });

    testWidgets(
      'renders all 6 rendering corpus fixtures to PNG in Light/Dark/HiDPI, updateTheme, markers & LOD',
      (tester) async {
        final repoRoot = Directory.current.path.endsWith('bpmn_flutter')
            ? Directory.current.parent.parent.path
            : Directory.current.path;
        final renderDir = Directory(
          '$repoRoot/tools/differential/fixtures/rendering',
        );
        final fixtures = <(String, String)>[
          for (final f
              in renderDir
                  .listSync()
                  .whereType<File>()
                  .where((f) => f.path.endsWith('.bpmn'))
                  .toList()
                ..sort((a, b) => a.path.compareTo(b.path)))
            (
              f.uri.pathSegments.last.replaceAll('.bpmn', ''),
              f.readAsStringSync(),
            ),
          (
            '06_upstream_complex',
            File(
              File('$repoRoot/packages/bpmn_modeler/test/fixtures/importer/complex.bpmn')
                      .existsSync()
                  ? '$repoRoot/packages/bpmn_modeler/test/fixtures/importer/complex.bpmn'
                  : '$repoRoot/.upstream/bpmn-js/test/fixtures/bpmn/complex.bpmn',
            ).readAsStringSync(),
          ),
        ];

        final outDirPath = Platform.environment['BPMN_RENDER_OUT_DIR'];
        if (outDirPath != null && outDirPath.isNotEmpty) {
          Directory(outDirPath).createSync(recursive: true);
        }

        for (final (name, xml) in fixtures) {
          final ctrl = CoimBpmnController();
          ctrl.importXmlSync(xml);

          final png1x = await tester.runAsync(
            () => ctrl.exportPng(
              options: const BpmnPngExportOptions(pixelRatio: 1.0),
            ),
          );
          final png2x = await tester.runAsync(
            () => ctrl.exportPng(
              options: const BpmnPngExportOptions(pixelRatio: 2.0),
            ),
          );
          final pngDark = await tester.runAsync(
            () => ctrl.exportPng(
              options: BpmnPngExportOptions(
                pixelRatio: 1.5,
                theme: BpmnThemeData.dark(),
              ),
            ),
          );

          expect(png1x, isNotNull, reason: name);
          expect(png2x, isNotNull, reason: name);
          expect(pngDark, isNotNull, reason: name);
          expect(png1x!.sublist(0, 8), <int>[
            0x89,
            0x50,
            0x4E,
            0x47,
            0x0D,
            0x0A,
            0x1A,
            0x0A,
          ]);
          expect(
            png2x!.length,
            greaterThan(png1x.length),
            reason: '$name HiDPI',
          );
          expect(pngDark, isNot(equals(png1x)), reason: '$name dark != light');

          if (outDirPath != null && outDirPath.isNotEmpty) {
            File('$outDirPath/${name}_flutter.png').writeAsBytesSync(png2x);
            if (name == '01_all_events') {
              File('$outDirPath/${name}_flutter_dark.png')
                  .writeAsBytesSync(pngDark!);
            }
          }
          ctrl.dispose();
        }

        // Dynamic controller.updateTheme switches PNG output
        final ctrl = CoimBpmnController();
        ctrl.importXmlSync(_richBpmnXml);
        final lightBefore = await tester.runAsync(() => ctrl.exportPng());
        ctrl.updateTheme(BpmnThemeData.dark());
        final darkAfter = await tester.runAsync(() => ctrl.exportPng());
        expect(darkAfter, isNot(equals(lightBefore)));

        // Runtime status marker affects PNG export when includeMarkers=true
        final unmarked = await tester.runAsync(() => ctrl.exportPng());
        ctrl.markElement('Task_User', status: BpmnElementStatus.error);
        final marked = await tester.runAsync(() => ctrl.exportPng());
        expect(marked, isNot(equals(unmarked)));

        // LOD zoom tiers (overview, normal, detailed) paint cleanly without error
        final viewerCtrl = CoimBpmnViewerController();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CoimBpmnViewer.xml(_richBpmnXml, controller: viewerCtrl),
            ),
          ),
        );
        await tester.pumpAndSettle();
        for (final z in const <double>[0.25, 1.0, 2.2]) {
          viewerCtrl.viewport.zoomAt(z, const Offset(300, 200));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }

        viewerCtrl.dispose();
        ctrl.dispose();
      },
    );

    testWidgets(
      'BpmnSymbolIcon renders crisp symbols across all BPMN types and event definitions',
      (tester) async {
        const types = <String>[
          'bpmn:StartEvent',
          'bpmn:IntermediateCatchEvent',
          'bpmn:IntermediateThrowEvent',
          'bpmn:EndEvent',
          'bpmn:BoundaryEvent',
          'bpmn:Task',
          'bpmn:UserTask',
          'bpmn:ServiceTask',
          'bpmn:SendTask',
          'bpmn:ReceiveTask',
          'bpmn:ScriptTask',
          'bpmn:BusinessRuleTask',
          'bpmn:ManualTask',
          'bpmn:CallActivity',
          'bpmn:SubProcess',
          'bpmn:Transaction',
          'bpmn:ExclusiveGateway',
          'bpmn:ParallelGateway',
          'bpmn:InclusiveGateway',
          'bpmn:ComplexGateway',
          'bpmn:EventBasedGateway',
          'bpmn:Participant',
          'bpmn:Lane',
          'bpmn:DataObjectReference',
          'bpmn:DataInput',
          'bpmn:DataOutput',
          'bpmn:DataStoreReference',
          'bpmn:Group',
          'bpmn:TextAnnotation',
        ];
        const defs = <String?>[
          null,
          'bpmn:MessageEventDefinition',
          'bpmn:TimerEventDefinition',
          'bpmn:SignalEventDefinition',
          'bpmn:ErrorEventDefinition',
          'bpmn:EscalationEventDefinition',
          'bpmn:ConditionalEventDefinition',
          'bpmn:LinkEventDefinition',
          'bpmn:CancelEventDefinition',
          'bpmn:TerminateEventDefinition',
        ];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Wrap(
                children: <Widget>[
                  for (final t in types) BpmnSymbolIcon(type: t, size: 24),
                  for (final d in defs)
                    BpmnSymbolIcon(
                      type: 'bpmn:IntermediateCatchEvent',
                      eventDefinitionType: d,
                      size: 24,
                    ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
