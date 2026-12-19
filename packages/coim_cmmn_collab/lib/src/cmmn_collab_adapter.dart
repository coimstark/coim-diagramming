import 'package:coim_cmmn_modeler/coim_cmmn_modeler.dart';
import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

/// Adapts [HeadlessCmmnModeler] to [CollabDomainAdapter], preserving stage
/// containment, sentries, criteria, and selective per-user undo.
final class CmmnCollabAdapter implements CollabDomainAdapter {
  CmmnCollabAdapter({
    required this.modeler,
    required this.documentId,
    required this.clientId,
    required this.userId,
    int Function()? revisionProvider,
  }) : _revisionProvider = revisionProvider ?? (() => 0) {
    _previousHook = modeler.commandStack.onTransactionCommitted;
    modeler.commandStack.onTransactionCommitted = _handleTransactionCommitted;
  }

  final HeadlessCmmnModeler modeler;
  final String documentId;
  final String clientId;
  final String userId;
  final int Function() _revisionProvider;

  void Function(int, List<Map<String, Object?>>, List<DiagramElement>, String)? _previousHook;
  void Function(CollabOperation operation)? _onLocalOp;
  bool _suppressOutgoing = false;
  int _seq = 0;

  @override
  String get domain => 'cmmn';

  @override
  String get snapshotFormat => 'cmmn-json';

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
  Set<String> elementIds() => modeler.elementRegistry.getAll().map((e) => e.id).toSet();

  @override
  Map<String, String?> parentMap() => <String, String?>{
    for (final p in modeler.definitions?.primaryCase.casePlanModel.planItems ?? const <CmmnPlanItem>[])
      p.id: p.parentStageId,
  };

  @override
  CollabValidationResult validateOperation(CollabOperation operation) {
    final errors = <String>[];
    final ids = elementIds();
    for (final m in operation.mutations) {
      if (m is CreateConnectionMutation &&
          (!ids.contains(m.sourceId) || !ids.contains(m.targetId))) {
        errors.add('CMMN connection "${m.connectionId}" references a missing element.');
      }
    }
    return CollabValidationResult(
      structuralErrors: errors,
      lintWarnings: modeler.validate().map((i) => '${i.ruleId}: ${i.message}').toList(),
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
          final next = const CmmnJsonCodec().decode(m.payload['json']! as String);
          modeler.cmmnModeling.mutate('collab.remote', (draft) {
            draft
              ..name = next.name
              ..cases.clear()
              ..cases.addAll(next.cases)
              ..extensionAttributes.clear()
              ..extensionAttributes.addAll(next.extensionAttributes)
              ..preservedUnknownXml.clear()
              ..preservedUnknownXml.addAll(next.preservedUnknownXml);
          });
        }
      case DeleteElementMutation():
        modeler.cmmnModeling.deleteElement(m.elementId);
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
            'newBounds': DiagramRect(m.bounds.x, m.bounds.y, m.bounds.width, m.bounds.height),
          });
        }
      default:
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
    if (_suppressOutgoing || _onLocalOp == null || trigger == 'undo') return;

    final hasBulkMove = actions.any((a) => a['command'] == 'elements.move');
    final muts = <CollabMutation>[];
    final inverses = <CollabMutation>[];
    for (final act in actions) {
      final cmd = act['command'] as String? ?? '';
      if (hasBulkMove && cmd == 'shape.move') continue;
      final ctx = act['context'] as Map<String, Object?>? ?? const {};
      if (cmd == 'cmmn.model.mutate') {
        final after = ctx['__after'];
        final before = ctx['__before'];
        if (after is CmmnDefinitions) {
          muts.add(
            DomainCustomMutation(
              domain: 'cmmn',
              action: 'documentReplace',
              elementId: ctx['elementId'] as String?,
              payload: <String, Object?>{
                'subAction': ctx['action'],
                'json': const CmmnJsonCodec().encode(after, pretty: false),
              },
            ),
          );
        }
        if (before is CmmnDefinitions) {
          inverses.add(
            DomainCustomMutation(
              domain: 'cmmn',
              action: 'documentReplace',
              elementId: ctx['elementId'] as String?,
              payload: <String, Object?>{
                'subAction': 'undo:${ctx['action']}',
                'json': const CmmnJsonCodec().encode(before, pretty: false),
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
              : (shapes is Iterable ? shapes.whereType<DiagramShape>().toList() : const <DiagramShape>[]);
          for (final s in targets) {
            muts.add(MoveElementMutation(elementId: s.id, dx: delta.x, dy: delta.y));
            inverses.add(MoveElementMutation(elementId: s.id, dx: -delta.x, dy: -delta.y));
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

    _onLocalOp?.call(
      CollabOperation(
        opId: '${clientId}_cmmn_${++_seq}_${DateTime.now().microsecondsSinceEpoch}',
        clientId: clientId,
        userId: userId,
        documentId: documentId,
        baseRevision: _revisionProvider(),
        timestampUtc: DateTime.now().toUtc(),
        mutations: muts,
        inverseMutations: inverses.isEmpty ? null : inverses,
        metadata: <String, Object?>{'txId': txId, 'trigger': trigger},
      ),
    );
  }

  void dispose() {
    modeler.commandStack.onTransactionCommitted = _previousHook;
    _onLocalOp = null;
  }
}
