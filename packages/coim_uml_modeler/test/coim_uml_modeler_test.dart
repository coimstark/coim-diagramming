import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_uml_modeler/coim_uml_modeler.dart';
import 'package:test/test.dart';

void main() {
  test('UmlModeling enforces per-diagram rules across all 14 kinds and propagates shared renames', () {
    final m = HeadlessUmlModeler()..createBlankModel(name: 'Platform');
    for (final k in UmlDiagramKind.values) {
      expect(m.umlRules.allowedElementKinds(k), isNotEmpty);
      expect(m.umlRules.allowedRelationshipKinds(k), isNotEmpty);
    }

    final cls = m.umlModeling.createElement(name: 'Account', kind: UmlElementKind.umlClass);
    final iface = m.umlModeling.createElement(name: 'Auditable', kind: UmlElementKind.umlInterface);
    expect(
      m.umlModeling.connect(kind: UmlRelationshipKind.generalization, sourceId: cls.id, targetId: cls.id),
      isNull,
    );
    expect(
      m.umlModeling.connect(kind: UmlRelationshipKind.realization, sourceId: cls.id, targetId: iface.id),
      isNotNull,
    );

    final compDiag = m.umlModeling.createDiagram(name: 'Components', kind: UmlDiagramKind.componentDiagram);
    m.umlModeling.placeExistingElement(cls.id, compDiag.id);
    m.umlModeling.renameElement(cls.id, 'BankAccount');

    expect(m.model!.diagramsUsing(cls.id).length, 2);
    expect(m.elementRegistry.get(cls.id)!.metadata['name'], 'BankAccount');

    m.undo();
    expect(m.model!.elementById(cls.id)!.name, 'Account');
    m.redo();
    expect(m.model!.elementById(cls.id)!.name, 'BankAccount');
    m.dispose();
  });

  test('UmlModeling CRUD covers elements, attributes, operations, enum literals, timing intervals, relationships, and diagrams', () {
    final m = HeadlessUmlModeler()..createBlankModel(name: 'CRUD');
    final clsDiagId = m.activeDiagramId!;
    final cls = m.umlModeling.createElement(name: 'Order', kind: UmlElementKind.umlClass);
    final other = m.umlModeling.createElement(name: 'Customer', kind: UmlElementKind.umlClass);
    final enm = m.umlModeling.createElement(name: 'Status', kind: UmlElementKind.enumeration);
    final st = m.umlModeling.createElement(name: 'Open', kind: UmlElementKind.state);
    final frag = m.umlModeling.createElement(name: 'Alt', kind: UmlElementKind.combinedFragment);
    final timeline = m.umlModeling.createElement(name: 'Timer', kind: UmlElementKind.timingTimeline);

    // updateElement & clearing optional fields with ''.
    m.umlModeling.updateElement(cls.id, name: 'SalesOrder', stereotype: 'entity');
    m.umlModeling.updateElement(st.id, entryAction: 'init()', doActivity: 'run()', exitAction: 'stop()');
    m.umlModeling.updateElement(frag.id, fragmentOperator: 'loop');
    expect(m.model!.elementById(cls.id)!.name, 'SalesOrder');
    expect(m.model!.elementById(cls.id)!.stereotype, 'entity');
    expect(m.model!.elementById(st.id)!.entryAction, 'init()');
    expect(m.model!.elementById(st.id)!.doActivity, 'run()');
    expect(m.model!.elementById(st.id)!.exitAction, 'stop()');
    expect(m.model!.elementById(frag.id)!.fragmentOperator, 'loop');
    m.umlModeling.updateElement(cls.id, stereotype: '');
    expect(m.model!.elementById(cls.id)!.stereotype, isNull);

    // Attributes CRUD.
    m.umlModeling.addAttribute(cls.id, UmlAttribute(name: 'total', type: 'double'));
    m.umlModeling.updateAttribute(
      cls.id,
      0,
      UmlAttribute(name: 'amount', type: 'Decimal', visibility: UmlVisibility.protected, multiplicity: '1'),
    );
    expect(m.model!.elementById(cls.id)!.attributes.single.name, 'amount');
    expect(m.model!.elementById(cls.id)!.attributes.single.multiplicity, '1');
    m.umlModeling.removeAttribute(cls.id, 0);
    expect(m.model!.elementById(cls.id)!.attributes, isEmpty);

    // Operations CRUD.
    m.umlModeling.addOperation(cls.id, UmlOperation(name: 'submit', returnType: 'void'));
    m.umlModeling.updateOperation(
      cls.id,
      0,
      UmlOperation(name: 'commit', returnType: 'bool', visibility: UmlVisibility.public),
    );
    expect(m.model!.elementById(cls.id)!.operations.single.name, 'commit');
    m.umlModeling.removeOperation(cls.id, 0);
    expect(m.model!.elementById(cls.id)!.operations, isEmpty);

    // Enum literals CRUD.
    m.umlModeling.addEnumLiteral(enm.id, 'DRAFT');
    m.umlModeling.addEnumLiteral(enm.id, 'DONE');
    expect(m.model!.elementById(enm.id)!.literals, <String>['DRAFT', 'DONE']);
    m.umlModeling.removeEnumLiteral(enm.id, 0);
    expect(m.model!.elementById(enm.id)!.literals, <String>['DONE']);

    // Timing intervals CRUD.
    m.umlModeling.addTimingInterval(timeline.id, UmlTimingInterval(stateName: 'Idle', startTick: 0, endTick: 2));
    m.umlModeling.updateTimingInterval(timeline.id, 0, UmlTimingInterval(stateName: 'Busy', startTick: 1, endTick: 4));
    expect(m.model!.elementById(timeline.id)!.timingIntervals.single.stateName, 'Busy');
    expect(m.model!.elementById(timeline.id)!.timingIntervals.single.endTick, 4);
    m.umlModeling.removeTimingInterval(timeline.id, 0);
    expect(m.model!.elementById(timeline.id)!.timingIntervals, isEmpty);

    // Relationship update & delete.
    final rel = m.umlModeling.connect(
      kind: UmlRelationshipKind.association,
      sourceId: cls.id,
      targetId: other.id,
      label: 'placedBy',
    )!;
    m.umlModeling.updateRelationship(
      rel.id,
      kind: UmlRelationshipKind.composition,
      label: 'owns',
      sourceMultiplicity: '1',
      targetMultiplicity: '0..*',
      sourceRole: 'owner',
      targetRole: 'item',
      guard: 'valid',
      trigger: 'create',
      effect: 'notify()',
    );
    final updatedRel = m.model!.relationshipById(rel.id)!;
    expect(updatedRel.kind, UmlRelationshipKind.composition);
    expect(updatedRel.label, 'owns');
    expect(updatedRel.targetMultiplicity, '0..*');
    expect(updatedRel.guard, 'valid');
    expect(updatedRel.trigger, 'create');
    expect(updatedRel.effect, 'notify()');

    // removeFromDiagram keeps semantic element in model & other diagram.
    final secondDiag = m.umlModeling.createDiagram(name: 'Overview', kind: UmlDiagramKind.classDiagram);
    m.umlModeling.placeExistingElement(cls.id, secondDiag.id);
    expect(m.model!.diagramsUsing(cls.id).length, 2);
    m.umlModeling.removeFromDiagram(cls.id, clsDiagId);
    expect(m.model!.elementById(cls.id), isNotNull);
    expect(m.model!.diagramsUsing(cls.id).map((d) => d.id), <String>[secondDiag.id]);
    expect(m.model!.diagramById(clsDiagId)!.edges, isEmpty);

    m.umlModeling.deleteRelationship(rel.id);
    expect(m.model!.relationshipById(rel.id), isNull);

    // renameDiagram & deleteDiagram.
    m.umlModeling.renameDiagram(secondDiag.id, 'Main Overview');
    expect(m.model!.diagramById(secondDiag.id)!.name, 'Main Overview');
    m.umlModeling.deleteDiagram(secondDiag.id);
    expect(m.model!.diagramById(secondDiag.id), isNull);
    expect(m.activeDiagramId, clsDiagId);

    // Sequence auto-stepping messageY + explicit messageY.
    final seqDiag = m.umlModeling.createDiagram(name: 'Seq', kind: UmlDiagramKind.sequenceDiagram);
    final l1 = m.umlModeling.createElement(name: ':A', kind: UmlElementKind.lifeline, diagramId: seqDiag.id);
    final l2 = m.umlModeling.createElement(name: ':B', kind: UmlElementKind.lifeline, diagramId: seqDiag.id);
    final m1 = m.umlModeling.connect(kind: UmlRelationshipKind.syncMessage, sourceId: l1.id, targetId: l2.id, label: 'first')!;
    final m2 = m.umlModeling.connect(kind: UmlRelationshipKind.replyMessage, sourceId: l2.id, targetId: l1.id, label: 'second')!;
    final m3 = m.umlModeling.connect(kind: UmlRelationshipKind.asyncMessage, sourceId: l1.id, targetId: l2.id, label: 'custom', messageY: 320)!;
    final e1 = m.model!.diagramById(seqDiag.id)!.edges.firstWhere((e) => e.relationshipId == m1.id);
    final e2 = m.model!.diagramById(seqDiag.id)!.edges.firstWhere((e) => e.relationshipId == m2.id);
    final e3 = m.model!.diagramById(seqDiag.id)!.edges.firstWhere((e) => e.relationshipId == m3.id);
    expect(e2.messageY!, greaterThan(e1.messageY!));
    expect(e3.messageY, 320.0);

    // Verify shape.resize bounds sync to UmlDiagramNode.
    final shape = m.elementRegistry.get(l1.id)! as DiagramShape;
    m.diagram.modeling.resizeShape(shape, const DiagramRect(10, 20, 180, 420));
    final node = m.model!.diagramById(seqDiag.id)!.nodeFor(l1.id)!;
    expect(node.x, 10);
    expect(node.y, 20);
    expect(node.width, 180);
    expect(node.height, 420);

    m.dispose();
  });
}
