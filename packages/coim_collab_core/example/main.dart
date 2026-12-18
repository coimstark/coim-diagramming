import 'package:coim_collab_core/coim_collab_core.dart';

void main() {
  const resolver = CollabConflictResolver();
  final op = CollabOperation(
    opId: 'op_1',
    clientId: 'client_a',
    userId: 'alice',
    documentId: 'doc_1',
    baseRevision: 0,
    timestampUtc: DateTime.utc(2026, 12, 19),
    mutations: const <CollabMutation>[
      UpdatePropertiesMutation(
        elementId: 'task_1',
        properties: <String, Object?>{'name': 'Review'},
      ),
    ],
  );
  final res = resolver.rebaseOperation(
    localOp: op,
    concurrentServerOps: const <CollabOperation>[],
    existingElementIds: const <String>{'task_1'},
    currentParentMap: const <String, String?>{'task_1': 'root'},
  );
  // ignore: avoid_print
  print('Conflict resolution status: ${res.status.name}');
}
