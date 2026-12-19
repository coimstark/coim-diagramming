import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_flowchart_modeler/coim_flowchart_modeler.dart';

final class FlowchartCollabAdapter implements CollabDomainAdapter {
  FlowchartCollabAdapter({
    required this.modeler,
    required this.documentId,
    required this.clientId,
    required this.userId,
    int Function()? revisionProvider,
  }) : _revisionProvider = revisionProvider ?? (() => 0) {
    _previousHook = modeler.commandStack.onTransactionCommitted;
    modeler.commandStack.onTransactionCommitted = _handleTransactionCommitted;
  }

  final HeadlessFlowchartModeler modeler;
  final String documentId;
  final String clientId;
  final String userId;
  final int Function() _revisionProvider;
  void Function(int, List<Map<String, Object?>>, List<DiagramElement>, String)?
  _previousHook;
  void Function(CollabOperation operation)? _onLocalOp;
  bool _suppress = false;
  bool _applyingRemote = false;
  int _seq = 0;

  bool get isApplyingRemote => _applyingRemote;

  @override
  String get domain => 'flowchart';

  @override
  String get snapshotFormat => 'flowchart-json';

  @override
  set onLocalOperation(void Function(CollabOperation)? cb) => _onLocalOp = cb;

  @override
  String exportSnapshot() => modeler.exportJson(pretty: false);

  @override
  void importSnapshot(String s) {
    _suppress = true;
    _applyingRemote = true;
    try {
      modeler.importJson(s);
    } finally {
      _applyingRemote = false;
      _suppress = false;
    }
  }

  @override
  Set<String> elementIds() => modeler.document?.allIds ?? const <String>{};

  @override
  Map<String, String?> parentMap() {
    final doc = modeler.document;
    if (doc == null) return const <String, String?>{};
    return <String, String?>{
      doc.id: null,
      for (final lane in doc.swimlanes) lane.id: doc.id,
      for (final group in doc.groups) group.id: doc.id,
      for (final n in doc.nodes) n.id: n.groupId ?? n.laneId ?? doc.id,
      for (final e in doc.edges) e.id: doc.id,
    };
  }

  @override
  CollabValidationResult validateOperation(CollabOperation op) {
    final doc = modeler.document;
    final structuralErrors = <String>[];
    final domainErrors = <String>[];

    final nodeIds = <String>{
      for (final n in doc?.nodes ?? const <FlowchartNode>[]) n.id,
    };
    final allIds = <String>{...?doc?.allIds};
    final nodeCustomKeys = <String, String?>{
      for (final n in doc?.nodes ?? const <FlowchartNode>[])
        n.id: n.customTypeKey,
    };
    final edges = <String, ({String src, String tgt})>{
      for (final e in doc?.edges ?? const <FlowchartEdge>[])
        e.id: (src: e.sourceId, tgt: e.targetId),
    };

    for (final m in op.mutations) {
      switch (m) {
        case CreateElementMutation():
          if (m.elementId.trim().isEmpty) {
            structuralErrors.add('Element ID must not be empty.');
            continue;
          }
          if (allIds.contains(m.elementId)) {
            structuralErrors.add('Element "${m.elementId}" already exists.');
            continue;
          }
          if (m.width <= 0 || m.height <= 0) {
            structuralErrors.add(
              'Element "${m.elementId}" must have positive dimensions.',
            );
          }
          allIds.add(m.elementId);
          if (m.elementType != 'fc:Swimlane' && m.elementType != 'fc:Group') {
            nodeIds.add(m.elementId);
            nodeCustomKeys[m.elementId] = m.properties['customTypeKey'] as String?;
          }
        case DeleteElementMutation():
          final toRemove = <String>{m.elementId, ...m.cascadeChildIds};
          allIds.removeAll(toRemove);
          nodeIds.removeAll(toRemove);
          for (final id in toRemove) {
            nodeCustomKeys.remove(id);
          }
          edges.removeWhere(
            (id, pair) =>
                toRemove.contains(id) ||
                toRemove.contains(pair.src) ||
                toRemove.contains(pair.tgt),
          );
        case CreateConnectionMutation():
          if (m.connectionId.trim().isEmpty) {
            structuralErrors.add('Connection ID must not be empty.');
            continue;
          }
          if (allIds.contains(m.connectionId)) {
            structuralErrors.add(
              'Connection "${m.connectionId}" already exists.',
            );
            continue;
          }
          if (m.sourceId == m.targetId) {
            domainErrors.add(
              'Self-loop connection "${m.connectionId}" is not allowed.',
            );
            continue;
          }
          if (!nodeIds.contains(m.sourceId) || !nodeIds.contains(m.targetId)) {
            structuralErrors.add(
              'Flowchart edge "${m.connectionId}" references a missing node.',
            );
            continue;
          }
          final srcCustom = nodeCustomKeys[m.sourceId];
          if (srcCustom != null) {
            final maxOut = modeler.catalog.get(srcCustom)?.maxOutgoing;
            if (maxOut != null &&
                edges.values.where((e) => e.src == m.sourceId).length >= maxOut) {
              domainErrors.add(
                'Node "${m.sourceId}" exceeded maxOutgoing ($maxOut).',
              );
            }
          }
          final tgtCustom = nodeCustomKeys[m.targetId];
          if (tgtCustom != null) {
            final maxIn = modeler.catalog.get(tgtCustom)?.maxIncoming;
            if (maxIn != null &&
                edges.values.where((e) => e.tgt == m.targetId).length >= maxIn) {
              domainErrors.add(
                'Node "${m.targetId}" exceeded maxIncoming ($maxIn).',
              );
            }
          }
          allIds.add(m.connectionId);
          edges[m.connectionId] = (src: m.sourceId, tgt: m.targetId);
        case ReconnectConnectionMutation():
          if (!edges.containsKey(m.connectionId)) {
            structuralErrors.add(
              'Connection "${m.connectionId}" does not exist.',
            );
            continue;
          }
          if (m.newSourceId == m.newTargetId) {
            domainErrors.add(
              'Self-loop connection "${m.connectionId}" is not allowed.',
            );
            continue;
          }
          if (!nodeIds.contains(m.newSourceId) ||
              !nodeIds.contains(m.newTargetId)) {
            structuralErrors.add(
              'Reconnected edge "${m.connectionId}" references a missing node.',
            );
            continue;
          }
          edges[m.connectionId] = (src: m.newSourceId, tgt: m.newTargetId);
        case MoveElementMutation():
          if (!m.dx.isFinite || !m.dy.isFinite) {
            structuralErrors.add(
              'Move delta for "${m.elementId}" must be finite.',
            );
          }
        case ResizeElementMutation():
          if (m.bounds.width <= 0 || m.bounds.height <= 0) {
            structuralErrors.add(
              'Resize bounds for "${m.elementId}" must have positive width and height.',
            );
          }
        case UpdatePropertiesMutation():
          final kind = m.properties['kind'];
          if (kind != null &&
              !FlowchartNodeKind.values.any((k) => k.name == kind)) {
            structuralErrors.add('Unknown flowchart node kind "$kind".');
          }
          final routing = m.properties['routing'];
          if (routing != null &&
              !FlowchartRoutingStyle.values.any((r) => r.name == routing)) {
            structuralErrors.add('Unknown flowchart routing style "$routing".');
          }
          final lineStyle = m.properties['lineStyle'];
          if (lineStyle != null &&
              !FlowchartEdgeStyle.values.any((s) => s.name == lineStyle)) {
            structuralErrors.add('Unknown flowchart line style "$lineStyle".');
          }
        default:
          break;
      }
    }

    return CollabValidationResult(
      structuralErrors: structuralErrors,
      domainErrors: domainErrors,
      lintWarnings: modeler
          .validate()
          .map((i) => '${i.ruleId}: ${i.message}')
          .toList(growable: false),
    );
  }

  @override
  bool applyOperation(CollabOperation operation, {required bool isRemote}) {
    final doc = modeler.document;
    if (doc == null) return false;
    _suppress = true;
    _applyingRemote = true;
    try {
      for (final m in operation.mutations) {
        _applyMutation(doc, m);
      }
      // Rebuild scene directly without pushing remote ops onto local commandStack.
      modeler.flowchartModeling.rebuildScene();
      modeler.eventBus.fire('import.done', <String, Object?>{'document': doc});
      return true;
    } catch (_) {
      return false;
    } finally {
      _applyingRemote = false;
      _suppress = false;
    }
  }

  void _applyMutation(FlowchartDocument doc, CollabMutation m) {
    switch (m) {
      case CreateElementMutation():
        final props = <String, Object?>{
          ...m.properties,
          'id': m.elementId,
          'x': m.x,
          'y': m.y,
          'width': m.width,
          'height': m.height,
        };
        if (m.elementType == 'fc:Swimlane') {
          doc.swimlanes.removeWhere((s) => s.id == m.elementId);
          doc.swimlanes.add(FlowchartSwimlane.fromJson(props));
        } else if (m.elementType == 'fc:Group') {
          doc.groups.removeWhere((g) => g.id == m.elementId);
          doc.groups.add(FlowchartGroup.fromJson(props));
        } else {
          if (!props.containsKey('kind') && m.elementType.startsWith('fc:')) {
            props['kind'] = m.elementType.substring(3);
          }
          doc.nodes.removeWhere((n) => n.id == m.elementId);
          doc.nodes.add(FlowchartNode.fromJson(props));
        }
      case DeleteElementMutation():
        final removed = <String>{m.elementId, ...m.cascadeChildIds};
        doc.nodes.removeWhere((n) => removed.contains(n.id));
        doc.swimlanes.removeWhere((s) => removed.contains(s.id));
        doc.groups.removeWhere((g) => removed.contains(g.id));
        for (final n in doc.nodes) {
          if (n.laneId != null && removed.contains(n.laneId)) n.laneId = null;
          if (n.groupId != null && removed.contains(n.groupId)) n.groupId = null;
        }
        doc.edges.removeWhere(
          (e) =>
              removed.contains(e.id) ||
              removed.contains(e.sourceId) ||
              removed.contains(e.targetId),
        );
      case CreateConnectionMutation():
        final props = <String, Object?>{
          ...m.properties,
          'id': m.connectionId,
          'sourceId': m.sourceId,
          'targetId': m.targetId,
        };
        doc.edges.removeWhere((e) => e.id == m.connectionId);
        doc.edges.add(FlowchartEdge.fromJson(props));
      case ReconnectConnectionMutation():
        final edge = doc.edgeById(m.connectionId);
        if (edge != null) {
          edge
            ..sourceId = m.newSourceId
            ..targetId = m.newTargetId;
        }
      case MoveElementMutation():
        final n = doc.nodeById(m.elementId);
        if (n != null) {
          n
            ..x += m.dx
            ..y += m.dy;
          if (m.newParentId != null) {
            if (doc.groupById(m.newParentId!) != null) {
              n.groupId = m.newParentId;
            } else if (doc.swimlaneById(m.newParentId!) != null) {
              n.laneId = m.newParentId;
            }
          }
          return;
        }
        final lane = doc.swimlaneById(m.elementId);
        if (lane != null) {
          lane
            ..x += m.dx
            ..y += m.dy;
          return;
        }
        final group = doc.groupById(m.elementId);
        if (group != null) {
          group
            ..x += m.dx
            ..y += m.dy;
        }
      case ResizeElementMutation():
        final b = m.bounds;
        final n = doc.nodeById(m.elementId);
        if (n != null) {
          n
            ..x = b.x
            ..y = b.y
            ..width = b.width
            ..height = b.height;
          return;
        }
        final lane = doc.swimlaneById(m.elementId);
        if (lane != null) {
          lane
            ..x = b.x
            ..y = b.y
            ..width = b.width
            ..height = b.height;
          return;
        }
        final group = doc.groupById(m.elementId);
        if (group != null) {
          group
            ..x = b.x
            ..y = b.y
            ..width = b.width
            ..height = b.height;
        }
      case UpdatePropertiesMutation():
        final p = m.properties;
        if (m.elementId == doc.id) {
          if (p.containsKey('name') && p['name'] is String) {
            doc.name = p['name']! as String;
          }
          if (p.containsKey('direction') && p['direction'] is String) {
            doc.direction = p['direction'] == 'leftRight'
                ? FlowchartDirection.leftRight
                : FlowchartDirection.topDown;
          }
          if (p.containsKey('defaultRouting') && p['defaultRouting'] is String) {
            doc.defaultRouting = FlowchartRoutingStyle.values.firstWhere(
              (r) => r.name == p['defaultRouting'],
              orElse: () => doc.defaultRouting,
            );
          }
          return;
        }
        final n = doc.nodeById(m.elementId);
        if (n != null) {
          if (p.containsKey('label') && p['label'] is String) {
            n.label = p['label']! as String;
          }
          if (p.containsKey('kind') && p['kind'] is String) {
            n.kind = FlowchartNodeKind.values.firstWhere(
              (k) => k.name == p['kind'],
              orElse: () => n.kind,
            );
          }
          if (p.containsKey('customTypeKey')) {
            n.customTypeKey = p['customTypeKey'] as String?;
          }
          if (p.containsKey('laneId')) {
            n.laneId = p['laneId'] as String?;
          }
          if (p.containsKey('groupId')) {
            n.groupId = p['groupId'] as String?;
          }
          if (p.containsKey('fillHex')) {
            n.fillHex = p['fillHex'] as String?;
          }
          if (p.containsKey('strokeHex')) {
            n.strokeHex = p['strokeHex'] as String?;
          }
          if (p.containsKey('metadata') && p['metadata'] is Map) {
            n.metadata
              ..clear()
              ..addAll(
                (p['metadata']! as Map).map((k, v) => MapEntry(k.toString(), v)),
              );
          }
          return;
        }
        final lane = doc.swimlaneById(m.elementId);
        if (lane != null) {
          if (p.containsKey('name') && p['name'] is String) {
            lane.name = p['name']! as String;
          }
          return;
        }
        final group = doc.groupById(m.elementId);
        if (group != null) {
          if (p.containsKey('name') && p['name'] is String) {
            group.name = p['name']! as String;
          }
          return;
        }
        final edge = doc.edgeById(m.elementId);
        if (edge != null) {
          if (p.containsKey('label') && p['label'] is String) {
            edge.label = p['label']! as String;
          }
          if (p.containsKey('condition')) {
            edge.condition = p['condition'] as String?;
          }
          if (p.containsKey('routing') && p['routing'] is String) {
            edge.routing = FlowchartRoutingStyle.values.firstWhere(
              (r) => r.name == p['routing'],
              orElse: () => edge.routing,
            );
          }
          if (p.containsKey('lineStyle') && p['lineStyle'] is String) {
            edge.lineStyle = FlowchartEdgeStyle.values.firstWhere(
              (s) => s.name == p['lineStyle'],
              orElse: () => edge.lineStyle,
            );
          }
        }
      case DomainCustomMutation():
        if (m.action == 'documentReplace' && m.payload['json'] is String) {
          final next = const FlowchartJsonCodec().decode(
            m.payload['json']! as String,
          );
          doc
            ..name = next.name
            ..direction = next.direction
            ..defaultRouting = next.defaultRouting
            ..swimlanes.clear()
            ..swimlanes.addAll(next.swimlanes)
            ..groups.clear()
            ..groups.addAll(next.groups)
            ..nodes.clear()
            ..nodes.addAll(next.nodes)
            ..edges.clear()
            ..edges.addAll(next.edges);
        }
      default:
        break;
    }
  }

  void _handleTransactionCommitted(
    int txId,
    List<Map<String, Object?>> actions,
    List<DiagramElement> dirty,
    String trigger,
  ) {
    _previousHook?.call(txId, actions, dirty, trigger);
    if (_suppress || _applyingRemote || _onLocalOp == null || trigger == 'undo') {
      return;
    }

    final muts = <CollabMutation>[];
    final invs = <CollabMutation>[];
    final hasBulkMove = actions.any((a) => a['command'] == 'elements.move');
    final movedIds = <String>{};

    for (final act in actions) {
      final cmd = act['command'];
      final ctx = act['context'] as Map<String, Object?>? ?? const {};

      if (cmd == 'elements.move') {
        final shapes = ctx['shapes'];
        final delta = ctx['delta'];
        if (shapes is Iterable &&
            delta is DiagramPoint &&
            (delta.x != 0 || delta.y != 0)) {
          for (final s in shapes.whereType<DiagramElement>()) {
            if (!movedIds.add(s.id)) continue;
            muts.add(
              MoveElementMutation(elementId: s.id, dx: delta.x, dy: delta.y),
            );
            invs.add(
              MoveElementMutation(elementId: s.id, dx: -delta.x, dy: -delta.y),
            );
          }
        }
        continue;
      }

      if (cmd == 'shape.move') {
        if (hasBulkMove) continue;
        final shape = ctx['shape'];
        final delta = ctx['delta'];
        if (shape is DiagramElement &&
            delta is DiagramPoint &&
            (delta.x != 0 || delta.y != 0) &&
            movedIds.add(shape.id)) {
          muts.add(
            MoveElementMutation(elementId: shape.id, dx: delta.x, dy: delta.y),
          );
          invs.add(
            MoveElementMutation(elementId: shape.id, dx: -delta.x, dy: -delta.y),
          );
        }
        continue;
      }

      if (cmd == 'shape.resize') {
        final shape = ctx['shape'];
        final newBounds = ctx['newBounds'];
        final oldBounds = ctx['oldBounds'];
        if (shape is DiagramElement && newBounds is DiagramRect) {
          final nextRect = CollabRect(
            newBounds.x,
            newBounds.y,
            newBounds.width,
            newBounds.height,
          );
          final prevRect = oldBounds is DiagramRect
              ? CollabRect(
                  oldBounds.x,
                  oldBounds.y,
                  oldBounds.width,
                  oldBounds.height,
                )
              : null;
          muts.add(
            ResizeElementMutation(
              elementId: shape.id,
              bounds: nextRect,
              previousBounds: prevRect,
            ),
          );
          if (prevRect != null) {
            invs.add(
              ResizeElementMutation(
                elementId: shape.id,
                bounds: prevRect,
                previousBounds: nextRect,
              ),
            );
          }
        }
        continue;
      }

      if (cmd == 'flowchart.model.mutate') {
        final before = ctx['__before'];
        final after = ctx['__after'];
        if (before is FlowchartDocument && after is FlowchartDocument) {
          _diffDocuments(before, after, muts, invs);
        }
      }
    }

    if (muts.isEmpty) return;
    _onLocalOp?.call(
      CollabOperation(
        opId: '${clientId}_fc_${++_seq}_${DateTime.now().microsecondsSinceEpoch}',
        clientId: clientId,
        userId: userId,
        documentId: documentId,
        baseRevision: _revisionProvider(),
        timestampUtc: DateTime.now().toUtc(),
        mutations: muts,
        inverseMutations: invs.isEmpty ? null : invs,
      ),
    );
  }

  static void _diffDocuments(
    FlowchartDocument before,
    FlowchartDocument after,
    List<CollabMutation> muts,
    List<CollabMutation> invs,
  ) {
    final invCreates = <CollabMutation>[];
    final invConnections = <CollabMutation>[];
    final invOthers = <CollabMutation>[];

    // 1. Document properties
    final docProps = <String, Object?>{};
    final docPrev = <String, Object?>{};
    if (before.name != after.name) {
      docProps['name'] = after.name;
      docPrev['name'] = before.name;
    }
    if (before.direction != after.direction) {
      docProps['direction'] = after.direction.name;
      docPrev['direction'] = before.direction.name;
    }
    if (before.defaultRouting != after.defaultRouting) {
      docProps['defaultRouting'] = after.defaultRouting.name;
      docPrev['defaultRouting'] = before.defaultRouting.name;
    }
    if (docProps.isNotEmpty) {
      muts.add(
        UpdatePropertiesMutation(
          elementId: after.id,
          properties: docProps,
          previousProperties: docPrev,
        ),
      );
      invOthers.add(
        UpdatePropertiesMutation(
          elementId: after.id,
          properties: docPrev,
          previousProperties: docProps,
        ),
      );
    }

    // 2. Swimlanes
    final beforeLanes = <String, FlowchartSwimlane>{
      for (final s in before.swimlanes) s.id: s,
    };
    final afterLanes = <String, FlowchartSwimlane>{
      for (final s in after.swimlanes) s.id: s,
    };
    for (final l in after.swimlanes) {
      final prev = beforeLanes[l.id];
      if (prev == null) {
        muts.add(
          CreateElementMutation(
            elementId: l.id,
            elementType: 'fc:Swimlane',
            parentId: after.id,
            x: l.x,
            y: l.y,
            width: l.width,
            height: l.height,
            properties: l.toJson(),
          ),
        );
        invOthers.add(DeleteElementMutation(elementId: l.id));
      } else {
        _diffBoundsAndName(
          id: l.id,
          prevX: prev.x,
          prevY: prev.y,
          prevW: prev.width,
          prevH: prev.height,
          nextX: l.x,
          nextY: l.y,
          nextW: l.width,
          nextH: l.height,
          prevName: prev.name,
          nextName: l.name,
          muts: muts,
          invOthers: invOthers,
        );
      }
    }
    for (final l in before.swimlanes) {
      if (!afterLanes.containsKey(l.id)) {
        muts.add(DeleteElementMutation(elementId: l.id));
        invCreates.add(
          CreateElementMutation(
            elementId: l.id,
            elementType: 'fc:Swimlane',
            parentId: before.id,
            x: l.x,
            y: l.y,
            width: l.width,
            height: l.height,
            properties: l.toJson(),
          ),
        );
      }
    }

    // 3. Groups
    final beforeGroups = <String, FlowchartGroup>{
      for (final g in before.groups) g.id: g,
    };
    final afterGroups = <String, FlowchartGroup>{
      for (final g in after.groups) g.id: g,
    };
    for (final g in after.groups) {
      final prev = beforeGroups[g.id];
      if (prev == null) {
        muts.add(
          CreateElementMutation(
            elementId: g.id,
            elementType: 'fc:Group',
            parentId: after.id,
            x: g.x,
            y: g.y,
            width: g.width,
            height: g.height,
            properties: g.toJson(),
          ),
        );
        invOthers.add(DeleteElementMutation(elementId: g.id));
      } else {
        _diffBoundsAndName(
          id: g.id,
          prevX: prev.x,
          prevY: prev.y,
          prevW: prev.width,
          prevH: prev.height,
          nextX: g.x,
          nextY: g.y,
          nextW: g.width,
          nextH: g.height,
          prevName: prev.name,
          nextName: g.name,
          muts: muts,
          invOthers: invOthers,
        );
      }
    }
    for (final g in before.groups) {
      if (!afterGroups.containsKey(g.id)) {
        muts.add(DeleteElementMutation(elementId: g.id));
        invCreates.add(
          CreateElementMutation(
            elementId: g.id,
            elementType: 'fc:Group',
            parentId: before.id,
            x: g.x,
            y: g.y,
            width: g.width,
            height: g.height,
            properties: g.toJson(),
          ),
        );
      }
    }

    // 4. Nodes
    final beforeNodes = <String, FlowchartNode>{
      for (final n in before.nodes) n.id: n,
    };
    final afterNodes = <String, FlowchartNode>{
      for (final n in after.nodes) n.id: n,
    };
    for (final n in after.nodes) {
      final prev = beforeNodes[n.id];
      if (prev == null) {
        muts.add(
          CreateElementMutation(
            elementId: n.id,
            elementType: 'fc:${n.kind.name}',
            parentId: n.groupId ?? n.laneId ?? after.id,
            x: n.x,
            y: n.y,
            width: n.width,
            height: n.height,
            properties: n.toJson(),
          ),
        );
        invOthers.add(DeleteElementMutation(elementId: n.id));
      } else {
        _diffBounds(
          id: n.id,
          prevX: prev.x,
          prevY: prev.y,
          prevW: prev.width,
          prevH: prev.height,
          nextX: n.x,
          nextY: n.y,
          nextW: n.width,
          nextH: n.height,
          muts: muts,
          invOthers: invOthers,
        );
        final props = <String, Object?>{};
        final prevProps = <String, Object?>{};
        void cmp(String key, Object? a, Object? b) {
          if (a != b) {
            props[key] = b;
            prevProps[key] = a;
          }
        }

        cmp('label', prev.label, n.label);
        cmp('kind', prev.kind.name, n.kind.name);
        cmp('customTypeKey', prev.customTypeKey, n.customTypeKey);
        cmp('laneId', prev.laneId, n.laneId);
        cmp('groupId', prev.groupId, n.groupId);
        cmp('fillHex', prev.fillHex, n.fillHex);
        cmp('strokeHex', prev.strokeHex, n.strokeHex);
        if (props.isNotEmpty) {
          muts.add(
            UpdatePropertiesMutation(
              elementId: n.id,
              properties: props,
              previousProperties: prevProps,
            ),
          );
          invOthers.add(
            UpdatePropertiesMutation(
              elementId: n.id,
              properties: prevProps,
              previousProperties: props,
            ),
          );
        }
      }
    }
    for (final n in before.nodes) {
      if (!afterNodes.containsKey(n.id)) {
        muts.add(DeleteElementMutation(elementId: n.id));
        invCreates.add(
          CreateElementMutation(
            elementId: n.id,
            elementType: 'fc:${n.kind.name}',
            parentId: n.groupId ?? n.laneId ?? before.id,
            x: n.x,
            y: n.y,
            width: n.width,
            height: n.height,
            properties: n.toJson(),
          ),
        );
      }
    }

    // 5. Edges
    final beforeEdges = <String, FlowchartEdge>{
      for (final e in before.edges) e.id: e,
    };
    final afterEdges = <String, FlowchartEdge>{
      for (final e in after.edges) e.id: e,
    };
    for (final e in after.edges) {
      final prev = beforeEdges[e.id];
      if (prev == null) {
        muts.add(
          CreateConnectionMutation(
            connectionId: e.id,
            connectionType: 'fc:Edge',
            sourceId: e.sourceId,
            targetId: e.targetId,
            parentId: after.id,
            properties: e.toJson(),
          ),
        );
        invOthers.add(DeleteElementMutation(elementId: e.id));
      } else {
        if (prev.sourceId != e.sourceId || prev.targetId != e.targetId) {
          muts.add(
            ReconnectConnectionMutation(
              connectionId: e.id,
              newSourceId: e.sourceId,
              newTargetId: e.targetId,
              previousSourceId: prev.sourceId,
              previousTargetId: prev.targetId,
            ),
          );
          invOthers.add(
            ReconnectConnectionMutation(
              connectionId: e.id,
              newSourceId: prev.sourceId,
              newTargetId: prev.targetId,
              previousSourceId: e.sourceId,
              previousTargetId: e.targetId,
            ),
          );
        }
        final props = <String, Object?>{};
        final prevProps = <String, Object?>{};
        void cmp(String key, Object? a, Object? b) {
          if (a != b) {
            props[key] = b;
            prevProps[key] = a;
          }
        }

        cmp('label', prev.label, e.label);
        cmp('condition', prev.condition, e.condition);
        cmp('routing', prev.routing.name, e.routing.name);
        cmp('lineStyle', prev.lineStyle.name, e.lineStyle.name);
        if (props.isNotEmpty) {
          muts.add(
            UpdatePropertiesMutation(
              elementId: e.id,
              properties: props,
              previousProperties: prevProps,
            ),
          );
          invOthers.add(
            UpdatePropertiesMutation(
              elementId: e.id,
              properties: prevProps,
              previousProperties: props,
            ),
          );
        }
      }
    }
    for (final e in before.edges) {
      if (!afterEdges.containsKey(e.id)) {
        muts.add(DeleteElementMutation(elementId: e.id));
        invConnections.add(
          CreateConnectionMutation(
            connectionId: e.id,
            connectionType: 'fc:Edge',
            sourceId: e.sourceId,
            targetId: e.targetId,
            parentId: before.id,
            properties: e.toJson(),
          ),
        );
      }
    }

    invs
      ..addAll(invCreates)
      ..addAll(invConnections)
      ..addAll(invOthers);
  }

  static void _diffBoundsAndName({
    required String id,
    required double prevX,
    required double prevY,
    required double prevW,
    required double prevH,
    required double nextX,
    required double nextY,
    required double nextW,
    required double nextH,
    required String prevName,
    required String nextName,
    required List<CollabMutation> muts,
    required List<CollabMutation> invOthers,
  }) {
    _diffBounds(
      id: id,
      prevX: prevX,
      prevY: prevY,
      prevW: prevW,
      prevH: prevH,
      nextX: nextX,
      nextY: nextY,
      nextW: nextW,
      nextH: nextH,
      muts: muts,
      invOthers: invOthers,
    );
    if (prevName != nextName) {
      muts.add(
        UpdatePropertiesMutation(
          elementId: id,
          properties: <String, Object?>{'name': nextName},
          previousProperties: <String, Object?>{'name': prevName},
        ),
      );
      invOthers.add(
        UpdatePropertiesMutation(
          elementId: id,
          properties: <String, Object?>{'name': prevName},
          previousProperties: <String, Object?>{'name': nextName},
        ),
      );
    }
  }

  static void _diffBounds({
    required String id,
    required double prevX,
    required double prevY,
    required double prevW,
    required double prevH,
    required double nextX,
    required double nextY,
    required double nextW,
    required double nextH,
    required List<CollabMutation> muts,
    required List<CollabMutation> invOthers,
  }) {
    final sizeChanged = prevW != nextW || prevH != nextH;
    final posChanged = prevX != nextX || prevY != nextY;
    if (sizeChanged) {
      final prevRect = CollabRect(prevX, prevY, prevW, prevH);
      final nextRect = CollabRect(nextX, nextY, nextW, nextH);
      muts.add(
        ResizeElementMutation(
          elementId: id,
          bounds: nextRect,
          previousBounds: prevRect,
        ),
      );
      invOthers.add(
        ResizeElementMutation(
          elementId: id,
          bounds: prevRect,
          previousBounds: nextRect,
        ),
      );
    } else if (posChanged) {
      final dx = nextX - prevX;
      final dy = nextY - prevY;
      muts.add(MoveElementMutation(elementId: id, dx: dx, dy: dy));
      invOthers.add(MoveElementMutation(elementId: id, dx: -dx, dy: -dy));
    }
  }

  void dispose() {
    modeler.commandStack.onTransactionCommitted = _previousHook;
    _onLocalOp = null;
  }
}
