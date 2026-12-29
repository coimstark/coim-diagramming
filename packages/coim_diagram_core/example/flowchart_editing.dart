import 'package:coim_diagram_core/flowchart_editing.dart';

void main() {
  final m = HeadlessFlowchartModeler()..createBlankFlowchart(name: 'Demo');
  final a = m.flowchartModeling.createNode(label: 'Start', kind: FlowchartNodeKind.terminator);
  final b = m.flowchartModeling.createNode(label: 'Work', kind: FlowchartNodeKind.process);
  m.flowchartModeling.connect(a.id, b.id);
  print(m.exportMermaid());
  m.dispose();
}
