import 'package:coim_erd_collab/coim_erd_collab.dart';
import 'package:coim_erd_modeler/coim_erd_modeler.dart';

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
