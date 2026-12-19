import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_uml_modeler/coim_uml_modeler.dart';

/// Adapts [HeadlessUmlModeler] to [CollabDomainAdapter], preserving shared
/// semantic model edits across all 14 diagram types.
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
    _suppressOutgoing = true;
    try {
      modeler.importJson(serializedDocument);
    } finally {
      _suppressOutgoing = false;
    }
  }

  @override
  Set<String> elementIds() => modeler.model?.allIds ?? const <String>{};

  @override
  Map<String, String?> parentMap() => <String, String?>{
    for (final e in modeler.model?.elements ?? const <UmlElement>[]) e.id: e.packageId,
  };

  @override
  CollabValidationResult validateOperation(CollabOperation operation) =>
      CollabValidationResult(
        lintWarnings: modeler.validate().map((i) => '${i.ruleId}: ${i.message}').toList(),
      );

  @override
  bool applyOperation(CollabOperation operation, {required bool isRemote}) {
    _suppressOutgoing = true;
    try {
      for (final m in operation.mutations) {
        if (m is DomainCustomMutation && m.action == 'documentReplace' && m.payload['json'] is String) {
          final next = const UmlJsonCodec().decode(m.payload['json']! as String);
          modeler.umlModeling.mutate('collab.remote', (draft) {
            draft
              ..name = next.name
              ..elements.clear()
              ..elements.addAll(next.elements)
              ..relationships.clear()
              ..relationships.addAll(next.relationships)
              ..diagrams.clear()
              ..diagrams.addAll(next.diagrams);
          });
        } else if (m is DeleteElementMutation) {
          modeler.umlModeling.deleteElement(m.elementId);
        } else if (m is MoveElementMutation) {
          final el = modeler.elementRegistry.get(m.elementId);
          if (el is DiagramShape) {
            modeler.commandStack.execute('elements.move', <String, Object?>{
              'shapes': <DiagramElement>[el],
              'delta': DiagramPoint(m.dx, m.dy),
            });
          }
        }
      }
      return true;
    } catch (_) {
      return false;
    } finally {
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
    if (_suppressOutgoing || _onLocalOp == null || trigger == 'undo') return;

    final muts = <CollabMutation>[];
    final inverses = <CollabMutation>[];
    for (final act in actions) {
      final cmd = act['command'] as String? ?? '';
      final ctx = act['context'] as Map<String, Object?>? ?? const {};
      if (cmd == 'uml.model.mutate') {
        final after = ctx['__after'];
        final before = ctx['__before'];
        if (after is UmlModel) {
          muts.add(
            DomainCustomMutation(
              domain: 'uml',
              action: 'documentReplace',
              elementId: ctx['elementId'] as String?,
              payload: <String, Object?>{'json': const UmlJsonCodec().encode(after, pretty: false)},
            ),
          );
        }
        if (before is UmlModel) {
          inverses.add(
            DomainCustomMutation(
              domain: 'uml',
              action: 'documentReplace',
              elementId: ctx['elementId'] as String?,
              payload: <String, Object?>{'json': const UmlJsonCodec().encode(before, pretty: false)},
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
      ),
    );
  }

  void dispose() {
    modeler.commandStack.onTransactionCommitted = _previousHook;
    _onLocalOp = null;
  }
}
