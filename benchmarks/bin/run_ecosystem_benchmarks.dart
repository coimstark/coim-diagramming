import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_erd_modeler/coim_erd_modeler.dart';

String _generateBpmnXml(int nodeCount) {
  final buf = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln(
      '<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL" '
      'xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI" '
      'xmlns:dc="http://www.omg.org/spec/DD/20100524/DC" '
      'xmlns:di="http://www.omg.org/spec/DD/20100524/DI" id="Defs_Eco">',
    )
    ..writeln('  <bpmn:process id="Proc_Eco" isExecutable="true">');
  final shapes = StringBuffer();
  final edges = StringBuffer();
  for (var i = 0; i < nodeCount; i++) {
    final x = 80.0 + (i % 25) * 160.0;
    final y = 80.0 + (i ~/ 25) * 140.0;
    buf.writeln('    <bpmn:task id="T_$i" name="Task $i"/>');
    shapes.writeln(
      '      <bpmndi:BPMNShape id="T_${i}_di" bpmnElement="T_$i">'
      '<dc:Bounds x="$x" y="$y" width="100" height="80"/></bpmndi:BPMNShape>',
    );
    if (i > 0) {
      buf.writeln('    <bpmn:sequenceFlow id="F_$i" sourceRef="T_${i - 1}" targetRef="T_$i"/>');
      edges.writeln(
        '      <bpmndi:BPMNEdge id="F_${i}_di" bpmnElement="F_$i">'
        '<di:waypoint x="$x" y="${y + 40}"/>'
        '<di:waypoint x="${x + 40}" y="${y + 40}"/></bpmndi:BPMNEdge>',
      );
    }
  }
  buf
    ..writeln('  </bpmn:process>')
    ..writeln('  <bpmndi:BPMNDiagram id="D"><bpmndi:BPMNPlane id="P" bpmnElement="Proc_Eco">')
    ..write(shapes)
    ..write(edges)
    ..writeln('  </bpmndi:BPMNPlane></bpmndi:BPMNDiagram>')
    ..writeln('</bpmn:definitions>');
  return buf.toString();
}

String _generateSqlSchema(int tableCount) {
  final buf = StringBuffer();
  for (var i = 0; i < tableCount; i++) {
    final schema = 's${i % 5}';
    buf.writeln('CREATE TABLE $schema.table_$i (');
    buf.writeln('  id BIGSERIAL PRIMARY KEY,');
    buf.writeln('  code VARCHAR(64) NOT NULL UNIQUE,');
    buf.writeln('  amount NUMERIC(12,2) NOT NULL DEFAULT 0,');
    if (i > 0) {
      final parent = i - 1;
      buf.writeln('  parent_id BIGINT REFERENCES s${parent % 5}.table_$parent(id),');
    }
    buf.writeln('  label VARCHAR(120)');
    buf.writeln(');');
  }
  return buf.toString();
}

double _percentile(List<int> sortedUs, double p) {
  if (sortedUs.isEmpty) return 0;
  final idx = ((sortedUs.length - 1) * p).round().clamp(0, sortedUs.length - 1);
  return sortedUs[idx] / 1000.0;
}

double _meanMs(List<int> valuesUs) {
  if (valuesUs.isEmpty) return 0;
  var sum = 0;
  for (final v in valuesUs) {
    sum += v;
  }
  return (sum / valuesUs.length) / 1000.0;
}

Map<String, Object?> _measureIsolatedEngine(String engine, String bpmn500) {
  const warmup = 5;
  const iterations = 20;
  final initUs = <int>[];
  final importUs = <int>[];
  var elementCount = 0;

  for (var i = 0; i < warmup; i++) {
    if (engine == 'viewer') {
      HeadlessBpmnViewer()
        ..importXmlSync(bpmn500)
        ..dispose();
    } else {
      HeadlessBpmnModeler()
        ..importXmlSync(bpmn500)
        ..dispose();
    }
  }

  for (var i = 0; i < iterations; i++) {
    if (engine == 'viewer') {
      final initSw = Stopwatch()..start();
      final v = HeadlessBpmnViewer();
      initSw.stop();
      final impSw = Stopwatch()..start();
      v.importXmlSync(bpmn500);
      impSw.stop();
      elementCount = v.elementRegistry.getAll().length;
      initUs.add(initSw.elapsedMicroseconds);
      importUs.add(impSw.elapsedMicroseconds);
      v.dispose();
    } else {
      final initSw = Stopwatch()..start();
      final m = HeadlessBpmnModeler();
      initSw.stop();
      final impSw = Stopwatch()..start();
      m.importXmlSync(bpmn500);
      impSw.stop();
      elementCount = m.elementRegistry.getAll().length;
      initUs.add(initSw.elapsedMicroseconds);
      importUs.add(impSw.elapsedMicroseconds);
      m.dispose();
    }
  }

  initUs.sort();
  importUs.sort();
  return <String, Object?>{
    'engine': engine,
    'elements': elementCount,
    'warmupIterations': warmup,
    'timedIterations': iterations,
    'initMedianMs': _percentile(initUs, 0.50),
    'initMeanMs': _meanMs(initUs),
    'initP95Ms': _percentile(initUs, 0.95),
    'importMedianMs': _percentile(importUs, 0.50),
    'importMeanMs': _meanMs(importUs),
    'importP95Ms': _percentile(importUs, 0.95),
    'currentRssMb': ProcessInfo.currentRss / (1024 * 1024),
    'maxRssMb': ProcessInfo.maxRss / (1024 * 1024),
  };
}

String _parseMode(List<String> args) {
  for (final arg in args) {
    if (arg.startsWith('--mode=')) {
      return arg.substring('--mode='.length);
    }
  }
  return 'all';
}

Future<void> main(List<String> args) async {
  final mode = _parseMode(args);
  final bpmn500 = _generateBpmnXml(500);

  if (mode == 'viewer' || mode == 'modeler') {
    stdout.writeln(jsonEncode(_measureIsolatedEngine(mode, bpmn500)));
    return;
  }

  final isAot = Platform.resolvedExecutable.endsWith('dart') == false;
  final report = <String, Object?>{
    'generatedAtUtc': DateTime.now().toUtc().toIso8601String(),
    'dartVersion': Platform.version,
    'os': Platform.operatingSystem,
    'runtimeMode': isAot ? 'native-aot' : 'jit-vm',
  };

  // 1. BPMN Viewer vs Modeler: equal warmup (5 each) + 20 alternating timed runs
  const warmup = 5;
  const iterations = 20;
  for (var i = 0; i < warmup; i++) {
    HeadlessBpmnViewer()
      ..importXmlSync(bpmn500)
      ..dispose();
    HeadlessBpmnModeler()
      ..importXmlSync(bpmn500)
      ..dispose();
  }

  final viewerInitUs = <int>[];
  final viewerImportUs = <int>[];
  final modelerInitUs = <int>[];
  final modelerImportUs = <int>[];
  var viewerCount = 0;
  var modelerCount = 0;

  for (var i = 0; i < iterations; i++) {
    final vInitSw = Stopwatch()..start();
    final viewer = HeadlessBpmnViewer();
    vInitSw.stop();
    final vImpSw = Stopwatch()..start();
    viewer.importXmlSync(bpmn500);
    vImpSw.stop();
    viewerCount = viewer.elementRegistry.getAll().length;
    viewerInitUs.add(vInitSw.elapsedMicroseconds);
    viewerImportUs.add(vImpSw.elapsedMicroseconds);
    viewer.dispose();

    final mInitSw = Stopwatch()..start();
    final modeler = HeadlessBpmnModeler();
    mInitSw.stop();
    final mImpSw = Stopwatch()..start();
    modeler.importXmlSync(bpmn500);
    mImpSw.stop();
    modelerCount = modeler.elementRegistry.getAll().length;
    modelerInitUs.add(mInitSw.elapsedMicroseconds);
    modelerImportUs.add(mImpSw.elapsedMicroseconds);
    modeler.dispose();
  }

  viewerInitUs.sort();
  viewerImportUs.sort();
  modelerInitUs.sort();
  modelerImportUs.sort();

  // Spawn isolated subprocesses when compiled to AOT (or via dart) for clean RSS
  Future<Map<String, Object?>> runSubprocess(String engine) async {
    final proc = isAot
        ? await Process.run(Platform.resolvedExecutable, <String>['--mode=$engine'])
        : await Process.run(
            Platform.resolvedExecutable,
            <String>['run', Platform.script.toFilePath(), '--mode=$engine'],
          );
    if (proc.exitCode != 0) {
      throw StateError('Subprocess --mode=$engine failed: ${proc.stderr}');
    }
    return jsonDecode((proc.stdout as String).trim().split('\n').last)
        as Map<String, Object?>;
  }

  final viewerSub = await runSubprocess('viewer');
  final modelerSub = await runSubprocess('modeler');

  report['bpmnViewerVsModeler500'] = <String, Object?>{
    'methodology': 'Equal 5 warmup iterations each, 20 alternating timed iterations (init vs importXmlSync separated), plus isolated subprocess RSS',
    'warmupIterations': warmup,
    'timedIterations': iterations,
    'viewerElements': viewerCount,
    'viewerInitMedianMs': _percentile(viewerInitUs, 0.50),
    'viewerInitMeanMs': _meanMs(viewerInitUs),
    'viewerInitP95Ms': _percentile(viewerInitUs, 0.95),
    'viewerImportMedianMs': _percentile(viewerImportUs, 0.50),
    'viewerImportMeanMs': _meanMs(viewerImportUs),
    'viewerImportP95Ms': _percentile(viewerImportUs, 0.95),
    'viewerSubprocessRssMb': viewerSub['currentRssMb'],
    'viewerSubprocessMaxRssMb': viewerSub['maxRssMb'],
    'modelerElements': modelerCount,
    'modelerInitMedianMs': _percentile(modelerInitUs, 0.50),
    'modelerInitMeanMs': _meanMs(modelerInitUs),
    'modelerInitP95Ms': _percentile(modelerInitUs, 0.95),
    'modelerImportMedianMs': _percentile(modelerImportUs, 0.50),
    'modelerImportMeanMs': _meanMs(modelerImportUs),
    'modelerImportP95Ms': _percentile(modelerImportUs, 0.95),
    'modelerSubprocessRssMb': modelerSub['currentRssMb'],
    'modelerSubprocessMaxRssMb': modelerSub['maxRssMb'],
    'isolatedSubprocesses': <String, Object?>{
      'viewer': viewerSub,
      'modeler': modelerSub,
    },
  };
  stdout.writeln(
    '[BPMN 500 | ${isAot ? "AOT" : "JIT"}] '
    'Viewer init=${_percentile(viewerInitUs, 0.50).toStringAsFixed(3)}ms '
    'import p50/mean/p95=${_percentile(viewerImportUs, 0.50).toStringAsFixed(2)}/'
    '${_meanMs(viewerImportUs).toStringAsFixed(2)}/'
    '${_percentile(viewerImportUs, 0.95).toStringAsFixed(2)}ms '
    'maxRss=${(viewerSub['maxRssMb'] as num).toStringAsFixed(1)}MB | '
    'Modeler init=${_percentile(modelerInitUs, 0.50).toStringAsFixed(3)}ms '
    'import p50/mean/p95=${_percentile(modelerImportUs, 0.50).toStringAsFixed(2)}/'
    '${_meanMs(modelerImportUs).toStringAsFixed(2)}/'
    '${_percentile(modelerImportUs, 0.95).toStringAsFixed(2)}ms '
    'maxRss=${(modelerSub['maxRssMb'] as num).toStringAsFixed(1)}MB',
  );

  // 2. ERD SQL parse / JSON round-trip / scene build / validation / auto-layout
  final erdResults = <String, Object?>{};
  for (final n in const <int>[100, 500, 1000]) {
    final sql = _generateSqlSchema(n);
    final parseSw = Stopwatch()..start();
    final parsed = const ErdSqlParser().parse(sql, dialect: ErdDialect.postgresql);
    parseSw.stop();

    final layoutSw = Stopwatch()..start();
    const ErdAutoLayout().layout(parsed.document);
    layoutSw.stop();

    final scene = DiagramScene();
    final sceneSw = Stopwatch()..start();
    const ErdSceneBuilder().buildInto(parsed.document, scene);
    sceneSw.stop();
    scene.dispose();

    final valSw = Stopwatch()..start();
    final issues = const ErdValidator().validate(parsed.document);
    valSw.stop();

    final jsonSw = Stopwatch()..start();
    final encoded = const ErdJsonCodec().encode(parsed.document, pretty: false);
    const ErdJsonCodec().decode(encoded);
    jsonSw.stop();

    erdResults['$n'] = <String, Object?>{
      'tables': parsed.document.tables.length,
      'relationships': parsed.document.relationships.length,
      'sqlBytes': utf8.encode(sql).length,
      'jsonBytes': utf8.encode(encoded).length,
      'parseMs': parseSw.elapsedMicroseconds / 1000.0,
      'autoLayoutMs': layoutSw.elapsedMicroseconds / 1000.0,
      'sceneBuildMs': sceneSw.elapsedMicroseconds / 1000.0,
      'validateMs': valSw.elapsedMicroseconds / 1000.0,
      'validationIssues': issues.length,
      'jsonRoundTripMs': jsonSw.elapsedMicroseconds / 1000.0,
    };
    stdout.writeln(
      '[ERD $n] parse=${(parseSw.elapsedMicroseconds / 1000).toStringAsFixed(2)}ms '
      'layout=${(layoutSw.elapsedMicroseconds / 1000).toStringAsFixed(2)}ms '
      'scene=${(sceneSw.elapsedMicroseconds / 1000).toStringAsFixed(2)}ms '
      'jsonRT=${(jsonSw.elapsedMicroseconds / 1000).toStringAsFixed(2)}ms',
    );
  }
  report['erd'] = erdResults;

  // 3. Collaboration loopback WebSocket latency, bandwidth & 1000-op stability
  final server = CollabServer(
    authProvider: StaticTokenAuthProvider(
      tokens: const <String, CollabAuthPrincipal>{
        'tok-a': CollabAuthPrincipal(
          userId: 'alice',
          displayName: 'Alice',
          defaultRole: CollabRole.owner,
        ),
        'tok-b': CollabAuthPrincipal(
          userId: 'bob',
          displayName: 'Bob',
          defaultRole: CollabRole.editor,
        ),
      },
    ),
    snapshotEveryNOps: 250,
    maxOpsPerSecond: 10000,
  );
  await server.start(port: 0);

  final txA = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-a');
  final txB = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-b');
  final sA = CollabSessionController(
    documentId: 'bench_doc',
    domain: 'generic',
    clientId: 'c_a',
    userId: 'alice',
    displayName: 'Alice',
    transport: txA,
  );
  final sB = CollabSessionController(
    documentId: 'bench_doc',
    domain: 'generic',
    clientId: 'c_b',
    userId: 'bob',
    displayName: 'Bob',
    transport: txB,
  );
  await sA.connect();
  await sB.connect();

  const opCount = 1000;
  final latenciesUs = <int>[];
  var totalBytes = 0;
  final rssBefore = ProcessInfo.currentRss;
  final sentAt = <String, int>{};

  var received = 0;
  sB.addListener(() {
    while (received < sB.authoritativeOps.length) {
      final op = sB.authoritativeOps[received++];
      final start = sentAt.remove(op.opId);
      if (start != null) {
        latenciesUs.add(DateTime.now().microsecondsSinceEpoch - start);
      }
    }
  });

  final sendSw = Stopwatch()..start();
  for (var i = 0; i < opCount; i++) {
    final opId = 'bop_$i';
    final mut = UpdatePropertiesMutation(
      elementId: 'Task_${i % 20}',
      properties: <String, Object?>{'name': 'Bench Step $i'},
    );
    final op = CollabOperation(
      opId: opId,
      clientId: 'c_a',
      userId: 'alice',
      documentId: 'bench_doc',
      baseRevision: i,
      timestampUtc: DateTime.now().toUtc(),
      mutations: <CollabMutation>[mut],
    );
    totalBytes += utf8.encode(SubmitOpMessage(op).encode()).length;
    sentAt[opId] = DateTime.now().microsecondsSinceEpoch;
    await sA.submitLocalOperation(opId: opId, mutations: <CollabMutation>[mut]);
  }
  while (sB.revision < opCount && sendSw.elapsed < const Duration(seconds: 15)) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  sendSw.stop();
  final rssAfter = ProcessInfo.currentRss;
  latenciesUs.sort();

  final catchSw = Stopwatch()..start();
  final txC = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-b');
  final sC = CollabSessionController(
    documentId: 'bench_doc',
    domain: 'generic',
    clientId: 'c_c',
    userId: 'bob',
    displayName: 'Bob Catchup',
    transport: txC,
  );
  await sC.connect();
  catchSw.stop();

  report['collaboration'] = <String, Object?>{
    'opsSent': opCount,
    'opsReceivedByPeer': sB.revision,
    'catchUpClientRevision': sC.revision,
    'catchUpMs': catchSw.elapsedMicroseconds / 1000.0,
    'totalWallMs': sendSw.elapsedMicroseconds / 1000.0,
    'avgBytesPerOp': totalBytes / opCount,
    'broadcastLatencyP50Ms': _percentile(latenciesUs, 0.50),
    'broadcastLatencyP95Ms': _percentile(latenciesUs, 0.95),
    'broadcastLatencyP99Ms': _percentile(latenciesUs, 0.99),
    'rssDeltaMb': math.max(0.0, (rssAfter - rssBefore) / (1024 * 1024)),
  };
  stdout.writeln(
    '[Collab 1000 ops] recv=${sB.revision}/$opCount '
    'p50=${_percentile(latenciesUs, 0.50).toStringAsFixed(2)}ms '
    'p95=${_percentile(latenciesUs, 0.95).toStringAsFixed(2)}ms '
    'avgBytes=${(totalBytes / opCount).toStringAsFixed(0)}B '
    'catchUp=${(catchSw.elapsedMicroseconds / 1000).toStringAsFixed(2)}ms',
  );

  sA.dispose();
  sB.dispose();
  sC.dispose();
  await txA.dispose();
  await txB.dispose();
  await txC.dispose();
  await server.stop();

  final outFile = File('benchmarks/ecosystem_results.json');
  await outFile.writeAsString(const JsonEncoder.withIndent('  ').convert(report));
  stdout.writeln('Saved benchmarks/ecosystem_results.json');
}
