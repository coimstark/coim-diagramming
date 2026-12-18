import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_erd_modeler/coim_erd_modeler.dart';
import 'package:test/test.dart';

void main() {
  test(
    'ERD CRUD, M:N materialization, self-ref routing, and undo/redo symmetry',
    () {
      final modeler = HeadlessErdModeler();
      modeler.createBlankSchema(name: 'Commerce');

      final users = modeler.erdModeling.createTable(
        name: 'users',
        schema: 'auth',
        x: 80,
        y: 80,
      );
      final roles = modeler.erdModeling.createTable(
        name: 'roles',
        schema: 'auth',
        x: 420,
        y: 80,
      );
      modeler.erdModeling.addColumn(
        users.id,
        name: 'email',
        dataType: 'VARCHAR(255)',
        isUnique: true,
        isNullable: false,
      );
      modeler.erdModeling.addColumn(
        roles.id,
        name: 'title',
        dataType: 'VARCHAR(80)',
        isNullable: false,
      );

      // Materialize M:N junction table atomically
      final junction = modeler.erdModeling.materializeManyToMany(
        tableAId: users.id,
        tableBId: roles.id,
        junctionTableName: 'user_roles',
      );
      expect(modeler.document!.tables, hasLength(3));
      expect(modeler.document!.relationships, hasLength(2));
      expect(junction.primaryKeyColumns, hasLength(2));
      expect(junction.columns.every((c) => c.isForeignKey), isTrue);

      // Self-referencing relationship routes with a right-side orthogonal loop
      final mgrCol = modeler.erdModeling.addColumn(
        users.id,
        name: 'manager_id',
        dataType: 'BIGINT',
      );
      final selfRel = modeler.erdModeling.createRelationship(
        sourceTableId: users.id,
        sourceColumnIds: <String>[mgrCol.id],
        targetTableId: users.id,
        targetColumnIds: <String>[users.primaryKeyColumns.first.id],
      );
      final selfConn =
          modeler.elementRegistry.get(selfRel.id)! as DiagramConnection;
      expect(selfConn.waypoints.length, 4);
      expect(selfConn.waypoints[1].x, greaterThan(users.x + users.width));

      // Rules disallow connecting notes
      final note = modeler.erdModeling.createNote(text: 'Audit', x: 80, y: 400);
      expect(
        modeler.erdRules.canConnect(
          modeler.elementRegistry.get(users.id)!,
          modeler.elementRegistry.get(note.id)!,
        ),
        isFalse,
      );

      // Observe committed execute & redo transactions via CommandStack hook
      final txObserved = <String>[];
      modeler.commandStack.onTransactionCommitted = (_, actions, _, trigger) {
        txObserved.add('$trigger:${actions.first['command']}');
      };
      modeler.runAutoLayout();
      expect(modeler.document!.groups.any((g) => g.schema == 'auth'), isTrue);
      expect(txObserved, contains('execute:erd.schema.mutate'));

      modeler.undo();
      expect(modeler.document!.groups, isEmpty);

      modeler.redo();
      expect(modeler.document!.groups.any((g) => g.schema == 'auth'), isTrue);
      expect(txObserved, contains('redo:erd.schema.mutate'));

      modeler.dispose();
    },
  );

  test(
    'column anchor updates on reorder and delete cleans dangling relationships',
    () {
      final modeler = HeadlessErdModeler();
      modeler.createBlankSchema();
      final a = modeler.erdModeling.createTable(name: 'a', x: 60, y: 60);
      final b = modeler.erdModeling.createTable(name: 'b', x: 400, y: 60);
      final fk = modeler.erdModeling.addColumn(
        b.id,
        name: 'a_id',
        dataType: 'BIGINT',
      );
      final rel = modeler.erdModeling.createRelationship(
        sourceTableId: b.id,
        sourceColumnIds: <String>[fk.id],
        targetTableId: a.id,
      );
      final beforeY =
          (modeler.elementRegistry.get(rel.id)! as DiagramConnection)
              .waypoints
              .first
              .y;
      modeler.erdModeling.reorderColumn(b.id, 1, 0);
      final afterY = (modeler.elementRegistry.get(rel.id)! as DiagramConnection)
          .waypoints
          .first
          .y;
      expect(afterY, lessThan(beforeY));

      modeler.erdModeling.removeColumn(b.id, fk.id);
      expect(modeler.document!.relationships, isEmpty);

      modeler.undo();
      expect(modeler.document!.relationships, hasLength(1));
      modeler.dispose();
    },
  );

  test(
    'mixed elements.move and schema mutations preserve identity and undo/redo',
    () {
      final modeler = HeadlessErdModeler();
      modeler.createBlankSchema(name: 'MixedUndo');
      final t = modeler.erdModeling.createTable(name: 'orders', x: 100, y: 120);
      final shape = modeler.elementRegistry.get(t.id)! as DiagramShape;
      modeler.selection.select(shape);

      modeler.commandStack.execute('elements.move', <String, Object?>{
        'shapes': <DiagramElement>[shape],
        'delta': const DiagramPoint(50, 40),
      });
      expect(shape.x, 150);
      expect(shape.y, 160);
      expect((shape.businessObject! as ErdTable).x, 150);
      expect((shape.businessObject! as ErdTable).y, 160);

      modeler.erdModeling.addColumn(
        t.id,
        name: 'total',
        dataType: 'NUMERIC(12,2)',
      );
      final afterColShape = modeler.elementRegistry.get(t.id)! as DiagramShape;
      expect(identical(afterColShape, shape), isTrue);
      expect(modeler.selection.isSelected(shape), isTrue);
      expect(modeler.document!.tableById(t.id)!.columns, hasLength(2));
      expect((afterColShape.businessObject! as ErdTable).columns, hasLength(2));

      // Undo addColumn
      modeler.undo();
      expect(modeler.document!.tableById(t.id)!.columns, hasLength(1));
      expect(shape.x, 150);
      expect(shape.y, 160);
      expect((shape.businessObject! as ErdTable).columns, hasLength(1));

      // Undo elements.move
      modeler.undo();
      expect(shape.x, 100);
      expect(shape.y, 120);
      expect((shape.businessObject! as ErdTable).x, 100);
      expect((shape.businessObject! as ErdTable).y, 120);

      // Redo elements.move
      modeler.redo();
      expect(shape.x, 150);
      expect(shape.y, 160);
      expect((shape.businessObject! as ErdTable).x, 150);

      // Redo addColumn
      modeler.redo();
      expect(modeler.document!.tableById(t.id)!.columns, hasLength(2));
      expect(shape.x, 150);
      expect(shape.y, 160);
      expect((shape.businessObject! as ErdTable).columns, hasLength(2));

      modeler.dispose();
    },
  );
}
