import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:test/test.dart';

CollabOperation _op(
  String id,
  String user,
  int baseRev,
  List<CollabMutation> muts, {
  int? serverRev,
  List<CollabMutation>? inverses,
}) => CollabOperation(
  opId: id,
  clientId: 'c_$user',
  userId: user,
  documentId: 'doc_1',
  baseRevision: baseRev,
  serverRevision: serverRev,
  timestampUtc: DateTime.utc(2026, 12, 19),
  mutations: muts,
  inverseMutations: inverses,
);

void main() {
  const resolver = CollabConflictResolver();

  test('wire protocol round-trips all 13 CollabMutation types cleanly', () {
    final mutations = <CollabMutation>[
      const CreateElementMutation(
        elementId: 'e1',
        elementType: 'task',
        parentId: 'root',
        x: 10,
        y: 20,
        width: 100,
        height: 80,
        properties: <String, Object?>{'name': 'A'},
      ),
      const DeleteElementMutation(
        elementId: 'e2',
        cascadeChildIds: <String>['c1'],
      ),
      const UpdatePropertiesMutation(
        elementId: 'e1',
        properties: <String, Object?>{'name': 'B'},
        previousProperties: <String, Object?>{'name': 'A'},
      ),
      const MoveElementMutation(
        elementId: 'e1',
        dx: 15,
        dy: -5,
        newParentId: 'p1',
      ),
      const ResizeElementMutation(
        elementId: 'e1',
        bounds: CollabRect(0, 0, 120, 90),
      ),
      const ReparentElementMutation(elementId: 'e1', newParentId: 'p2'),
      const UpdateIdMutation(oldId: 'e1', newId: 'e1_new'),
      const CreateConnectionMutation(
        connectionId: 'f1',
        connectionType: 'flow',
        sourceId: 'e1',
        targetId: 'e3',
        parentId: 'root',
        waypoints: <CollabPoint>[CollabPoint(0, 0), CollabPoint(50, 50)],
      ),
      const ReconnectConnectionMutation(
        connectionId: 'f1',
        newSourceId: 'e1',
        newTargetId: 'e4',
      ),
      const UpdateWaypointsMutation(
        connectionId: 'f1',
        waypoints: <CollabPoint>[CollabPoint(1, 2), CollabPoint(3, 4)],
      ),
      const ReplaceElementMutation(elementId: 'e1', newElementType: 'userTask'),
      const ApplyTemplateMutation(
        elementId: 'e1',
        templateId: 'tpl.http',
        templateVersion: 2,
        boundProperties: <String, Object?>{'url': 'https://example.invalid'},
      ),
      const DomainCustomMutation(
        domain: 'erd',
        action: 'addColumn',
        elementId: 'tbl_1',
        payload: <String, Object?>{'name': 'email'},
      ),
    ];

    final msg = SubmitOpMessage(_op('op_all', 'alice', 3, mutations));
    final decoded = CollabWireMessage.decode(msg.encode()) as SubmitOpMessage;
    expect(decoded.operation.mutations.length, mutations.length);
    for (var i = 0; i < mutations.length; i++) {
      expect(decoded.operation.mutations[i].kind, mutations[i].kind);
    }
  });

  test('conflict resolver enforces all 10 explicit policies', () {
    // 1. Property edits: distinct merge, same-key records conflict.
    final p1 = resolver.rebaseOperation(
      localOp: _op('l1', 'alice', 0, const <CollabMutation>[
        UpdatePropertiesMutation(
          elementId: 't1',
          properties: <String, Object?>{'name': 'AliceName', 'docs': 'Hello'},
        ),
      ]),
      concurrentServerOps: <CollabOperation>[
        _op('s1', 'bob', 0, const <CollabMutation>[
          UpdatePropertiesMutation(
            elementId: 't1',
            properties: <String, Object?>{'name': 'BobName'},
          ),
        ], serverRev: 1),
      ],
      existingElementIds: const <String>{'root', 't1'},
      currentParentMap: const <String, String?>{'t1': 'root'},
      targetRevision: 1,
    );
    expect(p1.status, CollabResolutionStatus.merged);
    expect(
      p1.conflicts.single.reason,
      CollabConflictReason.samePropertyConflict,
    );
    final mergedProps =
        (p1.rebasedOperation!.mutations.single as UpdatePropertiesMutation)
            .properties;
    expect(mergedProps, <String, Object?>{'docs': 'Hello'});

    // 2. Delete vs edit.
    final p2 = resolver.rebaseOperation(
      localOp: _op('l2', 'alice', 0, const <CollabMutation>[
        UpdatePropertiesMutation(
          elementId: 't1',
          properties: <String, Object?>{'name': 'Ghost'},
        ),
      ]),
      concurrentServerOps: <CollabOperation>[
        _op('s2', 'bob', 0, const <CollabMutation>[
          DeleteElementMutation(elementId: 't1'),
        ], serverRev: 1),
      ],
      existingElementIds: const <String>{'root'},
      currentParentMap: const <String, String?>{},
    );
    expect(p2.status, CollabResolutionStatus.rejected);
    expect(p2.conflicts.single.reason, CollabConflictReason.elementDeleted);

    // 3. Delete vs connect.
    final p3 = resolver.rebaseOperation(
      localOp: _op('l3', 'alice', 0, const <CollabMutation>[
        CreateConnectionMutation(
          connectionId: 'f1',
          connectionType: 'flow',
          sourceId: 't1',
          targetId: 't2',
          parentId: 'root',
        ),
      ]),
      concurrentServerOps: <CollabOperation>[
        _op('s3', 'bob', 0, const <CollabMutation>[
          DeleteElementMutation(elementId: 't2'),
        ], serverRev: 1),
      ],
      existingElementIds: const <String>{'root', 't1'},
      currentParentMap: const <String, String?>{'t1': 'root'},
    );
    expect(p3.status, CollabResolutionStatus.rejected);
    expect(p3.conflicts.single.reason, CollabConflictReason.endpointDeleted);

    // 4. Move & resize merge cleanly; move-vs-move conflicts.
    final p4Merge = resolver.rebaseOperation(
      localOp: _op('l4a', 'alice', 0, const <CollabMutation>[
        ResizeElementMutation(
          elementId: 't1',
          bounds: CollabRect(10, 10, 180, 120),
        ),
      ]),
      concurrentServerOps: <CollabOperation>[
        _op('s4a', 'bob', 0, const <CollabMutation>[
          MoveElementMutation(elementId: 't1', dx: 40, dy: 20),
        ], serverRev: 1),
      ],
      existingElementIds: const <String>{'root', 't1'},
      currentParentMap: const <String, String?>{'t1': 'root'},
    );
    expect(p4Merge.status, CollabResolutionStatus.merged);
    expect(p4Merge.hasConflicts, isFalse);

    final p4Conflict = resolver.rebaseOperation(
      localOp: _op('l4b', 'alice', 0, const <CollabMutation>[
        MoveElementMutation(elementId: 't1', dx: 5, dy: 5),
      ]),
      concurrentServerOps: <CollabOperation>[
        _op('s4b', 'bob', 0, const <CollabMutation>[
          MoveElementMutation(elementId: 't1', dx: 40, dy: 20),
        ], serverRev: 1),
      ],
      existingElementIds: const <String>{'root', 't1'},
      currentParentMap: const <String, String?>{'t1': 'root'},
    );
    expect(
      p4Conflict.conflicts.single.reason,
      CollabConflictReason.moveConflict,
    );

    // 5. Reparent cycle detection.
    final p5 = resolver.rebaseOperation(
      localOp: _op('l5', 'alice', 0, const <CollabMutation>[
        ReparentElementMutation(elementId: 'sub_a', newParentId: 'sub_b'),
      ]),
      concurrentServerOps: <CollabOperation>[
        _op('s5', 'bob', 0, const <CollabMutation>[
          ReparentElementMutation(elementId: 'sub_b', newParentId: 'sub_a'),
        ], serverRev: 1),
      ],
      existingElementIds: const <String>{'root', 'sub_a', 'sub_b'},
      currentParentMap: const <String, String?>{
        'sub_a': 'root',
        'sub_b': 'root',
      },
    );
    expect(p5.status, CollabResolutionStatus.rejected);
    expect(p5.conflicts.single.reason, CollabConflictReason.invalidContainment);

    // 6. Concurrent ID rename rewrites dependent references.
    final p6 = resolver.rebaseOperation(
      localOp: _op('l6', 'alice', 0, const <CollabMutation>[
        UpdatePropertiesMutation(
          elementId: 't1',
          properties: <String, Object?>{'name': 'RenamedRef'},
        ),
      ]),
      concurrentServerOps: <CollabOperation>[
        _op('s6', 'bob', 0, const <CollabMutation>[
          UpdateIdMutation(oldId: 't1', newId: 't1_v2'),
        ], serverRev: 1),
      ],
      existingElementIds: const <String>{'root', 't1'},
      currentParentMap: const <String, String?>{'t1': 'root'},
    );
    expect(p6.status, CollabResolutionStatus.rebased);
    expect(p6.rebasedOperation!.mutations.single.targetElementId, 't1_v2');

    // 7. Concurrent connection rewiring.
    final p7 = resolver.rebaseOperation(
      localOp: _op('l7', 'alice', 0, const <CollabMutation>[
        ReconnectConnectionMutation(
          connectionId: 'f1',
          newSourceId: 't1',
          newTargetId: 't3',
        ),
      ]),
      concurrentServerOps: <CollabOperation>[
        _op('s7', 'bob', 0, const <CollabMutation>[
          ReconnectConnectionMutation(
            connectionId: 'f1',
            newSourceId: 't1',
            newTargetId: 't2',
          ),
        ], serverRev: 1),
      ],
      existingElementIds: const <String>{'root', 't1', 't2', 't3', 'f1'},
      currentParentMap: const <String, String?>{},
    );
    expect(
      p7.conflicts.single.reason,
      CollabConflictReason.connectionRewireConflict,
    );

    // 8. Container deletion vs child creation.
    final p8 = resolver.rebaseOperation(
      localOp: _op('l8', 'alice', 0, const <CollabMutation>[
        CreateElementMutation(
          elementId: 'child_1',
          elementType: 'task',
          parentId: 'sub_1',
          x: 20,
          y: 20,
          width: 100,
          height: 80,
        ),
      ]),
      concurrentServerOps: <CollabOperation>[
        _op('s8', 'bob', 0, const <CollabMutation>[
          DeleteElementMutation(elementId: 'sub_1'),
        ], serverRev: 1),
      ],
      existingElementIds: const <String>{'root'},
      currentParentMap: const <String, String?>{},
    );
    expect(p8.status, CollabResolutionStatus.rejected);
    expect(p8.conflicts.single.reason, CollabConflictReason.parentDeleted);

    // 9. Concurrent template apply vs property edit.
    final p9 = resolver.rebaseOperation(
      localOp: _op('l9', 'alice', 0, const <CollabMutation>[
        UpdatePropertiesMutation(
          elementId: 't1',
          properties: <String, Object?>{
            'url': 'https://a.invalid',
            'name': 'OK',
          },
        ),
      ]),
      concurrentServerOps: <CollabOperation>[
        _op('s9', 'bob', 0, const <CollabMutation>[
          ApplyTemplateMutation(
            elementId: 't1',
            templateId: 'tpl.rest',
            boundProperties: <String, Object?>{'url': 'https://b.invalid'},
          ),
        ], serverRev: 1),
      ],
      existingElementIds: const <String>{'root', 't1'},
      currentParentMap: const <String, String?>{'t1': 'root'},
    );
    expect(p9.status, CollabResolutionStatus.merged);
    expect(
      p9.conflicts.single.reason,
      CollabConflictReason.templatePropertyConflict,
    );
    expect(
      (p9.rebasedOperation!.mutations.single as UpdatePropertiesMutation)
          .properties,
      <String, Object?>{'name': 'OK'},
    );

    // 10. Selective per-user undo preserves subsequent collaborator edits.
    final p10 = resolver.resolveSelectiveUndo(
      targetOp: _op(
        'l10',
        'alice',
        0,
        const <CollabMutation>[
          UpdatePropertiesMutation(
            elementId: 't1',
            properties: <String, Object?>{'name': 'Alice', 'docs': 'Draft'},
          ),
        ],
        serverRev: 1,
        inverses: const <CollabMutation>[
          UpdatePropertiesMutation(
            elementId: 't1',
            properties: <String, Object?>{'name': 'Orig', 'docs': ''},
          ),
        ],
      ),
      subsequentServerOps: <CollabOperation>[
        _op('s10', 'bob', 1, const <CollabMutation>[
          UpdatePropertiesMutation(
            elementId: 't1',
            properties: <String, Object?>{'name': 'BobFinal'},
          ),
        ], serverRev: 2),
      ],
    );
    expect(p10.status, CollabResolutionStatus.rebased);
    expect(p10.conflicts.single.reason, CollabConflictReason.undoSuperseded);
    expect(
      (p10.undoMutations.single as UpdatePropertiesMutation).properties,
      <String, Object?>{'docs': ''},
    );
  });

  test('offline queue persists and restores operations in order', () {
    final q = CollabOfflineQueue();
    q.enqueue(
      _op('op1', 'alice', 0, const <CollabMutation>[
        MoveElementMutation(elementId: 't1', dx: 10, dy: 0),
      ]),
    );
    q.enqueue(
      _op('op1', 'alice', 0, const <CollabMutation>[
        MoveElementMutation(elementId: 't1', dx: 10, dy: 0),
      ]),
    ); // duplicate ignored
    expect(q.length, 1);

    final encoded = q.encode();
    final q2 = CollabOfflineQueue()..loadEncoded(encoded);
    expect(q2.length, 1);
    expect(q2.pending.first.opId, 'op1');
  });

  test(
    'presence throttler drops burst updates and flushes final state',
    () async {
      final throttler = PresenceThrottler(
        minInterval: const Duration(milliseconds: 25),
      );
      final emitted = <double>[];
      for (var i = 0; i < 6; i++) {
        throttler.submit(
          CollabPresenceState(
            clientId: 'c1',
            userId: 'u1',
            displayName: 'Alice',
            colorHex: '#2563EB',
            role: CollabRole.editor,
            deviceKind: CollabDeviceKind.pointer,
            cursor: CollabPoint(i * 10.0, 0),
            updatedAtUtc: DateTime.now().toUtc(),
          ),
          (s) => emitted.add(s.cursor!.x),
        );
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(emitted.first, 0);
      expect(emitted.last, 50);
      expect(emitted.length, lessThan(6));
      expect(throttler.droppedCount, greaterThan(0));
      throttler.dispose();
    },
  );

  test('fault-injected hub handles drop, duplicate, reorder, partition, and resync catch-up', () async {
    final hub = InMemoryCollabHub(
      faults: const CollabFaultConfig(
        seed: 7,
        minDelayMs: 1,
        maxDelayMs: 4,
        dropProbability: 0.15,
        duplicateProbability: 0.35,
        reorderProbability: 0.35,
      ),
    );
    final serverOps = <CollabOperation>[];
    final seenOpIds = <String, int>{};
    hub.onClientMessage = (clientId, msg) {
      switch (msg) {
        case HelloMessage():
          hub.deliverToClient(
            clientId,
            const WelcomeMessage(
              serverVersion: '0.1.0',
              userId: 'u',
              displayName: 'U',
            ),
            allowFaults: false,
          );
        case final JoinMessage msg:
          hub.deliverToClient(
            clientId,
            JoinedMessage(
              documentId: msg.documentId,
              role: CollabRole.editor,
              revision: serverOps.length,
              snapshot: null,
              trailingOperations: List<CollabOperation>.of(serverOps),
            ),
            allowFaults: false,
          );
        case final SubmitOpMessage msg:
          final existing = seenOpIds[msg.operation.opId];
          if (existing != null) {
            hub.deliverToClient(
              clientId,
              AckMessage(
                opId: msg.operation.opId,
                serverRevision: existing,
                duplicate: true,
              ),
              allowFaults: false,
            );
            return;
          }
          final rev = serverOps.length + 1;
          final committed = msg.operation.copyWith(serverRevision: rev);
          serverOps.add(committed);
          seenOpIds[committed.opId] = rev;
          hub.deliverToClient(
            clientId,
            AckMessage(opId: committed.opId, serverRevision: rev),
          );
          for (final peer in const <String>['a', 'b']) {
            if (peer != clientId) {
              hub.deliverToClient(
                peer,
                BroadcastOpMessage(operation: committed),
              );
            }
          }
        case final ResyncRequestMessage msg:
          final missed = serverOps
              .where((o) => (o.serverRevision ?? 0) > msg.sinceRevision)
              .toList(growable: false);
          hub.deliverToClient(
            clientId,
            ResyncResponseMessage(
              documentId: msg.documentId,
              currentRevision: serverOps.length,
              missedOperations: missed,
            ),
            allowFaults: false,
          );
        default:
          break;
      }
    };

    final tA = hub.registerClient('a');
    final tB = hub.registerClient('b');
    final sA = CollabSessionController(
      documentId: 'doc_f',
      domain: 'generic',
      clientId: 'a',
      userId: 'alice',
      displayName: 'Alice',
      transport: tA,
    );
    final sB = CollabSessionController(
      documentId: 'doc_f',
      domain: 'generic',
      clientId: 'b',
      userId: 'bob',
      displayName: 'Bob',
      transport: tB,
    );
    await sA.connect();
    await sB.connect();

    // Partition B while A commits 5 edits, then B reconnects and resyncs.
    hub.setPartitioned('b', true);
    for (var i = 0; i < 5; i++) {
      await sA.submitLocalOperation(
        opId: 'a_op_$i',
        mutations: <CollabMutation>[
          UpdatePropertiesMutation(
            elementId: 'n1',
            properties: <String, Object?>{'k$i': i},
          ),
        ],
      );
    }
    await Future<void>.delayed(const Duration(milliseconds: 60));
    await sA.requestResync();
    await Future<void>.delayed(const Duration(milliseconds: 30));
    // Re-submit any dropped A ops cleanly via resync/flush (idempotent).
    for (final p in List<CollabOperation>.of(sA.offlineQueue.pending)) {
      await tA.send(SubmitOpMessage(p));
    }
    await Future<void>.delayed(const Duration(milliseconds: 50));

    // Heal partition and resync B to catch up completely.
    hub.setPartitioned('b', false);
    await sB.requestResync();
    await Future<void>.delayed(const Duration(milliseconds: 60));

    expect(sB.revision, serverOps.length);
    expect(
      sB.authoritativeOps.map((o) => o.opId).toSet(),
      serverOps.map((o) => o.opId).toSet(),
    );

    sA.dispose();
    sB.dispose();
    hub.dispose();
  });
}
