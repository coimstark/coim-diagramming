import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_uml_core/coim_uml_core.dart';
import 'package:test/test.dart';

void main() {
  test('UmlModel supports all 14 diagram types, shared semantic elements, JSON, XMI 2.5, and SVG', () {
    expect(UmlDiagramKind.values.length, 14);
    expect(UmlDiagramKind.values.where((k) => k.isStructural).length, 7);
    expect(UmlDiagramKind.values.where((k) => !k.isStructural).length, 7);

    final sharedOrder = UmlElement(
      id: 'cls_order',
      name: 'Order',
      kind: UmlElementKind.umlClass,
      attributes: <UmlAttribute>[UmlAttribute(name: 'total', type: 'Decimal')],
      operations: <UmlOperation>[UmlOperation(name: 'submit', returnType: 'void')],
    );
    final llOrder = UmlElement(
      id: 'll_order',
      name: ':Order',
      kind: UmlElementKind.lifeline,
      classifierRef: sharedOrder.id,
    );
    final model = UmlModel(
      id: 'Model_Shop',
      name: 'Shop',
      elements: <UmlElement>[sharedOrder, llOrder],
      diagrams: <UmlDiagram>[
        for (final k in UmlDiagramKind.values)
          UmlDiagram(
            id: 'diag_${k.name}',
            name: k.displayName,
            kind: k,
            nodes: <UmlDiagramNode>[
              UmlDiagramNode(elementId: k == UmlDiagramKind.sequenceDiagram ? llOrder.id : sharedOrder.id),
            ],
          ),
      ],
    );

    // Verify shared semantic element updates across diagrams.
    expect(model.diagramsUsing(sharedOrder.id).length, 13);
    sharedOrder.name = 'PurchaseOrder';
    final viewer = HeadlessUmlViewer()..importModel(model, diagramId: 'diag_componentDiagram');
    expect(viewer.elementRegistry.get(sharedOrder.id)!.metadata['name'], 'PurchaseOrder');
    expect(viewer.exportSvg(), contains('PurchaseOrder'));

    // XMI 2.5 round-trip preserves full model + all 14 diagrams.
    final xmi = const UmlXmiCodec().encode(model);
    expect(xmi, contains('uml:Model'));
    expect(xmi, contains('uml:Class'));
    final fromXmi = const UmlXmiCodec().decode(xmi);
    expect(fromXmi.diagrams.length, 14);
    expect(fromXmi.elementById(sharedOrder.id)!.name, 'PurchaseOrder');

    // Foreign XMI (no Coim extension) imports cleanly.
    const foreignXmi = '''
<xmi:XMI xmlns:xmi="http://www.omg.org/spec/XMI/20131001" xmlns:uml="http://www.omg.org/spec/UML/20131001">
  <uml:Model xmi:id="M1" name="External">
    <packagedElement xmi:type="uml:Class" xmi:id="C1" name="Customer">
      <ownedAttribute name="id" type="UUID"/>
    </packagedElement>
    <packagedElement xmi:type="uml:Interface" xmi:id="I1" name="Payable"/>
    <packagedElement xmi:type="uml:InterfaceRealization" xmi:id="R1" client="C1" supplier="I1"/>
  </uml:Model>
</xmi:XMI>''';
    final imported = const UmlXmiCodec().decode(foreignXmi);
    expect(imported.elements.length, 2);
    expect(imported.relationships.single.kind, UmlRelationshipKind.realization);

    viewer.dispose();
  });

  test('UmlSceneBuilder preserves surviving selection IDs across rebuild', () {
    final a = UmlElement(id: 'a', name: 'A', kind: UmlElementKind.umlClass);
    final b = UmlElement(id: 'b', name: 'B', kind: UmlElementKind.umlClass);
    final diag = UmlDiagram(
      id: 'd1',
      name: 'Classes',
      kind: UmlDiagramKind.classDiagram,
      nodes: <UmlDiagramNode>[
        UmlDiagramNode(elementId: 'a', x: 20, y: 20),
        UmlDiagramNode(elementId: 'b', x: 260, y: 20),
      ],
    );
    final model = UmlModel(id: 'm1', elements: <UmlElement>[a, b], diagrams: <UmlDiagram>[diag]);
    final scene = DiagramScene();
    const builder = UmlSceneBuilder();

    builder.build(model, diag, scene);
    scene.selection.select(<DiagramElement>[
      scene.elementRegistry.get('a')!,
      scene.elementRegistry.get('b')!,
    ]);
    // Rebuild with both still present -> both remain selected.
    builder.build(model, diag, scene);
    expect(scene.selection.selectedElements.map((e) => e.id).toList(), <String>['a', 'b']);

    // Remove 'b' and rebuild -> only surviving 'a' remains selected.
    diag.nodes.removeWhere((n) => n.elementId == 'b');
    builder.build(model, diag, scene);
    expect(scene.selection.selectedElements.map((e) => e.id).toList(), <String>['a']);
    scene.dispose();
  });

  test('Foreign XMI 2.5 decodes nested packages, generalizations, ownedEnd/memberEnd associations, visibility, and enum literals', () {
    const foreignXmi = '''
<xmi:XMI xmlns:xmi="http://www.omg.org/spec/XMI/20131001" xmlns:uml="http://www.omg.org/spec/UML/20131001">
  <uml:Model xmi:id="M_EXT" name="Commerce">
    <packagedElement xmi:type="uml:Package" xmi:id="pkg_domain" name="domain">
      <packagedElement xmi:type="uml:Class" xmi:id="cls_entity" name="BaseEntity" isAbstract="true">
        <ownedAttribute xmi:id="attr_id" name="id" type="String" visibility="protected"/>
        <ownedOperation name="validate" returnType="bool" visibility="public"/>
      </packagedElement>
      <packagedElement xmi:type="uml:Class" xmi:id="cls_order" name="Order">
        <generalization xmi:id="gen_1" general="cls_entity"/>
        <ownedAttribute name="status" type="OrderStatus" visibility="private"/>
        <ownedOperation name="cancel" returnType="void" visibility="package"/>
      </packagedElement>
      <packagedElement xmi:type="uml:Class" xmi:id="cls_item" name="LineItem"/>
      <packagedElement xmi:type="uml:Enumeration" xmi:id="enum_status" name="OrderStatus">
        <ownedLiteral xmi:type="uml:EnumerationLiteral" name="PENDING"/>
        <ownedLiteral xmi:type="uml:EnumerationLiteral" name="PAID"/>
        <ownedLiteral xmi:type="uml:EnumerationLiteral" name="SHIPPED"/>
      </packagedElement>
      <packagedElement xmi:type="uml:Association" xmi:id="assoc_items" name="contains" memberEnd="end_order end_item">
        <ownedEnd xmi:id="end_order" name="order" type="cls_order" aggregation="composite">
          <lowerValue value="1"/>
          <upperValue value="1"/>
        </ownedEnd>
        <ownedEnd xmi:id="end_item" name="items" type="cls_item">
          <lowerValue value="1"/>
          <upperValue value="*"/>
        </ownedEnd>
      </packagedElement>
    </packagedElement>
  </uml:Model>
</xmi:XMI>''';

    final model = const UmlXmiCodec().decode(foreignXmi);
    expect(model.elementById('pkg_domain')?.kind, UmlElementKind.umlPackage);

    final entity = model.elementById('cls_entity')!;
    expect(entity.packageId, 'pkg_domain');
    expect(entity.kind, UmlElementKind.abstractClass);
    expect(entity.attributes.single.visibility, UmlVisibility.protected);
    expect(entity.operations.single.visibility, UmlVisibility.public);

    final order = model.elementById('cls_order')!;
    expect(order.packageId, 'pkg_domain');
    expect(order.attributes.single.visibility, UmlVisibility.private);
    expect(order.operations.single.visibility, UmlVisibility.package);

    final statusEnum = model.elementById('enum_status')!;
    expect(statusEnum.kind, UmlElementKind.enumeration);
    expect(statusEnum.literals, <String>['PENDING', 'PAID', 'SHIPPED']);

    final gen = model.relationshipById('gen_1')!;
    expect(gen.kind, UmlRelationshipKind.generalization);
    expect(gen.sourceId, 'cls_order');
    expect(gen.targetId, 'cls_entity');

    final assoc = model.relationshipById('assoc_items')!;
    expect(assoc.kind, UmlRelationshipKind.composition);
    expect(assoc.sourceId, 'cls_order');
    expect(assoc.targetId, 'cls_item');
    expect(assoc.sourceRole, 'order');
    expect(assoc.targetRole, 'items');
    expect(assoc.sourceMultiplicity, '1');
    expect(assoc.targetMultiplicity, '1..*');
  });

  test('UmlSvgExporter renders class compartments, sequence lifelines/messages, timing waveforms, and relationship markers', () {
    final c1 = UmlElement(
      id: 'c1',
      name: 'Order',
      kind: UmlElementKind.umlClass,
      attributes: <UmlAttribute>[UmlAttribute(name: 'total', type: 'double', visibility: UmlVisibility.private)],
      operations: <UmlOperation>[UmlOperation(name: 'pay', returnType: 'bool', visibility: UmlVisibility.public)],
    );
    final c2 = UmlElement(id: 'c2', name: 'LineItem', kind: UmlElementKind.umlClass);
    final rel = UmlRelationship(
      id: 'r1',
      kind: UmlRelationshipKind.composition,
      sourceId: 'c1',
      targetId: 'c2',
      label: 'items',
      sourceMultiplicity: '1',
      targetMultiplicity: '1..*',
      sourceRole: 'parent',
      targetRole: 'children',
    );
    final clsDiag = UmlDiagram(
      id: 'd_cls',
      name: 'Class',
      kind: UmlDiagramKind.classDiagram,
      nodes: <UmlDiagramNode>[
        UmlDiagramNode(elementId: 'c1', x: 20, y: 20, width: 180, height: 120),
        UmlDiagramNode(elementId: 'c2', x: 300, y: 20, width: 180, height: 100),
      ],
      edges: <UmlDiagramEdge>[UmlDiagramEdge(relationshipId: 'r1')],
    );

    final ll1 = UmlElement(id: 'l1', name: ':Client', kind: UmlElementKind.lifeline);
    final ll2 = UmlElement(id: 'l2', name: ':Server', kind: UmlElementKind.lifeline);
    final msg = UmlRelationship(
      id: 'm1',
      kind: UmlRelationshipKind.asyncMessage,
      sourceId: 'l1',
      targetId: 'l2',
      label: 'request()',
    );
    final seqDiag = UmlDiagram(
      id: 'd_seq',
      name: 'Seq',
      kind: UmlDiagramKind.sequenceDiagram,
      nodes: <UmlDiagramNode>[
        UmlDiagramNode(elementId: 'l1', x: 40, y: 40, width: 120, height: 260),
        UmlDiagramNode(elementId: 'l2', x: 260, y: 40, width: 120, height: 260),
      ],
      edges: <UmlDiagramEdge>[UmlDiagramEdge(relationshipId: 'm1', messageY: 140)],
    );

    final timeline = UmlElement(
      id: 't1',
      name: 'Session',
      kind: UmlElementKind.timingTimeline,
      timingIntervals: <UmlTimingInterval>[
        UmlTimingInterval(stateName: 'Idle', startTick: 0, endTick: 2),
        UmlTimingInterval(stateName: 'Active', startTick: 2, endTick: 5),
      ],
    );
    final timeDiag = UmlDiagram(
      id: 'd_time',
      name: 'Timing',
      kind: UmlDiagramKind.timingDiagram,
      nodes: <UmlDiagramNode>[UmlDiagramNode(elementId: 't1', x: 20, y: 20, width: 600, height: 120)],
    );

    final model = UmlModel(
      id: 'm_svg',
      elements: <UmlElement>[c1, c2, ll1, ll2, timeline],
      relationships: <UmlRelationship>[rel, msg],
      diagrams: <UmlDiagram>[clsDiag, seqDiag, timeDiag],
    );
    const exporter = UmlSvgExporter();

    final clsSvg = exporter.export(model, clsDiag);
    expect(clsSvg, contains('- total: double'));
    expect(clsSvg, contains('+ pay(): bool'));
    expect(clsSvg, contains('<polygon'));
    expect(clsSvg, contains('1..*'));
    expect(clsSvg, contains('children'));

    final seqSvg = exporter.export(model, seqDiag);
    expect(seqSvg, contains('stroke-dasharray="6,4"'));
    expect(seqSvg, contains('request()'));

    final timeSvg = exporter.export(model, timeDiag);
    expect(timeSvg, contains('<path d="M'));
    expect(timeSvg, contains('Idle'));
    expect(timeSvg, contains('Active'));
  });
}
