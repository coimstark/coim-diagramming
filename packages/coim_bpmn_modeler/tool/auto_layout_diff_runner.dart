import 'dart:convert';
import 'dart:io';

import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

bool _overlaps(DiagramRect a, DiagramRect b) {
  return a.left < b.right &&
      a.right > b.left &&
      a.top < b.bottom &&
      a.bottom > b.top;
}

Future<Map<String, Object?>> _runFixture(
  BpmnAutoLayout autoLayout,
  String xml,
) async {
  try {
    final res = autoLayout.layoutXml(xml);
    final modeler = HeadlessBpmnModeler();
    final importRes = await modeler.importXml(res.xml);
    modeler.dispose();

    final shapeIds = <String>{};
    final edgeIds = <String>{};
    var allBoundsPositiveFinite = true;
    var allEdgesHaveMin2Waypoints = true;
    final flowNodesByParent = <String, List<DiagramRect>>{};

    for (final diag in res.definitions.diagrams) {
      final plane = diag.plane;
      if (plane == null) continue;
      for (final pe in plane.planeElement) {
        final el = pe.get('bpmnElement');
        if (el is! ModdleElement) continue;
        final id = el.get('id') as String?;
        if (id == null || id.isEmpty) continue;

        if (pe.instanceOf('bpmndi:BPMNShape')) {
          shapeIds.add(id);
          final b = pe.get('bounds');
          if (b is! ModdleElement) {
            allBoundsPositiveFinite = false;
            continue;
          }
          final x = (b.get('x') as num?)?.toDouble();
          final y = (b.get('y') as num?)?.toDouble();
          final w = (b.get('width') as num?)?.toDouble();
          final h = (b.get('height') as num?)?.toDouble();
          if (x == null ||
              y == null ||
              w == null ||
              h == null ||
              !x.isFinite ||
              !y.isFinite ||
              !w.isFinite ||
              !h.isFinite ||
              w <= 0 ||
              h <= 0) {
            allBoundsPositiveFinite = false;
          } else if (el.instanceOf('bpmn:FlowNode') &&
              !el.instanceOf('bpmn:BoundaryEvent')) {
            final pId = el.moddleParent?.get('id') as String? ?? '__root__';
            flowNodesByParent
                .putIfAbsent(pId, () => <DiagramRect>[])
                .add(DiagramRect(x, y, w, h));
          }
        } else if (pe.instanceOf('bpmndi:BPMNEdge')) {
          edgeIds.add(id);
          final wps = pe.get('waypoint') as List<Object?>? ?? const <Object?>[];
          if (wps.length < 2) {
            allEdgesHaveMin2Waypoints = false;
          } else {
            for (final wp in wps) {
              if (wp is! ModdleElement) {
                allEdgesHaveMin2Waypoints = false;
                break;
              }
              final wx = (wp.get('x') as num?)?.toDouble();
              final wy = (wp.get('y') as num?)?.toDouble();
              if (wx == null || wy == null || !wx.isFinite || !wy.isFinite) {
                allEdgesHaveMin2Waypoints = false;
                break;
              }
            }
          }
        }
      }
    }

    var siblingFlowNodeOverlapCount = 0;
    for (final list in flowNodesByParent.values) {
      for (var i = 0; i < list.length; i++) {
        for (var j = i + 1; j < list.length; j++) {
          if (_overlaps(list[i], list[j])) {
            siblingFlowNodeOverlapCount++;
          }
        }
      }
    }

    final sortedShapes = shapeIds.toList()..sort();
    final sortedEdges = edgeIds.toList()..sort();
    final isEmptyDefs =
        res.warnings.any((w) => w.code == 'NO_ROOT_ELEMENT') &&
        shapeIds.isEmpty &&
        edgeIds.isEmpty;
    return <String, Object?>{
      'error': null,
      'importedCleanly': importRes.warnings.isEmpty || isEmptyDefs,
      'warnings': res.warnings.map((w) => w.code).toList(),
      'shapeIds': sortedShapes,
      'edgeIds': sortedEdges,
      'allBoundsPositiveFinite': allBoundsPositiveFinite,
      'allEdgesHaveMin2Waypoints': allEdgesHaveMin2Waypoints,
      'siblingFlowNodeOverlapCount': siblingFlowNodeOverlapCount,
    };
  } catch (e) {
    return <String, Object?>{
      'error': e.toString(),
      'importedCleanly': false,
      'shapeIds': <String>[],
      'edgeIds': <String>[],
      'allBoundsPositiveFinite': false,
      'allEdgesHaveMin2Waypoints': false,
      'siblingFlowNodeOverlapCount': 0,
    };
  }
}

Future<void> main(List<String> args) async {
  final repoRoot = args.isNotEmpty ? args.first : Directory.current.path;
  final fixturesFile = File(
    '$repoRoot/tools/differential/phase5b_fixtures.json',
  );
  final fixtures =
      jsonDecode(fixturesFile.readAsStringSync()) as Map<String, Object?>;
  final layoutFixtures =
      fixtures['autoLayoutFixtures']! as Map<String, Object?>;

  const autoLayout = BpmnAutoLayout();
  final output = <String, Object?>{};

  for (final entry in layoutFixtures.entries) {
    output[entry.key] = await _runFixture(autoLayout, entry.value! as String);
  }

  final upstreamDir = Directory(
    '$repoRoot/.upstream/bpmn-auto-layout/test/fixtures',
  );
  final upstreamFiles =
      upstreamDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.bpmn'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  for (final f in upstreamFiles) {
    final name = f.uri.pathSegments.last;
    output['upstream/$name'] = await _runFixture(
      autoLayout,
      f.readAsStringSync(),
    );
  }

  stdout.write(const JsonEncoder.withIndent('  ').convert(output));
}
