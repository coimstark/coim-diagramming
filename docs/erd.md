# ERD

- **Model and formats** (`erd.dart`): `ErdSchemaDocument` with tables, columns, relationships,
  indexes, check constraints, notes, and groups; `ErdSqlParser` and `ErdSqlExporter` for
  PostgreSQL, MySQL, SQLite, and SQL Server; `ErdJsonCodec`; `ErdValidator`; `ErdSvgExporter`.
- **Editing** (`erd_editing.dart`): `HeadlessErdModeler` and `ErdModeling` for every change,
  including `materializeManyToMany`; `ErdAutoLayout`.
- **Viewer** (`erd_viewer.dart`): `CoimErdViewer` with Crow's Foot notation, a physical and a
  logical mode, search, and focus on tables and columns.
- **Editor** (`erd_editor.dart`): `CoimErdEditor` with an inspector that becomes a sheet on phones.

## SQL support

| Dialect | Also understood |
| --- | --- |
| PostgreSQL | Schemas, partial indexes, `BIGSERIAL` |
| MySQL | Backticks, `AUTO_INCREMENT`, `ENGINE=InnoDB` |
| SQLite | `AUTOINCREMENT`, inline foreign keys |
| SQL Server | Bracketed names, `IDENTITY(1,1)` |

Triggers and stored procedures are not modeled.
