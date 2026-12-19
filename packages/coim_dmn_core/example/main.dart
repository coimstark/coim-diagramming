import 'package:coim_dmn_core/coim_dmn_core.dart';

void main() {
  final defs = DmnDefinitions(
    id: 'defs_1',
    name: 'Dish Example',
    decisions: [
      DmnDecision(
        id: 'dish',
        name: 'Dish',
        decisionLogic: DmnDecisionTable(
          id: 'dt_dish',
          hitPolicy: DmnHitPolicy.unique,
          inputs: [
            DmnInputClause(id: 'in_season', label: 'Season', expression: 'season', typeRef: 'string'),
          ],
          outputs: [
            DmnOutputClause(id: 'out_dish', label: 'Dish', name: 'dish', typeRef: 'string'),
          ],
          rules: [
            DmnDecisionRule(id: 'r1', inputEntries: ['"Winter"'], outputEntries: ['"Roastbeef"']),
          ],
        ),
      ),
    ],
  );
  final xml = const DmnXmlCodec().encode(defs);
  print(xml);
}
