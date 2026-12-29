import 'package:coim_diagram_core/uml_editing.dart';

void main() {
  final m = HeadlessUmlModeler()..createBlankModel(name: 'Shop');
  final cls = m.umlModeling.createElement(name: 'Order', kind: UmlElementKind.umlClass);
  print('Created UML class ${cls.id} in ${m.activeDiagram?.kind.displayName}');
  m.dispose();
}
