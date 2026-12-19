import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_workflow_modeler/coim_workflow_modeler.dart';

import 'workflow_collab_mutations.dart';

final class WorkflowCollabAdapter implements CollabDomainAdapter {
  WorkflowCollabAdapter({
    required this.modeler,
    required this.documentId,
    required this.clientId,
    required this.userId,
    int Function()? revisionProvider,
    WorkflowNodeCatalog? catalog,
    this.policy = const PortCompatibilityPolicy(),
  }) : _revisionProvider = revisionProvider ?? (() => 0),
       catalog = catalog ?? modeler.catalog {
    _previousHook = modeler.commandStack.onTransactionCommitted;
    modeler.commandStack.onTransactionCommitted = _handleTx;
  }

  final HeadlessWorkflowModeler modeler;
  final String documentId;
  final String clientId;
  final String userId;
  final WorkflowNodeCatalog catalog;
  final PortCompatibilityPolicy policy;
  final int Function() _revisionProvider;
  void Function(int, List<Map<String, Object?>>, List<DiagramElement>, String)?
  _previousHook;
  void Function(CollabOperation)? _onLocalOp;
  bool _suppress = false;
  bool _applyingRemote = false;
  int _seq = 0;

  @override
  String get domain => 'workflow';
  @override
  String get snapshotFormat => 'workflow-json';
  @override
  set onLocalOperation(void Function(CollabOperation)? cb) => _onLocalOp = cb;
  @override
  String exportSnapshot() => modeler.exportJson(pretty: false);

  @override
  void importSnapshot(String s) {
    _suppress = true;
    try {
      modeler.importJson(s);
    } finally {
      _suppress = false;
    }
  }

  @override
  Set<String> elementIds() => modeler.document?.allIds ?? const {};

  @override
  Map<String, String?> parentMap() {
    final doc = modeler.document;
    if (doc == null) return const {};
    return <String, String?>{
      for (final g in doc.groups) g.id: doc.id,
      for (final n in doc.nodes) n.id: n.groupId ?? doc.id,
      for (final e in doc.edges) e.id: doc.id,
    };
  }

  @override
  CollabValidationResult validateOperation(CollabOperation op) {
    final doc = modeler.document;
    if (doc == null) return const CollabValidationResult();
    return validateWorkflowOperation(
      operation: op,
      workingDoc: doc.copy(),
      catalog: catalog,
      policy: policy,
    );
  }

  @override
  bool applyOperation(CollabOperation operation, {required bool isRemote}) {
    final doc = modeler.document;
    if (doc == null) return false;
    final prevSuppress = _suppress;
    final prevApplying = _applyingRemote;
    _suppress = true;
    if (isRemote) _applyingRemote = true;
    try {
      for (final m in operation.mutations) {
        applyWorkflowMutation(doc, m);
      }
      // Rebuild scene directly without pushing remote operations onto the local
      // command stack.
      modeler.workflowModeling.rebuildScene();
      modeler.eventBus.fire('elements.changed', <String, Object?>{
        'elements': const <DiagramElement>[],
        'source': isRemote ? 'remote' : 'local',
      });
      modeler.eventBus.fire('commandStack.changed', <String, Object?>{
        'trigger': isRemote ? 'remote' : 'collab',
      });
      return true;
    } catch (_) {
      return false;
    } finally {
      _suppress = prevSuppress;
      _applyingRemote = prevApplying;
    }
  }

  void _handleTx(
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

      if (cmd == 'workflow.model.mutate') {
        final before = ctx['__before'];
        final after = ctx['__after'];
        if (before is WorkflowDocument && after is WorkflowDocument) {
          _diffDocuments(before, after, muts, invs);
        }
      } else if (cmd == 'elements.move') {
        final delta = ctx['delta'];
        final shapes = ctx['shapes'];
        if (delta is DiagramPoint &&
            shapes is Iterable &&
            (delta.x != 0 || delta.y != 0)) {
          for (final s in shapes.whereType<DiagramShape>()) {
            if (!movedIds.add(s.id)) continue;
            muts.add(MoveElementMutation(elementId: s.id, dx: delta.x, dy: delta.y));
            invs.add(
              MoveElementMutation(elementId: s.id, dx: -delta.x, dy: -delta.y),
            );
          }
        }
      } else if (cmd == 'shape.move' && !hasBulkMove) {
        final delta = ctx['delta'];
        final shape = ctx['shape'];
        if (delta is DiagramPoint &&
            shape is DiagramShape &&
            (delta.x != 0 || delta.y != 0) &&
            movedIds.add(shape.id)) {
          muts.add(
            MoveElementMutation(elementId: shape.id, dx: delta.x, dy: delta.y),
          );
          invs.add(
            MoveElementMutation(elementId: shape.id, dx: -delta.x, dy: -delta.y),
          );
        }
      } else if (cmd == 'shape.resize') {
        final shape = ctx['shape'];
        final newBounds = ctx['newBounds'];
        final oldBounds = ctx['oldBounds'];
        if (shape is DiagramShape && newBounds is DiagramRect) {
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
      }
    }

    if (muts.isEmpty) return;
    _onLocalOp?.call(
      CollabOperation(
        opId: '${clientId}_wf_${++_seq}_${DateTime.now().microsecondsSinceEpoch}',
        clientId: clientId,
        userId: userId,
        documentId: documentId,
        baseRevision: _revisionProvider(),
        timestampUtc: DateTime.now().toUtc(),
        mutations: muts,
        inverseMutations: invs.isEmpty ? null : invs.reversed.toList(),
      ),
    );
  }

  void _diffDocuments(
    WorkflowDocument before,
    WorkflowDocument after,
    List<CollabMutation> muts,
    List<CollabMutation> invs,
  ) {
    final beforeGroups = {for (final g in before.groups) g.id: g};
    final afterGroups = {for (final g in after.groups) g.id: g};
    final beforeNodes = {for (final n in before.nodes) n.id: n};
    final afterNodes = {for (final n in after.nodes) n.id: n};
    final beforeEdges = {for (final e in before.edges) e.id: e};
    final afterEdges = {for (final e in after.edges) e.id: e};

    // 1. Removed edges (capture before node deletions so inverse recreates cleanly).
    for (final e in before.edges) {
      if (!afterEdges.containsKey(e.id)) {
        muts.add(DeleteElementMutation(elementId: e.id));
        invs.add(_edgeCreateMutation(after.id, e));
      }
    }

    // 2. Removed nodes.
    for (final n in before.nodes) {
      if (!afterNodes.containsKey(n.id)) {
        muts.add(DeleteElementMutation(elementId: n.id));
        invs.add(_nodeCreateMutation(before.id, n));
      }
    }

    // 3. Removed groups.
    for (final g in before.groups) {
      if (!afterGroups.containsKey(g.id)) {
        muts.add(DeleteElementMutation(elementId: g.id));
        invs.add(_groupCreateMutation(before.id, g));
      }
    }

    // 4. Added groups.
    for (final g in after.groups) {
      if (!beforeGroups.containsKey(g.id)) {
        muts.add(_groupCreateMutation(after.id, g));
        invs.add(DeleteElementMutation(elementId: g.id));
      }
    }

    // 5. Added nodes.
    for (final n in after.nodes) {
      if (!beforeNodes.containsKey(n.id)) {
        muts.add(_nodeCreateMutation(after.id, n));
        invs.add(DeleteElementMutation(elementId: n.id));
      }
    }

    // 6. Added edges.
    for (final e in after.edges) {
      if (!beforeEdges.containsKey(e.id)) {
        muts.add(_edgeCreateMutation(after.id, e));
        invs.add(DeleteElementMutation(elementId: e.id));
      }
    }

    // 7. Modified groups.
    for (final g in after.groups) {
      final prev = beforeGroups[g.id];
      if (prev == null) continue;
      if (prev.name != g.name) {
        muts.add(
          UpdatePropertiesMutation(
            elementId: g.id,
            properties: {'name': g.name},
            previousProperties: {'name': prev.name},
          ),
        );
        invs.add(
          UpdatePropertiesMutation(
            elementId: g.id,
            properties: {'name': prev.name},
            previousProperties: {'name': g.name},
          ),
        );
      }
      _emitBoundsDiff(
        id: g.id,
        bx: prev.x,
        by: prev.y,
        bw: prev.width,
        bh: prev.height,
        ax: g.x,
        ay: g.y,
        aw: g.width,
        ah: g.height,
        muts: muts,
        invs: invs,
      );
    }

    // 8. Modified nodes.
    for (final n in after.nodes) {
      final prev = beforeNodes[n.id];
      if (prev == null) continue;
      final patch = <String, Object?>{};
      final prevPatch = <String, Object?>{};
      if (prev.title != n.title) {
        patch['title'] = n.title;
        prevPatch['title'] = prev.title;
      }
      if (prev.groupId != n.groupId) {
        patch['groupId'] = n.groupId;
        prevPatch['groupId'] = prev.groupId;
      }
      if (prev.definitionId != n.definitionId) {
        patch['definitionId'] = n.definitionId;
        prevPatch['definitionId'] = prev.definitionId;
      }
      final propKeys = <String>{...prev.properties.keys, ...n.properties.keys};
      final changedProps = <String, Object?>{};
      final prevProps = <String, Object?>{};
      for (final k in propKeys) {
        final pv = prev.properties[k];
        final nv = n.properties[k];
        if (pv != nv) {
          changedProps[k] = nv;
          prevProps[k] = pv;
        }
      }
      if (changedProps.isNotEmpty) {
        patch['properties'] = changedProps;
        prevPatch['properties'] = prevProps;
      }
      if (patch.isNotEmpty) {
        muts.add(
          UpdatePropertiesMutation(
            elementId: n.id,
            properties: patch,
            previousProperties: prevPatch,
          ),
        );
        invs.add(
          UpdatePropertiesMutation(
            elementId: n.id,
            properties: prevPatch,
            previousProperties: patch,
          ),
        );
      }
      _emitBoundsDiff(
        id: n.id,
        bx: prev.x,
        by: prev.y,
        bw: prev.width,
        bh: prev.height,
        ax: n.x,
        ay: n.y,
        aw: n.width,
        ah: n.height,
        muts: muts,
        invs: invs,
      );
    }

    // 9. Modified edges.
    for (final e in after.edges) {
      final prev = beforeEdges[e.id];
      if (prev == null) continue;
      final patch = <String, Object?>{};
      final prevPatch = <String, Object?>{};
      if (prev.label != e.label) {
        patch['label'] = e.label;
        prevPatch['label'] = prev.label;
      }
      if (prev.condition != e.condition) {
        patch['condition'] = e.condition;
        prevPatch['condition'] = prev.condition;
      }
      if (patch.isNotEmpty) {
        muts.add(
          UpdatePropertiesMutation(
            elementId: e.id,
            properties: patch,
            previousProperties: prevPatch,
          ),
        );
        invs.add(
          UpdatePropertiesMutation(
            elementId: e.id,
            properties: prevPatch,
            previousProperties: patch,
          ),
        );
      }
    }

    // 10. Document metadata & variables.
    final prevVarsJson = before.variables.map((v) => v.toJson()).toList();
    final nextVarsJson = after.variables.map((v) => v.toJson()).toList();
    final varsChanged =
        const WorkflowJsonCodec().encode(
          WorkflowDocument(id: '_', variables: before.variables),
          pretty: false,
        ) !=
        const WorkflowJsonCodec().encode(
          WorkflowDocument(id: '_', variables: after.variables),
          pretty: false,
        );
    if (before.name != after.name ||
        before.allowLoops != after.allowLoops ||
        varsChanged) {
      muts.add(
        DomainCustomMutation(
          domain: 'workflow',
          action: 'variablesUpdate',
          payload: {
            'name': after.name,
            'allowLoops': after.allowLoops,
            'variables': nextVarsJson,
          },
        ),
      );
      invs.add(
        DomainCustomMutation(
          domain: 'workflow',
          action: 'variablesUpdate',
          payload: {
            'name': before.name,
            'allowLoops': before.allowLoops,
            'variables': prevVarsJson,
          },
        ),
      );
    }
  }

  static void _emitBoundsDiff({
    required String id,
    required double bx,
    required double by,
    required double bw,
    required double bh,
    required double ax,
    required double ay,
    required double aw,
    required double ah,
    required List<CollabMutation> muts,
    required List<CollabMutation> invs,
  }) {
    final sizeChanged = bw != aw || bh != ah;
    final posChanged = bx != ax || by != ay;
    if (sizeChanged) {
      final prev = CollabRect(bx, by, bw, bh);
      final next = CollabRect(ax, ay, aw, ah);
      muts.add(
        ResizeElementMutation(
          elementId: id,
          bounds: next,
          previousBounds: prev,
        ),
      );
      invs.add(
        ResizeElementMutation(
          elementId: id,
          bounds: prev,
          previousBounds: next,
        ),
      );
    } else if (posChanged) {
      muts.add(MoveElementMutation(elementId: id, dx: ax - bx, dy: ay - by));
      invs.add(MoveElementMutation(elementId: id, dx: bx - ax, dy: by - ay));
    }
  }

  static CreateElementMutation _nodeCreateMutation(
    String docId,
    WorkflowNode n,
  ) => CreateElementMutation(
    elementId: n.id,
    elementType: n.definitionId,
    parentId: n.groupId ?? docId,
    x: n.x,
    y: n.y,
    width: n.width,
    height: n.height,
    properties: {
      'title': n.title,
      'definitionId': n.definitionId,
      if (n.groupId != null) 'groupId': n.groupId,
      if (n.properties.isNotEmpty)
        'properties': Map<String, Object?>.of(n.properties),
    },
  );

  static CreateElementMutation _groupCreateMutation(
    String docId,
    WorkflowGroup g,
  ) => CreateElementMutation(
    elementId: g.id,
    elementType: 'wf:Group',
    parentId: docId,
    x: g.x,
    y: g.y,
    width: g.width,
    height: g.height,
    properties: {'name': g.name},
  );

  static CreateConnectionMutation _edgeCreateMutation(
    String docId,
    WorkflowEdge e,
  ) => CreateConnectionMutation(
    connectionId: e.id,
    connectionType: 'wf:Edge',
    sourceId: e.sourceNodeId,
    targetId: e.targetNodeId,
    parentId: docId,
    properties: {
      'sourcePortId': e.sourcePortId,
      'targetPortId': e.targetPortId,
      if (e.label.isNotEmpty) 'label': e.label,
      if (e.condition != null) 'condition': e.condition,
    },
  );

  void dispose() {
    modeler.commandStack.onTransactionCommitted = _previousHook;
    _onLocalOp = null;
  }
}
