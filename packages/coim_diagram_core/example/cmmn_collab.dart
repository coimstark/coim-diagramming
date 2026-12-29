import 'package:coim_diagram_core/cmmn_collab.dart';
import 'package:coim_diagram_core/cmmn_editing.dart';

void main() {
  final m = HeadlessCmmnModeler()..createBlankCase(name: 'Claim');
  final a = CmmnCollabAdapter(
    modeler: m,
    documentId: 'cmmn_1',
    clientId: 'c_1',
    userId: 'alice',
  );
  m.cmmnModeling.createTask(name: 'Assess');
  print('CMMN snapshot bytes: ${a.exportSnapshot().length}');
  a.dispose();
  m.dispose();
}
