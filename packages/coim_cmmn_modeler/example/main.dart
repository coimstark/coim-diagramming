import 'package:coim_cmmn_modeler/coim_cmmn_modeler.dart';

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
