import 'package:coim_dmn_modeler/coim_dmn_modeler.dart';

void main() {
  final m = HeadlessDmnModeler()..createBlankDiagram();
  final dec = m.dmnModeling.createDecision(name: 'Discount', x: 180, y: 120);
  m.dmnModeling.addInputClause(dec.id, label: 'Amount', expression: 'amount', typeRef: 'number');
  m.dmnModeling.addOutputClause(dec.id, label: 'Rate', name: 'discount', typeRef: 'number');
  m.dmnModeling.addRule(dec.id, inputEntries: ['>= 100'], outputEntries: ['0.15']);
  m.dmnModeling.addRule(dec.id, inputEntries: ['< 100'], outputEntries: ['0.05']);
  final result = m.evaluate({'amount': 250});
  print(result.outputs);
  m.dispose();
}
