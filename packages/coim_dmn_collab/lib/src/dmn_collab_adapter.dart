import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_dmn_modeler/coim_dmn_modeler.dart';

/// Adapts [HeadlessDmnModeler] to [CollabDomainAdapter], emitting structured
/// [CollabOperation]s for DRD elements, requirements, decision tables, boxed
/// expressions, moves, and resizes with inverse JSON snapshots for selective
/// per-user undo.
final class DmnCollabAdapter implements CollabDomainAdapter {
  DmnCollabAdapter({
    required this.modeler,
    required this.documentId,
    required this.clientId,
    required this.userId,
    int Function()? revisionProvider,
  }) : _revisionProvider = revisionProvider ?? (() => 0) {
    _previousHook = modeler.commandStack.onTransactionCommitted;
    modeler.commandStack.onTransactionCommitted = _handleTransactionCommitted;
  }

  final HeadlessDmnModeler modeler;
  final String documentId;
  final String clientId;
  final String userId;
  final int Function() _revisionProvider;

  void Function(
    int transactionId,
    List<Map<String, Object?>> actions,
    List<DiagramElement> dirtyElements,
    String trigger,
  )?
  _previousHook;

  void Function(CollabOperation operation)? _onLocalOp;
  bool _suppressOutgoing = false;
  int _seq = 0;

  @override
  String get domain => 'dmn';

  @override
  String get snapshotFormat => 'dmn-json';

  @override
  set onLocalOperation(void Function(CollabOperation operation)? callback) {
    _onLocalOp = callback;
  }

  @override
  String exportSnapshot() => modeler.exportJson(pretty: false);

  @override
  void importSnapshot(String serializedDocument) {
    _suppressOutgoing = true;
    try {
      modeler.importJson(serializedDocument);
    } finally {
      _suppressOutgoing = false;
    }
  }

  @override
  Set<String> elementIds() =>
      modeler.elementRegistry.getAll().map((e) => e.id).toSet();

  @override
  Map<String, String?> parentMap() => <String, String?>{
    for (final el in modeler.elementRegistry.getAll())
      el.id: el.parent is DiagramElement
          ? (el.parent! as DiagramElement).id
          : null,
  };

  @override
  CollabValidationResult validateOperation(CollabOperation operation) {
    final errors = <String>[];
    final ids = elementIds();
    for (final m in operation.mutations) {
      if (m is CreateConnectionMutation) {
        if (!ids.contains(m.sourceId) || !ids.contains(m.targetId)) {
          errors.add(
            'DMN requirement "${m.connectionId}" references a missing element.',
          );
        }
      }
    }
    final warnings = modeler
        .validate()
        .map((i) => '${i.ruleId}: ${i.message}')
        .toList(growable: false);
    return CollabValidationResult(
      structuralErrors: errors,
      lintWarnings: warnings,
    );
  }

  @override
  bool applyOperation(CollabOperation operation, {required bool isRemote}) {
    _suppressOutgoing = true;
    try {
      for (final m in operation.mutations) {
        _applyMutation(m);
      }
      return true;
    } catch (_) {
      return false;
    } finally {
      _suppressOutgoing = false;
    }
  }

  void _applyMutation(CollabMutation m) {
    final defs = modeler.definitions;
    if (defs == null) return;
    switch (m) {
      case DomainCustomMutation():
        if (m.action == 'documentReplace' && m.payload['json'] is String) {
          final next = const DmnJsonCodec().decode(
            m.payload['json']! as String,
          );
          modeler.dmnModeling.mutate('collab.remote', (draft) {
            draft
              ..name = next.name
              ..namespace = next.namespace
              ..diagramId = next.diagramId
              ..decisions.clear()
              ..decisions.addAll(next.decisions)
              ..inputData.clear()
              ..inputData.addAll(next.inputData)
              ..businessKnowledgeModels.clear()
              ..businessKnowledgeModels.addAll(next.businessKnowledgeModels)
              ..knowledgeSources.clear()
              ..knowledgeSources.addAll(next.knowledgeSources)
              ..decisionServices.clear()
              ..decisionServices.addAll(next.decisionServices)
              ..textAnnotations.clear()
              ..textAnnotations.addAll(next.textAnnotations)
              ..requirements.clear()
              ..requirements.addAll(next.requirements)
              ..extensionAttributes.clear()
              ..extensionAttributes.addAll(next.extensionAttributes)
              ..preservedUnknownXml.clear()
              ..preservedUnknownXml.addAll(next.preservedUnknownXml);
          });
        }

      case CreateElementMutation():
        if (defs.elementById(m.elementId) != null) return;
        final name = (m.properties['name'] as String?) ?? m.elementId;
        switch (m.elementType) {
          case DmnSceneBuilder.decisionType:
            modeler.dmnModeling.createDecision(
              id: m.elementId,
              name: name,
              x: m.x,
              y: m.y,
              width: m.width > 0 ? m.width : 180,
              height: m.height > 0 ? m.height : 80,
            );
          case DmnSceneBuilder.inputDataType:
            modeler.dmnModeling.createInputData(
              id: m.elementId,
              name: name,
              x: m.x,
              y: m.y,
              width: m.width > 0 ? m.width : 140,
              height: m.height > 0 ? m.height : 48,
            );
          case DmnSceneBuilder.bkmType:
            modeler.dmnModeling.createBkm(
              id: m.elementId,
              name: name,
              x: m.x,
              y: m.y,
              width: m.width > 0 ? m.width : 150,
              height: m.height > 0 ? m.height : 52,
            );
          case DmnSceneBuilder.knowledgeSourceType:
            modeler.dmnModeling.createKnowledgeSource(
              id: m.elementId,
              name: name,
              x: m.x,
              y: m.y,
              width: m.width > 0 ? m.width : 120,
              height: m.height > 0 ? m.height : 68,
            );
          case DmnSceneBuilder.decisionServiceType:
            modeler.dmnModeling.createDecisionService(
              id: m.elementId,
              name: name,
              x: m.x,
              y: m.y,
              width: m.width > 0 ? m.width : 360,
              height: m.height > 0 ? m.height : 240,
            );
          case DmnSceneBuilder.textAnnotationType:
            modeler.dmnModeling.createAnnotation(
              id: m.elementId,
              text: (m.properties['text'] as String?) ?? name,
              x: m.x,
              y: m.y,
            );
        }

      case DeleteElementMutation():
        if (defs.elementById(m.elementId) != null) {
          modeler.dmnModeling.deleteElement(m.elementId);
        }

      case UpdatePropertiesMutation():
        modeler.dmnModeling.updateNode(
          m.elementId,
          name: m.properties['name'] as String?,
          variableName: m.properties['variableName'] as String?,
          description: m.properties['description'] as String?,
          typeRef: m.properties['typeRef'] as String?,
          text: m.properties['text'] as String?,
        );

      case MoveElementMutation():
        final el = modeler.elementRegistry.get(m.elementId);
        if (el is DiagramShape) {
          modeler.commandStack.execute('elements.move', <String, Object?>{
            'shapes': <DiagramElement>[el],
            'delta': DiagramPoint(m.dx, m.dy),
          });
        }

      case ResizeElementMutation():
        final el = modeler.elementRegistry.get(m.elementId);
        if (el is DiagramShape) {
          modeler.commandStack.execute('shape.resize', <String, Object?>{
            'shape': el,
            'newBounds': DiagramRect(
              m.bounds.x,
              m.bounds.y,
              m.bounds.width,
              m.bounds.height,
            ),
          });
        }

      case CreateConnectionMutation():
        if (defs.requirementById(m.connectionId) == null &&
            defs.elementById(m.sourceId) != null &&
            defs.elementById(m.targetId) != null) {
          final kind = switch (m.connectionType) {
            DmnSceneBuilder.knowledgeReqType => DmnRequirementKind.knowledge,
            DmnSceneBuilder.authorityReqType => DmnRequirementKind.authority,
            DmnSceneBuilder.associationType => DmnRequirementKind.association,
            _ => DmnRequirementKind.information,
          };
          modeler.dmnModeling.mutate('connect', (d) {
            d.requirements.add(
              DmnRequirement(
                id: m.connectionId,
                kind: kind,
                sourceId: m.sourceId,
                targetId: m.targetId,
              ),
            );
          }, elementId: m.connectionId);
        }

      case UpdateWaypointsMutation():
        final conn = modeler.elementRegistry.get(m.connectionId);
        if (conn is DiagramConnection) {
          modeler.commandStack.execute(
            'connection.updateWaypoints',
            <String, Object?>{
              'connection': conn,
              'newWaypoints': m.waypoints
                  .map((p) => DiagramPoint(p.x, p.y))
                  .toList(),
            },
          );
        }

      case ReparentElementMutation():
      case UpdateIdMutation():
      case ReconnectConnectionMutation():
      case ReplaceElementMutation():
      case ApplyTemplateMutation():
        break;
    }
  }

  void _handleTransactionCommitted(
    int txId,
    List<Map<String, Object?>> actions,
    List<DiagramElement> dirtyElements,
    String trigger,
  ) {
    _previousHook?.call(txId, actions, dirtyElements, trigger);
    if (_suppressOutgoing || _onLocalOp == null) return;
    if (trigger == 'undo') return;

    final hasBulkMove = actions.any((a) => a['command'] == 'elements.move');
    final muts = <CollabMutation>[];
    final inverses = <CollabMutation>[];
    for (final act in actions) {
      final cmd = act['command'] as String? ?? '';
      if (hasBulkMove && cmd == 'shape.move') continue;
      final ctx = act['context'] as Map<String, Object?>? ?? const {};
      if (cmd == 'dmn.model.mutate') {
        final after = ctx['__after'];
        final before = ctx['__before'];
        if (after is DmnDefinitions) {
          muts.add(
            DomainCustomMutation(
              domain: 'dmn',
              action: 'documentReplace',
              elementId: ctx['elementId'] as String?,
              payload: <String, Object?>{
                'subAction': ctx['action'],
                'json': const DmnJsonCodec().encode(after, pretty: false),
              },
            ),
          );
        }
        if (before is DmnDefinitions) {
          inverses.add(
            DomainCustomMutation(
              domain: 'dmn',
              action: 'documentReplace',
              elementId: ctx['elementId'] as String?,
              payload: <String, Object?>{
                'subAction': 'undo:${ctx['action']}',
                'json': const DmnJsonCodec().encode(before, pretty: false),
              },
            ),
          );
        }
      } else if (cmd == 'elements.move' || cmd == 'shape.move') {
        final delta = ctx['delta'];
        final shape = ctx['shape'];
        final shapes = ctx['shapes'];
        if (delta is DiagramPoint) {
          final targets = shape is DiagramShape
              ? <DiagramShape>[shape]
              : (shapes is Iterable
                    ? shapes.whereType<DiagramShape>().toList()
                    : const <DiagramShape>[]);
          for (final s in targets) {
            muts.add(
              MoveElementMutation(elementId: s.id, dx: delta.x, dy: delta.y),
            );
            inverses.add(
              MoveElementMutation(elementId: s.id, dx: -delta.x, dy: -delta.y),
            );
          }
        }
      } else if (cmd == 'shape.resize') {
        final shape = ctx['shape'];
        final nb = ctx['newBounds'];
        final ob = ctx['oldBounds'];
        if (shape is DiagramShape && nb is DiagramRect) {
          muts.add(
            ResizeElementMutation(
              elementId: shape.id,
              bounds: CollabRect(nb.x, nb.y, nb.width, nb.height),
            ),
          );
          if (ob is DiagramRect) {
            inverses.add(
              ResizeElementMutation(
                elementId: shape.id,
                bounds: CollabRect(ob.x, ob.y, ob.width, ob.height),
              ),
            );
          }
        }
      }
    }
    if (muts.isEmpty) return;

    final op = CollabOperation(
      opId:
          '${clientId}_dmn_${++_seq}_${DateTime.now().microsecondsSinceEpoch}',
      clientId: clientId,
      userId: userId,
      documentId: documentId,
      baseRevision: _revisionProvider(),
      timestampUtc: DateTime.now().toUtc(),
      mutations: muts,
      inverseMutations: inverses.isEmpty ? null : inverses,
      metadata: <String, Object?>{'txId': txId, 'trigger': trigger},
    );
    _onLocalOp?.call(op);
  }

  void dispose() {
    modeler.commandStack.onTransactionCommitted = _previousHook;
    _onLocalOp = null;
  }
}
