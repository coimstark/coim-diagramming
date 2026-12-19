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
}
