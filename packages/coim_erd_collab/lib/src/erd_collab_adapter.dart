import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_erd_modeler/coim_erd_modeler.dart';

/// Adapts [HeadlessErdModeler] to [CollabDomainAdapter], emitting structured
/// [CollabOperation]s for table, column, relationship, note, group, move, and
/// resize mutations while keeping zero BPMN or FEEL dependencies.
final class ErdCollabAdapter implements CollabDomainAdapter {
  ErdCollabAdapter({
    required this.modeler,
    required this.documentId,
    required this.clientId,
    required this.userId,
    int Function()? revisionProvider,
  }) : _revisionProvider = revisionProvider ?? (() => 0) {
    _previousHook = modeler.commandStack.onTransactionCommitted;
    modeler.commandStack.onTransactionCommitted = _handleTransactionCommitted;
  }

  final HeadlessErdModeler modeler;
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
  String get domain => 'erd';

  @override
  String get snapshotFormat => 'erd-json';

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
            'Relationship "${m.connectionId}" references a missing table.',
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
    final doc = modeler.document;
    if (doc == null) return;
    switch (m) {
      case DomainCustomMutation():
        if (m.action == 'schemaReplace' && m.payload['json'] is String) {
          final next = const ErdJsonCodec().decode(
            m.payload['json']! as String,
          );
          modeler.erdModeling.mutate('collab.remote', (draft) {
            draft
              ..name = next.name
              ..dialect = next.dialect
              ..modelingMode = next.modelingMode
              ..tables.clear()
              ..tables.addAll(next.tables)
              ..relationships.clear()
              ..relationships.addAll(next.relationships)
              ..notes.clear()
              ..notes.addAll(next.notes)
              ..groups.clear()
              ..groups.addAll(next.groups);
          });
        } else if (m.action == 'addColumn' && m.elementId != null) {
          modeler.erdModeling.addColumn(
            m.elementId!,
            id: m.payload['columnId'] as String?,
            name: (m.payload['name'] as String?) ?? 'col',
            dataType: (m.payload['dataType'] as String?) ?? 'VARCHAR(255)',
            isPrimaryKey: (m.payload['isPrimaryKey'] as bool?) ?? false,
            isUnique: (m.payload['isUnique'] as bool?) ?? false,
            isNullable: (m.payload['isNullable'] as bool?) ?? true,
          );
        }

      case CreateElementMutation():
        if (m.elementType == ErdSceneBuilder.tableType &&
            doc.tableById(m.elementId) == null) {
          modeler.erdModeling.createTable(
            id: m.elementId,
            name: (m.properties['name'] as String?) ?? m.elementId,
            schema: m.properties['schema'] as String?,
            x: m.x,
            y: m.y,
          );
        } else if (m.elementType == ErdSceneBuilder.noteType &&
            doc.noteById(m.elementId) == null) {
          modeler.erdModeling.createNote(
            id: m.elementId,
            text: (m.properties['text'] as String?) ?? '',
            x: m.x,
            y: m.y,
          );
        } else if (m.elementType == ErdSceneBuilder.groupType &&
            doc.groupById(m.elementId) == null) {
          modeler.erdModeling.createGroup(
            id: m.elementId,
            name: (m.properties['name'] as String?) ?? 'Group',
            x: m.x,
            y: m.y,
            width: m.width,
            height: m.height,
          );
        }

      case DeleteElementMutation():
        if (doc.tableById(m.elementId) != null) {
          modeler.erdModeling.deleteTable(m.elementId);
        } else if (doc.relationshipById(m.elementId) != null) {
          modeler.erdModeling.deleteRelationship(m.elementId);
        } else if (doc.noteById(m.elementId) != null) {
          modeler.erdModeling.deleteNote(m.elementId);
        } else if (doc.groupById(m.elementId) != null) {
          modeler.erdModeling.deleteGroup(m.elementId);
        }

      case UpdatePropertiesMutation():
        if (doc.tableById(m.elementId) != null) {
          modeler.erdModeling.updateTable(
            m.elementId,
            name: m.properties['name'] as String?,
            logicalName: m.properties['logicalName'] as String?,
            schema: m.properties['schema'] as String?,
            comment: m.properties['comment'] as String?,
            collapsed: m.properties['collapsed'] as bool?,
          );
        } else if (doc.noteById(m.elementId) != null) {
          modeler.erdModeling.updateNote(
            m.elementId,
            text: m.properties['text'] as String?,
          );
        }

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
        if (doc.relationshipById(m.connectionId) == null &&
            doc.tableById(m.sourceId) != null &&
            doc.tableById(m.targetId) != null) {
          modeler.erdModeling.createRelationship(
            id: m.connectionId,
            sourceTableId: m.sourceId,
            targetTableId: m.targetId,
          );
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
      if (cmd == 'erd.schema.mutate') {
        final after = ctx['__after'];
        final before = ctx['__before'];
        if (after is ErdSchemaDocument) {
          muts.add(
            DomainCustomMutation(
              domain: 'erd',
              action: 'schemaReplace',
              elementId:
                  (ctx['tableId'] ??
                          ctx['relationshipId'] ??
                          ctx['junctionTableId'])
                      as String?,
              payload: <String, Object?>{
                'subAction': ctx['action'],
                'json': const ErdJsonCodec().encode(after, pretty: false),
              },
            ),
          );
        }
        if (before is ErdSchemaDocument) {
          inverses.add(
            DomainCustomMutation(
              domain: 'erd',
              action: 'schemaReplace',
              payload: <String, Object?>{
                'subAction': 'undo:${ctx['action']}',
                'json': const ErdJsonCodec().encode(before, pretty: false),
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
          '${clientId}_erd_${++_seq}_${DateTime.now().microsecondsSinceEpoch}',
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
