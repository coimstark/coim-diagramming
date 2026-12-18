import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart';

void main() {
  group('BpmnPathMap & BpmnSvgExporter', () {
    test('parseSvgPath parses every built-in PathMap definition cleanly', () {
      const pathMap = BpmnPathMap();
      expect(BpmnPathMap.paths.length, greaterThanOrEqualTo(35));

      for (final entry in BpmnPathMap.paths.entries) {
        final scaled = pathMap.getScaledPath(
          entry.key,
          xScaleFactor: 1.0,
          yScaleFactor: 1.0,
          containerWidth: 100,
          containerHeight: 80,
          posMx: 0.2,
          posMy: 0.2,
        );
        expect(
          scaled,
          isNotEmpty,
          reason: 'Empty scaled path for ${entry.key}',
        );
        final cmds = parseSvgPath(scaled);
        expect(cmds, isNotEmpty, reason: 'Zero commands for ${entry.key}');
        expect(cmds.first.kind, SvgPathCommandKind.moveTo);
      }
    });

    test('exports valid standalone SVG 1.1 across rich BPMN symbols, markers, and colors', () async {
      const richXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
  xmlns:bioc="http://bpmn.io/schema/bpmn/biocolor/1.0"
  xmlns:color="http://www.omg.org/spec/BPMN/non-normative/color/1.0"
  id="Defs_SVG" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:collaboration id="Collab_1">
    <bpmn:participant id="Pool_1" name="Operations" processRef="Proc_1" />
  </bpmn:collaboration>
  <bpmn:process id="Proc_1" isExecutable="true">
    <bpmn:laneSet id="LS_1">
      <bpmn:lane id="Lane_1" name="Team">
        <bpmn:flowNodeRef>Start_Msg</bpmn:flowNodeRef>
        <bpmn:flowNodeRef>User_MI</bpmn:flowNodeRef>
        <bpmn:flowNodeRef>GW_XOR</bpmn:flowNodeRef>
        <bpmn:flowNodeRef>End_Term</bpmn:flowNodeRef>
      </bpmn:lane>
    </bpmn:laneSet>
    <bpmn:startEvent id="Start_Msg" name="Arrive">
      <bpmn:outgoing>F1</bpmn:outgoing>
      <bpmn:messageEventDefinition id="M1" />
    </bpmn:startEvent>
    <bpmn:userTask id="User_MI" name="Review Items">
      <bpmn:incoming>F1</bpmn:incoming>
      <bpmn:outgoing>F2</bpmn:outgoing>
      <bpmn:multiInstanceLoopCharacteristics isSequential="true" />
    </bpmn:userTask>
    <bpmn:exclusiveGateway id="GW_XOR" name="OK?">
      <bpmn:incoming>F2</bpmn:incoming>
      <bpmn:outgoing>F3</bpmn:outgoing>
    </bpmn:exclusiveGateway>
    <bpmn:endEvent id="End_Term" name="Finish">
      <bpmn:incoming>F3</bpmn:incoming>
      <bpmn:terminateEventDefinition id="T1" />
    </bpmn:endEvent>
    <bpmn:dataObjectReference id="DataRef_1" name="Payload" />
    <bpmn:textAnnotation id="Note_1"><bpmn:text>Audit required</bpmn:text></bpmn:textAnnotation>
    <bpmn:association id="Assoc_1" sourceRef="User_MI" targetRef="Note_1" />
    <bpmn:sequenceFlow id="F1" sourceRef="Start_Msg" targetRef="User_MI" />
    <bpmn:sequenceFlow id="F2" sourceRef="User_MI" targetRef="GW_XOR" />
    <bpmn:sequenceFlow id="F3" name="Yes" sourceRef="GW_XOR" targetRef="End_Term" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="D1">
    <bpmndi:BPMNPlane id="P1" bpmnElement="Collab_1">
      <bpmndi:BPMNShape id="Pool_1_di" bpmnElement="Pool_1" isHorizontal="true">
        <dc:Bounds x="40" y="40" width="760" height="300" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Lane_1_di" bpmnElement="Lane_1" isHorizontal="true">
        <dc:Bounds x="70" y="40" width="730" height="300" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Start_Msg_di" bpmnElement="Start_Msg">
        <dc:Bounds x="110" y="132" width="36" height="36" />
        <bpmndi:BPMNLabel><dc:Bounds x="112" y="175" width="32" height="14" /></bpmndi:BPMNLabel>
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="User_MI_di" bpmnElement="User_MI" bioc:fill="#e3f2fd" bioc:stroke="#1565c0" color:background-color="#e3f2fd" color:border-color="#1565c0">
        <dc:Bounds x="200" y="110" width="100" height="80" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="GW_XOR_di" bpmnElement="GW_XOR">
        <dc:Bounds x="360" y="125" width="50" height="50" />
        <bpmndi:BPMNLabel><dc:Bounds x="373" y="182" width="24" height="14" /></bpmndi:BPMNLabel>
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="End_Term_di" bpmnElement="End_Term">
        <dc:Bounds x="480" y="132" width="36" height="36" />
        <bpmndi:BPMNLabel><dc:Bounds x="483" y="175" width="30" height="14" /></bpmndi:BPMNLabel>
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="DataRef_1_di" bpmnElement="DataRef_1">
        <dc:Bounds x="232" y="230" width="36" height="50" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Note_1_di" bpmnElement="Note_1">
        <dc:Bounds x="350" y="230" width="120" height="40" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="F1_di" bpmnElement="F1"><di:waypoint x="146" y="150" /><di:waypoint x="200" y="150" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="F2_di" bpmnElement="F2"><di:waypoint x="300" y="150" /><di:waypoint x="360" y="150" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="F3_di" bpmnElement="F3">
        <di:waypoint x="410" y="150" /><di:waypoint x="480" y="150" />
        <bpmndi:BPMNLabel><dc:Bounds x="435" y="130" width="20" height="14" /></bpmndi:BPMNLabel>
      </bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="Assoc_1_di" bpmnElement="Assoc_1"><di:waypoint x="250" y="190" /><di:waypoint x="350" y="250" /></bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';

      final modeler = HeadlessBpmnModeler();
      await modeler.importXml(richXml);

      const exporter = BpmnSvgExporter();
      final svg = exporter.export(
        modeler,
        options: const BpmnSvgExportOptions(backgroundColor: '#fafafa'),
      );

      final doc = XmlDocument.parse(svg);
      final root = doc.rootElement;
      expect(root.name.local, 'svg');
      expect(root.getAttribute('viewBox'), isNotNull);
      expect(root.findAllElements('defs'), isNotEmpty);

      final elementGroups = root
          .findAllElements('*')
          .where((e) => e.getAttribute('data-element-id') != null)
          .map((e) => e.getAttribute('data-element-id')!)
          .toSet();
      expect(
        elementGroups,
        containsAll(<String>[
          'Pool_1',
          'Lane_1',
          'Start_Msg',
          'User_MI',
          'GW_XOR',
          'End_Term',
          'DataRef_1',
          'Note_1',
          'F1',
          'F2',
          'F3',
          'Assoc_1',
        ]),
      );

      expect(svg, contains('#e3f2fd'));
      expect(svg, contains('#1565c0'));
      expect(svg, contains('#fafafa'));
      expect(svg, contains('Review Items'));
      expect(svg, contains('Operations'));
      modeler.dispose();
    });

    test('parseSvgPath handles compact SVG arc flags and adjacent decimals cleanly', () {
      final cmds = parseSvgPath(
        'M 0,0 a 3,3 0 013,3 a 3 3 0 10-3 3 A 4 4 0 11.5.5',
      );
      expect(cmds.length, 4);
      expect(cmds[1].kind, SvgPathCommandKind.arcTo);
      expect(cmds[1].largeArc, isFalse);
      expect(cmds[1].sweep, isTrue);
      expect(cmds[1].x, closeTo(3, 1e-6));
      expect(cmds[1].y, closeTo(3, 1e-6));

      expect(cmds[2].largeArc, isTrue);
      expect(cmds[2].sweep, isFalse);
      expect(cmds[2].x, closeTo(0, 1e-6));
      expect(cmds[2].y, closeTo(6, 1e-6));

      expect(cmds[3].largeArc, isTrue);
      expect(cmds[3].sweep, isTrue);
      expect(cmds[3].x, closeTo(0.5, 1e-6));
      expect(cmds[3].y, closeTo(0.5, 1e-6));
    });

    test('sanitizes malicious colors/strings and prevents literal PathMap placeholders', () async {
      const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:color="http://www.omg.org/spec/BPMN/non-normative/color/1.0"
  id="Defs_Sec" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="P_1" isExecutable="true">
    <bpmn:sendTask id="Send_1" name="Send &lt;Order&gt;&#10;Now" />
    <bpmn:receiveTask id="Recv_1" name="Recv &amp; Ack" instantiate="true" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="D1">
    <bpmndi:BPMNPlane id="Pl1" bpmnElement="P_1">
      <bpmndi:BPMNShape id="Send_1_di" bpmnElement="Send_1"
        color:background-color="&quot; onload=&quot;alert(1)"
        color:border-color="javascript:alert(1)">
        <dc:Bounds x="100" y="100" width="100" height="80" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Recv_1_di" bpmnElement="Recv_1">
        <dc:Bounds x="260" y="100" width="100" height="80" />
      </bpmndi:BPMNShape>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';
      final modeler = HeadlessBpmnModeler();
      await modeler.importXml(xml);
      final svg = const BpmnSvgExporter().export(
        modeler,
        options: const BpmnSvgExportOptions(backgroundColor: 'url(evil)'),
      );
      modeler.dispose();

      final doc = XmlDocument.parse(svg);
      expect(doc.rootElement.name.local, 'svg');
      expect(svg, isNot(contains('{e.')));
      expect(svg, isNot(contains('onload=')));
      expect(svg, isNot(contains('javascript:')));
      expect(svg, isNot(contains('url(evil)')));
      expect(svg, contains('<tspan'));

      for (final p in doc.rootElement.findAllElements('path')) {
        final d = p.getAttribute('d');
        if (d != null && d.isNotEmpty) {
          expect(() => parseSvgPath(d), returnsNormally);
        }
      }
    });

    test('renders full BPMN symbols, 12-tick timer, 2 service gears, multi-markers, '
        'colored Both associations, collapsed pools, data arrows & MessageFlow envelopes', () async {
      const fullXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
  xmlns:color="http://www.omg.org/spec/BPMN/non-normative/color/1.0"
  id="Defs_Full" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:message id="Msg_1" name="OrderMsg" />
  <bpmn:collaboration id="Collab_1">
    <bpmn:participant id="Pool_Exp" name="Active Pool" processRef="Proc_1">
      <bpmn:participantMultiplicity minimum="1" maximum="3" />
    </bpmn:participant>
    <bpmn:participant id="Pool_Col" name="Collapsed Partner" />
    <bpmn:messageFlow id="MF_1" sourceRef="Svc_1" targetRef="Pool_Col" messageRef="Msg_1" />
  </bpmn:collaboration>
  <bpmn:process id="Proc_1" isExecutable="true">
    <bpmn:ioSpecification id="IO_1">
      <bpmn:dataInput id="DI_1" isCollection="true" />
      <bpmn:dataOutput id="DO_1" />
      <bpmn:inputSet /><bpmn:outputSet />
    </bpmn:ioSpecification>
    <bpmn:startEvent id="Start_Timer"><bpmn:timerEventDefinition id="TD_1" /></bpmn:startEvent>
    <bpmn:intermediateCatchEvent id="Catch_Multi" parallelMultiple="true">
      <bpmn:messageEventDefinition id="MD_1" />
      <bpmn:signalEventDefinition id="SD_1" />
    </bpmn:intermediateCatchEvent>
    <bpmn:serviceTask id="Svc_1" name="Run" isForCompensation="true">
      <bpmn:standardLoopCharacteristics />
    </bpmn:serviceTask>
    <bpmn:callActivity id="Call_1" name="Invoke" />
    <bpmn:eventBasedGateway id="EBG_Par" eventGatewayType="Parallel" instantiate="true" />
    <bpmn:textAnnotation id="Ann_1"><bpmn:text>Line one&#10;Line two</bpmn:text></bpmn:textAnnotation>
    <bpmn:association id="Assoc_Both" associationDirection="Both" sourceRef="Svc_1" targetRef="Ann_1" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="D1">
    <bpmndi:BPMNPlane id="P1" bpmnElement="Collab_1">
      <bpmndi:BPMNShape id="Pool_Exp_di" bpmnElement="Pool_Exp" isHorizontal="true">
        <dc:Bounds x="40" y="40" width="760" height="240" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Pool_Col_di" bpmnElement="Pool_Col" isHorizontal="true">
        <dc:Bounds x="40" y="320" width="760" height="60" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Start_Timer_di" bpmnElement="Start_Timer">
        <dc:Bounds x="90" y="130" width="36" height="36" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Catch_Multi_di" bpmnElement="Catch_Multi">
        <dc:Bounds x="160" y="130" width="36" height="36" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Svc_1_di" bpmnElement="Svc_1">
        <dc:Bounds x="240" y="108" width="100" height="80" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Call_1_di" bpmnElement="Call_1">
        <dc:Bounds x="380" y="108" width="100" height="80" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="EBG_Par_di" bpmnElement="EBG_Par">
        <dc:Bounds x="520" y="123" width="50" height="50" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="DI_1_di" bpmnElement="DI_1">
        <dc:Bounds x="610" y="120" width="36" height="50" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="DO_1_di" bpmnElement="DO_1">
        <dc:Bounds x="670" y="120" width="36" height="50" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Ann_1_di" bpmnElement="Ann_1">
        <dc:Bounds x="240" y="210" width="120" height="45" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="Assoc_Both_di" bpmnElement="Assoc_Both" color:border-color="#e53935">
        <di:waypoint x="290" y="188" /><di:waypoint x="290" y="210" />
      </bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="MF_1_di" bpmnElement="MF_1" messageVisibleKind="initiating">
        <di:waypoint x="290" y="188" /><di:waypoint x="290" y="320" />
      </bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';
      final modeler = HeadlessBpmnModeler();
      await modeler.importXml(fullXml);
      final svg = const BpmnSvgExporter().export(modeler);
      modeler.dispose();

      final doc = XmlDocument.parse(svg);
      final timerGroup = doc.rootElement
          .findAllElements('g')
          .firstWhere(
            (e) => e.getAttribute('data-element-id') == 'Start_Timer',
          );
      // Outer circle + inner circle + wh path + 12 rotated ticks = 13 paths
      expect(timerGroup.findElements('path').length, 13);

      final svcGroup = doc.rootElement
          .findAllElements('g')
          .firstWhere((e) => e.getAttribute('data-element-id') == 'Svc_1');
      // 2 gear masking circles + 2 gear paths + 2 non-overlapping bottom markers
      expect(svcGroup.findElements('circle').length, 2);
      expect(svcGroup.findElements('path').length, greaterThanOrEqualTo(4));

      // Colored Both association uses distinct red marker-start & marker-end
      expect(svg, contains('association-start-1'));
      expect(svg, contains('association-end-1'));
      expect(svg, contains('#e53935'));
      // MessageFlow envelope midpoint marker
      expect(svg, contains('data-element-id="MF_1_msg"'));
      // Multiline annotation tspan
      expect(svg, contains('Line one'));
      expect(svg, contains('Line two'));
    });
  });
}
