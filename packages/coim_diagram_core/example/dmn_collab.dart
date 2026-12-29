import 'package:coim_diagram_core/dmn_collab.dart';
import 'package:coim_diagram_core/dmn_editing.dart';

void main() {
  final modeler = HeadlessDmnModeler()..createBlankDiagram(name: 'Credit Rules');
  final adapter = DmnCollabAdapter(
    modeler: modeler,
    documentId: 'dmn_example',
    clientId: 'client_1',
    userId: 'alice',
  );
  modeler.dmnModeling.createDecision(id: 'dec_tier', name: 'Tier');
  print('DMN snapshot length: ${adapter.exportSnapshot().length}');
  adapter.dispose();
  modeler.dispose();
}
