import 'package:coim_erd_modeler/coim_erd_modeler.dart';

void main() {
  final modeler = HeadlessErdModeler();
  modeler.createBlankSchema(name: 'Demo');
  final users = modeler.erdModeling.createTable(name: 'users', x: 80, y: 80);
  final roles = modeler.erdModeling.createTable(name: 'roles', x: 420, y: 80);
  final junction = modeler.erdModeling.materializeManyToMany(
    tableAId: users.id,
    tableBId: roles.id,
  );
  print(
    'Created junction ${junction.name} with ${junction.columns.length} cols, rels=${modeler.document!.relationships.length}',
  );
  modeler.undo();
  print('After undo tables=${modeler.document!.tables.length}');
  modeler.dispose();
}
