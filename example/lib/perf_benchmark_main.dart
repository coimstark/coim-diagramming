import 'dart:async';
import 'dart:io';

import 'package:bpmn_flutter/bpmn_flutter.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

String _generateSyntheticBpmnXml(int nodeCount) {
  final buf = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln(
      '<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL" '
      'xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI" '
      'xmlns:dc="http://www.omg.org/spec/DD/20100524/DC" '
      'xmlns:di="http://www.omg.org/spec/DD/20100524/DI" '
      'id="Defs_Perf" targetNamespace="http://bpmn.io/schema/bpmn">',
    )
    ..writeln('  <bpmn:process id="Proc_Perf" isExecutable="true">');

  final shapesBuf = StringBuffer();
  final edgesBuf = StringBuffer();
  final flowsBuf = StringBuffer();

  for (var i = 0; i < nodeCount; i++) {
    final id = 'N_$i';
    final col = i % 25;
    final row = i ~/ 25;
    final x = 80.0 + col * 160.0;
    final y = 80.0 + row * 140.0;
    final tag = i == 0
        ? 'startEvent'
        : (i == nodeCount - 1 ? 'endEvent' : 'userTask');
    final w = (i == 0 || i == nodeCount - 1) ? 36.0 : 100.0;
    final h = (i == 0 || i == nodeCount - 1) ? 36.0 : 80.0;

    buf.writeln('    <bpmn:$tag id="$id" name="Step $i">');
    if (i > 0) buf.writeln('      <bpmn:incoming>F_${i - 1}</bpmn:incoming>');
    if (i < nodeCount - 1) {
      buf.writeln('      <bpmn:outgoing>F_$i</bpmn:outgoing>');
    }
    buf.writeln('    </bpmn:$tag>');

    shapesBuf.writeln(
      '      <bpmndi:BPMNShape id="${id}_di" bpmnElement="$id">'
      '<dc:Bounds x="$x" y="$y" width="$w" height="$h" />'
      '</bpmndi:BPMNShape>',
    );

    if (i < nodeCount - 1) {
      final targetId = 'N_${i + 1}';
      flowsBuf.writeln(
        '    <bpmn:sequenceFlow id="F_$i" sourceRef="$id" targetRef="$targetId" />',
      );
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

  buf
    ..write(flowsBuf.toString())
    ..writeln('  </bpmn:process>')
    ..writeln('  <bpmndi:BPMNDiagram id="Diag_Perf">')
    ..writeln('    <bpmndi:BPMNPlane id="Plane_Perf" bpmnElement="Proc_Perf">')
    ..write(shapesBuf.toString())
    ..write(edgesBuf.toString())
    ..writeln('    </bpmndi:BPMNPlane>')
    ..writeln('  </bpmndi:BPMNDiagram>')
    ..writeln('</bpmn:definitions>');
  return buf.toString();
}

final List<FrameTiming> _collectedTimings = <FrameTiming>[];
void _onTimings(List<FrameTiming> timings) {
  _collectedTimings.addAll(timings);
}

Future<void> _nextFrame() {
  final c = Completer<void>();
  SchedulerBinding.instance.scheduleFrameCallback((_) => c.complete());
  SchedulerBinding.instance.scheduleFrame();
  return c.future;
}

({
  double uiP50Ms,
  double uiP95Ms,
  double rasterP50Ms,
  double rasterP95Ms,
  double pct60Hz,
  double pct120Hz,
}) _summarizeTimings(List<FrameTiming> timings) {
  if (timings.isEmpty) {
    return (
      uiP50Ms: 0,
      uiP95Ms: 0,
      rasterP50Ms: 0,
      rasterP95Ms: 0,
      pct60Hz: 100,
      pct120Hz: 100,
    );
  }
  final uiUs = timings.map((t) => t.buildDuration.inMicroseconds).toList()
    ..sort();
  final rasterUs = timings.map((t) => t.rasterDuration.inMicroseconds).toList()
    ..sort();
  double pct(List<int> list, double p) =>
      list[((list.length - 1) * p).round().clamp(0, list.length - 1)] / 1000.0;

  var under60 = 0;
  var under120 = 0;
  for (final t in timings) {
    final ui = t.buildDuration.inMicroseconds / 1000.0;
    final raster = t.rasterDuration.inMicroseconds / 1000.0;
    if (ui <= 16.67 && raster <= 16.67) under60++;
    if (ui <= 8.33 && raster <= 8.33) under120++;
  }
  return (
    uiP50Ms: pct(uiUs, 0.50),
    uiP95Ms: pct(uiUs, 0.95),
    rasterP50Ms: pct(rasterUs, 0.50),
    rasterP95Ms: pct(rasterUs, 0.95),
    pct60Hz: 100.0 * under60 / timings.length,
    pct120Hz: 100.0 * under120 / timings.length,
  );
}

Future<void> _runSuite() async {
  // Let engine warm up Metal pipeline for a couple frames
  for (var i = 0; i < 5; i++) {
    await _nextFrame();
  }

  final out = StringBuffer()
    ..writeln('# bpmn-dart Flutter Profile Frame-Timing Benchmark\n')
    ..writeln('OS: ${Platform.operatingSystem} (${Platform.operatingSystemVersion})')
    ..writeln(
      '| Nodes | Total Els | Import+Render ms | Pan UI p50/p95 ms | Pan Raster p50/p95 ms | Pan <=16.67/<=8.33 ms % | Zoom UI p50/p95 ms | Zoom Raster p50/p95 ms | Drag UI/Raster p50 ms | HitTest p50/p95 us | Cache Paths/Text |',
    )
    ..writeln(
      '| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |',
    );

  for (final n in const <int>[50, 250, 500, 2500, 5000]) {
    final xml = _generateSyntheticBpmnXml(n);
    final ctrl = BpmnModelerController();

    _appHostKey.currentState?.setController(ctrl);
    await _nextFrame();

    final firstRenderSw = Stopwatch()..start();
    ctrl.importXmlSync(xml);
    await _nextFrame();
    await _nextFrame();
    firstRenderSw.stop();
    final firstRenderMs = firstRenderSw.elapsedMicroseconds / 1000.0;
    final totalEls =
        ctrl.modeler.elementRegistry.getAll().where((e) => !e.isRoot).length;

    // Wait briefly so FrameTiming arrives for first render
    await Future<void>.delayed(const Duration(milliseconds: 50));

    // 1. Pan 60 frames
    ctrl.viewport.setTransform(pan: const Offset(-100, -40), zoom: 0.9);
    await _nextFrame();
    await Future<void>.delayed(const Duration(milliseconds: 40));
    _collectedTimings.clear();
    for (var i = 0; i < 60; i++) {
      ctrl.viewport.panBy(const Offset(-8, -4));
      await _nextFrame();
    }
    await Future<void>.delayed(const Duration(milliseconds: 60));
    final panStats = _summarizeTimings(_collectedTimings);

    // 2. Zoom 45 frames (overview 0.2x -> detail 1.6x -> overview 0.2x)
    _collectedTimings.clear();
    for (var i = 0; i < 45; i++) {
      final t = i / 44.0;
      final z = t < 0.5 ? (0.2 + 2.8 * t) : (1.6 - 2.8 * (t - 0.5));
      ctrl.viewport.zoomAt(z, const Offset(500, 350));
      await _nextFrame();
    }
    await Future<void>.delayed(const Duration(milliseconds: 60));
    final zoomStats = _summarizeTimings(_collectedTimings);

    // 3. Drag-move preview 35 frames on one selected shape
    ctrl.viewport.setTransform(pan: const Offset(40, 40), zoom: 1.0);
    await _nextFrame();
    final dragTarget = ctrl.modeler.elementRegistry.get('N_0')!;
    ctrl.modeler.selection.select(dragTarget);
    await _nextFrame();
    await Future<void>.delayed(const Duration(milliseconds: 40));
    _collectedTimings.clear();
    ctrl.scene.draggingElements = <DiagramElement>[dragTarget];
    for (var i = 0; i < 35; i++) {
      ctrl.scene.dragDelta = DiagramPoint(i * 3.0, i * 1.5);
      ctrl.scene.notifyInteractionChanged();
      await _nextFrame();
    }
    ctrl.scene.clearTransientState();
    await _nextFrame();
    await Future<void>.delayed(const Duration(milliseconds: 60));
    final dragStats = _summarizeTimings(_collectedTimings);

    // 4. Hit-testing latency (200 queries)
    final samples = List<int>.filled(200, 0);
    final sw = Stopwatch();
    for (var i = 0; i < 200; i++) {
      final pt = Offset(100.0 + (i % 10) * 80.0, 100.0 + (i ~/ 25) * 60.0);
      sw
        ..reset()
        ..start();
      ctrl.interaction.hitTester.hitTestElement(pt, isTouch: true);
      sw.stop();
      samples[i] = sw.elapsedMicroseconds;
    }
    samples.sort();
    final hitP50 = samples[100].toDouble();
    final hitP95 = samples[190].toDouble();

    final cache = ctrl.scene.renderCache;
    out.writeln(
      '| $n | $totalEls | ${firstRenderMs.toStringAsFixed(2)} | '
      '${panStats.uiP50Ms.toStringAsFixed(2)}/${panStats.uiP95Ms.toStringAsFixed(2)} | '
      '${panStats.rasterP50Ms.toStringAsFixed(2)}/${panStats.rasterP95Ms.toStringAsFixed(2)} | '
      '${panStats.pct60Hz.toStringAsFixed(0)}%/${panStats.pct120Hz.toStringAsFixed(0)}% | '
      '${zoomStats.uiP50Ms.toStringAsFixed(2)}/${zoomStats.uiP95Ms.toStringAsFixed(2)} | '
      '${zoomStats.rasterP50Ms.toStringAsFixed(2)}/${zoomStats.rasterP95Ms.toStringAsFixed(2)} | '
      '${dragStats.uiP50Ms.toStringAsFixed(2)}/${dragStats.rasterP50Ms.toStringAsFixed(2)} | '
      '${hitP50.toStringAsFixed(0)}/${hitP95.toStringAsFixed(0)} | '
      '${cache.pathCount}/${cache.textPainterCount} |',
    );

    _appHostKey.currentState?.setController(null);
    await _nextFrame();
    ctrl.dispose();
  }

  // Also benchmark a realistic complex topology (nested SubProcesses, multi-Pool, Lanes, dense flows, multiline labels, large extensions)
  {
    final complexXml = _generateComplexFlutterBenchXml();
    final ctrl = BpmnModelerController();
    _appHostKey.currentState?.setController(ctrl);
    await _nextFrame();

    final firstRenderSw = Stopwatch()..start();
    ctrl.importXmlSync(complexXml);
    await _nextFrame();
    await _nextFrame();
    firstRenderSw.stop();
    final firstRenderMs = firstRenderSw.elapsedMicroseconds / 1000.0;
    final totalEls =
        ctrl.modeler.elementRegistry.getAll().where((e) => !e.isRoot).length;

    await Future<void>.delayed(const Duration(milliseconds: 50));
    ctrl.viewport.setTransform(pan: const Offset(-40, -20), zoom: 0.85);
    await _nextFrame();
    await Future<void>.delayed(const Duration(milliseconds: 40));
    _collectedTimings.clear();
    for (var i = 0; i < 60; i++) {
      ctrl.viewport.panBy(const Offset(-6, -3));
      await _nextFrame();
    }
    await Future<void>.delayed(const Duration(milliseconds: 60));
    final panStats = _summarizeTimings(_collectedTimings);

    _collectedTimings.clear();
    for (var i = 0; i < 45; i++) {
      final t = i / 44.0;
      final z = t < 0.5 ? (0.3 + 2.4 * t) : (1.5 - 2.4 * (t - 0.5));
      ctrl.viewport.zoomAt(z, const Offset(480, 320));
      await _nextFrame();
    }
    await Future<void>.delayed(const Duration(milliseconds: 60));
    final zoomStats = _summarizeTimings(_collectedTimings);

    final cache = ctrl.scene.renderCache;
    out.writeln(
      '| Complex(Pool+Sub3+Ext) | $totalEls | ${firstRenderMs.toStringAsFixed(2)} | '
      '${panStats.uiP50Ms.toStringAsFixed(2)}/${panStats.uiP95Ms.toStringAsFixed(2)} | '
      '${panStats.rasterP50Ms.toStringAsFixed(2)}/${panStats.rasterP95Ms.toStringAsFixed(2)} | '
      '${panStats.pct60Hz.toStringAsFixed(0)}%/${panStats.pct120Hz.toStringAsFixed(0)}% | '
      '${zoomStats.uiP50Ms.toStringAsFixed(2)}/${zoomStats.uiP95Ms.toStringAsFixed(2)} | '
      '${zoomStats.rasterP50Ms.toStringAsFixed(2)}/${zoomStats.rasterP95Ms.toStringAsFixed(2)} | '
      '-/- | -/- | ${cache.pathCount}/${cache.textPainterCount} |',
    );
    _appHostKey.currentState?.setController(null);
    await _nextFrame();
    ctrl.dispose();
  }

  final report = out.toString();
  stdout.writeln(report);
  final envOut = Platform.environment['BPMN_BENCH_OUT'];
  if (envOut != null && envOut.isNotEmpty) {
    try {
      File(envOut).writeAsStringSync(report);
    } catch (_) {
      // Sandboxed macOS app builds may deny writing arbitrary paths outside the container.
    }
  }
  exit(0);
}

final GlobalKey<_PerfHostState> _appHostKey = GlobalKey<_PerfHostState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SchedulerBinding.instance.addTimingsCallback(_onTimings);

  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: _PerfHost(key: _appHostKey),
    ),
  );

  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(_runSuite());
  });
}

class _PerfHost extends StatefulWidget {
  const _PerfHost({super.key});

  @override
  State<_PerfHost> createState() => _PerfHostState();
}

class _PerfHostState extends State<_PerfHost> {
  BpmnModelerController? _ctrl;

  void setController(BpmnModelerController? ctrl) {
    if (!mounted) return;
    setState(() => _ctrl = ctrl);
  }

  @override
  Widget build(BuildContext context) {
    final c = _ctrl;
    return Scaffold(
      body: SizedBox(
        width: 1280,
        height: 800,
        child: c == null
            ? const Center(child: Text('Benchmark Host'))
            : BpmnModeler(
                key: ValueKey<BpmnModelerController>(c),
                controller: c,
              ),
      ),
    );
  }
}

String _generateComplexFlutterBenchXml() {
  final buf = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln(
      '<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL" '
      'xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI" '
      'xmlns:dc="http://www.omg.org/spec/DD/20100524/DC" '
      'xmlns:di="http://www.omg.org/spec/DD/20100524/DI" '
      'xmlns:camunda="http://camunda.org/schema/1.0/bpmn" '
      'id="Defs_FlComplex" targetNamespace="http://bpmn.io/schema/bpmn">',
    )
    ..writeln('  <bpmn:collaboration id="Collab_Fl">')
    ..writeln('    <bpmn:participant id="P1" name="Enterprise&#10;Fulfillment" processRef="Proc_1" />')
    ..writeln('    <bpmn:participant id="P2" name="Logistics&#10;Gateway" processRef="Proc_2" />')
    ..writeln('    <bpmn:messageFlow id="MF_1" name="Dispatch" sourceRef="T0" targetRef="P2S" />')
    ..writeln('  </bpmn:collaboration>')
    ..writeln('  <bpmn:process id="Proc_1" isExecutable="true">')
    ..writeln('    <bpmn:laneSet id="LS1"><bpmn:lane id="L1" name="Ops"><bpmn:flowNodeRef>S1</bpmn:flowNodeRef><bpmn:flowNodeRef>T0</bpmn:flowNodeRef></bpmn:lane>')
    ..writeln('    <bpmn:lane id="L2" name="Nested Fulfillment"><bpmn:flowNodeRef>Sub1</bpmn:flowNodeRef><bpmn:flowNodeRef>E1</bpmn:flowNodeRef></bpmn:lane></bpmn:laneSet>')
    ..writeln('    <bpmn:startEvent id="S1" name="Start"><bpmn:outgoing>f0</bpmn:outgoing></bpmn:startEvent>')
    ..writeln('    <bpmn:serviceTask id="T0" name="Prepare&#10;Multiline Order" camunda:topic="prepare"><bpmn:extensionElements><camunda:properties>');
  for (var i = 0; i < 30; i++) {
    buf.writeln('      <camunda:property name="p_$i" value="val_$i" />');
  }
  buf
    ..writeln('    </camunda:properties></bpmn:extensionElements><bpmn:incoming>f0</bpmn:incoming><bpmn:outgoing>f1</bpmn:outgoing></bpmn:serviceTask>')
    ..writeln('    <bpmn:subProcess id="Sub1" name="Level 1&#10;SubProcess"><bpmn:incoming>f1</bpmn:incoming><bpmn:outgoing>f2</bpmn:outgoing>')
    ..writeln('      <bpmn:startEvent id="SS1"><bpmn:outgoing>sf0</bpmn:outgoing></bpmn:startEvent>')
    ..writeln('      <bpmn:subProcess id="Sub2" name="Level 2&#10;SubProcess"><bpmn:incoming>sf0</bpmn:incoming><bpmn:outgoing>sf1</bpmn:outgoing>')
    ..writeln('        <bpmn:startEvent id="SS2"><bpmn:outgoing>sf2</bpmn:outgoing></bpmn:startEvent>')
    ..writeln('        <bpmn:subProcess id="Sub3" name="Level 3&#10;Inner"><bpmn:incoming>sf2</bpmn:incoming><bpmn:outgoing>sf3</bpmn:outgoing>')
    ..writeln('          <bpmn:startEvent id="SS3" /><bpmn:task id="ST3" name="Check" />')
    ..writeln('        </bpmn:subProcess>')
    ..writeln('        <bpmn:endEvent id="SE2"><bpmn:incoming>sf3</bpmn:incoming></bpmn:endEvent>')
    ..writeln('        <bpmn:sequenceFlow id="sf2" sourceRef="SS2" targetRef="Sub3" /><bpmn:sequenceFlow id="sf3" sourceRef="Sub3" targetRef="SE2" />')
    ..writeln('      </bpmn:subProcess>')
    ..writeln('      <bpmn:endEvent id="SE1"><bpmn:incoming>sf1</bpmn:incoming></bpmn:endEvent>')
    ..writeln('      <bpmn:sequenceFlow id="sf0" sourceRef="SS1" targetRef="Sub2" /><bpmn:sequenceFlow id="sf1" sourceRef="Sub2" targetRef="SE1" />')
    ..writeln('    </bpmn:subProcess>')
    ..writeln('    <bpmn:endEvent id="E1" name="Done"><bpmn:incoming>f2</bpmn:incoming></bpmn:endEvent>')
    ..writeln('    <bpmn:sequenceFlow id="f0" sourceRef="S1" targetRef="T0" />')
    ..writeln('    <bpmn:sequenceFlow id="f1" sourceRef="T0" targetRef="Sub1" />')
    ..writeln('    <bpmn:sequenceFlow id="f2" sourceRef="Sub1" targetRef="E1" />')
    ..writeln('  </bpmn:process>')
    ..writeln('  <bpmn:process id="Proc_2" isExecutable="true"><bpmn:startEvent id="P2S" name="Receive" /></bpmn:process>')
    ..writeln('  <bpmndi:BPMNDiagram id="D"><bpmndi:BPMNPlane id="P" bpmnElement="Collab_Fl">')
    ..writeln('    <bpmndi:BPMNShape id="P1_di" bpmnElement="P1" isHorizontal="true"><dc:Bounds x="40" y="40" width="1200" height="460" /></bpmndi:BPMNShape>')
    ..writeln('    <bpmndi:BPMNShape id="L1_di" bpmnElement="L1" isHorizontal="true"><dc:Bounds x="70" y="40" width="1170" height="160" /></bpmndi:BPMNShape>')
    ..writeln('    <bpmndi:BPMNShape id="L2_di" bpmnElement="L2" isHorizontal="true"><dc:Bounds x="70" y="200" width="1170" height="300" /></bpmndi:BPMNShape>')
    ..writeln('    <bpmndi:BPMNShape id="P2_di" bpmnElement="P2" isHorizontal="true"><dc:Bounds x="40" y="540" width="1200" height="160" /></bpmndi:BPMNShape>')
    ..writeln('    <bpmndi:BPMNShape id="S1_di" bpmnElement="S1"><dc:Bounds x="110" y="100" width="36" height="36" /></bpmndi:BPMNShape>')
    ..writeln('    <bpmndi:BPMNShape id="T0_di" bpmnElement="T0"><dc:Bounds x="190" y="80" width="120" height="80" /></bpmndi:BPMNShape>')
    ..writeln('    <bpmndi:BPMNShape id="Sub1_di" bpmnElement="Sub1" isExpanded="true"><dc:Bounds x="200" y="220" width="840" height="250" /></bpmndi:BPMNShape>')
    ..writeln('    <bpmndi:BPMNShape id="SS1_di" bpmnElement="SS1"><dc:Bounds x="220" y="320" width="36" height="36" /></bpmndi:BPMNShape>')
    ..writeln('    <bpmndi:BPMNShape id="Sub2_di" bpmnElement="Sub2" isExpanded="true"><dc:Bounds x="290" y="240" width="600" height="200" /></bpmndi:BPMNShape>')
    ..writeln('    <bpmndi:BPMNShape id="SS2_di" bpmnElement="SS2"><dc:Bounds x="310" y="320" width="36" height="36" /></bpmndi:BPMNShape>')
    ..writeln('    <bpmndi:BPMNShape id="Sub3_di" bpmnElement="Sub3" isExpanded="true"><dc:Bounds x="380" y="260" width="360" height="150" /></bpmndi:BPMNShape>')
    ..writeln('    <bpmndi:BPMNShape id="SS3_di" bpmnElement="SS3"><dc:Bounds x="400" y="315" width="36" height="36" /></bpmndi:BPMNShape>')
    ..writeln('    <bpmndi:BPMNShape id="ST3_di" bpmnElement="ST3"><dc:Bounds x="470" y="295" width="100" height="80" /></bpmndi:BPMNShape>')
    ..writeln('    <bpmndi:BPMNShape id="SE2_di" bpmnElement="SE2"><dc:Bounds x="780" y="320" width="36" height="36" /></bpmndi:BPMNShape>')
    ..writeln('    <bpmndi:BPMNShape id="SE1_di" bpmnElement="SE1"><dc:Bounds x="940" y="320" width="36" height="36" /></bpmndi:BPMNShape>')
    ..writeln('    <bpmndi:BPMNShape id="E1_di" bpmnElement="E1"><dc:Bounds x="1100" y="320" width="36" height="36" /></bpmndi:BPMNShape>')
    ..writeln('    <bpmndi:BPMNShape id="P2S_di" bpmnElement="P2S"><dc:Bounds x="230" y="600" width="36" height="36" /></bpmndi:BPMNShape>')
    ..writeln('    <bpmndi:BPMNEdge id="MF_1_di" bpmnElement="MF_1"><di:waypoint x="250" y="160" /><di:waypoint x="248" y="600" /></bpmndi:BPMNEdge>')
    ..writeln('    <bpmndi:BPMNEdge id="f0_di" bpmnElement="f0"><di:waypoint x="146" y="118" /><di:waypoint x="190" y="118" /></bpmndi:BPMNEdge>')
    ..writeln('    <bpmndi:BPMNEdge id="f1_di" bpmnElement="f1"><di:waypoint x="250" y="160" /><di:waypoint x="250" y="220" /></bpmndi:BPMNEdge>')
    ..writeln('    <bpmndi:BPMNEdge id="f2_di" bpmnElement="f2"><di:waypoint x="1040" y="338" /><di:waypoint x="1100" y="338" /></bpmndi:BPMNEdge>')
    ..writeln('  </bpmndi:BPMNPlane></bpmndi:BPMNDiagram>')
    ..writeln('</bpmn:definitions>');
  return buf.toString();
}
