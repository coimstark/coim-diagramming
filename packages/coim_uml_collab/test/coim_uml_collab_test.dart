import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_uml_collab/coim_uml_collab.dart';
import 'package:coim_uml_modeler/coim_uml_modeler.dart';
import 'package:test/test.dart';

void main() {
  test('two live UML editors sync granular ops, avoid double-move, sync resize, scope diagramId, preserve local commandStack, and support per-user undoLocal', () async {
    final server = CollabServer(
      authProvider: StaticTokenAuthProvider(
        tokens: const <String, CollabAuthPrincipal>{
          'tok-a': CollabAuthPrincipal(userId: 'alice', displayName: 'Alice', defaultRole: CollabRole.owner),
          'tok-b': CollabAuthPrincipal(userId: 'bob', displayName: 'Bob', defaultRole: CollabRole.editor),
        },
      ),
      validators: const <String, CollabServerDomainValidator>{'uml': UmlCollabServerValidator()},
    );
    await server.start(port: 0);

    final mA = HeadlessUmlModeler()..createBlankModel(name: 'Shared');
    final mB = HeadlessUmlModeler()..createBlankModel(name: 'Shared');
    final aA = UmlCollabAdapter(modeler: mA, documentId: 'uml_1', clientId: 'c_a', userId: 'alice');
    final aB = UmlCollabAdapter(modeler: mB, documentId: 'uml_1', clientId: 'c_b', userId: 'bob');
    final tA = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-a');
    final tB = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-b');
    final sA = CollabSessionController(documentId: 'uml_1', domain: 'uml', clientId: 'c_a', userId: 'alice', displayName: 'Alice', transport: tA, adapter: aA);
    final sB = CollabSessionController(documentId: 'uml_1', domain: 'uml', clientId: 'c_b', userId: 'bob', displayName: 'Bob', transport: tB, adapter: aB);
    await sA.connect();
    await sB.connect();

    // Create + rename emits granular CreateElementMutation & UpdatePropertiesMutation.
    mA.umlModeling.createElement(id: 'cls_inv', name: 'Invoice', kind: UmlElementKind.umlClass, x: 100, y: 100);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(mB.model!.elementById('cls_inv')?.name, 'Invoice');
    expect(mB.canUndo, isFalse, reason: 'Remote ops must not pollute local commandStack');
    expect(sA.authoritativeOps.last.mutations.single, isA<CreateElementMutation>());
    expect(sA.authoritativeOps.last.inverseMutations?.single, isA<DeleteElementMutation>());

    mB.umlModeling.renameElement('cls_inv', 'TaxInvoice');
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(mA.model!.elementById('cls_inv')?.name, 'TaxInvoice');
    final renameOp = sB.authoritativeOps.last;
    expect(renameOp.mutations.single, isA<UpdatePropertiesMutation>());
    expect(renameOp.inverseMutations?.single, isA<UpdatePropertiesMutation>());

    // Move via elements.move -> NO double-move, includes diagramId.
    final shapeA = mA.elementRegistry.get('cls_inv')! as DiagramShape;
    final startX = mB.model!.diagramById('diag_1')!.nodeFor('cls_inv')!.x;
    final startY = mB.model!.diagramById('diag_1')!.nodeFor('cls_inv')!.y;
    mA.diagram.modeling.moveElements(<DiagramElement>[shapeA], const DiagramPoint(40, 30));
    await Future<void>.delayed(const Duration(milliseconds: 120));
    final moveOp = sA.authoritativeOps.last;
    expect(moveOp.mutations.whereType<MoveElementMutation>().length, 1);
    expect(moveOp.metadata['diagramId'], 'diag_1');
    final movedNodeB = mB.model!.diagramById('diag_1')!.nodeFor('cls_inv')!;
    expect(movedNodeB.x, startX + 40);
    expect(movedNodeB.y, startY + 30);

    // Resize syncs exact bounds with diagramId.
    final resized = const DiagramRect(120, 110, 260, 150);
    mA.diagram.modeling.resizeShape(shapeA, resized);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    final resizeOp = sA.authoritativeOps.last;
    expect(resizeOp.mutations.single, isA<ResizeElementMutation>());
    expect(resizeOp.metadata['diagramId'], 'diag_1');
    final resizedNodeB = mB.model!.diagramById('diag_1')!.nodeFor('cls_inv')!;
    expect(resizedNodeB.width, 260);
    expect(resizedNodeB.height, 150);

    // Diagram scoping: Bob switches to diag_2, Alice moves on diag_1 -> diag_1 updates on Bob without affecting diag_2.
    final d2 = mA.umlModeling.createDiagram(id: 'diag_2', name: 'View 2', kind: UmlDiagramKind.classDiagram, activate: false);
    mA.umlModeling.placeExistingElement('cls_inv', d2.id, x: 500, y: 500);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    mB.selectDiagram('diag_2');
    mA.diagram.modeling.moveElements(<DiagramElement>[mA.elementRegistry.get('cls_inv')!], const DiagramPoint(15, 25));
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(mB.model!.diagramById('diag_1')!.nodeFor('cls_inv')!.x, 135);
    expect(mB.model!.diagramById('diag_2')!.nodeFor('cls_inv')!.x, 500);

    // Selective per-user undoLocal: Alice creates cls_a, Bob creates cls_b, Alice undoes only cls_a.
    mA.umlModeling.createElement(id: 'cls_a', name: 'AliceOnly', kind: UmlElementKind.umlClass);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    mB.umlModeling.createElement(id: 'cls_b', name: 'BobOnly', kind: UmlElementKind.umlClass);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(mB.model!.elementById('cls_a'), isNotNull);
    expect(mA.model!.elementById('cls_b'), isNotNull);

    await sA.undoLocal();
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(mA.model!.elementById('cls_a'), isNull);
    expect(mB.model!.elementById('cls_a'), isNull);
    expect(mA.model!.elementById('cls_b')?.name, 'BobOnly');
    expect(mB.model!.elementById('cls_b')?.name, 'BobOnly');

    sA.dispose();
    sB.dispose();
    aA.dispose();
    aB.dispose();
    await tA.dispose();
    await tB.dispose();
    mA.dispose();
    mB.dispose();
    await server.stop();
  });

  test('parentMap, validateOperation, and UmlCollabServerValidator enforce structural rules', () {
    final modeler = HeadlessUmlModeler()..createBlankModel(name: 'Val');
    final pkg = modeler.umlModeling.createElement(id: 'pkg_1', name: 'Core', kind: UmlElementKind.umlPackage);
    final cls = UmlElement(id: 'cls_1', name: 'A', kind: UmlElementKind.umlClass, packageId: pkg.id);
    modeler.model!.elements.add(cls);
    final adapter = UmlCollabAdapter(modeler: modeler, documentId: 'doc', clientId: 'c1', userId: 'u1');

    expect(adapter.parentMap()['cls_1'], 'pkg_1');

    final selfGen = CollabOperation(
      opId: 'op_self',
      clientId: 'c1',
      userId: 'u1',
      documentId: 'doc',
      baseRevision: 0,
      timestampUtc: DateTime.now().toUtc(),
      mutations: const <CollabMutation>[
        CreateConnectionMutation(
          connectionId: 'rel_bad',
          connectionType: 'uml:generalization',
          sourceId: 'cls_1',
          targetId: 'cls_1',
          parentId: 'diag_1',
        ),
      ],
    );
    expect(adapter.validateOperation(selfGen).isValid, isFalse);

    const validator = UmlCollabServerValidator();
    final snap = CollabSnapshot(
      documentId: 'doc',
      domain: 'uml',
      revision: 0,
      serializedDocument: modeler.exportJson(pretty: false),
      format: 'uml-json',
      createdAtUtc: DateTime.now().toUtc(),
    );
    expect(
      validator.validateOperation(operation: selfGen, latestSnapshot: snap, committedOps: const []).isValid,
      isFalse,
    );

    final dupOp = CollabOperation(
      opId: 'op_dup',
      clientId: 'c1',
      userId: 'u1',
      documentId: 'doc',
      baseRevision: 0,
      timestampUtc: DateTime.now().toUtc(),
      mutations: const <CollabMutation>[
        CreateElementMutation(
          elementId: 'cls_1',
          elementType: 'uml:umlClass',
          parentId: 'diag_1',
          x: 0,
          y: 0,
          width: 100,
          height: 80,
        ),
      ],
    );
    expect(
      validator.validateOperation(operation: dupOp, latestSnapshot: snap, committedOps: const []).isValid,
      isFalse,
    );

    final badResize = CollabOperation(
      opId: 'op_resize',
      clientId: 'c1',
      userId: 'u1',
      documentId: 'doc',
      baseRevision: 0,
      timestampUtc: DateTime.now().toUtc(),
      mutations: const <CollabMutation>[
        ResizeElementMutation(elementId: 'cls_1', bounds: CollabRect(0, 0, -10, 50)),
      ],
    );
    expect(adapter.validateOperation(badResize).isValid, isFalse);
    expect(
      validator.validateOperation(operation: badResize, latestSnapshot: snap, committedOps: const []).isValid,
      isFalse,
    );

    adapter.dispose();
    modeler.dispose();
  });
}
