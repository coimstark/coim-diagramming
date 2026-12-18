import 'dart:math' as math;

import 'package:coim_bpmn_collab/coim_bpmn_collab.dart';
import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:test/test.dart';

void main() {
  test('two live BPMN editors and read-only viewer converge over loopback CollabServer', () async {
    final server = CollabServer(
      authProvider: StaticTokenAuthProvider(
        tokens: const <String, CollabAuthPrincipal>{
          'tok-a': CollabAuthPrincipal(
            userId: 'alice',
            displayName: 'Alice',
            defaultRole: CollabRole.owner,
          ),
          'tok-b': CollabAuthPrincipal(
            userId: 'bob',
            displayName: 'Bob',
            defaultRole: CollabRole.editor,
          ),
          'tok-v': CollabAuthPrincipal(
            userId: 'carol',
            displayName: 'Carol Viewer',
            defaultRole: CollabRole.viewer,
          ),
        },
      ),
      validators: const <String, CollabServerDomainValidator>{
        'bpmn': BpmnCollabServerValidator(),
      },
    );
    await server.start(port: 0);

    final mA = HeadlessBpmnModeler()..createDiagram();
    final mB = HeadlessBpmnModeler()..createDiagram();
    final viewer = HeadlessBpmnViewer();
    final aA = BpmnCollabAdapter(
      modeler: mA,
      documentId: 'proc_1',
      clientId: 'c_a',
      userId: 'alice',
    );
    final aB = BpmnCollabAdapter(
      modeler: mB,
      documentId: 'proc_1',
      clientId: 'c_b',
      userId: 'bob',
    );
    final tA = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-a');
    final tB = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-b');
    final tV = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-v');
    final sA = CollabSessionController(
      documentId: 'proc_1',
      domain: 'bpmn',
      clientId: 'c_a',
      userId: 'alice',
      displayName: 'Alice',
      transport: tA,
      adapter: aA,
    );
    final sB = CollabSessionController(
      documentId: 'proc_1',
      domain: 'bpmn',
      clientId: 'c_b',
      userId: 'bob',
      displayName: 'Bob',
      transport: tB,
      adapter: aB,
    );
    final sV = CollabSessionController(
      documentId: 'proc_1',
      domain: 'bpmn',
      clientId: 'c_v',
      userId: 'carol',
      displayName: 'Carol Viewer',
      transport: tV,
    );
    final viewerBridge = CollabReadOnlyBridge(
      session: sV,
      onSnapshot: (snap) => viewer.importXmlSync(snap.serializedDocument),
    );

    await sA.connect();
    await sB.connect();
    await sV.connect();

    // Alice renames StartEvent_1 and creates Task_Review with explicit BO ID.
    final startA = mA.elementRegistry.get('StartEvent_1')!;
    mA.modeling.updateProperties(startA, <String, Object?>{
      'name': 'Submitted',
    });
    final taskBo = mA.bpmnFactory.create<ModdleElement>(
      'bpmn:UserTask',
      <String, Object?>{'id': 'Task_Review'},
    );
    final taskShape = mA.elementFactory.createBpmnShape(
      businessObject: taskBo,
      id: 'Task_Review',
      width: 100,
      height: 80,
    );
    mA.modeling.createShape(
      taskShape,
      const DiagramPoint(360, 120),
      mA.canvas.rootElement!,
    );

    await Future<void>.delayed(const Duration(milliseconds: 140));
    expect(mB.elementRegistry.contains('Task_Review'), isTrue);
    expect(viewer.elementRegistry.contains('Task_Review'), isTrue);
    expect(
      (mB.elementRegistry.get('StartEvent_1')!.businessObject as dynamic).get(
        'name',
      ),
      'Submitted',
    );

    // Bob edits Task_Review name and moves it once -> Alice & Viewer receive it cleanly.
    final taskB = mB.elementRegistry.get('Task_Review')! as DiagramShape;
    final origX = taskB.x;
    mB.modeling.updateProperties(taskB, <String, Object?>{
      'name': 'Approve Claim',
    });
    mB.modeling.moveElements(<DiagramElement>[
      taskB,
    ], const DiagramPoint(50, 20));
    await Future<void>.delayed(const Duration(milliseconds: 140));
    final taskA = mA.elementRegistry.get('Task_Review')! as DiagramShape;
    expect((taskA.businessObject as dynamic).get('name'), 'Approve Claim');
    expect(taskA.x, origX + 50); // single delta, not double-applied

    // Both export valid BPMN XML and re-import cleanly with matching IDs.
    final recheckA = HeadlessBpmnModeler()..importXmlSync(mA.saveXmlSync().xml);
    final recheckB = HeadlessBpmnModeler()..importXmlSync(mB.saveXmlSync().xml);
    expect(
      recheckA.elementRegistry.getAll().map((e) => e.id).toSet(),
      recheckB.elementRegistry.getAll().map((e) => e.id).toSet(),
    );

    recheckA.dispose();
    recheckB.dispose();
    viewerBridge.dispose();
    sV.dispose();
    sA.dispose();
    sB.dispose();
    aA.dispose();
    aB.dispose();
    await tV.dispose();
    await tA.dispose();
    await tB.dispose();
    viewer.dispose();
    mA.dispose();
    mB.dispose();
    await server.stop();
  });

  test(
    '3-client seeded concurrent BPMN property edits converge identically',
    () {
      const resolver = CollabConflictResolver();
      final rng = math.Random(1337);
      final keys = <String>['name', 'isForCompensation', 'documentation'];
      final ops = <CollabOperation>[];
      for (var i = 0; i < 30; i++) {
        final client = 'c_${i % 3}';
        final key = keys[rng.nextInt(keys.length)];
        final Object value = key == 'isForCompensation' ? i.isEven : 'v_$i';
        ops.add(
          CollabOperation(
            opId: 'op_$i',
            clientId: client,
            userId: 'u_${i % 3}',
            documentId: 'proc_conv',
            baseRevision: 0,
            serverRevision: i + 1,
            timestampUtc: DateTime.utc(2026, 12, 19, 0, 0, i),
            mutations: <CollabMutation>[
              UpdatePropertiesMutation(
                elementId: 'StartEvent_1',
                properties: <String, Object?>{key: value},
              ),
            ],
          ),
        );
      }

      final modelers = List<HeadlessBpmnModeler>.generate(
        3,
        (_) => HeadlessBpmnModeler()..createDiagram(),
      );
      final adapters = List<BpmnCollabAdapter>.generate(
        3,
        (i) => BpmnCollabAdapter(
          modeler: modelers[i],
          documentId: 'proc_conv',
          clientId: 'c_$i',
          userId: 'u_$i',
        ),
      );
      for (final op in ops) {
        for (final adapter in adapters) {
          adapter.applyOperation(op, isRemote: true);
        }
      }

      final pending = CollabOperation(
        opId: 'late_local',
        clientId: 'c_0',
        userId: 'u_0',
        documentId: 'proc_conv',
        baseRevision: 0,
        timestampUtc: DateTime.utc(2026, 12, 19, 0, 1, 0),
        mutations: const <CollabMutation>[
          UpdatePropertiesMutation(
            elementId: 'StartEvent_1',
            properties: <String, Object?>{
              'name': 'Stale',
              'customProp': 'KeepMe',
            },
          ),
        ],
      );
      final rebased = resolver.rebaseOperation(
        localOp: pending,
        concurrentServerOps: ops,
        existingElementIds: adapters.first.elementIds(),
        currentParentMap: adapters.first.parentMap(),
        targetRevision: ops.length,
      );
      expect(rebased.hasConflicts, isTrue);
      expect(rebased.status, CollabResolutionStatus.merged);
      final merged =
          (rebased.rebasedOperation!.mutations.single
                  as UpdatePropertiesMutation)
              .properties;
      expect(merged, <String, Object?>{'customProp': 'KeepMe'});

      final xml0 = adapters[0].exportSnapshot();
      expect(adapters[1].exportSnapshot(), xml0);
      expect(adapters[2].exportSnapshot(), xml0);

      for (final a in adapters) {
        a.dispose();
      }
      for (final m in modelers) {
        m.dispose();
      }
    },
  );
}
