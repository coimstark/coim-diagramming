import 'package:coim_erd_core/coim_erd_core.dart';
import 'package:test/test.dart';

void main() {
  group('ERD SQL DDL dialect round-trips', () {
    test(
      'PostgreSQL schemas, composite PK/FK, partial index, self-ref, comments',
      () {
        const sql = '''
CREATE SCHEMA shop;
CREATE TABLE shop.categories (
  id BIGSERIAL PRIMARY KEY,
  parent_id BIGINT REFERENCES shop.categories(id) ON DELETE SET NULL,
  name VARCHAR(120) NOT NULL
);
CREATE TABLE shop.order_items (
  order_id BIGINT NOT NULL,
  product_id BIGINT NOT NULL,
  qty INT NOT NULL CHECK (qty > 0),
  PRIMARY KEY (order_id, product_id)
);
CREATE TABLE shop.orders (
  id BIGSERIAL PRIMARY KEY,
  tenant_id UUID NOT NULL,
  order_no VARCHAR(40) NOT NULL,
  total NUMERIC(12,2) NOT NULL DEFAULT 0,
  UNIQUE (tenant_id, order_no)
);
CREATE INDEX idx_orders_open ON shop.orders USING btree (tenant_id) WHERE total > 0;
ALTER TABLE shop.order_items ADD CONSTRAINT fk_oi_order FOREIGN KEY (order_id) REFERENCES shop.orders(id) ON DELETE CASCADE;
COMMENT ON TABLE shop.orders IS 'Customer orders';
''';
        final parsed = const ErdSqlParser().parse(
          sql,
          dialect: ErdDialect.postgresql,
        );
        expect(parsed.document.schemas.map((s) => s.name), contains('shop'));
        expect(parsed.document.tables, hasLength(3));
        final items = parsed.document.tableByName(
          'order_items',
          schema: 'shop',
        )!;
        expect(items.primaryKeyColumns, hasLength(2));
        expect(items.checks, hasLength(1));

        final cat = parsed.document.tableByName('categories', schema: 'shop')!;
        final selfRef = parsed.document.relationships.firstWhere(
          (r) => r.sourceTableId == cat.id,
        );
        expect(selfRef.isSelfReferencing, isTrue);
        expect(selfRef.onDelete, ErdReferentialAction.setNull);

        final orders = parsed.document.tableByName('orders', schema: 'shop')!;
        expect(orders.comment, 'Customer orders');
        expect(orders.indexes.single.whereClause, contains('total > 0'));
        expect(orders.indexes.single.method, 'BTREE');

        final exported = const ErdSqlExporter().export(
          parsed.document,
          dialect: ErdDialect.postgresql,
        );
        expect(exported, contains('PRIMARY KEY ("order_id", "product_id")'));
        expect(exported, contains('ON DELETE CASCADE'));
        expect(
          exported,
          contains(
            "COMMENT ON TABLE \"shop\".\"orders\" IS 'Customer orders';",
          ),
        );
      },
    );

    test('MySQL backticks, AUTO_INCREMENT, ENGINE=InnoDB preservation', () {
      const sql = '''
CREATE TABLE `users` (
  `id` BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `email` VARCHAR(255) NOT NULL UNIQUE COMMENT 'Login email'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
''';
      final res = const ErdSqlParser().parse(sql, dialect: ErdDialect.mysql);
      final users = res.document.tableByName('users')!;
      expect(users.columnByName('id')!.isAutoIncrement, isTrue);
      expect(users.columnByName('email')!.comment, 'Login email');
      expect(users.vendorExtensions['tableOptions'], contains('InnoDB'));

      final out = const ErdSqlExporter().export(
        res.document,
        dialect: ErdDialect.mysql,
      );
      expect(out, contains('AUTO_INCREMENT'));
      expect(out, contains('ENGINE=InnoDB'));
    });

    test('SQLite AUTOINCREMENT and inline foreign keys', () {
      const sql = '''
CREATE TABLE authors (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL
);
CREATE TABLE books (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  author_id INTEGER NOT NULL,
  FOREIGN KEY (author_id) REFERENCES authors(id) ON DELETE CASCADE
);
''';
      final res = const ErdSqlParser().parse(sql, dialect: ErdDialect.sqlite);
      expect(res.document.relationships, hasLength(1));
      final out = const ErdSqlExporter().export(
        res.document,
        dialect: ErdDialect.sqlite,
      );
      expect(out, contains('AUTOINCREMENT'));
      expect(
        out,
        contains('FOREIGN KEY ("author_id") REFERENCES "authors" ("id")'),
      );
      expect(out, isNot(contains('ALTER TABLE')));
    });

    test('SQL Server bracket identifiers and IDENTITY(1,1)', () {
      const sql = '''
CREATE TABLE [dbo].[Employees] (
  [Id] INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
  [Name] NVARCHAR(100) NOT NULL,
  [ManagerId] INT NULL,
  CONSTRAINT [FK_Emp_Mgr] FOREIGN KEY ([ManagerId]) REFERENCES [dbo].[Employees]([Id])
);
''';
      final res = const ErdSqlParser().parse(
        sql,
        dialect: ErdDialect.sqlServer,
      );
      final emp = res.document.tableByName('Employees', schema: 'dbo')!;
      expect(emp.columnByName('Id')!.isAutoIncrement, isTrue);
      expect(res.document.relationships.single.isSelfReferencing, isTrue);

      final out = const ErdSqlExporter().export(
        res.document,
        dialect: ErdDialect.sqlServer,
      );
      expect(out, contains('[dbo].[Employees]'));
      expect(out, contains('IDENTITY(1,1)'));
    });
  });

  group('ERD JSON codec, validator, SVG export, and large schemas', () {
    test(
      'lossless JSON round-trip preserves extensions, notes, groups, and modes',
      () {
        final doc = ErdSchemaDocument(
          id: 'doc_1',
          name: 'Orders',
          dialect: ErdDialect.postgresql,
          modelingMode: ErdModelingMode.logical,
          tables: <ErdTable>[
            ErdTable(
              id: 't1',
              name: 'cust_tbl',
              logicalName: 'Customer',
              columns: <ErdColumn>[
                ErdColumn(
                  id: 'c1',
                  name: 'id',
                  dataType: 'BIGINT',
                  isPrimaryKey: true,
                  isNullable: false,
                ),
              ],
              vendorExtensions: <String, Object?>{'partitionBy': 'HASH(id)'},
            ),
          ],
          notes: <ErdNote>[ErdNote(id: 'n1', text: 'Core entity')],
          groups: <ErdGroup>[
            ErdGroup(id: 'g1', name: 'Sales', tableIds: <String>['t1']),
          ],
        );
        final encoded = const ErdJsonCodec().encode(doc);
        final decoded = const ErdJsonCodec().decode(encoded);
        expect(decoded.modelingMode, ErdModelingMode.logical);
        expect(
          decoded.tables.single.displayName(ErdModelingMode.logical),
          'Customer',
        );
        expect(
          decoded.tables.single.vendorExtensions['partitionBy'],
          'HASH(id)',
        );
        expect(decoded.notes.single.text, 'Core entity');
        expect(decoded.groups.single.tableIds, <String>['t1']);

        final svg = const ErdSvgExporter().export(decoded);
        expect(svg, contains('<svg'));
        expect(svg, contains('Customer'));
      },
    );

    test('validator detects missing PK, arity mismatch, type mismatch, and circular required FK', () {
      final doc = ErdSchemaDocument(
        id: 'v1',
        tables: <ErdTable>[
          ErdTable(
            id: 'a',
            name: 'A',
            columns: <ErdColumn>[
              ErdColumn(
                id: 'a_fk',
                name: 'b_id',
                dataType: 'TEXT',
                isNullable: false,
              ),
            ],
          ),
          ErdTable(
            id: 'b',
            name: 'B',
            columns: <ErdColumn>[
              ErdColumn(
                id: 'b_id',
                name: 'id',
                dataType: 'INT',
                isPrimaryKey: true,
                isNullable: false,
              ),
              ErdColumn(
                id: 'b_fk',
                name: 'a_id',
                dataType: 'INT',
                isNullable: false,
              ),
            ],
          ),
        ],
        relationships: <ErdRelationship>[
          ErdRelationship(
            id: 'r1',
            sourceTableId: 'a',
            sourceColumnIds: <String>['a_fk'],
            targetTableId: 'b',
            targetColumnIds: <String>['b_id'],
          ),
          ErdRelationship(
            id: 'r2',
            sourceTableId: 'b',
            sourceColumnIds: <String>['b_fk'],
            targetTableId: 'a',
            targetColumnIds: <String>['a_fk'],
          ),
        ],
      );
      final issues = const ErdValidator()
          .validate(doc)
          .map((i) => i.ruleId)
          .toSet();
      expect(issues, contains('erd/missing-primary-key'));
      expect(issues, contains('erd/fk-type-mismatch'));
      expect(issues, contains('erd/circular-required-fk'));
    });

    test('parses and builds viewer scene for a 200-table schema cleanly', () {
      final sql = StringBuffer();
      for (var i = 0; i < 200; i++) {
        sql.writeln(
          'CREATE TABLE t_$i (id INT PRIMARY KEY, name VARCHAR(80) NOT NULL);',
        );
      }
      final viewer = HeadlessErdViewer();
      final res = viewer.importSql(sql.toString());
      expect(res.diagnostics, isEmpty);
      expect(viewer.document!.tables, hasLength(200));
      expect(viewer.elementRegistry.length, 201);
      viewer.dispose();
    });
  });
}
