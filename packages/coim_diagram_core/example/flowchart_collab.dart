import 'package:coim_diagram_core/flowchart_collab.dart';
import 'package:coim_diagram_core/flowchart_editing.dart';

void main() {
  final m = HeadlessFlowchartModeler()..createBlankFlowchart();
  final a = FlowchartCollabAdapter(modeler: m, documentId: 'fc_1', clientId: 'c1', userId: 'alice');
  print(a.exportSnapshot().length);
  a.dispose();
  m.dispose();
}
