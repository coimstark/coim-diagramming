import 'dart:io';
import 'dart:math' as math;

import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

String _generateSyntheticBpmnXml(
  int nodeCount, {
  bool withDi = true,
  bool mutatedVariant = false,
}) {
  final buf = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln(
      '<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL" '
      'xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI" '
      'xmlns:dc="http://www.omg.org/spec/DD/20100524/DC" '
      'xmlns:di="http://www.omg.org/spec/DD/20100524/DI" '
      'id="Defs_Bench" targetNamespace="http://bpmn.io/schema/bpmn">',
    )
    ..writeln('  <bpmn:process id="Proc_Bench" isExecutable="true">');

  final shapesBuf = StringBuffer();
  final edgesBuf = StringBuffer();
  final flowsBuf = StringBuffer();

  for (var i = 0; i < nodeCount; i++) {
    final id = 'N_$i';
    final col = i % 25;
    final row = i ~/ 25;
    final x = 80.0 + col * 160.0;
    final y = 80.0 + row * 140.0 + (mutatedVariant && i == 1 ? 24.0 : 0.0);
    final tag = i == 0
        ? 'startEvent'
        : (i == nodeCount - 1 ? 'endEvent' : 'userTask');
    final w = (i == 0 || i == nodeCount - 1) ? 36.0 : 100.0;
    final h = (i == 0 || i == nodeCount - 1) ? 36.0 : 80.0;
    final name = mutatedVariant && i == 1 ? 'Step $i Modified' : 'Step $i';

    buf.writeln('    <bpmn:$tag id="$id" name="$name">');
    if (i > 0) buf.writeln('      <bpmn:incoming>F_${i - 1}</bpmn:incoming>');
    if (i < nodeCount - 1) {
      buf.writeln('      <bpmn:outgoing>F_$i</bpmn:outgoing>');
    }
    buf.writeln('    </bpmn:$tag>');

    if (withDi) {
      shapesBuf.writeln(
        '      <bpmndi:BPMNShape id="${id}_di" bpmnElement="$id">'
        '<dc:Bounds x="$x" y="$y" width="$w" height="$h" />'
        '</bpmndi:BPMNShape>',
      );
    }

    if (i < nodeCount - 1) {
      final targetId = 'N_${i + 1}';
      flowsBuf.writeln(
        '    <bpmn:sequenceFlow id="F_$i" sourceRef="$id" targetRef="$targetId" />',
      );
      if (withDi) {
        final tx = 80.0 + ((i + 1) % 25) * 160.0;
        final ty = 80.0 + ((i + 1) ~/ 25) * 140.0;
        edgesBuf.writeln(
          '      <bpmndi:BPMNEdge id="F_${i}_di" bpmnElement="F_$i">'
          '<di:waypoint x="${x + w / 2}" y="${y + h / 2}" />'
          '<di:waypoint x="$tx" y="${ty + 20}" />'
          '</bpmndi:BPMNEdge>',
        );
      }
    }
  }

  if (mutatedVariant) {
    buf.writeln('    <bpmn:task id="N_Extra" name="Extra Task" />');
    if (withDi) {
      shapesBuf.writeln(
        '      <bpmndi:BPMNShape id="N_Extra_di" bpmnElement="N_Extra">'
        '<dc:Bounds x="80" y="0" width="100" height="80" />'
        '</bpmndi:BPMNShape>',
      );
    }
  }

  buf
    ..write(flowsBuf.toString())
    ..writeln('  </bpmn:process>');

  if (withDi) {
    buf
      ..writeln('  <bpmndi:BPMNDiagram id="Diag_Bench">')
      ..writeln('    <bpmndi:BPMNPlane id="Plane_Bench" bpmnElement="Proc_Bench">')
      ..write(shapesBuf.toString())
      ..write(edgesBuf.toString())
      ..writeln('    </bpmndi:BPMNPlane>')
      ..writeln('  </bpmndi:BPMNDiagram>');
  }
  buf.writeln('</bpmn:definitions>');
  return buf.toString();
}

double _measureMeanMs(int iterations, void Function() fn) {
  fn();
  final sw = Stopwatch()..start();
  for (var i = 0; i < iterations; i++) {
    fn();
  }
  sw.stop();
  return sw.elapsedMicroseconds / 1000.0 / iterations;
}

({double p50Us, double p95Us, double p99Us}) _measureSampledUs(
  int iterations,
  void Function(int index) fn,
) {
  // Warmup
  for (var i = 0; i < math.min(5, iterations); i++) {
    fn(i);
  }
  final samples = List<int>.filled(iterations, 0);
  final sw = Stopwatch();
  for (var i = 0; i < iterations; i++) {
    sw
      ..reset()
      ..start();
    fn(i);
    sw.stop();
    samples[i] = sw.elapsedMicroseconds;
  }
  samples.sort();
  double pct(double p) {
    final idx = ((samples.length - 1) * p).round().clamp(0, samples.length - 1);
    return samples[idx].toDouble();
  }

  return (p50Us: pct(0.50), p95Us: pct(0.95), p99Us: pct(0.99));
}

void main() {
  stdout.writeln('# bpmn-dart Pure-Dart Scale Benchmark Results\n');
  stdout.writeln(
    'Platform: ${Platform.operatingSystem} (${Platform.operatingSystemVersion})',
  );
  stdout.writeln('Dart: ${Platform.version}\n');

  final moddle = BpmnModdle();
  final linter = BpmnLinter();
  const differ = BpmnDiffer();
  const svgExporter = BpmnSvgExporter();
  const autoLayout = BpmnAutoLayout();

  // Warmup JIT/AOT caches
  final warmupXml = _generateSyntheticBpmnXml(25);
  final warmupModeler = HeadlessBpmnModeler()..importXmlSync(warmupXml);
  svgExporter.export(warmupModeler);
  linter.lint(warmupModeler.definitions!);
  differ.diff(warmupModeler.definitions!, warmupModeler.definitions!);
  warmupModeler.dispose();

  stdout.writeln('## 1. End-to-End Document & Engine Scaling (100 .. 10,000 Elements)\n');
  stdout.writeln(
    '| Nodes | Total Els | XML KB | Parse ms (MB/s) | Serialize ms (MB/s) | Import ms | Create ms (p50/p95) | Move ms (p50/p95) | Undo ms (p50/p95) | Redo ms (p50/p95) | Route us (p50/p95) | Spatial us (p50/p95/p99) | Sel 1/250 us | Diff ms | Lint ms | SVG ms | AutoLayout ms |',
  );
  stdout.writeln(
    '| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |',
  );

  for (final n in const <int>[50, 250, 500, 2500, 5000]) {
    final xml = _generateSyntheticBpmnXml(n);
    final mutatedXml = _generateSyntheticBpmnXml(n, mutatedVariant: true);
    final noDiXml = _generateSyntheticBpmnXml(n, withDi: false);
    final iters = n <= 250 ? 10 : (n <= 500 ? 5 : 3);
    final cmdIters = n <= 500 ? 100 : 40;
    final xmlMb = xml.length / (1024 * 1024);

    late BpmnDefinitions defs;
    final parseMs = _measureMeanMs(iters, () {
      defs = moddle.fromXmlSync(xml).rootElement as BpmnDefinitions;
    });
    final parseMbPerSec = parseMs > 0 ? xmlMb / (parseMs / 1000.0) : 0.0;

    final mutatedDefs =
        moddle.fromXmlSync(mutatedXml).rootElement as BpmnDefinitions;

    final serializeMs = _measureMeanMs(iters, () {
      moddle.toXmlSync(defs, format: false);
    });
    final serMbPerSec = serializeMs > 0 ? xmlMb / (serializeMs / 1000.0) : 0.0;

    final modeler = HeadlessBpmnModeler();
    final importMs = _measureMeanMs(iters, () {
      modeler.importXmlSync(xml);
    });

    final totalEls =
        modeler.elementRegistry.getAll().where((e) => !e.isRoot).length;

    // Modeling latency: create + updateProperties + moveElements + 100-cmd undo/redo
    final root = modeler.canvas.rootElement!;
    final createdShapes = <DiagramShape>[];
    final createStats = _measureSampledUs(cmdIters, (i) {
      final shape = modeler.elementFactory.createBpmnShape(type: 'bpmn:Task');
      final created = modeler.modeling.createShape(
        shape,
        DiagramPoint(80.0 + (i % 20) * 140.0, 20.0),
        root,
      );
      createdShapes.add(created);
    });

    final moveStats = _measureSampledUs(cmdIters, (i) {
      final target = createdShapes[i % createdShapes.length];
      modeler.modeling.moveElements(
        <DiagramElement>[target],
        const DiagramPoint(15, 10),
      );
    });

    final undoStats = _measureSampledUs(cmdIters, (_) => modeler.undo());
    final redoStats = _measureSampledUs(cmdIters, (_) => modeler.redo());
    // Revert benchmark mutations
    for (var i = 0; i < cmdIters * 2 + 10; i++) {
      if (modeler.commandStack.canUndo) modeler.undo();
    }

    final sampleConn = modeler.elementRegistry.get('F_0')! as DiagramConnection;
    final routeStats = _measureSampledUs(100, (_) {
      modeler.modeling.layoutConnection(sampleConn);
    });

    final spatial = SpatialIndex<DiagramElement>();
    for (final el in modeler.elementRegistry.getAll()) {
      if (!el.isRoot) spatial.insert(el, el.bounds);
    }
    final spatialStats = _measureSampledUs(200, (i) {
      final ox = (i % 10) * 120.0;
      spatial.queryRect(DiagramRect(ox, 40, 800, 600));
    });

    final targetSingle = modeler.elementRegistry.get('N_${n ~/ 2}')!;
    final sel1Stats = _measureSampledUs(100, (i) {
      modeler.selection.select(i.isEven ? targetSingle : sampleConn);
    });
    final bulkCount = math.min(250, n);
    final bulkTargets = <DiagramElement>[
      for (var i = 0; i < bulkCount; i++) modeler.elementRegistry.get('N_$i')!,
    ];
    final selBulkStats = _measureSampledUs(50, (i) {
      modeler.selection.select(i.isEven ? bulkTargets : const <DiagramElement>[]);
    });

    final diffMs = _measureMeanMs(iters, () {
      differ.diff(defs, mutatedDefs);
    });

    final lintMs = _measureMeanMs(iters, () {
      linter.lint(defs);
    });

    final svgMs = _measureMeanMs(iters, () {
      svgExporter.export(modeler);
    });

    final String autoLayoutStr;
    if (n <= 500) {
      final layoutMs = _measureMeanMs(n <= 250 ? 3 : 2, () {
        autoLayout.layoutXml(noDiXml, moddle: moddle);
      });
      autoLayoutStr = layoutMs.toStringAsFixed(2);
    } else {
      autoLayoutStr = '-';
    }

    stdout.writeln(
      '| $n | $totalEls | ${(xml.length / 1024).toStringAsFixed(1)} | '
      '${parseMs.toStringAsFixed(2)} (${parseMbPerSec.toStringAsFixed(1)}) | '
      '${serializeMs.toStringAsFixed(2)} (${serMbPerSec.toStringAsFixed(1)}) | '
      '${importMs.toStringAsFixed(2)} | '
      '${(createStats.p50Us / 1000).toStringAsFixed(3)}/${(createStats.p95Us / 1000).toStringAsFixed(3)} | '
      '${(moveStats.p50Us / 1000).toStringAsFixed(3)}/${(moveStats.p95Us / 1000).toStringAsFixed(3)} | '
      '${(undoStats.p50Us / 1000).toStringAsFixed(3)}/${(undoStats.p95Us / 1000).toStringAsFixed(3)} | '
      '${(redoStats.p50Us / 1000).toStringAsFixed(3)}/${(redoStats.p95Us / 1000).toStringAsFixed(3)} | '
      '${routeStats.p50Us.toStringAsFixed(1)}/${routeStats.p95Us.toStringAsFixed(1)} | '
      '${spatialStats.p50Us.toStringAsFixed(1)}/${spatialStats.p95Us.toStringAsFixed(1)}/${spatialStats.p99Us.toStringAsFixed(1)} | '
      '${sel1Stats.p50Us.toStringAsFixed(1)}/${selBulkStats.p50Us.toStringAsFixed(1)} | '
      '${diffMs.toStringAsFixed(2)} | ${lintMs.toStringAsFixed(2)} | '
      '${svgMs.toStringAsFixed(2)} | $autoLayoutStr |',
    );

    modeler.dispose();
  }

  // 10-cycle repeated import + dispose RSS stability check (~1,001 elements)
  final leakXml = _generateSyntheticBpmnXml(500);
  double rssMb() => ProcessInfo.currentRss / (1024 * 1024);
  final rssBefore = rssMb();
  late double rssMid;
  for (var cycle = 1; cycle <= 10; cycle++) {
    final m = HeadlessBpmnModeler()..importXmlSync(leakXml);
    m.dispose();
    if (cycle == 5) rssMid = rssMb();
  }
  final rssAfter = rssMb();

  stdout.writeln('## 2. Memory & Disposal Check (10x 1,001-element Import/Dispose Cycles)\n');
  stdout.writeln('- Current RSS before 10x cycle: ${rssBefore.toStringAsFixed(1)} MB');
  stdout.writeln('- Current RSS after 5 cycles: ${rssMid.toStringAsFixed(1)} MB');
  stdout.writeln('- Current RSS after 10 cycles: ${rssAfter.toStringAsFixed(1)} MB');
  stdout.writeln('- Peak process maxRss: ${(ProcessInfo.maxRss / (1024 * 1024)).toStringAsFixed(1)} MB');

  // 3. Realistic Complex Topology Benchmark (Multi-Pool, Nested Lanes, 3-level SubProcesses, Multiline Labels, Dense Flows, Extensions)
  final complexXml = _generateComplexTopologyXml();
  final complexMutatedXml = _generateComplexTopologyXml(mutatedVariant: true);
  final complexMb = complexXml.length / (1024 * 1024);

  late BpmnDefinitions complexDefs;
  final cParseMs = _measureMeanMs(5, () {
    complexDefs = moddle.fromXmlSync(complexXml).rootElement as BpmnDefinitions;
  });
  final cMutDefs =
      moddle.fromXmlSync(complexMutatedXml).rootElement as BpmnDefinitions;
  final cSerMs = _measureMeanMs(5, () {
    moddle.toXmlSync(complexDefs, format: false);
  });
  final cModeler = HeadlessBpmnModeler();
  final cImportMs = _measureMeanMs(5, () {
    cModeler.importXmlSync(complexXml);
  });
  final cTotalEls =
      cModeler.elementRegistry.getAll().where((e) => !e.isRoot).length;
  final cDiffMs = _measureMeanMs(5, () => differ.diff(complexDefs, cMutDefs));
  final cLintMs = _measureMeanMs(5, () => linter.lint(complexDefs));
  final cSvgMs = _measureMeanMs(5, () => svgExporter.export(cModeler));

  // Concurrent Token Simulation Stress (parallel/inclusive multi-branch)
  final simXml = _generateConcurrentSimulationXml();
  final simModeler = HeadlessBpmnModeler()..importXmlSync(simXml);
  final startEl = simModeler.elementRegistry.get('Start')!;
  final simSw = Stopwatch()..start();
  var simSteps = 0;
  for (var run = 0; run < 20; run++) {
    final sim = BpmnTokenSimulator(simModeler);
    sim.triggerStart(startEl);
    while (simSteps < 20000 && sim.step(ignorePause: true)) {
      simSteps++;
    }
    sim.reset();
  }
  simSw.stop();
  final simPerRunMs = simSw.elapsedMicroseconds / 1000.0 / 20.0;
  simModeler.dispose();

  // Repeated Document Switching (20 cycles) + 100-Command Editing Session Stability
  final rssSessionBefore = rssMb();
  for (var i = 0; i < 20; i++) {
    cModeler.importXmlSync(i.isEven ? complexXml : leakXml);
  }
  cModeler.importXmlSync(complexXml);
  final laneTarget = cModeler.elementRegistry.get('Lane_1a')! as DiagramContainer;
  final sessionShapes = <DiagramShape>[];
  final editSw = Stopwatch()..start();
  for (var i = 0; i < 50; i++) {
    final s = cModeler.elementFactory.createBpmnShape(type: 'bpmn:Task');
    final created = cModeler.modeling.createShape(
      s,
      DiagramPoint(120.0 + (i % 10) * 120.0, 80.0 + (i ~/ 10) * 35.0),
      laneTarget,
    );
    sessionShapes.add(created);
    cModeler.modeling.updateProperties(
      created,
      <String, Object?>{'name': 'Session Task $i'},
    );
  }
  for (var i = 0; i < 50; i++) {
    cModeler.undo();
  }
  for (var i = 0; i < 50; i++) {
    cModeler.redo();
  }
  editSw.stop();
  final rssSessionAfter = rssMb();
  cModeler.dispose();

  stdout.writeln('\n## 3. Realistic Complex Topology, Concurrent Simulation & Session Stability\n');
  stdout.writeln(
    '- Complex multi-pool + 3-level subprocess + multiline + extension payload (${(complexXml.length / 1024).toStringAsFixed(1)} KB, $cTotalEls els): '
    'Parse=${cParseMs.toStringAsFixed(2)} ms (${(complexMb / (cParseMs / 1000)).toStringAsFixed(1)} MB/s), '
    'Serialize=${cSerMs.toStringAsFixed(2)} ms, Import=${cImportMs.toStringAsFixed(2)} ms, '
    'Diff=${cDiffMs.toStringAsFixed(2)} ms, Lint=${cLintMs.toStringAsFixed(2)} ms, SVG=${cSvgMs.toStringAsFixed(2)} ms',
  );
  stdout.writeln(
    '- Concurrent Token Simulation (parallel/inclusive multi-branch + subprocess, 20 runs avg): '
    '${simPerRunMs.toStringAsFixed(3)} ms/run (${(simSteps / 20).toStringAsFixed(0)} steps/run)',
  );
  stdout.writeln(
    '- 20x Document Switch + 200-step Edit/Undo/Redo Session: '
    '${(editSw.elapsedMicroseconds / 1000.0).toStringAsFixed(2)} ms edit+undo+redo, '
    'RSS ${rssSessionBefore.toStringAsFixed(1)} MB -> ${rssSessionAfter.toStringAsFixed(1)} MB '
    '(peak ${(ProcessInfo.maxRss / (1024 * 1024)).toStringAsFixed(1)} MB)',
  );
}

String _generateComplexTopologyXml({bool mutatedVariant = false}) {
  final buf = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln(
      '<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL" '
      'xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI" '
      'xmlns:dc="http://www.omg.org/spec/DD/20100524/DC" '
      'xmlns:di="http://www.omg.org/spec/DD/20100524/DI" '
      'xmlns:camunda="http://camunda.org/schema/1.0/bpmn" '
      'id="Defs_ComplexBench" targetNamespace="http://bpmn.io/schema/bpmn">',
    )
    ..writeln('  <bpmn:collaboration id="Collab_Complex">')
    ..writeln('    <bpmn:participant id="Part_1" name="Enterprise Order&#10;Fulfillment Pool" processRef="Proc_1" />')
    ..writeln('    <bpmn:participant id="Part_2" name="External Logistics&#10;&amp; Billing Hub" processRef="Proc_2" />')
    ..writeln('    <bpmn:messageFlow id="MF_1" name="Dispatch Request" sourceRef="C_Task_0" targetRef="P2_Start" />')
    ..writeln('    <bpmn:messageFlow id="MF_2" name="Shipment Receipt" sourceRef="P2_End" targetRef="Sub1_Task_0" />')
    ..writeln('  </bpmn:collaboration>');

  final shapesBuf = StringBuffer()
    ..writeln('      <bpmndi:BPMNShape id="Part_1_di" bpmnElement="Part_1" isHorizontal="true"><dc:Bounds x="40" y="40" width="2200" height="520" /></bpmndi:BPMNShape>')
    ..writeln('      <bpmndi:BPMNShape id="Lane_1a_di" bpmnElement="Lane_1a" isHorizontal="true"><dc:Bounds x="70" y="40" width="2170" height="260" /></bpmndi:BPMNShape>')
    ..writeln('      <bpmndi:BPMNShape id="Lane_1b_di" bpmnElement="Lane_1b" isHorizontal="true"><dc:Bounds x="70" y="300" width="2170" height="260" /></bpmndi:BPMNShape>')
    ..writeln('      <bpmndi:BPMNShape id="Part_2_di" bpmnElement="Part_2" isHorizontal="true"><dc:Bounds x="40" y="620" width="2200" height="220" /></bpmndi:BPMNShape>');
  final edgesBuf = StringBuffer()
    ..writeln('      <bpmndi:BPMNEdge id="MF_1_di" bpmnElement="MF_1"><di:waypoint x="250" y="180" /><di:waypoint x="250" y="700" /></bpmndi:BPMNEdge>')
    ..writeln('      <bpmndi:BPMNEdge id="MF_2_di" bpmnElement="MF_2"><di:waypoint x="950" y="700" /><di:waypoint x="950" y="360" /></bpmndi:BPMNEdge>');

  buf
    ..writeln('  <bpmn:process id="Proc_1" isExecutable="true">')
    ..writeln('    <bpmn:laneSet id="LS_1">')
    ..writeln('      <bpmn:lane id="Lane_1a" name="Sales Operations">')
    ..writeln('        <bpmn:flowNodeRef>P1_Start</bpmn:flowNodeRef>')
    ..writeln('        <bpmn:flowNodeRef>C_Task_0</bpmn:flowNodeRef>')
    ..writeln('        <bpmn:flowNodeRef>GW_Split</bpmn:flowNodeRef>')
    ..writeln('      </bpmn:lane>')
    ..writeln('      <bpmn:lane id="Lane_1b" name="Warehouse &amp; Nested Fulfillment">')
    ..writeln('        <bpmn:flowNodeRef>Sub_L1</bpmn:flowNodeRef>')
    ..writeln('        <bpmn:flowNodeRef>P1_End</bpmn:flowNodeRef>')
    ..writeln('      </bpmn:lane>')
    ..writeln('    </bpmn:laneSet>')
    ..writeln('    <bpmn:startEvent id="P1_Start" name="Order Received"><bpmn:outgoing>PF_0</bpmn:outgoing></bpmn:startEvent>')
    ..writeln('    <bpmn:serviceTask id="C_Task_0" name="Validate Enterprise&#10;Order Payload ${mutatedVariant ? "v2" : "v1"}" camunda:topic="validate-order">')
    ..writeln('      <bpmn:extensionElements><camunda:properties>');
  for (var k = 0; k < 40; k++) {
    buf.writeln('        <camunda:property name="attr_$k" value="payload_value_${k}_dense_metadata_segment" />');
  }
  buf
    ..writeln('      </camunda:properties></bpmn:extensionElements>')
    ..writeln('      <bpmn:incoming>PF_0</bpmn:incoming><bpmn:outgoing>PF_1</bpmn:outgoing>')
    ..writeln('    </bpmn:serviceTask>')
    ..writeln('    <bpmn:parallelGateway id="GW_Split" name="Fork"><bpmn:incoming>PF_1</bpmn:incoming><bpmn:outgoing>PF_2</bpmn:outgoing></bpmn:parallelGateway>')
    ..writeln('    <bpmn:subProcess id="Sub_L1" name="Level-1 Regional&#10;Fulfillment Scope">')
    ..writeln('      <bpmn:incoming>PF_2</bpmn:incoming><bpmn:outgoing>PF_3</bpmn:outgoing>')
    ..writeln('      <bpmn:startEvent id="Sub1_Start"><bpmn:outgoing>S1F_0</bpmn:outgoing></bpmn:startEvent>')
    ..writeln('      <bpmn:userTask id="Sub1_Task_0" name="Review Customs&#10;Documentation"><bpmn:incoming>S1F_0</bpmn:incoming><bpmn:outgoing>S1F_1</bpmn:outgoing></bpmn:userTask>')
    ..writeln('      <bpmn:subProcess id="Sub_L2" name="Level-2 Warehouse&#10;Packing Scope">')
    ..writeln('        <bpmn:incoming>S1F_1</bpmn:incoming><bpmn:outgoing>S1F_2</bpmn:outgoing>')
    ..writeln('        <bpmn:startEvent id="Sub2_Start"><bpmn:outgoing>S2F_0</bpmn:outgoing></bpmn:startEvent>')
    ..writeln('        <bpmn:subProcess id="Sub_L3" name="Level-3 Cold-Chain&#10;Verification">')
    ..writeln('          <bpmn:incoming>S2F_0</bpmn:incoming><bpmn:outgoing>S2F_1</bpmn:outgoing>')
    ..writeln('          <bpmn:startEvent id="Sub3_Start"><bpmn:outgoing>S3F_0</bpmn:outgoing></bpmn:startEvent>')
    ..writeln('          <bpmn:task id="Sub3_Task" name="Seal &amp; Label Parcel"><bpmn:incoming>S3F_0</bpmn:incoming><bpmn:outgoing>S3F_1</bpmn:outgoing></bpmn:task>')
    ..writeln('          <bpmn:endEvent id="Sub3_End"><bpmn:incoming>S3F_1</bpmn:incoming></bpmn:endEvent>')
    ..writeln('          <bpmn:sequenceFlow id="S3F_0" sourceRef="Sub3_Start" targetRef="Sub3_Task" />')
    ..writeln('          <bpmn:sequenceFlow id="S3F_1" sourceRef="Sub3_Task" targetRef="Sub3_End" />')
    ..writeln('        </bpmn:subProcess>')
    ..writeln('        <bpmn:endEvent id="Sub2_End"><bpmn:incoming>S2F_1</bpmn:incoming></bpmn:endEvent>')
    ..writeln('        <bpmn:sequenceFlow id="S2F_0" sourceRef="Sub2_Start" targetRef="Sub_L3" />')
    ..writeln('        <bpmn:sequenceFlow id="S2F_1" sourceRef="Sub_L3" targetRef="Sub2_End" />')
    ..writeln('      </bpmn:subProcess>')
    ..writeln('      <bpmn:endEvent id="Sub1_End"><bpmn:incoming>S1F_2</bpmn:incoming></bpmn:endEvent>')
    ..writeln('      <bpmn:sequenceFlow id="S1F_0" sourceRef="Sub1_Start" targetRef="Sub1_Task_0" />')
    ..writeln('      <bpmn:sequenceFlow id="S1F_1" sourceRef="Sub1_Task_0" targetRef="Sub_L2" />')
    ..writeln('      <bpmn:sequenceFlow id="S1F_2" sourceRef="Sub_L2" targetRef="Sub1_End" />')
    ..writeln('    </bpmn:subProcess>')
    ..writeln('    <bpmn:endEvent id="P1_End" name="Delivered"><bpmn:incoming>PF_3</bpmn:incoming></bpmn:endEvent>')
    ..writeln('    <bpmn:sequenceFlow id="PF_0" sourceRef="P1_Start" targetRef="C_Task_0" />')
    ..writeln('    <bpmn:sequenceFlow id="PF_1" sourceRef="C_Task_0" targetRef="GW_Split" />')
    ..writeln('    <bpmn:sequenceFlow id="PF_2" sourceRef="GW_Split" targetRef="Sub_L1" />')
    ..writeln('    <bpmn:sequenceFlow id="PF_3" sourceRef="Sub_L1" targetRef="P1_End" />')
    ..writeln('  </bpmn:process>')
    ..writeln('  <bpmn:process id="Proc_2" isExecutable="true">')
    ..writeln('    <bpmn:startEvent id="P2_Start" name="Request Received"><bpmn:outgoing>P2F_0</bpmn:outgoing></bpmn:startEvent>');

  shapesBuf
    ..writeln('      <bpmndi:BPMNShape id="P1_Start_di" bpmnElement="P1_Start"><dc:Bounds x="110" y="132" width="36" height="36" /></bpmndi:BPMNShape>')
    ..writeln('      <bpmndi:BPMNShape id="C_Task_0_di" bpmnElement="C_Task_0"><dc:Bounds x="200" y="110" width="120" height="80" /></bpmndi:BPMNShape>')
    ..writeln('      <bpmndi:BPMNShape id="GW_Split_di" bpmnElement="GW_Split"><dc:Bounds x="380" y="125" width="50" height="50" /></bpmndi:BPMNShape>')
    ..writeln('      <bpmndi:BPMNShape id="Sub_L1_di" bpmnElement="Sub_L1" isExpanded="true"><dc:Bounds x="490" y="320" width="900" height="220" /></bpmndi:BPMNShape>')
    ..writeln('      <bpmndi:BPMNShape id="Sub1_Start_di" bpmnElement="Sub1_Start"><dc:Bounds x="520" y="402" width="36" height="36" /></bpmndi:BPMNShape>')
    ..writeln('      <bpmndi:BPMNShape id="Sub1_Task_0_di" bpmnElement="Sub1_Task_0"><dc:Bounds x="590" y="380" width="100" height="80" /></bpmndi:BPMNShape>')
    ..writeln('      <bpmndi:BPMNShape id="Sub_L2_di" bpmnElement="Sub_L2" isExpanded="true"><dc:Bounds x="720" y="340" width="560" height="170" /></bpmndi:BPMNShape>')
    ..writeln('      <bpmndi:BPMNShape id="Sub2_Start_di" bpmnElement="Sub2_Start"><dc:Bounds x="740" y="407" width="36" height="36" /></bpmndi:BPMNShape>')
    ..writeln('      <bpmndi:BPMNShape id="Sub_L3_di" bpmnElement="Sub_L3" isExpanded="true"><dc:Bounds x="810" y="360" width="360" height="130" /></bpmndi:BPMNShape>')
    ..writeln('      <bpmndi:BPMNShape id="Sub3_Start_di" bpmnElement="Sub3_Start"><dc:Bounds x="830" y="407" width="36" height="36" /></bpmndi:BPMNShape>')
    ..writeln('      <bpmndi:BPMNShape id="Sub3_Task_di" bpmnElement="Sub3_Task"><dc:Bounds x="900" y="385" width="100" height="80" /></bpmndi:BPMNShape>')
    ..writeln('      <bpmndi:BPMNShape id="Sub3_End_di" bpmnElement="Sub3_End"><dc:Bounds x="1040" y="407" width="36" height="36" /></bpmndi:BPMNShape>')
    ..writeln('      <bpmndi:BPMNShape id="Sub2_End_di" bpmnElement="Sub2_End"><dc:Bounds x="1210" y="407" width="36" height="36" /></bpmndi:BPMNShape>')
    ..writeln('      <bpmndi:BPMNShape id="Sub1_End_di" bpmnElement="Sub1_End"><dc:Bounds x="1320" y="402" width="36" height="36" /></bpmndi:BPMNShape>')
    ..writeln('      <bpmndi:BPMNShape id="P1_End_di" bpmnElement="P1_End"><dc:Bounds x="1450" y="402" width="36" height="36" /></bpmndi:BPMNShape>')
    ..writeln('      <bpmndi:BPMNShape id="P2_Start_di" bpmnElement="P2_Start"><dc:Bounds x="120" y="702" width="36" height="36" /></bpmndi:BPMNShape>');

  for (var i = 0; i < 40; i++) {
    final x = 220.0 + i * 48.0;
    final id = 'P2_T_$i';
    final next = i == 39 ? 'P2_End' : 'P2_T_${i + 1}';
    buf.writeln('    <bpmn:task id="$id" name="Leg $i"><bpmn:incoming>P2F_$i</bpmn:incoming><bpmn:outgoing>P2F_${i + 1}</bpmn:outgoing></bpmn:task>');
    buf.writeln('    <bpmn:sequenceFlow id="P2F_$i" sourceRef="${i == 0 ? 'P2_Start' : 'P2_T_${i - 1}'}" targetRef="$id" />');
    shapesBuf.writeln('      <bpmndi:BPMNShape id="${id}_di" bpmnElement="$id"><dc:Bounds x="$x" y="680" width="40" height="80" /></bpmndi:BPMNShape>');
    edgesBuf.writeln('      <bpmndi:BPMNEdge id="P2F_${i}_di" bpmnElement="P2F_$i"><di:waypoint x="${x - 8}" y="720" /><di:waypoint x="$x" y="720" /></bpmndi:BPMNEdge>');
    if (i == 39) {
      buf.writeln('    <bpmn:sequenceFlow id="P2F_40" sourceRef="$id" targetRef="$next" />');
      edgesBuf.writeln('      <bpmndi:BPMNEdge id="P2F_40_di" bpmnElement="P2F_40"><di:waypoint x="${x + 40}" y="720" /><di:waypoint x="2160" y="720" /></bpmndi:BPMNEdge>');
    }
  }
  buf
    ..writeln('    <bpmn:endEvent id="P2_End" name="Dispatched"><bpmn:incoming>P2F_40</bpmn:incoming></bpmn:endEvent>')
    ..writeln('  </bpmn:process>')
    ..writeln('  <bpmndi:BPMNDiagram id="Diag_Complex"><bpmndi:BPMNPlane id="Plane_Complex" bpmnElement="Collab_Complex">')
    ..write(shapesBuf.toString())
    ..write(edgesBuf.toString())
    ..writeln('  </bpmndi:BPMNPlane></bpmndi:BPMNDiagram>')
    ..writeln('</bpmn:definitions>');
  return buf.toString();
}

String _generateConcurrentSimulationXml() {
  return '''<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:di="http://www.omg.org/spec/DD/20100524/DI" id="Defs_SimBench">
  <bpmn:process id="Proc_SimBench" isExecutable="true">
    <bpmn:startEvent id="Start"><bpmn:outgoing>f1</bpmn:outgoing></bpmn:startEvent>
    <bpmn:parallelGateway id="Fork"><bpmn:incoming>f1</bpmn:incoming><bpmn:outgoing>f2</bpmn:outgoing><bpmn:outgoing>f3</bpmn:outgoing><bpmn:outgoing>f4</bpmn:outgoing></bpmn:parallelGateway>
    <bpmn:task id="T1"><bpmn:incoming>f2</bpmn:incoming><bpmn:outgoing>f5</bpmn:outgoing></bpmn:task>
    <bpmn:task id="T2"><bpmn:incoming>f3</bpmn:incoming><bpmn:outgoing>f6</bpmn:outgoing></bpmn:task>
    <bpmn:subProcess id="Sub"><bpmn:incoming>f4</bpmn:incoming><bpmn:outgoing>f7</bpmn:outgoing>
      <bpmn:startEvent id="SS"><bpmn:outgoing>sf1</bpmn:outgoing></bpmn:startEvent>
      <bpmn:task id="ST"><bpmn:incoming>sf1</bpmn:incoming><bpmn:outgoing>sf2</bpmn:outgoing></bpmn:task>
      <bpmn:endEvent id="SE"><bpmn:incoming>sf2</bpmn:incoming></bpmn:endEvent>
      <bpmn:sequenceFlow id="sf1" sourceRef="SS" targetRef="ST" />
      <bpmn:sequenceFlow id="sf2" sourceRef="ST" targetRef="SE" />
    </bpmn:subProcess>
    <bpmn:parallelGateway id="Join"><bpmn:incoming>f5</bpmn:incoming><bpmn:incoming>f6</bpmn:incoming><bpmn:incoming>f7</bpmn:incoming><bpmn:outgoing>f8</bpmn:outgoing></bpmn:parallelGateway>
    <bpmn:endEvent id="End"><bpmn:incoming>f8</bpmn:incoming></bpmn:endEvent>
    <bpmn:sequenceFlow id="f1" sourceRef="Start" targetRef="Fork" />
    <bpmn:sequenceFlow id="f2" sourceRef="Fork" targetRef="T1" />
    <bpmn:sequenceFlow id="f3" sourceRef="Fork" targetRef="T2" />
    <bpmn:sequenceFlow id="f4" sourceRef="Fork" targetRef="Sub" />
    <bpmn:sequenceFlow id="f5" sourceRef="T1" targetRef="Join" />
    <bpmn:sequenceFlow id="f6" sourceRef="T2" targetRef="Join" />
    <bpmn:sequenceFlow id="f7" sourceRef="Sub" targetRef="Join" />
    <bpmn:sequenceFlow id="f8" sourceRef="Join" targetRef="End" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="D"><bpmndi:BPMNPlane id="P" bpmnElement="Proc_SimBench">
    <bpmndi:BPMNShape id="Start_di" bpmnElement="Start"><dc:Bounds x="80" y="180" width="36" height="36" /></bpmndi:BPMNShape>
    <bpmndi:BPMNShape id="Fork_di" bpmnElement="Fork"><dc:Bounds x="160" y="173" width="50" height="50" /></bpmndi:BPMNShape>
    <bpmndi:BPMNShape id="T1_di" bpmnElement="T1"><dc:Bounds x="260" y="60" width="100" height="80" /></bpmndi:BPMNShape>
    <bpmndi:BPMNShape id="T2_di" bpmnElement="T2"><dc:Bounds x="260" y="160" width="100" height="80" /></bpmndi:BPMNShape>
    <bpmndi:BPMNShape id="Sub_di" bpmnElement="Sub" isExpanded="true"><dc:Bounds x="260" y="270" width="300" height="140" /></bpmndi:BPMNShape>
    <bpmndi:BPMNShape id="Join_di" bpmnElement="Join"><dc:Bounds x="610" y="173" width="50" height="50" /></bpmndi:BPMNShape>
    <bpmndi:BPMNShape id="End_di" bpmnElement="End"><dc:Bounds x="700" y="180" width="36" height="36" /></bpmndi:BPMNShape>
  </bpmndi:BPMNPlane></bpmndi:BPMNDiagram>
</bpmn:definitions>''';
}
