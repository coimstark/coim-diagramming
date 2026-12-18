# coim_flutter_erdviewer

**Tier 3 · Public Lightweight ERD Viewer** · Part of the [Coim Native Diagramming Ecosystem](https://diagrams.coim.uk)

Lightweight native Flutter Crow's Foot ERD viewer (`CoimErdViewer`) supporting SQL/JSON/document loading, column inspection, search, minimap, and zero editor, BPMN, or WebView dependencies.

## Why Choose `coim_flutter_erdviewer`

Ideal for database documentation portals, admin tools, and mobile schema browsers that only need read-only ERD inspection. Smaller footprint and fewer packages than `coim_flutter_erd`.

## Installation

```sh
flutter pub add coim_flutter_erdviewer
```

## Quick Start

```dart
import 'package:coim_flutter_erdviewer/erdviewer.dart';
import 'package:flutter/material.dart';

class SchemaPreview extends StatelessWidget {
  const SchemaPreview({super.key});

  @override
  Widget build(BuildContext context) {
    const sql = '''
CREATE TABLE users (id BIGSERIAL PRIMARY KEY, email VARCHAR(255) NOT NULL);
CREATE TABLE orders (id BIGSERIAL PRIMARY KEY, user_id BIGINT NOT NULL REFERENCES users(id));
''';
    return const Scaffold(body: CoimErdViewer.sql(sql));
  }
}
```

## Capabilities

- Constructors: `CoimErdViewer.sql`, `.json`, `.document`, `.asset`, `.memory`, and `.controller`
- Column-level anchor rendering with Crow's Foot cardinality, search, pan/zoom, minimap, and tap callbacks
- Logical/physical modeling display, light/dark themes, and optional `foregroundPainter`/`overlayBuilder` slots
- Strictly zero BPMN, FEEL, editing engine, or collaboration dependencies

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

- **Excluded dependencies:** Strictly excludes `coim_erd_modeler`, `coim_diagram_core`, `coim_diagram_flutter`, all BPMN/FEEL packages, and collaboration.
- **Related packages:**
- `coim_flutter_erd` (full ERD SDK, re-exports this viewer)

## Documentation & Links

- Website & Guides: [https://diagrams.coim.uk](https://diagrams.coim.uk)
- API Reference: [https://diagrams.coim.uk/api/coim_flutter_erdviewer/](https://diagrams.coim.uk/api/coim_flutter_erdviewer/)
- Source Code: [https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_flutter_erdviewer](https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_flutter_erdviewer)
- Issue Tracker: [https://github.com/coimstark/coim-diagramming/issues](https://github.com/coimstark/coim-diagramming/issues)

## License & Attribution

Original Coim source code is licensed under the [MIT License](LICENSE). See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for upstream notices and provenance.
