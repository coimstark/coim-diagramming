# coim_erd_core

**Tier 2 · Pure-Dart ERD Core** · Part of the [Coim Native Diagramming Ecosystem](https://diagrams.coim.uk)

Domain-independent pure-Dart ERD schema model, PostgreSQL/MySQL/SQLite/SQL Server SQL DDL parser and exporter, JSON codec, validator, scene builder, and Crow's Foot SVG exporter.

## Why Choose `coim_erd_core`

Standalone database schema processing library proving Coim's generic diagram foundation is completely independent of BPMN. Zero BPMN, FEEL, editing, or Flutter dependencies.

## Installation

```sh
dart pub add coim_erd_core
```

## Quick Start

```dart
import 'package:coim_erd_core/coim_erd_core.dart';

void main() {
  const sql = '''
CREATE TABLE users (id BIGSERIAL PRIMARY KEY, email VARCHAR(255) NOT NULL UNIQUE);
CREATE TABLE orders (id BIGSERIAL PRIMARY KEY, user_id BIGINT NOT NULL REFERENCES users(id));
''';
  final parsed = const ErdSqlParser().parse(sql, dialect: ErdDialect.postgresql);
  print('Tables: ${parsed.document.tables.length}, SVG bytes: ${const ErdSvgExporter().export(parsed.document).length}');
}
```

## Capabilities

- Typed `ErdSchemaDocument`, tables, columns, PK/FK/unique/composite keys, indexes, check constraints, notes, groups, and relationships
- Dialect adapters for PostgreSQL, MySQL, SQLite, and SQL Server (SQL DDL parse & export) preserving dialect extensions
- Deterministic `ErdJsonCodec`, `ErdValidator`, `ErdSceneBuilder`, and `ErdSvgExporter` (Crow's Foot notation)
- Pure Dart — zero BPMN, FEEL, collaboration, or Flutter dependencies

## Platform Support

| Platform | Status | Runtime |
| --- | --- | --- |
| Android | Supported | Native Dart / Flutter (no WebView) |
| iOS & iPadOS | Supported | Native Dart / Flutter (no WebView) |
| macOS | Supported | Native Dart / Flutter (no WebView) |
| Windows | Supported | Native Dart / Flutter (no WebView) |
| Linux | Supported | Native Dart / Flutter (no WebView) |
| Web | Not supported | Native-only package |

## Ecosystem Boundaries

- **Excluded dependencies:** Strictly excludes BPMN, FEEL, collaboration, editing commands, and Flutter.
- **Related packages:**
- `coim_flutter_erdviewer` (read-only Flutter viewer)
- `coim_erd_modeler` (headless ERD editing)

## Documentation & Links

- Website & Guides: [https://diagrams.coim.uk](https://diagrams.coim.uk)
- API Reference: [https://diagrams.coim.uk/api/coim_erd_core/](https://diagrams.coim.uk/api/coim_erd_core/)
- Source Code: [https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_erd_core](https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_erd_core)
- Issue Tracker: [https://github.com/coimstark/coim-diagramming/issues](https://github.com/coimstark/coim-diagramming/issues)

## License & Attribution

Original Coim source code is licensed under the [MIT License](LICENSE). See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for upstream notices and provenance.
