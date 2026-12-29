import 'package:coim_diagram_core/erd_collab.dart';
import 'package:coim_diagram_core/erd_editing.dart';

void main() {
  final modeler = HeadlessErdModeler()..createBlankSchema(name: 'Demo');
  final adapter = ErdCollabAdapter(
    modeler: modeler,
    documentId: 'erd_demo',
    clientId: 'c1',
    userId: 'u1',
  );
  // ignore: avoid_print
  print('ERD snapshot bytes: ${adapter.exportSnapshot().length}');
  adapter.dispose();
  modeler.dispose();
}
