import 'package:coim_erd_core/coim_erd_core.dart';

void main() {
  const sql = '''
CREATE TABLE users (
  id BIGSERIAL PRIMARY KEY,
  email VARCHAR(255) NOT NULL UNIQUE
);
CREATE TABLE orders (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  total NUMERIC(12,2) NOT NULL DEFAULT 0
);
''';
  final viewer = HeadlessErdViewer();
  viewer.importSql(sql, dialect: ErdDialect.postgresql);
  print(
    'Tables: ${viewer.document!.tables.length}, Relationships: ${viewer.document!.relationships.length}',
  );
  viewer.dispose();
}
