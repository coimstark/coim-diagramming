import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

/// Adapts [HeadlessBpmnModeler] to [CollabDomainAdapter], translating local
/// `CommandStack` transactions into serializable [CollabOperation]s and
/// applying remote operations atomically without losing BPMN semantic or DI
/// integrity.
final class BpmnCollabAdapter implements CollabDomainAdapter {
  BpmnCollabAdapter({
    required this.modeler,
    required this.documentId,
    required this.clientId,
    required this.userId,
    BpmnLinter? linter,
    int Function()? revisionProvider,
  }) : _linter = linter ?? BpmnLinter(),
       _revisionProvider = revisionProvider ?? (() => 0) {
    _previousHook = modeler.commandStack.onTransactionCommitted;
    modeler.commandStack.onTransactionCommitted = _handleTransactionCommitted;
  }

  final HeadlessBpmnModeler modeler;
  final String documentId;
  final String clientId;
  final String userId;
  final BpmnLinter _linter;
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
  String get domain => 'bpmn';

  @override
  String get snapshotFormat => 'bpmn-xml';

  @override
  set onLocalOperation(void Function(CollabOperation operation)? callback) {
    _onLocalOp = callback;
  }

  @override
  String exportSnapshot() => modeler.saveXmlSync(format: false).xml;

  @override
  void importSnapshot(String serializedDocument) {
    _suppressOutgoing = true;
    try {
      modeler.importXmlSync(serializedDocument);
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
    final structuralErrors = <String>[];
    final ids = elementIds();
    final parents = parentMap();

    for (final m in operation.mutations) {
      switch (m) {
        case CreateConnectionMutation():
          if (!ids.contains(m.sourceId)) {
            structuralErrors.add('Missing connection source "${m.sourceId}".');
          }
          if (!ids.contains(m.targetId)) {
            structuralErrors.add('Missing connection target "${m.targetId}".');
          }
        case ReconnectConnectionMutation():
          if (!ids.contains(m.newSourceId) || !ids.contains(m.newTargetId)) {
            structuralErrors.add(
              'Reconnect "${m.connectionId}" targets a missing endpoint.',
            );
          }
        case ReparentElementMutation():
          if (m.elementId == m.newParentId ||
              _createsCycle(m.elementId, m.newParentId, parents)) {
            structuralErrors.add(
              'Reparenting "${m.elementId}" into "${m.newParentId}" creates a cycle.',
            );
          }
        case CreateElementMutation():
          if (m.parentId.isNotEmpty && !ids.contains(m.parentId)) {
            structuralErrors.add(
              'Parent container "${m.parentId}" does not exist for "${m.elementId}".',
            );
          }
        default:
          break;
      }
    }

    final lintWarnings = <String>[];
    final defs = modeler.definitions;
    if (defs != null) {
      final result = _linter.lint(defs);
      for (final issue in result.issues) {
        lintWarnings.add('${issue.ruleId}: ${issue.message}');
      }
    }
    return CollabValidationResult(
      structuralErrors: structuralErrors,
      lintWarnings: lintWarnings,
    );
  }

  @override
  bool applyOperation(CollabOperation operation, {required bool isRemote}) {
    _suppressOutgoing = true;
    try {
      modeler.commandStack.runTransaction(() {
        for (final m in operation.mutations) {
          _applyMutation(m);
        }
      });
      return true;
    } catch (_) {
      return false;
    } finally {
      _suppressOutgoing = false;
    }
  }

  void _applyMutation(CollabMutation m) {
    final reg = modeler.elementRegistry;
    final modeling = modeler.modeling;
    final factory = modeler.elementFactory;
    final root = modeler.canvas.rootElement;
    if (root == null) return;

    switch (m) {
      case CreateElementMutation():
        if (reg.contains(m.elementId)) return;
        final parent = reg.get(m.parentId);
        final targetParent = parent is DiagramContainer
            ? parent as DiagramContainer
            : root;
        final bo = modeler.bpmnFactory.create<ModdleElement>(
          m.elementType,
          <String, Object?>{'id': m.elementId},
        );
        if (m.properties.isNotEmpty) {
          for (final entry in m.properties.entries) {
            if (entry.key == 'documentation' && entry.value is String) {
              bo.set('documentation', <ModdleElement>[
                modeler.bpmnFactory.create<ModdleElement>(
                  'bpmn:Documentation',
                  <String, Object?>{'text': entry.value},
                ),
              ]);
            } else {
              bo.set(entry.key, entry.value);
            }
          }
        }
        final shape = factory.createBpmnShape(
          businessObject: bo,
          id: m.elementId,
          width: m.width,
          height: m.height,
        );
        final host = m.hostId != null ? reg.get(m.hostId!) : null;
        modeling.createShape(
          shape,
          DiagramPoint(m.x + m.width / 2, m.y + m.height / 2),
          targetParent,
          host: host is DiagramShape ? host : null,
          hints: host is DiagramShape
              ? <String, Object?>{'attachSupport': true, 'target': host}
              : null,
        );

      case DeleteElementMutation():
        final el = reg.get(m.elementId);
        if (el is DiagramShape) {
          modeling.removeElements(<DiagramElement>[el]);
        } else if (el is DiagramConnection) {
          modeling.removeElements(<DiagramElement>[el]);
        }

      case UpdatePropertiesMutation():
        final el = reg.get(m.elementId);
        if (el != null) {
          final converted = Map<String, Object?>.of(m.properties);
          if (converted['documentation'] is String) {
            final docText = converted['documentation']! as String;
            converted['documentation'] = <ModdleElement>[
              modeler.bpmnFactory.create<ModdleElement>(
                'bpmn:Documentation',
                <String, Object?>{'text': docText},
              ),
            ];
          }
          modeling.updateProperties(el, converted);
        }

      case MoveElementMutation():
        final el = reg.get(m.elementId);
        if (el is DiagramShape) {
          final newParent = m.newParentId != null
              ? reg.get(m.newParentId!)
              : null;
          modeling.moveElements(
            <DiagramElement>[el],
            DiagramPoint(m.dx, m.dy),
            newParent: newParent is DiagramContainer
                ? newParent as DiagramContainer
                : null,
          );
        }

      case ResizeElementMutation():
        final el = reg.get(m.elementId);
        if (el is DiagramShape) {
          modeling.resizeShape(
            el,
            DiagramRect(
              m.bounds.x,
              m.bounds.y,
              m.bounds.width,
              m.bounds.height,
            ),
          );
        }

      case ReparentElementMutation():
        final el = reg.get(m.elementId);
        final parent = reg.get(m.newParentId);
        if (el is DiagramShape && parent is DiagramContainer) {
          modeling.moveElements(
            <DiagramElement>[el],
            DiagramPoint.zero,
            newParent: parent as DiagramContainer,
          );
        }

      case UpdateIdMutation():
        final el = reg.get(m.oldId);
        if (el != null && !reg.contains(m.newId)) {
          modeling.updateProperties(el, <String, Object?>{'id': m.newId});
        }

      case CreateConnectionMutation():
        if (reg.contains(m.connectionId)) return;
        final src = reg.get(m.sourceId);
        final tgt = reg.get(m.targetId);
        if (src == null || tgt == null) return;
        final parent = reg.get(m.parentId);
        final bo = modeler.bpmnFactory.create<ModdleElement>(
          m.connectionType,
          <String, Object?>{'id': m.connectionId},
        );
        if (m.properties.isNotEmpty) {
          for (final e in m.properties.entries) {
            bo.set(e.key, e.value);
          }
        }
        final conn = factory.createBpmnConnection(
          businessObject: bo,
          id: m.connectionId,
          waypoints: m.waypoints.isNotEmpty
              ? m.waypoints.map((p) => DiagramPoint(p.x, p.y)).toList()
              : null,
        );
        modeling.createConnection(
          src,
          tgt,
          conn,
          parent is DiagramContainer ? parent as DiagramContainer : root,
        );

      case ReconnectConnectionMutation():
        final conn = reg.get(m.connectionId);
        final src = reg.get(m.newSourceId);
        final tgt = reg.get(m.newTargetId);
        if (conn is DiagramConnection && src != null && tgt != null) {
          modeling.reconnect(
            conn,
            src,
            tgt,
            dockingOrWaypoints: m.waypoints.isNotEmpty
                ? m.waypoints.map((p) => DiagramPoint(p.x, p.y)).toList()
                : conn.waypoints,
          );
        }

      case UpdateWaypointsMutation():
        final conn = reg.get(m.connectionId);
        if (conn is DiagramConnection) {
          modeling.updateWaypoints(
            conn,
            m.waypoints.map((p) => DiagramPoint(p.x, p.y)).toList(),
          );
        }

      case ReplaceElementMutation():
        final el = reg.get(m.elementId);
        if (el is DiagramShape && modeling.bpmnReplace != null) {
          modeling.bpmnReplace!.replaceElement(
            el,
            BpmnReplaceTarget(type: m.newElementType),
          );
        }

      case ApplyTemplateMutation():
        final el = reg.get(m.elementId);
        if (el != null && m.boundProperties.isNotEmpty) {
          modeling.updateProperties(el, m.boundProperties);
        }

      case DomainCustomMutation():
        final el = m.elementId != null ? reg.get(m.elementId!) : null;
        if (m.action == 'setColor' && el != null) {
          modeling.setColor(
            <DiagramElement>[el],
            fill: m.payload['fill'] as String?,
            stroke: m.payload['stroke'] as String?,
          );
        }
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
    if (trigger == 'undo') {
      return; // selective undo handled by CollabSessionController
    }

    final hasBulkMove = actions.any((a) => a['command'] == 'elements.move');
    final muts = <CollabMutation>[];
    final inverses = <CollabMutation>[];
    for (final act in actions) {
      final cmd = act['command'] as String? ?? '';
      if (hasBulkMove && cmd == 'shape.move') continue;
      final ctx = act['context'] as Map<String, Object?>? ?? const {};
      _translateCommand(cmd, ctx, muts, inverses);
    }
    if (muts.isEmpty) return;

    final op = CollabOperation(
      opId:
          '${clientId}_bpmn_${++_seq}_${DateTime.now().microsecondsSinceEpoch}',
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

  void _translateCommand(
    String cmd,
    Map<String, Object?> ctx,
    List<CollabMutation> out,
    List<CollabMutation> inv,
  ) {
    switch (cmd) {
      case 'shape.create':
        final shape = ctx['shape'];
        final parent = ctx['parent'];
        if (shape is DiagramShape && parent is DiagramElement) {
          final props = <String, Object?>{};
          final bo = shape.businessObject;
          if (bo is ModdleElement) {
            final name = bo.get('name');
            if (name is String && name.isNotEmpty) props['name'] = name;
          }
          out.add(
            CreateElementMutation(
              elementId: shape.id,
              elementType: shape.type,
              parentId: parent.id,
              x: shape.x,
              y: shape.y,
              width: shape.width,
              height: shape.height,
              properties: props,
              hostId: shape.host?.id,
            ),
          );
          inv.add(DeleteElementMutation(elementId: shape.id));
        }

      case 'shape.delete':
      case 'connection.delete':
        final el = ctx['shape'] ?? ctx['connection'] ?? ctx['element'];
        if (el is DiagramElement) {
          out.add(DeleteElementMutation(elementId: el.id));
        }

      case 'element.updateProperties':
        final el = ctx['element'];
        final props = ctx['properties'];
        final oldProps = ctx['oldProperties'];
        if (el is DiagramElement && props is Map) {
          final map = props.map((k, v) => MapEntry('$k', v));
          if (map.length == 1 && map.containsKey('id') && map['id'] is String) {
            final prevId = (oldProps is Map ? oldProps['id'] : null) as String?;
            if (prevId != null && prevId != map['id']) {
              out.add(
                UpdateIdMutation(oldId: prevId, newId: map['id']! as String),
              );
              inv.add(
                UpdateIdMutation(oldId: map['id']! as String, newId: prevId),
              );
              return;
            }
          }
          final cleanProps = <String, Object?>{};
          final cleanPrev = <String, Object?>{};
          for (final e in map.entries) {
            if (e.value == null ||
                e.value is String ||
                e.value is num ||
                e.value is bool) {
              cleanProps[e.key] = e.value;
              if (oldProps is Map && oldProps.containsKey(e.key)) {
                final ov = oldProps[e.key];
                if (ov == null || ov is String || ov is num || ov is bool) {
                  cleanPrev[e.key] = ov;
                }
              }
            }
          }
          if (cleanProps.isNotEmpty) {
            out.add(
              UpdatePropertiesMutation(
                elementId: el.id,
                properties: cleanProps,
                previousProperties: cleanPrev,
              ),
            );
            if (cleanPrev.isNotEmpty) {
              inv.add(
                UpdatePropertiesMutation(
                  elementId: el.id,
                  properties: cleanPrev,
                  previousProperties: cleanProps,
                ),
              );
            }
          }
        }

      case 'element.updateLabel':
        final el = ctx['element'];
        final next = ctx['newLabel'];
        final old = ctx['oldLabel'];
        if (el is DiagramElement && (next is String || next == null)) {
          out.add(
            UpdatePropertiesMutation(
              elementId: el.id,
              properties: <String, Object?>{'name': next},
              previousProperties: <String, Object?>{'name': old},
            ),
          );
          inv.add(
            UpdatePropertiesMutation(
              elementId: el.id,
              properties: <String, Object?>{'name': old},
            ),
          );
        }

      case 'elements.move':
      case 'shape.move':
        final delta = ctx['delta'];
        final newParent = ctx['newParent'];
        final shape = ctx['shape'];
        final shapes = ctx['shapes'];
        if (delta is DiagramPoint) {
          final targets = shape is DiagramShape
              ? <DiagramShape>[shape]
              : (shapes is Iterable
                    ? shapes.whereType<DiagramShape>().toList()
                    : const <DiagramShape>[]);
          for (final s in targets) {
            out.add(
              MoveElementMutation(
                elementId: s.id,
                dx: delta.x,
                dy: delta.y,
                newParentId: newParent is DiagramElement ? newParent.id : null,
              ),
            );
            inv.add(
              MoveElementMutation(elementId: s.id, dx: -delta.x, dy: -delta.y),
            );
          }
        }

      case 'shape.resize':
        final shape = ctx['shape'];
        final nb = ctx['newBounds'];
        final ob = ctx['oldBounds'];
        if (shape is DiagramShape && nb is DiagramRect) {
          out.add(
            ResizeElementMutation(
              elementId: shape.id,
              bounds: CollabRect(nb.x, nb.y, nb.width, nb.height),
              previousBounds: ob is DiagramRect
                  ? CollabRect(ob.x, ob.y, ob.width, ob.height)
                  : null,
            ),
          );
          if (ob is DiagramRect) {
            inv.add(
              ResizeElementMutation(
                elementId: shape.id,
                bounds: CollabRect(ob.x, ob.y, ob.width, ob.height),
              ),
            );
          }
        }

      case 'connection.create':
        final conn = ctx['connection'];
        final src = ctx['source'];
        final tgt = ctx['target'];
        final parent = ctx['parent'];
        if (conn is DiagramConnection &&
            src is DiagramElement &&
            tgt is DiagramElement) {
          out.add(
            CreateConnectionMutation(
              connectionId: conn.id,
              connectionType: conn.type,
              sourceId: src.id,
              targetId: tgt.id,
              parentId: parent is DiagramElement
                  ? parent.id
                  : (conn.parent is DiagramElement
                        ? (conn.parent! as DiagramElement).id
                        : ''),
              waypoints: conn.waypoints
                  .map((p) => CollabPoint(p.x, p.y))
                  .toList(growable: false),
            ),
          );
          inv.add(DeleteElementMutation(elementId: conn.id));
        }

      case 'connection.reconnect':
        final conn = ctx['connection'];
        final ns = ctx['newSource'];
        final nt = ctx['newTarget'];
        if (conn is DiagramConnection &&
            ns is DiagramElement &&
            nt is DiagramElement) {
          out.add(
            ReconnectConnectionMutation(
              connectionId: conn.id,
              newSourceId: ns.id,
              newTargetId: nt.id,
              waypoints: conn.waypoints
                  .map((p) => CollabPoint(p.x, p.y))
                  .toList(growable: false),
            ),
          );
        }

      case 'connection.updateWaypoints':
        final conn = ctx['connection'];
        final nw = ctx['newWaypoints'];
        if (conn is DiagramConnection && nw is List<DiagramPoint>) {
          out.add(
            UpdateWaypointsMutation(
              connectionId: conn.id,
              waypoints: nw
                  .map((p) => CollabPoint(p.x, p.y))
                  .toList(growable: false),
            ),
          );
        }
    }
  }

  bool _createsCycle(
    String id,
    String candidateParent,
    Map<String, String?> parents,
  ) {
    String? cur = candidateParent;
    final seen = <String>{id};
    while (cur != null) {
      if (!seen.add(cur)) return true;
      cur = parents[cur];
    }
    return false;
  }

  void dispose() {
    modeler.commandStack.onTransactionCommitted = _previousHook;
    _onLocalOp = null;
  }
}
