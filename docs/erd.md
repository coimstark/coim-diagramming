# Coim ERD Domain Guide

The ERD domain proves the Coim foundation is genuinely domain-independent: zero
BPMN, FEEL, or collaboration code is imported anywhere under `coim_erd_core`,
`coim_erd_modeler`, `coim_flutter_erdviewer`, or `coim_flutter_erd`.

## Packages

- **`coim_erd_core`** (pure Dart): `ErdSchemaDocument`, `ErdTable`, `ErdColumn`,
  `ErdRelationship`, `ErdIndex`, `ErdCheckConstraint`, `ErdNote`, `ErdGroup`,
  `ErdSqlParser` / `ErdSqlExporter` (`postgresql`, `mysql`, `sqlite`,
  `sqlServer`), lossless `ErdJsonCodec` (preserving dialect extensions),
  `ErdSceneBuilder` (`buildInto` + identity-preserving `syncInto`),
  `HeadlessErdViewer`, `ErdValidator`, `ErdSvgExporter`.
- **`coim_erd_modeler`** (pure Dart): `HeadlessErdModeler`, `ErdModeling`
  (CRUD, `materializeManyToMany`, column reorder, indexes, checks, notes,
  groups), `ErdRules`, `ErdLayouter` (including right-side orthogonal
  self-reference loops), `ErdUpdater`, `ErdAutoLayout` (schema grouping +
  layered topological layout).
- **`coim_flutter_erdviewer`** (Flutter viewer): `CoimErdViewer.{sql,json,asset,memory,schema,controller}`,
  `CoimErdViewerController`, Crow's Foot `ErdElementRenderer` with column-level
  anchors, Physical/Logical mode toggle, `CoimErdSearchOverlay`, `ErdPngExporter`.
- **`coim_flutter_erd`** (Flutter full SDK, re-exports viewer):
  `CoimErdEditor.{sql,json,asset,memory,schema,blank}`, `CoimErdController`,
  adaptive `ErdInspectorPanel` (desktop sidebar / mobile contextual bar + sheet).

## Key Behaviors

- **Undo/Redo Integrity**: `ErdSceneBuilder.syncInto` reconciles in place when
  root IDs match, never firing `'diagram.clear'`, so mixed `elements.move` and
  `erd.schema.mutate` commands maintain full object identity and undo/redo
  symmetry.
- **SQL Dialect Round-Trips**: Supports PostgreSQL schemas & partial indexes,
  MySQL backticks & `AUTO_INCREMENT`/`ENGINE=InnoDB`, SQLite `AUTOINCREMENT` &
  inline FKs, and SQL Server brackets & `IDENTITY(1,1)`.
