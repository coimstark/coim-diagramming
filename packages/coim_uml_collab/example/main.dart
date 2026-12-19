import 'package:coim_uml_collab/coim_uml_collab.dart';
import 'package:coim_uml_modeler/coim_uml_modeler.dart';

void main() {
  final m = HeadlessUmlModeler()..createBlankModel(name: 'Shop');
  final a = UmlCollabAdapter(modeler: m, documentId: 'uml_1', clientId: 'c1', userId: 'alice');
  m.umlModeling.createElement(name: 'Cart', kind: UmlElementKind.umlClass);
  print('UML snapshot bytes: ${a.exportSnapshot().length}');
  a.dispose();
  m.dispose();
}
