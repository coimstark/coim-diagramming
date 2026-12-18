import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:xml/xml.dart';

void main(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln(
      'Usage: dart run packages/coim_bpmn_modeler/tool/rendering_diff_runner.dart <repoRoot> [--out-dir <dir>]',
    );
    exit(2);
  }
  final repoRoot = args[0];
  String? outDir;
  for (var i = 1; i < args.length; i++) {
    if (args[i] == '--out-dir' && i + 1 < args.length) {
      outDir = args[++i];
    }
  }
  if (outDir != null) {
    Directory(outDir).createSync(recursive: true);
  }

  final fixturesDir = Directory(
    '$repoRoot/tools/differential/fixtures/rendering',
  );
  final files =
      fixturesDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.bpmn'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  final specs = <({String name, String path})>[
    for (final f in files)
      (name: f.uri.pathSegments.last.replaceAll('.bpmn', ''), path: f.path),
    (
      name: '06_upstream_complex',
      path: '$repoRoot/.upstream/bpmn-js/test/fixtures/bpmn/complex.bpmn',
    ),
  ];

  final out = <String, Object?>{};
  for (final spec in specs) {
    final xml = File(spec.path).readAsStringSync();
    final modeler = HeadlessBpmnModeler();
    modeler.importXmlSync(xml);
    final svg = const BpmnSvgExporter().export(modeler);
    if (outDir != null) {
      File('$outDir/${spec.name}_native.svg').writeAsStringSync(svg);
    }
    out[spec.name] = _analyzeSvg(spec.name, svg, modeler);
    modeler.dispose();
  }

  stdout.write(jsonEncode(out));
}

Map<String, Object?> _analyzeSvg(
  String name,
  String svg,
  HeadlessBpmnModeler modeler,
) {
  final doc = XmlDocument.parse(svg);
  final rootSvg = doc.rootElement;
  final viewBoxStr = rootSvg.getAttribute('viewBox') ?? '';
  final viewBox = viewBoxStr
      .trim()
      .split(RegExp(r'[\s,]+'))
      .where((s) => s.isNotEmpty)
      .map(double.parse)
      .toList();

  final markerIds = <String>[
    for (final m in rootSvg.findAllElements('marker'))
      if (m.getAttribute('id') != null) m.getAttribute('id')!,
  ];

  final elements = <String, Object?>{};
  final indexed = <String, XmlElement>{};
  for (final el in rootSvg.descendants.whereType<XmlElement>()) {
    final id = el.getAttribute('data-element-id');
    if (id != null && !id.endsWith('_msg')) {
      indexed[id] = el;
    }
  }

  final activeRoot = modeler.canvas.rootElement;
  for (final el in modeler.elementRegistry.getAll()) {
    if (identical(el, activeRoot) || el.hidden) continue;
    final domNode = indexed[el.id];
    if (domNode == null) continue;

    final isLabel = el is DiagramLabel;
    final isConn = el is DiagramConnection;
    final subNodes = <XmlElement>[
      domNode,
      ...domNode.descendants.whereType<XmlElement>(),
    ];

    var paths = 0;
    var rects = 0;
    var circles = 0;
    var polygons = 0;
    var polylines = 0;
    var texts = 0;
    final strokeColors = <String>{};
    final fillColors = <String>{};

    for (final node in subNodes) {
      switch (node.name.local) {
        case 'path':
          paths++;
        case 'rect':
          rects++;
        case 'circle':
          circles++;
        case 'polygon':
          polygons++;
        case 'polyline':
          polylines++;
        case 'text':
          texts++;
      }
      final s = node.getAttribute('stroke');
      if (s != null && s != 'none') strokeColors.add(s.toLowerCase());
      final f = node.getAttribute('fill');
      if (f != null && f != 'none') fillColors.add(f.toLowerCase());
    }

    // MessageFlow envelope sits in sibling `<path data-element-id="${id}_msg">`
    final msgSibling = indexed['${el.id}_msg'];
    final hasMsgEnvelope = rootSvg.descendants.whereType<XmlElement>().any(
      (e) => e.getAttribute('data-element-id') == '${el.id}_msg',
    );
    if (msgSibling != null) {
      paths++;
    }

    final textStr = subNodes
        .where((n) => n.name.local == 'text')
        .map((n) => n.innerText)
        .join(' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    final translate = _parseTranslate(domNode.getAttribute('transform'));
    final visualBounds = _computeElementSvgBounds(domNode, translate);

    Map<String, double> modelBounds;
    if (el is DiagramConnection && el.waypoints.isNotEmpty) {
      var minX = double.infinity;
      var minY = double.infinity;
      var maxX = double.negativeInfinity;
      var maxY = double.negativeInfinity;
      for (final wp in el.waypoints) {
        minX = math.min(minX, wp.x);
        minY = math.min(minY, wp.y);
        maxX = math.max(maxX, wp.x);
        maxY = math.max(maxY, wp.y);
      }
      modelBounds = <String, double>{
        'x': _r2(minX),
        'y': _r2(minY),
        'width': _r2(maxX - minX),
        'height': _r2(maxY - minY),
      };
    } else {
      final b = el.bounds;
      modelBounds = <String, double>{
        'x': _r2(b.x),
        'y': _r2(b.y),
        'width': _r2(b.width),
        'height': _r2(b.height),
      };
    }

    elements[el.id] = <String, Object?>{
      'id': el.id,
      'type': el.type,
      'isConnection': isConn,
      'isLabel': isLabel,
      'modelBounds': modelBounds,
      'svgBounds': visualBounds,
      'text': textStr,
      'hasMessageEnvelope': hasMsgEnvelope,
      'strokeColors': strokeColors.toList()..sort(),
      'fillColors': fillColors.toList()..sort(),
      'primitives': <String, int>{
        'paths': paths,
        'rects': rects,
        'circles': circles,
        'polygons': polygons,
        'polylines': polylines,
        'texts': texts,
      },
    };
  }

  return <String, Object?>{
    'name': name,
    'viewBox': viewBox,
    'markerIds': markerIds,
    'elementCount': elements.length,
    'elements': elements,
    'hasScriptTag': svg.toLowerCase().contains('<script'),
    'hasJavascriptUri': svg.toLowerCase().contains('javascript:'),
  };
}

({double x, double y}) _parseTranslate(String? attr) {
  if (attr == null) return (x: 0, y: 0);
  final m = RegExp(r'translate\(\s*([-+0-9.eE]+)[,\s]+([-+0-9.eE]+)\s*\)')
      .firstMatch(attr);
  if (m != null) {
    return (
      x: double.tryParse(m.group(1)!) ?? 0,
      y: double.tryParse(m.group(2)!) ?? 0,
    );
  }
  return (x: 0, y: 0);
}

Map<String, double>? _computeElementSvgBounds(
  XmlElement domNode,
  ({double x, double y}) translate,
) {
  final nodes = <XmlElement>[
    domNode,
    ...domNode.descendants.whereType<XmlElement>(),
  ];
  var minX = double.infinity;
  var minY = double.infinity;
  var maxX = double.negativeInfinity;
  var maxY = double.negativeInfinity;

  void addPt(double x, double y) {
    minX = math.min(minX, x + translate.x);
    minY = math.min(minY, y + translate.y);
    maxX = math.max(maxX, x + translate.x);
    maxY = math.max(maxY, y + translate.y);
  }

  for (final n in nodes) {
    switch (n.name.local) {
      case 'rect':
        final x = double.tryParse(n.getAttribute('x') ?? '0') ?? 0;
        final y = double.tryParse(n.getAttribute('y') ?? '0') ?? 0;
        final w = double.tryParse(n.getAttribute('width') ?? '0') ?? 0;
        final h = double.tryParse(n.getAttribute('height') ?? '0') ?? 0;
        addPt(x, y);
        addPt(x + w, y + h);
      case 'circle':
        final cx = double.tryParse(n.getAttribute('cx') ?? '0') ?? 0;
        final cy = double.tryParse(n.getAttribute('cy') ?? '0') ?? 0;
        final r = double.tryParse(n.getAttribute('r') ?? '0') ?? 0;
        addPt(cx - r, cy - r);
        addPt(cx + r, cy + r);
      case 'polygon':
      case 'polyline':
        final pts = (n.getAttribute('points') ?? '').trim().split(
          RegExp(r'\s+'),
        );
        for (final p in pts) {
          final xy = p.split(',');
          if (xy.length == 2) {
            final px = double.tryParse(xy[0]);
            final py = double.tryParse(xy[1]);
            if (px != null && py != null) addPt(px, py);
          }
        }
      case 'line':
        final x1 = double.tryParse(n.getAttribute('x1') ?? '0') ?? 0;
        final y1 = double.tryParse(n.getAttribute('y1') ?? '0') ?? 0;
        final x2 = double.tryParse(n.getAttribute('x2') ?? '0') ?? 0;
        final y2 = double.tryParse(n.getAttribute('y2') ?? '0') ?? 0;
        addPt(x1, y1);
        addPt(x2, y2);
      case 'text':
        final x = double.tryParse(n.getAttribute('x') ?? '0') ?? 0;
        final y = double.tryParse(n.getAttribute('y') ?? '0') ?? 0;
        addPt(x, y);
      case 'path':
        final d = n.getAttribute('d') ?? '';
        for (final c in parseSvgPath(d)) {
          if (c.kind != SvgPathCommandKind.close) {
            addPt(c.x, c.y);
          }
        }
    }
  }

  if (!minX.isFinite) return null;
  return <String, double>{
    'x': _r2(minX),
    'y': _r2(minY),
    'width': _r2(maxX - minX),
    'height': _r2(maxY - minY),
  };
}

double _r2(double v) => (v * 100).round() / 100;
