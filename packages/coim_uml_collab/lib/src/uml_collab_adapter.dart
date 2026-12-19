import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_uml_modeler/coim_uml_modeler.dart';

/// Adapts [HeadlessUmlModeler] to [CollabDomainAdapter] with granular
/// [CollabMutation] diffs, true inverse mutations for selective per-user undo,
/// `diagramId` scoping, resize sync, and zero remote pollution of the local
/// `commandStack`.
final class UmlCollabAdapter implements CollabDomainAdapter {
  UmlCollabAdapter({
    required this.modeler,
    required this.documentId,
    required this.clientId,
    required this.userId,
    int Function()? revisionProvider,
  }) : _revisionProvider = revisionProvider ?? (() => 0) {
    _previousHook = modeler.commandStack.onTransactionCommitted;
    modeler.commandStack.onTransactionCommitted = _handleTransactionCommitted;
  }

  final HeadlessUmlModeler modeler;
  final String documentId;
  final String clientId;
  final String userId;
  final int Function() _revisionProvider;

  void Function(int, List<Map<String, Object?>>, List<DiagramElement>, String)? _previousHook;
  void Function(CollabOperation operation)? _onLocalOp;
  bool _applyingRemote = false;
  bool _suppressOutgoing = false;
  int _seq = 0;

  @override
  String get domain => 'uml';

  @override
  String get snapshotFormat => 'uml-json';

  @override
  set onLocalOperation(void Function(CollabOperation operation)? callback) {
    _onLocalOp = callback;
  }

  @override
  String exportSnapshot() => modeler.exportJson(pretty: false);

  @override
  void importSnapshot(String serializedDocument) {
    _applyingRemote = true;
    _suppressOutgoing = true;
    try {
      modeler.importJson(serializedDocument);
    } finally {
      _applyingRemote = false;
      _suppressOutgoing = false;
    }
  }

  @override
  Set<String> elementIds() => modeler.model?.allIds ?? const <String>{};

  @override
  Map<String, String?> parentMap() {
    final model = modeler.model;
    if (model == null) return const <String, String?>{};
    final nodeParents = <String, String?>{};
    for (final d in model.diagrams) {
      for (final n in d.nodes) {
        if (n.parentElementId != null) {
          nodeParents.putIfAbsent(n.elementId, () => n.parentElementId);
        }
      }
    }
    return <String, String?>{
      for (final e in model.elements) e.id: e.packageId ?? nodeParents[e.id],
    };
  }

  @override
  CollabValidationResult validateOperation(CollabOperation operation) {
    final errors = <String>[];
    final model = modeler.model;
    final existingEls = model?.elements.map((e) => e.id).toSet() ?? <String>{};
    final createdInOp = <String>{};
    final deletedInOp = <String>{};

    for (final m in operation.mutations) {
      if (m is CreateElementMutation) {
        if (m.elementId.trim().isEmpty) {
          errors.add('CreateElementMutation requires a non-empty elementId.');
        } else {
          createdInOp.add(m.elementId);
        }
      } else if (m is DeleteElementMutation) {
        if (m.elementId.trim().isEmpty) {
          errors.add('DeleteElementMutation requires a non-empty elementId.');
        } else {
          deletedInOp.add(m.elementId);
        }
      } else if (m is ResizeElementMutation) {
        if (m.bounds.width <= 0 || m.bounds.height <= 0) {
          errors.add('ResizeElementMutation "${m.elementId}" requires positive dimensions.');
        }
      } else if (m is DomainCustomMutation && m.action == 'documentReplace') {
        final raw = m.payload['json'];
        if (raw is! String) {
          errors.add('documentReplace payload must include a JSON string.');
        } else {
          try {
            const UmlJsonCodec().decode(raw);
          } catch (e) {
            errors.add('Invalid UML JSON payload: $e');
          }
        }
      }
    }

    for (final m in operation.mutations) {
      if (m is CreateConnectionMutation) {
        if (m.connectionType == 'uml:generalization' && m.sourceId == m.targetId) {
          errors.add('Element "${m.sourceId}" cannot generalize itself.');
        }
        if (deletedInOp.contains(m.sourceId) || deletedInOp.contains(m.targetId)) {
          errors.add('Relationship "${m.connectionId}" references an element deleted in the same operation.');
        } else if (model != null &&
            !(existingEls.contains(m.sourceId) || createdInOp.contains(m.sourceId))) {
          errors.add('Relationship "${m.connectionId}" source "${m.sourceId}" does not exist.');
        } else if (model != null &&
            !(existingEls.contains(m.targetId) || createdInOp.contains(m.targetId))) {
          errors.add('Relationship "${m.connectionId}" target "${m.targetId}" does not exist.');
        }
      }
    }

    return CollabValidationResult(
      structuralErrors: errors,
      lintWarnings: modeler.validate().map((i) => '${i.ruleId}: ${i.message}').toList(),
    );
  }

  @override
  bool applyOperation(CollabOperation operation, {required bool isRemote}) {
    final current = modeler.model;
    if (current == null) return false;
    _applyingRemote = true;
    _suppressOutgoing = true;
    try {
      final draft = current.copy();
      final activeDiagId = modeler.activeDiagramId;
      final opDiagId = operation.metadata['diagramId'] as String?;
      var changed = false;
      var needsRebuild = false;

      for (final m in operation.mutations) {
        switch (m) {
          case CreateElementMutation():
            final elJson = m.properties['element'];
            final el = elJson is Map<String, Object?>
                ? UmlElement.fromJson(elJson)
                : UmlElement(
                    id: m.elementId,
                    name: (m.properties['name'] as String?) ?? m.elementId,
                    kind: _parseElementKind(m.elementType),
                  );
            if (draft.elementById(el.id) == null) {
              draft.elements.add(el);
            }
            final multiNodes = m.properties['nodes'];
            if (multiNodes is List) {
              for (final entry in multiNodes.whereType<Map<String, Object?>>()) {
                final dId = entry['diagramId'] as String?;
                final nJson = entry['node'];
                if (dId == null || nJson is! Map<String, Object?>) continue;
                final diag = draft.diagramById(dId);
                if (diag != null && diag.nodeFor(el.id) == null) {
                  diag.nodes.add(UmlDiagramNode.fromJson(nJson));
                  if (dId == activeDiagId) needsRebuild = true;
                }
              }
            } else {
              final dId =
                  (m.properties['diagramId'] as String?) ??
                  opDiagId ??
                  (m.parentId.isNotEmpty ? m.parentId : activeDiagId);
              final diag = dId == null ? null : draft.diagramById(dId);
              if (diag != null && diag.nodeFor(el.id) == null) {
                final nJson = m.properties['node'];
                diag.nodes.add(
                  nJson is Map<String, Object?>
                      ? UmlDiagramNode.fromJson(nJson)
                      : UmlDiagramNode(
                          elementId: el.id,
                          x: m.x,
                          y: m.y,
                          width: m.width,
                          height: m.height,
                        ),
                );
                if (dId == activeDiagId) needsRebuild = true;
              }
            }
            changed = true;
            needsRebuild = true;

          case DeleteElementMutation():
            final hadEl = draft.elements.any((e) => e.id == m.elementId);
            draft.elements.removeWhere((e) => e.id == m.elementId);
            final removedRels = draft.relationships
                .where(
                  (r) =>
                      r.id == m.elementId ||
                      r.sourceId == m.elementId ||
                      r.targetId == m.elementId,
                )
                .map((r) => r.id)
                .toSet();
            draft.relationships.removeWhere((r) => removedRels.contains(r.id));
            for (final d in draft.diagrams) {
              d.nodes.removeWhere((n) => n.elementId == m.elementId);
              d.edges.removeWhere((e) => removedRels.contains(e.relationshipId));
            }
            if (hadEl || removedRels.isNotEmpty) {
              changed = true;
              needsRebuild = true;
            }

          case CreateConnectionMutation():
            final rJson = m.properties['relationship'];
            final rel = rJson is Map<String, Object?>
                ? UmlRelationship.fromJson(rJson)
                : UmlRelationship(
                    id: m.connectionId,
                    kind: _parseRelKind(m.connectionType),
                    sourceId: m.sourceId,
                    targetId: m.targetId,
                    label: (m.properties['label'] as String?) ?? '',
                  );
            if (draft.relationshipById(rel.id) == null) {
              draft.relationships.add(rel);
            }
            final multiEdges = m.properties['edges'];
            if (multiEdges is List) {
              for (final entry in multiEdges.whereType<Map<String, Object?>>()) {
                final dId = entry['diagramId'] as String?;
                final eJson = entry['edge'];
                if (dId == null || eJson is! Map<String, Object?>) continue;
                final diag = draft.diagramById(dId);
                if (diag != null && diag.edges.every((e) => e.relationshipId != rel.id)) {
                  diag.edges.add(UmlDiagramEdge.fromJson(eJson));
                }
              }
            } else {
              final dId =
                  (m.properties['diagramId'] as String?) ??
                  opDiagId ??
                  (m.parentId.isNotEmpty ? m.parentId : activeDiagId);
              final diag = dId == null ? null : draft.diagramById(dId);
              if (diag != null && diag.edges.every((e) => e.relationshipId != rel.id)) {
                final eJson = m.properties['edge'];
                diag.edges.add(
                  eJson is Map<String, Object?>
                      ? UmlDiagramEdge.fromJson(eJson)
                      : UmlDiagramEdge(relationshipId: rel.id),
                );
              }
            }
            changed = true;
            needsRebuild = true;

          case UpdatePropertiesMutation():
            final isRel =
                m.properties['__target'] == 'relationship' ||
                (draft.elementById(m.elementId) == null &&
                    draft.relationshipById(m.elementId) != null);
            if (isRel) {
              final rIdx = draft.relationships.indexWhere((r) => r.id == m.elementId);
              if (rIdx >= 0) {
                final merged = _mergePatch(draft.relationships[rIdx].toJson(), m.properties);
                draft.relationships[rIdx] = UmlRelationship.fromJson(merged);
                changed = true;
                needsRebuild = true;
              }
            } else {
              final eIdx = draft.elements.indexWhere((e) => e.id == m.elementId);
              if (eIdx >= 0) {
                final merged = _mergePatch(draft.elements[eIdx].toJson(), m.properties);
                draft.elements[eIdx] = UmlElement.fromJson(merged);
                changed = true;
                needsRebuild = true;
              }
            }

          case MoveElementMutation():
            final targetDiagId = opDiagId ?? activeDiagId;
            final node = targetDiagId == null
                ? null
                : draft.diagramById(targetDiagId)?.nodeFor(m.elementId);
            if (node != null) {
              node
                ..x = node.x + m.dx
                ..y = node.y + m.dy;
              changed = true;
              if (targetDiagId == activeDiagId) needsRebuild = true;
            }

          case ResizeElementMutation():
            final targetDiagId = opDiagId ?? activeDiagId;
            final node = targetDiagId == null
                ? null
                : draft.diagramById(targetDiagId)?.nodeFor(m.elementId);
            if (node != null) {
              node
                ..x = m.bounds.x
                ..y = m.bounds.y
                ..width = m.bounds.width
                ..height = m.bounds.height;
              changed = true;
              if (targetDiagId == activeDiagId) needsRebuild = true;
            }

          case DomainCustomMutation():
            if (m.action == 'documentReplace' && m.payload['json'] is String) {
              final next = const UmlJsonCodec().decode(m.payload['json']! as String);
              draft
                ..name = next.name
                ..elements.clear()
                ..elements.addAll(next.elements)
                ..relationships.clear()
                ..relationships.addAll(next.relationships)
                ..diagrams.clear()
                ..diagrams.addAll(next.diagrams);
              changed = true;
              needsRebuild = true;
            } else if (m.action == 'createDiagram' && m.payload['diagram'] is Map<String, Object?>) {
              final diag = UmlDiagram.fromJson(m.payload['diagram']! as Map<String, Object?>);
              if (draft.diagramById(diag.id) == null) {
                draft.diagrams.add(diag);
                changed = true;
                needsRebuild = true;
              }
            } else if (m.action == 'deleteDiagram') {
              final dId = (m.payload['diagramId'] as String?) ?? m.elementId;
              if (dId != null) {
                draft.diagrams.removeWhere((d) => d.id == dId);
                changed = true;
                needsRebuild = true;
              }
            } else if (m.action == 'renameDiagram') {
              final dId = (m.payload['diagramId'] as String?) ?? m.elementId;
              final name = m.payload['name'] as String?;
              if (dId != null && name != null) {
                draft.diagramById(dId)?.name = name;
                changed = true;
                needsRebuild = true;
              }
            } else if (m.action == 'placeNode') {
              final dId = m.payload['diagramId'] as String?;
              final nJson = m.payload['node'];
              if (dId != null && nJson is Map<String, Object?>) {
                final diag = draft.diagramById(dId);
                final node = UmlDiagramNode.fromJson(nJson);
                if (diag != null && diag.nodeFor(node.elementId) == null) {
                  diag.nodes.add(node);
                  changed = true;
                  if (dId == activeDiagId) needsRebuild = true;
                }
              }
            } else if (m.action == 'removeNode') {
              final dId = m.payload['diagramId'] as String?;
              final elId = m.elementId;
              if (dId != null && elId != null) {
                final diag = draft.diagramById(dId);
                if (diag != null) {
                  diag.nodes.removeWhere((n) => n.elementId == elId);
                  final touched = draft.relationships
                      .where((r) => r.sourceId == elId || r.targetId == elId)
                      .map((r) => r.id)
                      .toSet();
                  diag.edges.removeWhere((e) => touched.contains(e.relationshipId));
                  changed = true;
                  if (dId == activeDiagId) needsRebuild = true;
                }
              }
            } else if (m.action == 'replaceDiagramLayout') {
              final dId = m.payload['diagramId'] as String?;
              final diag = dId == null ? null : draft.diagramById(dId);
              if (diag != null) {
                final nodes = m.payload['nodes'];
                final edges = m.payload['edges'];
                if (nodes is List) {
                  diag.nodes
                    ..clear()
                    ..addAll(nodes.whereType<Map<String, Object?>>().map(UmlDiagramNode.fromJson));
                }
                if (edges is List) {
                  diag.edges
                    ..clear()
                    ..addAll(edges.whereType<Map<String, Object?>>().map(UmlDiagramEdge.fromJson));
                }
                changed = true;
                if (dId == activeDiagId) needsRebuild = true;
              }
            }

          case ReparentElementMutation():
          case UpdateIdMutation():
          case ReconnectConnectionMutation():
          case UpdateWaypointsMutation():
          case ReplaceElementMutation():
          case ApplyTemplateMutation():
            break;
        }
      }

      if (changed) {
        modeler.umlModeling.setModel(draft);
        if (needsRebuild) {
          modeler.umlModeling.rebuildScene();
        }
        modeler.eventBus.fire('commandStack.changed', <String, Object?>{
          'command': 'collab.remote',
          'trigger': 'collab.remote',
          'isRemote': isRemote,
        });
      }
      return true;
    } catch (_) {
      return false;
    } finally {
      _applyingRemote = false;
      _suppressOutgoing = false;
    }
  }

  void _handleTransactionCommitted(
    int txId,
    List<Map<String, Object?>> actions,
    List<DiagramElement> dirtyElements,
    String trigger,
  ) {
    _previousHook?.call(txId, actions, dirtyElements, trigger);
    if (_applyingRemote ||
        _suppressOutgoing ||
        _onLocalOp == null ||
        trigger == 'undo' ||
        trigger == 'collab.remote') {
      return;
    }

    final hasBulkMove = actions.any((a) => a['command'] == 'elements.move');
    final activeDiagId = modeler.activeDiagramId;
    String? opDiagId;
    final muts = <CollabMutation>[];
    final inverses = <CollabMutation>[];

    for (final act in actions) {
      final cmd = act['command'] as String? ?? '';
      final ctx = act['context'] as Map<String, Object?>? ?? const {};
      if (cmd == 'uml.model.mutate') {
        final before = ctx['__before'];
        final after = ctx['__after'];
        final actionDiagId = (ctx['diagramId'] as String?) ?? activeDiagId;
        opDiagId ??= actionDiagId;
        if (before is UmlModel && after is UmlModel) {
          _diffModels(before, after, actionDiagId, muts, inverses);
        }
      } else if (cmd == 'elements.move' || (cmd == 'shape.move' && !hasBulkMove)) {
        final delta = ctx['delta'];
        final shape = ctx['shape'];
        final shapes = ctx['shapes'];
        if (delta is DiagramPoint) {
          opDiagId ??= activeDiagId;
          final targets = shape is DiagramShape
              ? <DiagramShape>[shape]
              : (shapes is Iterable
                    ? shapes.whereType<DiagramShape>().toList()
                    : const <DiagramShape>[]);
          for (final s in targets) {
            muts.add(MoveElementMutation(elementId: s.id, dx: delta.x, dy: delta.y));
            inverses.add(MoveElementMutation(elementId: s.id, dx: -delta.x, dy: -delta.y));
          }
        }
      } else if (cmd == 'shape.resize') {
        final shape = ctx['shape'];
        final newBounds = ctx['newBounds'];
        final oldBounds = ctx['oldBounds'];
        if (shape is DiagramShape &&
            newBounds is DiagramRect &&
            oldBounds is DiagramRect &&
            newBounds != oldBounds) {
          opDiagId ??= activeDiagId;
          final next = CollabRect(newBounds.x, newBounds.y, newBounds.width, newBounds.height);
          final prev = CollabRect(oldBounds.x, oldBounds.y, oldBounds.width, oldBounds.height);
          muts.add(
            ResizeElementMutation(elementId: shape.id, bounds: next, previousBounds: prev),
          );
          inverses.add(
            ResizeElementMutation(elementId: shape.id, bounds: prev, previousBounds: next),
          );
        }
      }
    }

    if (muts.isEmpty) return;

    _onLocalOp?.call(
      CollabOperation(
        opId: '${clientId}_uml_${++_seq}_${DateTime.now().microsecondsSinceEpoch}',
        clientId: clientId,
        userId: userId,
        documentId: documentId,
        baseRevision: _revisionProvider(),
        timestampUtc: DateTime.now().toUtc(),
        mutations: muts,
        inverseMutations: inverses.isEmpty ? null : inverses,
        metadata: <String, Object?>{'diagramId': ?opDiagId},
      ),
    );
  }

  void _diffModels(
    UmlModel before,
    UmlModel after,
    String? preferredDiagId,
    List<CollabMutation> muts,
    List<CollabMutation> inverses,
  ) {
    final beforeEls = <String, UmlElement>{for (final e in before.elements) e.id: e};
    final afterEls = <String, UmlElement>{for (final e in after.elements) e.id: e};
    final beforeRels = <String, UmlRelationship>{for (final r in before.relationships) r.id: r};
    final afterRels = <String, UmlRelationship>{for (final r in after.relationships) r.id: r};
    final beforeDiags = <String, UmlDiagram>{for (final d in before.diagrams) d.id: d};
    final afterDiags = <String, UmlDiagram>{for (final d in after.diagrams) d.id: d};

    final addedElIds = afterEls.keys.where((id) => !beforeEls.containsKey(id)).toSet();
    final removedElIds = beforeEls.keys.where((id) => !afterEls.containsKey(id)).toSet();
    final addedRelIds = afterRels.keys.where((id) => !beforeRels.containsKey(id)).toSet();
    final removedRelIds = beforeRels.keys.where((id) => !afterRels.containsKey(id)).toSet();

    final invElements = <CollabMutation>[];
    final invRels = <CollabMutation>[];
    final invOther = <CollabMutation>[];

    // 1. Added diagrams (before nodes can reference them).
    for (final id in afterDiags.keys) {
      if (!beforeDiags.containsKey(id)) {
        final d = afterDiags[id]!;
        muts.add(
          DomainCustomMutation(
            domain: 'uml',
            action: 'createDiagram',
            elementId: d.id,
            payload: <String, Object?>{'diagramId': d.id, 'diagram': d.toJson()},
          ),
        );
        invOther.add(
          DomainCustomMutation(
            domain: 'uml',
            action: 'deleteDiagram',
            elementId: d.id,
            payload: <String, Object?>{'diagramId': d.id},
          ),
        );
      }
    }

    // 2. Added elements.
    for (final id in addedElIds) {
      final el = afterEls[id]!;
      final placements = <Map<String, Object?>>[];
      for (final d in after.diagrams) {
        final n = d.nodeFor(id);
        if (n != null) {
          placements.add(<String, Object?>{'diagramId': d.id, 'node': n.toJson()});
        }
      }
      final primary = placements.firstOrNull;
      final primaryNode = primary?['node'] as Map<String, Object?>?;
      final diagId = (primary?['diagramId'] as String?) ?? preferredDiagId ?? '';
      muts.add(
        CreateElementMutation(
          elementId: el.id,
          elementType: 'uml:${el.kind.name}',
          parentId: el.packageId ?? diagId,
          x: (primaryNode?['x'] as num?)?.toDouble() ?? 80,
          y: (primaryNode?['y'] as num?)?.toDouble() ?? 80,
          width: (primaryNode?['width'] as num?)?.toDouble() ?? 180,
          height: (primaryNode?['height'] as num?)?.toDouble() ?? 108,
          properties: <String, Object?>{
            'element': el.toJson(),
            if (diagId.isNotEmpty) 'diagramId': diagId,
            'node': ?primaryNode,
            if (placements.length > 1) 'nodes': placements,
          },
        ),
      );
      invElements.add(DeleteElementMutation(elementId: el.id));
    }

    // 3. Modified elements.
    for (final id in afterEls.keys) {
      final b = beforeEls[id];
      final a = afterEls[id];
      if (b == null || a == null) continue;
      final diff = _computeJsonDiff(b.toJson(), a.toJson());
      if (diff != null) {
        muts.add(
          UpdatePropertiesMutation(
            elementId: id,
            properties: diff.forward,
            previousProperties: diff.backward,
          ),
        );
        invElements.add(
          UpdatePropertiesMutation(
            elementId: id,
            properties: diff.backward,
            previousProperties: diff.forward,
          ),
        );
      }
    }

    // 4. Added relationships.
    for (final id in addedRelIds) {
      final rel = afterRels[id]!;
      final edgePlacements = <Map<String, Object?>>[];
      for (final d in after.diagrams) {
        for (final e in d.edges) {
          if (e.relationshipId == id) {
            edgePlacements.add(<String, Object?>{'diagramId': d.id, 'edge': e.toJson()});
          }
        }
      }
      final primary = edgePlacements.firstOrNull;
      final primaryEdge = primary?['edge'] as Map<String, Object?>?;
      final diagId = (primary?['diagramId'] as String?) ?? preferredDiagId ?? '';
      muts.add(
        CreateConnectionMutation(
          connectionId: rel.id,
          connectionType: 'uml:${rel.kind.name}',
          sourceId: rel.sourceId,
          targetId: rel.targetId,
          parentId: diagId,
          properties: <String, Object?>{
            'relationship': rel.toJson(),
            if (diagId.isNotEmpty) 'diagramId': diagId,
            'edge': ?primaryEdge,
            if (edgePlacements.length > 1) 'edges': edgePlacements,
          },
        ),
      );
      invRels.add(DeleteElementMutation(elementId: rel.id));
    }

    // 5. Modified relationships.
    for (final id in afterRels.keys) {
      final b = beforeRels[id];
      final a = afterRels[id];
      if (b == null || a == null) continue;
      final diff = _computeJsonDiff(b.toJson(), a.toJson());
      if (diff != null) {
        muts.add(
          UpdatePropertiesMutation(
            elementId: id,
            properties: <String, Object?>{'__target': 'relationship', ...diff.forward},
            previousProperties: <String, Object?>{'__target': 'relationship', ...diff.backward},
          ),
        );
        invRels.add(
          UpdatePropertiesMutation(
            elementId: id,
            properties: <String, Object?>{'__target': 'relationship', ...diff.backward},
            previousProperties: <String, Object?>{'__target': 'relationship', ...diff.forward},
          ),
        );
      }
    }

    // 6. Removed relationships.
    for (final id in removedRelIds) {
      final rel = beforeRels[id]!;
      muts.add(DeleteElementMutation(elementId: id));
      final edgePlacements = <Map<String, Object?>>[];
      for (final d in before.diagrams) {
        for (final e in d.edges) {
          if (e.relationshipId == id) {
            edgePlacements.add(<String, Object?>{'diagramId': d.id, 'edge': e.toJson()});
          }
        }
      }
      final primary = edgePlacements.firstOrNull;
      final primaryEdge = primary?['edge'] as Map<String, Object?>?;
      final diagId = (primary?['diagramId'] as String?) ?? preferredDiagId ?? '';
      invRels.add(
        CreateConnectionMutation(
          connectionId: rel.id,
          connectionType: 'uml:${rel.kind.name}',
          sourceId: rel.sourceId,
          targetId: rel.targetId,
          parentId: diagId,
          properties: <String, Object?>{
            'relationship': rel.toJson(),
            if (diagId.isNotEmpty) 'diagramId': diagId,
            'edge': ?primaryEdge,
            if (edgePlacements.isNotEmpty) 'edges': edgePlacements,
          },
        ),
      );
    }

    // 7. Removed elements (restore elements before connections on undo).
    for (final id in removedElIds) {
      final el = beforeEls[id]!;
      muts.add(DeleteElementMutation(elementId: id));
      final placements = <Map<String, Object?>>[];
      for (final d in before.diagrams) {
        final n = d.nodeFor(id);
        if (n != null) {
          placements.add(<String, Object?>{'diagramId': d.id, 'node': n.toJson()});
        }
      }
      final primary = placements.firstOrNull;
      final primaryNode = primary?['node'] as Map<String, Object?>?;
      final diagId = (primary?['diagramId'] as String?) ?? preferredDiagId ?? '';
      invElements.add(
        CreateElementMutation(
          elementId: el.id,
          elementType: 'uml:${el.kind.name}',
          parentId: el.packageId ?? diagId,
          x: (primaryNode?['x'] as num?)?.toDouble() ?? 80,
          y: (primaryNode?['y'] as num?)?.toDouble() ?? 80,
          width: (primaryNode?['width'] as num?)?.toDouble() ?? 180,
          height: (primaryNode?['height'] as num?)?.toDouble() ?? 108,
          properties: <String, Object?>{
            'element': el.toJson(),
            if (diagId.isNotEmpty) 'diagramId': diagId,
            if (placements.isNotEmpty) 'nodes': placements,
          },
        ),
      );
    }

    // 8. Modified / removed diagrams & node/edge placement changes.
    for (final id in beforeDiags.keys) {
      final bd = beforeDiags[id]!;
      final ad = afterDiags[id];
      if (ad == null) {
        muts.add(
          DomainCustomMutation(
            domain: 'uml',
            action: 'deleteDiagram',
            elementId: id,
            payload: <String, Object?>{'diagramId': id},
          ),
        );
        invOther.add(
          DomainCustomMutation(
            domain: 'uml',
            action: 'createDiagram',
            elementId: id,
            payload: <String, Object?>{'diagramId': id, 'diagram': bd.toJson()},
          ),
        );
        continue;
      }
      if (bd.name != ad.name) {
        muts.add(
          DomainCustomMutation(
            domain: 'uml',
            action: 'renameDiagram',
            elementId: id,
            payload: <String, Object?>{'diagramId': id, 'name': ad.name},
          ),
        );
        invOther.add(
          DomainCustomMutation(
            domain: 'uml',
            action: 'renameDiagram',
            elementId: id,
            payload: <String, Object?>{'diagramId': id, 'name': bd.name},
          ),
        );
      }

      // Check node additions/removals for already-existing shared elements.
      final bNodes = <String, UmlDiagramNode>{for (final n in bd.nodes) n.elementId: n};
      final aNodes = <String, UmlDiagramNode>{for (final n in ad.nodes) n.elementId: n};
      var layoutChanged = false;
      for (final eid in aNodes.keys) {
        if (!bNodes.containsKey(eid) && !addedElIds.contains(eid)) {
          final n = aNodes[eid]!;
          muts.add(
            DomainCustomMutation(
              domain: 'uml',
              action: 'placeNode',
              elementId: eid,
              payload: <String, Object?>{'diagramId': id, 'node': n.toJson()},
            ),
          );
          invOther.add(
            DomainCustomMutation(
              domain: 'uml',
              action: 'removeNode',
              elementId: eid,
              payload: <String, Object?>{'diagramId': id},
            ),
          );
        } else if (bNodes.containsKey(eid)) {
          if (!_deepEquals(bNodes[eid]!.toJson(), aNodes[eid]!.toJson())) {
            layoutChanged = true;
          }
        }
      }
      for (final eid in bNodes.keys) {
        if (!aNodes.containsKey(eid) && !removedElIds.contains(eid)) {
          final n = bNodes[eid]!;
          muts.add(
            DomainCustomMutation(
              domain: 'uml',
              action: 'removeNode',
              elementId: eid,
              payload: <String, Object?>{'diagramId': id},
            ),
          );
          invOther.add(
            DomainCustomMutation(
              domain: 'uml',
              action: 'placeNode',
              elementId: eid,
              payload: <String, Object?>{'diagramId': id, 'node': n.toJson()},
            ),
          );
        }
      }
      // Check edge messageY / waypoint changes for existing relationships.
      final bEdges = <String, UmlDiagramEdge>{for (final e in bd.edges) e.relationshipId: e};
      final aEdges = <String, UmlDiagramEdge>{for (final e in ad.edges) e.relationshipId: e};
      for (final rid in aEdges.keys) {
        if (bEdges.containsKey(rid) &&
            !_deepEquals(bEdges[rid]!.toJson(), aEdges[rid]!.toJson())) {
          layoutChanged = true;
          break;
        }
      }
      if (layoutChanged) {
        muts.add(
          DomainCustomMutation(
            domain: 'uml',
            action: 'replaceDiagramLayout',
            elementId: id,
            payload: <String, Object?>{
              'diagramId': id,
              'nodes': ad.nodes.map((n) => n.toJson()).toList(),
              'edges': ad.edges.map((e) => e.toJson()).toList(),
            },
          ),
        );
        invOther.add(
          DomainCustomMutation(
            domain: 'uml',
            action: 'replaceDiagramLayout',
            elementId: id,
            payload: <String, Object?>{
              'diagramId': id,
              'nodes': bd.nodes.map((n) => n.toJson()).toList(),
              'edges': bd.edges.map((e) => e.toJson()).toList(),
            },
          ),
        );
      }
    }

    // Elements restored before connections on inverse replay.
    inverses
      ..addAll(invElements)
      ..addAll(invRels)
      ..addAll(invOther);
  }

  static ({Map<String, Object?> forward, Map<String, Object?> backward})? _computeJsonDiff(
    Map<String, Object?> before,
    Map<String, Object?> after,
  ) {
    final forward = <String, Object?>{};
    final backward = <String, Object?>{};
    final keys = <String>{...before.keys, ...after.keys};
    for (final k in keys) {
      final bv = before[k];
      final av = after[k];
      if (!_deepEquals(bv, av)) {
        forward[k] = av;
        backward[k] = bv;
      }
    }
    if (forward.isEmpty) return null;
    return (forward: forward, backward: backward);
  }

  static Map<String, Object?> _mergePatch(
    Map<String, Object?> base,
    Map<String, Object?> patch,
  ) {
    final merged = Map<String, Object?>.of(base);
    for (final entry in patch.entries) {
      if (entry.key == '__target') continue;
      if (entry.value == null) {
        merged.remove(entry.key);
      } else {
        merged[entry.key] = entry.value;
      }
    }
    return merged;
  }

  static bool _deepEquals(Object? a, Object? b) {
    if (identical(a, b)) return true;
    if (a is Map && b is Map) {
      if (a.length != b.length) return false;
      for (final entry in a.entries) {
        if (!b.containsKey(entry.key) || !_deepEquals(entry.value, b[entry.key])) {
          return false;
        }
      }
      return true;
    }
    if (a is List && b is List) {
      if (a.length != b.length) return false;
      for (var i = 0; i < a.length; i++) {
        if (!_deepEquals(a[i], b[i])) return false;
      }
      return true;
    }
    return a == b;
  }

  static UmlElementKind _parseElementKind(String raw) {
    final name = raw.startsWith('uml:') ? raw.substring(4) : raw;
    return UmlElementKind.values.firstWhere(
      (k) => k.name == name,
      orElse: () => UmlElementKind.umlClass,
    );
  }

  static UmlRelationshipKind _parseRelKind(String raw) {
    final name = raw.startsWith('uml:') ? raw.substring(4) : raw;
    return UmlRelationshipKind.values.firstWhere(
      (k) => k.name == name,
      orElse: () => UmlRelationshipKind.association,
    );
  }

  void dispose() {
    modeler.commandStack.onTransactionCommitted = _previousHook;
    _onLocalOp = null;
  }
}
