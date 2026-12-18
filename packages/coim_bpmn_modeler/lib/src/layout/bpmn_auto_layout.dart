import 'dart:collection';
import 'dart:math' as math;

import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_viewer_core/coim_bpmn_viewer_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

import '../modeling/bpmn_element_factory.dart';
import '../modeling/bpmn_factory.dart';
import '../util/bpmn_outline_resolver.dart';
import 'bpmn_layouter.dart';

/// Tuning constants for automatic BPMN 2.0.2 diagram layout.
final class BpmnAutoLayoutOptions {
  const BpmnAutoLayoutOptions({
    this.horizontalGap = 60.0,
    this.verticalGap = 50.0,
    this.padding = 40.0,
    this.subProcessPadding = 36.0,
    this.poolSpacing = 60.0,
    this.lanePadding = 24.0,
    this.laneHeaderWidth = 30.0,
    this.preserveExistingLayout = false,
  });

  final double horizontalGap;
  final double verticalGap;
  final double padding;
  final double subProcessPadding;
  final double poolSpacing;
  final double lanePadding;
  final double laneHeaderWidth;

  /// When `true`, preserves existing positive finite `dc:Bounds` and valid
  /// `di:waypoint` routes for elements that already have diagram interchange
  /// geometry, laying out only unplaced elements.
  final bool preserveExistingLayout;
}

/// Non-fatal diagnostic emitted by [BpmnAutoLayout].
final class BpmnAutoLayoutWarning {
  const BpmnAutoLayoutWarning({
    required this.code,
    required this.message,
    this.elementId,
  });

  final String code;
  final String message;
  final String? elementId;

  @override
  String toString() => '[$code] ${elementId ?? '<root>'}: $message';
}

/// Result of running [BpmnAutoLayout].
final class BpmnAutoLayoutResult {
  const BpmnAutoLayoutResult({
    required this.definitions,
    required this.xml,
    required this.warnings,
  });

  final BpmnDefinitions definitions;
  final String xml;
  final List<BpmnAutoLayoutWarning> warnings;
}

final class _LayoutScopeBox {
  _LayoutScopeBox({
    required this.scope,
    required this.width,
    required this.height,
  });

  final ModdleElement scope;
  double width;
  double height;
  final Map<ModdleElement, DiagramRect> localBounds =
      <ModdleElement, DiagramRect>{};
  final Set<ModdleElement> expandedSubProcesses = <ModdleElement>{};
}

/// Pure-Dart automatic BPMN 2.0.2 diagram layout engine producing valid BPMN DI
/// (`bpmndi:BPMNDiagram`, shapes, cropped orthogonal edges, and external labels).
///
/// Supports single processes, cyclic sequence flow graphs (back-edge reversal +
/// Sugiyama layering & barycenter ordering), multi-pool collaborations, nested
/// swimlanes via `flowNodeRef`, recursive expanded sub-processes, attached
/// boundary events, data objects/stores, text annotations, and cross-pool
/// message flows.
///
/// Known upstream comparison note vs `bpmn-auto-layout@2.0.0-alpha.2`:
/// Collaborations whose participants have no `processRef` emit collapsed empty
/// pools cleanly with a warning rather than throwing; deeply nested multi-level
/// vertical lane sets default to horizontal swimlane orientation unless an
/// existing DI `isHorizontal: false` flag is present.
class BpmnAutoLayout {
  const BpmnAutoLayout();

  /// Parses [xml], runs automatic layout, and serializes back to formatted BPMN
  /// 2.0.2 XML while preserving all semantics and custom extension elements.
  BpmnAutoLayoutResult layoutXml(
    String xml, {
    BpmnModdle? moddle,
    BpmnAutoLayoutOptions options = const BpmnAutoLayoutOptions(),
  }) {
    final engine = moddle ?? BpmnModdle();
    final parsed = engine.fromXmlSync(xml);
    final defs = parsed.rootElement;
    if (defs is! BpmnDefinitions) {
      throw StateError(
        'Expected bpmn:Definitions root, got ${defs.moddleType}',
      );
    }
    return layoutDefinitions(defs, moddle: engine, options: options);
  }

  /// Generates fresh BPMN DI diagrams on [definitions] and returns formatted XML.
  BpmnAutoLayoutResult layoutDefinitions(
    BpmnDefinitions definitions, {
    BpmnModdle? moddle,
    BpmnAutoLayoutOptions options = const BpmnAutoLayoutOptions(),
  }) {
    final engine = moddle ?? BpmnModdle();
    final factory = BpmnFactory(engine);
    final warnings = <BpmnAutoLayoutWarning>[];

    // Preserve previous expansion, orientation, color, and geometry hints
    // before clearing diagrams.
    final prevExpanded = <String>{};
    final prevHorizontal = <String, bool>{};
    final prevColors = <String, Map<String, Object?>>{};
    final prevShapeBounds = <String, DiagramRect>{};
    final prevEdgeWaypoints = <String, List<DiagramPoint>>{};
    for (final diagram in definitions.diagrams) {
      final plane = diagram.plane;
      if (plane == null) continue;
      for (final pe in plane.planeElement) {
        final bpmnEl = pe.get('bpmnElement') as ModdleElement?;
        final id = bpmnEl?.get('id') as String?;
        if (id == null) continue;
        if (pe.get('isExpanded') == true) {
          prevExpanded.add(id);
        }
        final isHoriz = pe.get('isHorizontal');
        if (isHoriz is bool) {
          prevHorizontal[id] = isHoriz;
        }
        final colors = <String, Object?>{};
        for (final key in const <String>[
          'bioc:fill',
          'bioc:stroke',
          'color:background-color',
          'color:border-color',
          'color:color',
        ]) {
          final v = pe.get(key);
          if (v != null) colors[key] = v;
        }
        if (colors.isNotEmpty) {
          prevColors[id] = colors;
        }
        if (options.preserveExistingLayout) {
          if (pe.instanceOf('bpmndi:BPMNShape')) {
            final b = pe.get('bounds');
            if (b is ModdleElement) {
              final x = (b.get('x') as num?)?.toDouble();
              final y = (b.get('y') as num?)?.toDouble();
              final w = (b.get('width') as num?)?.toDouble();
              final h = (b.get('height') as num?)?.toDouble();
              if (x != null &&
                  y != null &&
                  w != null &&
                  h != null &&
                  x.isFinite &&
                  y.isFinite &&
                  w.isFinite &&
                  h.isFinite &&
                  w > 0 &&
                  h > 0) {
                prevShapeBounds[id] = DiagramRect(x, y, w, h);
              }
            }
          } else if (pe.instanceOf('bpmndi:BPMNEdge')) {
            final wps =
                pe.get('waypoint') as List<Object?>? ?? const <Object?>[];
            final pts = <DiagramPoint>[];
            var allValid = wps.length >= 2;
            for (final wp in wps) {
              if (wp is! ModdleElement) {
                allValid = false;
                break;
              }
              final wx = (wp.get('x') as num?)?.toDouble();
              final wy = (wp.get('y') as num?)?.toDouble();
              if (wx == null || wy == null || !wx.isFinite || !wy.isFinite) {
                allValid = false;
                break;
              }
              pts.add(DiagramPoint(wx, wy));
            }
            if (allValid) {
              prevEdgeWaypoints[id] = pts;
            }
          }
        }
      }
    }

    final root = _selectRoot(definitions);
    if (root == null) {
      warnings.add(
        const BpmnAutoLayoutWarning(
          code: 'NO_ROOT_ELEMENT',
          message: 'No Process or Collaboration found in definitions.',
        ),
      );
      return BpmnAutoLayoutResult(
        definitions: definitions,
        xml: engine.toXmlSync(definitions, format: true).xml,
        warnings: warnings,
      );
    }

    definitions.diagrams.clear();

    final globalBounds = <ModdleElement, DiagramRect>{};
    final expandedSet = <ModdleElement>{};
    final connections = <ModdleElement>[];

    if (root.instanceOf('bpmn:Collaboration')) {
      _layoutCollaboration(
        root,
        globalBounds,
        expandedSet,
        connections,
        prevExpanded,
        prevHorizontal,
        options,
        warnings,
      );
    } else {
      final laneSets = _list(root, 'laneSets');
      final box = laneSets.isNotEmpty
          ? _layoutProcessWithLanes(
              root,
              laneSets.first,
              prevExpanded,
              options,
              warnings,
              headerOffsetX: 0,
            )
          : _layoutFlowContainer(root, prevExpanded, options, warnings);
      _commitLocalBounds(box, 0, 0, globalBounds, expandedSet);
      _collectConnectionsRecursive(root, connections);
    }

    final preservedShapeIds = <String>{};
    if (options.preserveExistingLayout && prevShapeBounds.isNotEmpty) {
      for (final sem in globalBounds.keys.toList()) {
        final id = sem.get('id') as String?;
        if (id != null && prevShapeBounds.containsKey(id)) {
          globalBounds[sem] = prevShapeBounds[id]!;
          preservedShapeIds.add(id);
        }
      }
    }

    // Emit DI diagram plane and all shapes/edges.
    final diagram = factory.create<BpmndiBpmnDiagram>('bpmndi:BPMNDiagram');
    final plane = factory.createDiPlane(root);
    diagram.plane = plane;
    plane.moddleParent = diagram;
    diagram.moddleParent = definitions;
    definitions.diagrams.add(diagram);

    final shapesBySemantic = <ModdleElement, DiagramShape>{};
    final diShapesBySemantic = <ModdleElement, BpmndiBpmnShape>{};

    // Emit shapes in stable structural order: Participants/Lanes -> FlowNodes/Artifacts.
    final orderedSemantics = globalBounds.keys.toList();
    orderedSemantics.sort((a, b) {
      int rank(ModdleElement e) {
        if (e.instanceOf('bpmn:Participant')) return 0;
        if (e.instanceOf('bpmn:Lane')) return 1;
        if (e.instanceOf('bpmn:SubProcess')) return 2;
        if (e.instanceOf('bpmn:Group')) return 5;
        return 3;
      }

      final cmp = rank(a).compareTo(rank(b));
      if (cmp != 0) return cmp;
      return _compareById(a, b);
    });

    for (final sem in orderedSemantics) {
      final rect = globalBounds[sem]!;
      final id = sem.get('id') as String?;
      final diAttrs = <String, Object?>{};
      if (sem.instanceOf('bpmn:SubProcess')) {
        diAttrs['isExpanded'] = expandedSet.contains(sem);
      }
      if (sem.instanceOf('bpmn:Participant') || sem.instanceOf('bpmn:Lane')) {
        diAttrs['isHorizontal'] =
            (id != null ? prevHorizontal[id] : null) ?? true;
      }
      if (sem.instanceOf('bpmn:ExclusiveGateway')) {
        diAttrs['isMarkerVisible'] = true;
      }
      if (id != null && prevColors.containsKey(id)) {
        diAttrs.addAll(prevColors[id]!);
      }
      final diShape = factory.createDiShape(sem, diAttrs);
      diShape.bounds = factory.createDiBounds(rect);
      diShape.bounds!.moddleParent = diShape;
      diShape.moddleParent = plane;
      plane.planeElement.add(diShape);
      diShapesBySemantic[sem] = diShape;

      final diagramShape = BpmnElementFactory(factory).createBpmnShape(
        businessObject: sem,
        di: diShape,
        x: rect.x,
        y: rect.y,
        width: rect.width,
        height: rect.height,
        isExpanded: diAttrs['isExpanded'] as bool?,
        isHorizontal: diAttrs['isHorizontal'] as bool?,
      );
      shapesBySemantic[sem] = diagramShape;

      // Add external DI label bounds if element has label text.
      final labelText = getLabel(sem);
      if (labelText.isNotEmpty && isLabelExternal(sem)) {
        final labelMid = getExternalLabelMid(diagramShape);
        final labelBounds = DiagramRect(
          (labelMid.x - defaultLabelWidth / 2).roundToDouble(),
          (labelMid.y - defaultLabelHeight / 2).roundToDouble(),
          defaultLabelWidth,
          defaultLabelHeight,
        );
        final diLabel = factory.createDiLabel(<String, Object?>{
          'bounds': factory.createDiBounds(labelBounds),
        });
        diLabel.bounds!.moddleParent = diLabel;
        diLabel.moddleParent = diShape;
        diShape.label = diLabel;
      }
    }

    // Wire attachers on host shapes so BpmnLayouter respects boundary positions.
    for (final sem in orderedSemantics) {
      if (sem.instanceOf('bpmn:BoundaryEvent')) {
        final hostRef = sem.get('attachedToRef') as ModdleElement?;
        final shape = shapesBySemantic[sem];
        final hostShape = hostRef != null ? shapesBySemantic[hostRef] : null;
        if (shape != null && hostShape != null) {
          shape.host = hostShape;
        }
      }
    }

    // Route orthogonal Manhattan connections and crop endpoints on boundaries.
    final registry = ElementRegistry(EventBus());
    for (final s in shapesBySemantic.values) {
      registry.add(s);
    }
    final layouter = BpmnLayouter(registry);
    final docking = GeometricConnectionDocking(
      outlineResolver: resolveBpmnShapeOutline,
    );

    final uniqueConnections = <ModdleElement>{...connections}.toList()
      ..sort(_compareById);
    for (final conn in uniqueConnections) {
      final pair = _resolveConnectionEndpoints(conn, shapesBySemantic);
      if (pair == null) continue;
      final sourceShape = pair.$1;
      final targetShape = pair.$2;
      final connId = conn.get('id') as String?;

      final edgeAttrs = <String, Object?>{
        'sourceElement': diShapesBySemantic[pair.$3],
        'targetElement': diShapesBySemantic[pair.$4],
      };
      if (connId != null && prevColors.containsKey(connId)) {
        edgeAttrs.addAll(prevColors[connId]!);
      }
      final diEdge = factory.createDiEdge(conn, edgeAttrs);
      final diagramConn = DiagramConnection(
        id: connId ?? factory.moddle.ids.nextPrefixed('edge_'),
        type: conn.moddleType,
        source: sourceShape,
        target: targetShape,
        businessObject: conn,
        di: diEdge,
      );

      final preservedWps =
          options.preserveExistingLayout &&
              connId != null &&
              preservedShapeIds.contains(sourceShape.id) &&
              preservedShapeIds.contains(targetShape.id)
          ? prevEdgeWaypoints[connId]
          : null;

      final List<DiagramPoint> cropped;
      if (preservedWps != null) {
        cropped = preservedWps;
      } else {
        final rawWaypoints = layouter.layoutConnection(
          diagramConn,
          source: sourceShape,
          target: targetShape,
        );
        diagramConn.waypoints = rawWaypoints;
        cropped = docking.getCroppedWaypoints(
          diagramConn,
          source: sourceShape,
          target: targetShape,
        );
      }
      diagramConn.waypoints = cropped;

      final diWaypoints = factory.createDiWaypoints(cropped);
      for (final wp in diWaypoints) {
        wp.moddleParent = diEdge;
      }
      diEdge.waypoint = diWaypoints;
      diEdge.moddleParent = plane;
      plane.planeElement.add(diEdge);

      final flowName = getLabel(conn);
      if (flowName.isNotEmpty) {
        final mid = getFlowLabelPosition(cropped);
        final labelBounds = DiagramRect(
          (mid.x - defaultLabelWidth / 2).roundToDouble(),
          (mid.y - defaultLabelHeight / 2).roundToDouble(),
          defaultLabelWidth,
          defaultLabelHeight,
        );
        final diLabel = factory.createDiLabel(<String, Object?>{
          'bounds': factory.createDiBounds(labelBounds),
        });
        diLabel.bounds!.moddleParent = diLabel;
        diLabel.moddleParent = diEdge;
        diEdge.label = diLabel;
      }
    }

    final serialized = engine.toXmlSync(definitions, format: true).xml;
    return BpmnAutoLayoutResult(
      definitions: definitions,
      xml: serialized,
      warnings: warnings,
    );
  }

  static ModdleElement? _selectRoot(BpmnDefinitions defs) {
    ModdleElement? firstProcess;
    for (final r in defs.rootElements) {
      if (r.instanceOf('bpmn:Collaboration')) return r;
      if (firstProcess == null && r.instanceOf('bpmn:Process')) {
        firstProcess = r;
      }
    }
    return firstProcess;
  }

  static void _layoutCollaboration(
    ModdleElement collaboration,
    Map<ModdleElement, DiagramRect> globalBounds,
    Set<ModdleElement> expandedSet,
    List<ModdleElement> connections,
    Set<String> prevExpanded,
    Map<String, bool> prevHorizontal,
    BpmnAutoLayoutOptions options,
    List<BpmnAutoLayoutWarning> warnings,
  ) {
    final participants = _list(collaboration, 'participants');
    var cursorY = options.padding;
    const cursorX = 40.0;

    // Pre-layout expanded pools so we know uniform pool width.
    final poolBoxes = <ModdleElement, _LayoutScopeBox?>{};
    var maxPoolWidth = defaultCollapsedParticipantSize.width + 200;

    for (final p in participants) {
      final procRef = p.get('processRef') as ModdleElement?;
      if (procRef == null) {
        poolBoxes[p] = null;
        warnings.add(
          BpmnAutoLayoutWarning(
            code: 'EMPTY_PARTICIPANT',
            message:
                'Participant has no processRef; emitted as a collapsed pool.',
            elementId: p.get('id') as String?,
          ),
        );
        continue;
      }
      final laneSets = _list(procRef, 'laneSets');
      final box = laneSets.isNotEmpty
          ? _layoutProcessWithLanes(
              procRef,
              laneSets.first,
              prevExpanded,
              options,
              warnings,
            )
          : _layoutFlowContainer(procRef, prevExpanded, options, warnings);
      poolBoxes[p] = box;
      final headerOffset = options.laneHeaderWidth;
      maxPoolWidth = math.max(maxPoolWidth, box.width + headerOffset);
    }

    for (final p in participants) {
      final procRef = p.get('processRef') as ModdleElement?;
      final box = poolBoxes[p];
      if (procRef == null || box == null) {
        final rect = DiagramRect(
          cursorX,
          cursorY,
          maxPoolWidth,
          defaultCollapsedParticipantSize.height,
        );
        globalBounds[p] = rect;
        cursorY += rect.height + options.poolSpacing;
        continue;
      }

      final poolHeight = math.max(box.height, defaultParticipantSize.height);
      final poolRect = DiagramRect(cursorX, cursorY, maxPoolWidth, poolHeight);
      globalBounds[p] = poolRect;

      // Expand lanes to match full uniform pool width if lanes exist.
      final laneOffsetX = cursorX + options.laneHeaderWidth;
      final laneTargetWidth = maxPoolWidth - options.laneHeaderWidth;
      _commitLocalBounds(
        box,
        laneOffsetX,
        cursorY,
        globalBounds,
        expandedSet,
        overrideLaneRightX: laneOffsetX + laneTargetWidth,
      );

      _collectConnectionsRecursive(procRef, connections);
      cursorY += poolHeight + options.poolSpacing;
    }

    connections.addAll(_list(collaboration, 'messageFlows'));
    for (final art in _list(collaboration, 'artifacts')) {
      if (art.instanceOf('bpmn:TextAnnotation') ||
          art.instanceOf('bpmn:Group')) {
        final sz = getDefaultBpmnSize(art);
        globalBounds[art] = DiagramRect(cursorX, cursorY, sz.width, sz.height);
        cursorY += sz.height + options.verticalGap;
      } else if (art.instanceOf('bpmn:Association')) {
        connections.add(art);
      }
    }
  }

  static _LayoutScopeBox _layoutProcessWithLanes(
    ModdleElement process,
    ModdleElement laneSet,
    Set<String> prevExpanded,
    BpmnAutoLayoutOptions options,
    List<BpmnAutoLayoutWarning> warnings, {
    double? headerOffsetX,
  }) {
    final lanes = _list(laneSet, 'lanes');
    if (lanes.isEmpty) {
      return _layoutFlowContainer(process, prevExpanded, options, warnings);
    }

    // Map each FlowNode to its leaf lane and record hierarchy depth for arbitrary
    // multi-level lane nesting.
    final nodeToLane = <ModdleElement, ModdleElement>{};
    final leafLanes = <ModdleElement>[];
    final laneDepths = <ModdleElement, int>{};
    var maxLaneDepth = 0;

    void collectLeafLanes(ModdleElement lane, int depth) {
      laneDepths[lane] = depth;
      if (depth > maxLaneDepth) maxLaneDepth = depth;
      final childLaneSet = lane.get('childLaneSet') as ModdleElement?;
      final childLanes = childLaneSet != null
          ? _list(childLaneSet, 'lanes')
          : const <ModdleElement>[];
      if (childLanes.isEmpty) {
        leafLanes.add(lane);
        for (final ref in _list(lane, 'flowNodeRef')) {
          nodeToLane[ref] = lane;
        }
      } else {
        for (final cl in childLanes) {
          collectLeafLanes(cl, depth + 1);
        }
      }
    }

    for (final l in lanes) {
      collectLeafLanes(l, 0);
    }

    final flowElements = _list(process, 'flowElements');
    final subBoxes = <ModdleElement, _LayoutScopeBox>{};
    final primaryNodes = <ModdleElement>[];
    final boundaryEvents = <ModdleElement>[];

    for (final fe in flowElements) {
      if (fe.instanceOf('bpmn:BoundaryEvent')) {
        boundaryEvents.add(fe);
      } else if (fe.instanceOf('bpmn:SequenceFlow') ||
          fe.instanceOf('bpmn:DataObject')) {
        continue;
      } else if (fe.instanceOf('bpmn:SubProcess') &&
          (_list(fe, 'flowElements').isNotEmpty ||
              prevExpanded.contains(fe.get('id')))) {
        subBoxes[fe] = _layoutFlowContainer(
          fe,
          prevExpanded,
          options,
          warnings,
        );
        primaryNodes.add(fe);
      } else if (fe.instanceOf('bpmn:FlowNode')) {
        primaryNodes.add(fe);
      }
    }

    // Compute X layers globally across the process, and Y row inside each leaf lane!
    final layers = _assignLayers(primaryNodes, flowElements);
    final layerColX = <int, double>{};
    final headerPadX =
        (headerOffsetX ?? 0.0) + (maxLaneDepth + 1) * options.laneHeaderWidth;
    var curX = headerPadX + options.padding;
    final maxLayer = layers.values.isEmpty ? 0 : layers.values.reduce(math.max);

    final nodesPerLayer = <int, List<ModdleElement>>{};
    for (final node in primaryNodes) {
      final l = layers[node] ?? 0;
      nodesPerLayer.putIfAbsent(l, () => <ModdleElement>[]).add(node);
    }

    for (var col = 0; col <= maxLayer; col++) {
      layerColX[col] = curX;
      var maxW = 100.0;
      for (final node in nodesPerLayer[col] ?? const <ModdleElement>[]) {
        maxW = math.max(maxW, _sizeOf(node, subBoxes).width);
      }
      curX += maxW + options.horizontalGap;
    }

    final totalWidth = math.max(
      curX + options.padding,
      defaultParticipantSize.width,
    );

    final box = _LayoutScopeBox(scope: process, width: totalWidth, height: 0);

    var laneY = 0.0;
    for (final leaf in leafLanes) {
      final depth = laneDepths[leaf] ?? 0;
      final laneX = depth * options.laneHeaderWidth;
      final laneNodes = primaryNodes
          .where((n) => identical(nodeToLane[n], leaf))
          .toList();
      // Place any unassigned FlowNodes into the first lane.
      if (identical(leaf, leafLanes.first)) {
        laneNodes.addAll(primaryNodes.where((n) => !nodeToLane.containsKey(n)));
      }

      // Stack multiple nodes in the same lane+column vertically.
      final byCol = <int, List<ModdleElement>>{};
      for (final n in laneNodes) {
        byCol.putIfAbsent(layers[n] ?? 0, () => <ModdleElement>[]).add(n);
      }

      var laneHeight = defaultLaneSize.height;
      final nodeRects = <ModdleElement, DiagramRect>{};
      for (final entry in byCol.entries) {
        entry.value.sort(_compareById);
        var rowY = laneY + options.lanePadding;
        for (final n in entry.value) {
          final sz = _sizeOf(n, subBoxes);
          final x = layerColX[entry.key]!;
          final rect = DiagramRect(x, rowY, sz.width, sz.height);
          nodeRects[n] = rect;
          rowY += sz.height + options.verticalGap;
        }
        laneHeight = math.max(laneHeight, rowY - laneY);
      }

      // Center single-row lane elements vertically within laneHeight.
      for (final entry in byCol.entries) {
        if (entry.value.length == 1) {
          final n = entry.value.first;
          final r = nodeRects[n]!;
          final centeredY = laneY + (laneHeight - r.height) / 2;
          nodeRects[n] = DiagramRect(r.x, centeredY, r.width, r.height);
        }
      }

      for (final entry in nodeRects.entries) {
        final node = entry.key;
        final rect = entry.value;
        box.localBounds[node] = rect;
        final subBox = subBoxes[node];
        if (subBox != null) {
          box.expandedSubProcesses.add(node);
          _commitLocalBounds(
            subBox,
            rect.x,
            rect.y,
            box.localBounds,
            box.expandedSubProcesses,
          );
        }
      }

      box.localBounds[leaf] = DiagramRect(
        laneX,
        laneY,
        math.max(40.0, totalWidth - laneX),
        laneHeight,
      );
      laneY += laneHeight;
    }

    // Compute parent lane bounds wrapping child lanes at exact nesting depth.
    void assignParentLaneBounds(ModdleElement lane) {
      final childLaneSet = lane.get('childLaneSet') as ModdleElement?;
      final children = childLaneSet != null
          ? _list(childLaneSet, 'lanes')
          : const <ModdleElement>[];
      if (children.isEmpty) return;
      for (final c in children) {
        assignParentLaneBounds(c);
      }
      DiagramRect? union;
      for (final c in children) {
        final cb = box.localBounds[c];
        if (cb != null) union = union == null ? cb : union.union(cb);
      }
      if (union != null) {
        final depth = laneDepths[lane] ?? 0;
        final laneX = depth * options.laneHeaderWidth;
        box.localBounds[lane] = DiagramRect(
          laneX,
          union.y,
          math.max(40.0, totalWidth - laneX),
          union.height,
        );
      }
    }

    for (final l in lanes) {
      assignParentLaneBounds(l);
    }

    _placeAttachedBoundaries(boundaryEvents, box);
    _placeDataAndArtifacts(process, box, options);
    box.height = math.max(laneY, defaultParticipantSize.height);
    return box;
  }

  static _LayoutScopeBox _layoutFlowContainer(
    ModdleElement container,
    Set<String> prevExpanded,
    BpmnAutoLayoutOptions options,
    List<BpmnAutoLayoutWarning> warnings,
  ) {
    final isSub = container.instanceOf('bpmn:SubProcess');
    final pad = isSub ? options.subProcessPadding : options.padding;
    final flowElements = _list(container, 'flowElements');

    final subBoxes = <ModdleElement, _LayoutScopeBox>{};
    final primaryNodes = <ModdleElement>[];
    final boundaryEvents = <ModdleElement>[];

    for (final fe in flowElements) {
      if (fe.instanceOf('bpmn:BoundaryEvent')) {
        boundaryEvents.add(fe);
      } else if (fe.instanceOf('bpmn:SequenceFlow') ||
          fe.instanceOf('bpmn:DataObject')) {
        continue;
      } else if (fe.instanceOf('bpmn:SubProcess') &&
          (_list(fe, 'flowElements').isNotEmpty ||
              prevExpanded.contains(fe.get('id')))) {
        subBoxes[fe] = _layoutFlowContainer(
          fe,
          prevExpanded,
          options,
          warnings,
        );
        primaryNodes.add(fe);
      } else if (fe.instanceOf('bpmn:FlowNode')) {
        primaryNodes.add(fe);
      }
    }

    final layers = _assignLayers(primaryNodes, flowElements);
    final maxLayer = layers.values.isEmpty ? 0 : layers.values.reduce(math.max);

    final nodesByLayer = <int, List<ModdleElement>>{};
    for (final n in primaryNodes) {
      nodesByLayer.putIfAbsent(layers[n] ?? 0, () => <ModdleElement>[]).add(n);
    }

    // One pass barycenter ordering across layers using predecessors.
    final orderIndex = <ModdleElement, int>{};
    for (var col = 0; col <= maxLayer; col++) {
      final list = nodesByLayer[col];
      if (list == null || list.isEmpty) continue;
      if (col > 0 && list.length > 1) {
        list.sort((a, b) {
          double avgPred(ModdleElement n) {
            final preds = _list(n, 'incoming')
                .map((f) => f.get('sourceRef'))
                .whereType<ModdleElement>()
                .where(orderIndex.containsKey)
                .map((p) => orderIndex[p]!.toDouble())
                .toList();
            if (preds.isEmpty) return 0.0;
            return preds.reduce((x, y) => x + y) / preds.length;
          }

          final cmp = avgPred(a).compareTo(avgPred(b));
          return cmp != 0 ? cmp : _compareById(a, b);
        });
      } else if (list.length > 1) {
        list.sort(_compareById);
      }
      for (var i = 0; i < list.length; i++) {
        orderIndex[list[i]] = i;
      }
    }

    final box = _LayoutScopeBox(
      scope: container,
      width: isSub ? defaultSubProcessSize.width : 300,
      height: isSub ? defaultSubProcessSize.height : 200,
    );

    var curX = pad;
    var maxColBottom = pad;
    final colHeights = <int, double>{};
    final colNodes = <int, List<DiagramRect>>{};

    for (var col = 0; col <= maxLayer; col++) {
      final list = nodesByLayer[col] ?? const <ModdleElement>[];
      if (list.isEmpty) continue;
      var colW = 0.0;
      var colH = 0.0;
      for (var i = 0; i < list.length; i++) {
        final sz = _sizeOf(list[i], subBoxes);
        colW = math.max(colW, sz.width);
        colH += sz.height + (i > 0 ? options.verticalGap : 0);
      }
      colHeights[col] = colH;
      maxColBottom = math.max(maxColBottom, pad + colH);
    }

    final totalContentHeight = math.max(maxColBottom - pad, 80.0);
    curX = pad;
    for (var col = 0; col <= maxLayer; col++) {
      final list = nodesByLayer[col] ?? const <ModdleElement>[];
      if (list.isEmpty) {
        continue;
      }
      var colW = 0.0;
      for (final n in list) {
        colW = math.max(colW, _sizeOf(n, subBoxes).width);
      }
      final colH = colHeights[col] ?? 0.0;
      var curY = pad + (totalContentHeight - colH) / 2;

      for (final n in list) {
        final sz = _sizeOf(n, subBoxes);
        // Center narrower nodes (e.g., Events/Gateways) horizontally in the column.
        final centeredX = curX + (colW - sz.width) / 2;
        final rect = DiagramRect(
          centeredX.roundToDouble(),
          curY.roundToDouble(),
          sz.width,
          sz.height,
        );
        box.localBounds[n] = rect;
        colNodes.putIfAbsent(col, () => <DiagramRect>[]).add(rect);

        final subBox = subBoxes[n];
        if (subBox != null) {
          box.expandedSubProcesses.add(n);
          _commitLocalBounds(
            subBox,
            rect.x,
            rect.y,
            box.localBounds,
            box.expandedSubProcesses,
          );
        }
        curY += sz.height + options.verticalGap;
      }
      curX += colW + options.horizontalGap;
    }

    _placeAttachedBoundaries(boundaryEvents, box);
    final extraBottom = _placeDataAndArtifacts(container, box, options);

    box.width = math
        .max(
          curX - options.horizontalGap + pad,
          isSub ? defaultSubProcessSize.width : 300.0,
        )
        .roundToDouble();
    box.height = math
        .max(
          maxColBottom + pad + extraBottom,
          isSub ? defaultSubProcessSize.height : 200.0,
        )
        .roundToDouble();
    return box;
  }

  static int _compareById(ModdleElement a, ModdleElement b) {
    final ida = a.get('id') as String? ?? '';
    final idb = b.get('id') as String? ?? '';
    return ida.compareTo(idb);
  }

  static Map<ModdleElement, int> _assignLayers(
    List<ModdleElement> nodes,
    List<ModdleElement> flowElements,
  ) {
    final nodeSet = nodes.toSet();
    final boundaryHost = <ModdleElement, ModdleElement>{};
    for (final fe in flowElements) {
      if (fe.instanceOf('bpmn:BoundaryEvent')) {
        final host = fe.get('attachedToRef') as ModdleElement?;
        if (host != null && nodeSet.contains(host)) {
          boundaryHost[fe] = host;
        }
      }
    }
    final adj = <ModdleElement, List<ModdleElement>>{
      for (final n in nodes) n: <ModdleElement>[],
    };

    for (final fe in flowElements) {
      if (!fe.instanceOf('bpmn:SequenceFlow')) continue;
      final rawSrc = fe.get('sourceRef') as ModdleElement?;
      final src = rawSrc != null ? (boundaryHost[rawSrc] ?? rawSrc) : null;
      final tgt = fe.get('targetRef') as ModdleElement?;
      if (src != null &&
          tgt != null &&
          nodeSet.contains(src) &&
          nodeSet.contains(tgt)) {
        adj[src]!.add(tgt);
      }
    }

    // Break cycles via DFS back-edge detection before computing longest paths.
    final state = <ModdleElement, int>{}; // 0=unvisited, 1=visiting, 2=done
    final dagAdj = <ModdleElement, List<ModdleElement>>{
      for (final n in nodes) n: <ModdleElement>[],
    };

    void dfs(ModdleElement u) {
      state[u] = 1;
      for (final v in adj[u]!) {
        final st = state[v] ?? 0;
        if (st == 1) {
          // Back-edge ignored for acyclic layering.
          continue;
        }
        dagAdj[u]!.add(v);
        if (st == 0) dfs(v);
      }
      state[u] = 2;
    }

    // Prefer StartEvents first for intuitive left-to-right roots.
    final orderedRoots = List<ModdleElement>.of(nodes)
      ..sort((a, b) {
        final sa = a.instanceOf('bpmn:StartEvent') ? 0 : 1;
        final sb = b.instanceOf('bpmn:StartEvent') ? 0 : 1;
        final cmp = sa.compareTo(sb);
        return cmp != 0 ? cmp : _compareById(a, b);
      });

    for (final n in orderedRoots) {
      if ((state[n] ?? 0) == 0) dfs(n);
    }

    final indegree = <ModdleElement, int>{for (final n in nodes) n: 0};
    for (final u in nodes) {
      for (final v in dagAdj[u]!) {
        indegree[v] = (indegree[v] ?? 0) + 1;
      }
    }

    final layers = <ModdleElement, int>{for (final n in nodes) n: 0};
    final queue = Queue<ModdleElement>();
    for (final n in orderedRoots) {
      if (indegree[n] == 0) queue.add(n);
    }

    while (queue.isNotEmpty) {
      final u = queue.removeFirst();
      final nextLayer = (layers[u] ?? 0) + 1;
      for (final v in dagAdj[u]!) {
        if ((layers[v] ?? 0) < nextLayer) {
          layers[v] = nextLayer;
        }
        indegree[v] = indegree[v]! - 1;
        if (indegree[v] == 0) {
          queue.add(v);
        }
      }
    }

    return layers;
  }

  static void _placeAttachedBoundaries(
    List<ModdleElement> boundaryEvents,
    _LayoutScopeBox box,
  ) {
    final perHost = <ModdleElement, List<ModdleElement>>{};
    for (final b in boundaryEvents) {
      final host = b.get('attachedToRef') as ModdleElement?;
      if (host != null && box.localBounds.containsKey(host)) {
        perHost.putIfAbsent(host, () => <ModdleElement>[]).add(b);
      }
    }

    for (final entry in perHost.entries) {
      final hostBounds = box.localBounds[entry.key]!;
      final list = entry.value..sort(_compareById);
      for (var i = 0; i < list.length; i++) {
        final boundary = list[i];
        final sz = getDefaultBpmnSize(boundary);
        final step = hostBounds.width / (list.length + 1);
        final cx = hostBounds.left + step * (i + 1);
        final cy = hostBounds.bottom;
        box.localBounds[boundary] = DiagramRect(
          (cx - sz.width / 2).roundToDouble(),
          (cy - sz.height / 2).roundToDouble(),
          sz.width,
          sz.height,
        );
      }
    }
  }

  static double _placeDataAndArtifacts(
    ModdleElement container,
    _LayoutScopeBox box,
    BpmnAutoLayoutOptions options,
  ) {
    final auxElements = <ModdleElement>[
      for (final fe in _list(container, 'flowElements'))
        if (fe.instanceOf('bpmn:DataObjectReference') ||
            fe.instanceOf('bpmn:DataStoreReference'))
          fe,
      for (final art in _list(container, 'artifacts'))
        if (art.instanceOf('bpmn:TextAnnotation') ||
            art.instanceOf('bpmn:Group'))
          art,
    ];
    final ioSpec = container.get('ioSpecification');
    if (ioSpec is ModdleElement) {
      auxElements.addAll(_list(ioSpec, 'dataInputs'));
      auxElements.addAll(_list(ioSpec, 'dataOutputs'));
    }

    if (auxElements.isEmpty) return 0;

    var maxContentY = 0.0;
    for (final r in box.localBounds.values) {
      maxContentY = math.max(maxContentY, r.bottom);
    }

    final auxBandY = maxContentY + options.verticalGap;
    var cursorX = options.padding;
    var maxAuxHeight = 0.0;

    for (final aux in auxElements) {
      if (aux.instanceOf('bpmn:Group')) {
        final catVal = aux.get('categoryValueRef') as ModdleElement?;
        DiagramRect? memberUnion;
        if (catVal != null) {
          for (final entry in box.localBounds.entries) {
            if (entry.key.instanceOf('bpmn:Lane')) continue;
            if (_list(entry.key, 'categoryValueRef').contains(catVal)) {
              memberUnion = memberUnion == null
                  ? entry.value
                  : memberUnion.union(entry.value);
            }
          }
        }
        if (memberUnion != null) {
          box.localBounds[aux] = DiagramRect(
            (memberUnion.x - 20.0).roundToDouble(),
            (memberUnion.y - 20.0).roundToDouble(),
            (memberUnion.width + 40.0).roundToDouble(),
            (memberUnion.height + 40.0).roundToDouble(),
          );
          continue;
        }
        final b = getDefaultBpmnSize(aux);
        box.localBounds[aux] = DiagramRect(
          cursorX,
          auxBandY,
          b.width,
          b.height,
        );
        cursorX += b.width + options.horizontalGap;
        maxAuxHeight = math.max(maxAuxHeight, b.height);
        continue;
      }
      final sz = getDefaultBpmnSize(aux);
      box.localBounds[aux] = DiagramRect(
        cursorX,
        auxBandY,
        sz.width,
        sz.height,
      );
      cursorX += sz.width + options.horizontalGap;
      maxAuxHeight = math.max(maxAuxHeight, sz.height);
    }

    return maxAuxHeight > 0 ? options.verticalGap + maxAuxHeight : 0;
  }

  static BpmnDimensions _sizeOf(
    ModdleElement node,
    Map<ModdleElement, _LayoutScopeBox> subBoxes,
  ) {
    final sub = subBoxes[node];
    if (sub != null) {
      return (width: sub.width, height: sub.height);
    }
    return getDefaultBpmnSize(node);
  }

  static void _commitLocalBounds(
    _LayoutScopeBox box,
    double offsetX,
    double offsetY,
    Map<ModdleElement, DiagramRect> outBounds,
    Set<ModdleElement> expandedSet, {
    double? overrideLaneRightX,
  }) {
    expandedSet.addAll(box.expandedSubProcesses);
    for (final entry in box.localBounds.entries) {
      final r = entry.value;
      final shiftedX = r.x + offsetX;
      final width =
          (overrideLaneRightX != null && entry.key.instanceOf('bpmn:Lane'))
          ? math.max(r.width, overrideLaneRightX - shiftedX)
          : r.width;
      outBounds[entry.key] = DiagramRect(
        shiftedX.roundToDouble(),
        (r.y + offsetY).roundToDouble(),
        width.roundToDouble(),
        r.height.roundToDouble(),
      );
    }
  }

  static void _collectConnectionsRecursive(
    ModdleElement container,
    List<ModdleElement> out,
  ) {
    for (final fe in _list(container, 'flowElements')) {
      if (fe.instanceOf('bpmn:SequenceFlow')) {
        out.add(fe);
      } else {
        out.addAll(_list(fe, 'dataInputAssociations'));
        out.addAll(_list(fe, 'dataOutputAssociations'));
        if (fe.hasProperty('flowElements')) {
          _collectConnectionsRecursive(fe, out);
        }
      }
    }
    for (final art in _list(container, 'artifacts')) {
      if (art.instanceOf('bpmn:Association')) {
        out.add(art);
      }
    }
  }

  static (DiagramShape, DiagramShape, ModdleElement, ModdleElement)?
  _resolveConnectionEndpoints(
    ModdleElement conn,
    Map<ModdleElement, DiagramShape> shapesBySemantic,
  ) {
    ModdleElement? srcSem;
    ModdleElement? tgtSem;

    if (conn.instanceOf('bpmn:DataInputAssociation')) {
      final sources = _list(conn, 'sourceRef');
      srcSem = sources.isNotEmpty ? sources.first : null;
      tgtSem = conn.moddleParent;
    } else if (conn.instanceOf('bpmn:DataOutputAssociation')) {
      srcSem = conn.moddleParent;
      tgtSem = conn.get('targetRef') as ModdleElement?;
    } else {
      srcSem = conn.get('sourceRef') as ModdleElement?;
      tgtSem = conn.get('targetRef') as ModdleElement?;
    }

    if (srcSem == null || tgtSem == null) return null;
    final srcShape = shapesBySemantic[srcSem];
    final tgtShape = shapesBySemantic[tgtSem];
    if (srcShape == null || tgtShape == null) return null;
    return (srcShape, tgtShape, srcSem, tgtSem);
  }

  static List<ModdleElement> _list(ModdleElement el, String prop) {
    if (!el.hasProperty(prop)) return const <ModdleElement>[];
    final v = el.get(prop);
    return v is List ? v.whereType<ModdleElement>().toList() : const [];
  }
}
