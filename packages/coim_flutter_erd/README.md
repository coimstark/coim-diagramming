# coim_flutter_erd

**Tier 4 · Public Full ERD SDK** · Part of the [Coim Native Diagramming Ecosystem](https://diagrams.coim.uk)

Full native Flutter ERD SDK (re-exporting `coim_flutter_erdviewer`) with adaptive modeling, SQL DDL import/export (PostgreSQL/MySQL/SQLite/SQL Server), relationships, auto-layout, and diagnostics.

## Why Choose `coim_flutter_erd`

Complete native database schema modeling inside Flutter applications across mobile, tablet, and desktop — zero BPMN dependencies and zero WebView.

## Installation

```sh
flutter pub add coim_flutter_erd
```

## Quick Start

```dart
import 'package:coim_flutter_erd/erd.dart';
import 'package:flutter/material.dart';

class SchemaEditorPage extends StatelessWidget {
  const SchemaEditorPage({super.key});

  @override
  Widget build(BuildContext context) {
    const sql = '''
CREATE TABLE users (id BIGSERIAL PRIMARY KEY, email VARCHAR(255) NOT NULL UNIQUE);
CREATE TABLE orders (id BIGSERIAL PRIMARY KEY, user_id BIGINT NOT NULL REFERENCES users(id));
''';
    return const Scaffold(body: CoimErdEditor.sql(sql));
  }
}
```

## Integration Examples (Beyond `.asset()`)

```dart
// Load from backend DDL, local File, or memory bytes
final ctrl = CoimErdController();
ctrl.importSql(ddlFromBackend, dialect: ErdDialect.postgresql);
await ctrl.importFile(File('/path/to/schema.sql'));
ctrl.focusTable('orders');
ctrl.focusColumn('orders', 'customer_id');
ctrl.setTableBadge('orders', 'PK/FK');

// Customize chrome, renderers, and callbacks
CoimErdEditor(
  controller: ctrl,
  readOnly: false,
  customRenderers: const [],
  emptyBuilder: (_) => const Center(child: Text('No schema loaded')),
  onSelectionChanged: (sel) => debugPrint('Selected: ${sel.length}'),
  toolbarBuilder: (ctx, c) => MyToolbar(controller: c),
  inspectorBuilder: (ctx, c) => MyInspector(controller: c),
);
```

## Capabilities

- Adaptive `CoimErdEditor` with table/column inspectors, constraint/index editors, and touch-friendly relationship creation
- Multi-dialect SQL DDL import/export (PostgreSQL, MySQL, SQLite, SQL Server) and lossless JSON codec
- Composite keys, self-referencing & M:N junction helpers, schema namespaces, notes, groups, and auto-layout
- SVG/PNG export, validation diagnostics, and full undo/redo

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

- **Excluded dependencies:** Strictly excludes BPMN, FEEL, and collaboration packages.
- **Related packages:**
- `coim_flutter_erdviewer` (lightweight read-only viewer)
- `coim_erd_collab` + `coim_flutter_collab` (optional live collab)

## Documentation & Links

- Website & Guides: [https://diagrams.coim.uk](https://diagrams.coim.uk)
- API Reference: [https://diagrams.coim.uk/api/coim_flutter_erd/](https://diagrams.coim.uk/api/coim_flutter_erd/)
- Source Code: [https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_flutter_erd](https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_flutter_erd)
- Issue Tracker: [https://github.com/coimstark/coim-diagramming/issues](https://github.com/coimstark/coim-diagramming/issues)

## License & Attribution

Original Coim source code is licensed under the [MIT License](LICENSE). See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for upstream notices and provenance.
