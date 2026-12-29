import 'package:coim_diagram_core/cmmn_editing.dart';

void main() {
  final modeler = HeadlessCmmnModeler()..createBlankCase(name: 'Claim Case');
  final stage = modeler.cmmnModeling.createStage(name: 'Review');
  final task = modeler.cmmnModeling.createTask(
    name: 'Approve',
    taskKind: CmmnTaskKind.human,
    parentStageId: stage.id,
  );
  print('Created ${task.id} inside ${stage.id}');
  modeler.dispose();
}
