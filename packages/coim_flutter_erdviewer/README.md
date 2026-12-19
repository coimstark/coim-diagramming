# coim_flutter_erdviewer

**Tier 3 · Public Lightweight ERD Viewer** · Part of the [Coim Native Diagramming Ecosystem](https://diagrams.coim.uk)

Lightweight native Flutter Crow's Foot ERD viewer (`CoimErdViewer`) supporting PostgreSQL, MySQL, SQLite, and SQL Server DDL, JSON, files, documents, table/column navigation, search, and zero editor, BPMN, or WebView dependencies.

## Installation

```sh
flutter pub add coim_flutter_erdviewer
```

## Integration Examples

### 1. Table & Column Exploration from API DDL

```dart
import 'package:coim_flutter_erdviewer/erdviewer.dart';
import 'package:flutter/material.dart';

class SchemaExplorer extends StatefulWidget {
  const SchemaExplorer({super.key, required this.ddlFromBackend});
  final String ddlFromBackend;

  @override
  State<SchemaExplorer> createState() => _SchemaExplorerState();
}

class _SchemaExplorerState extends State<SchemaExplorer> {
  final _ctrl = CoimErdViewerController();

  @override
  void initState() {
    super.initState();
    _ctrl.importSql(widget.ddlFromBackend, dialect: ErdDialect.postgresql);
    _ctrl.focusTable('orders');
    _ctrl.focusColumn('orders', 'customer_id');
    _ctrl.setTableBadge('orders', '1.2M rows');
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CoimErdViewer(
      controller: _ctrl,
      emptyBuilder: (_) => const Center(child: Text('No schema loaded')),
      onSelectionChanged: (sel) => debugPrint('Selected: ${sel.length}'),
    );
  }
}
```

### 2. Local File, Memory Bytes, JSON, or Document

```dart
CoimErdViewer.file(File('/path/to/schema.sql'));
CoimErdViewer.memory(rawBytes);
const CoimErdViewer.sql('CREATE TABLE users (id BIGSERIAL PRIMARY KEY);');
CoimErdViewer.json(jsonPayload);
```

## Capabilities

- Constructors: `CoimErdViewer`, `.sql`, `.json`, `.document`, `.asset`, `.memory`, and `.file`
- Controller APIs: `importSql`, `importJson`, `importBytes`, `importFile`, `hasDocument`, `focusTable`, `focusColumn`, `selectTable`, `clearSelection`, `clearHighlightedTables`, `setTableBadge`/`removeTableBadge`/`clearAllBadges`
- `customRenderers`, `loadingBuilder`, `emptyBuilder`, `onError`, and `onSelectionChanged`
- Strictly zero BPMN, FEEL, editing engine, or collaboration dependencies

## License & Attribution

Original Coim source code is licensed under the [MIT License](LICENSE). See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).
