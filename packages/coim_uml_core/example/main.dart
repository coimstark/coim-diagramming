import 'package:coim_uml_core/coim_uml_core.dart';

void main() {
  final model = UmlModel(id: 'Model_1', name: 'Shop');
  final user = UmlElement(
    id: 'cls_user',
    name: 'User',
    kind: UmlElementKind.umlClass,
    attributes: <UmlAttribute>[UmlAttribute(name: 'email', type: 'String')],
  );
  model.elements.add(user);
  final diag = UmlDiagram(
    id: 'diag_cls',
    name: 'Domain Classes',
    kind: UmlDiagramKind.classDiagram,
    nodes: <UmlDiagramNode>[UmlDiagramNode(elementId: user.id, x: 80, y: 80)],
  );
  model.diagrams.add(diag);
  print('XMI length: ${const UmlXmiCodec().encode(model).length}');
}
