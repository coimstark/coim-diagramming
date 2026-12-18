# Coim Diagramming

Native **Dart & Flutter** diagramming ecosystem — **zero WebView, zero embedded browser, zero JavaScript runtime** in production.

**Coim** is the umbrella vendor brand for modular, pay-for-what-you-use, offline-first developer components. Diagramming is the first component category, shipping production-grade **BPMN 2.0.2** and **Entity-Relationship Diagram (ERD)** SDKs, lightweight read-only viewers, headless pure-Dart engines, and optional real-time collaboration across **Android, iOS, iPadOS, macOS, Windows, and Linux**.

- **Website & Docs:** [https://diagrams.coim.uk](https://diagrams.coim.uk)
- **Repository:** [https://github.com/coimstark/coim-diagramming](https://github.com/coimstark/coim-diagramming)
- **Verified pub.dev Publisher:** `coim.uk`
- **License:** MIT (original Coim code) · see [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md)

---

## Choose Only What You Need

Each diagram domain publishes **two primary public Flutter packages** — a lightweight read-only **viewer** and a **full SDK** (which re-exports its viewer). There is no separate modeler package.

| Need | Public Package | Import | `coim_*` Pkgs | AOT Delta (`macos_arm64`) |
| --- | --- | --- | ---: | ---: |
| Read-only BPMN 2.0.2 viewer | `coim_flutter_bpmnviewer` | `package:coim_flutter_bpmnviewer/bpmnviewer.dart` | 5 | **+4.82 MiB** |
| Full BPMN 2.0.2 SDK (viewer + editor) | `coim_flutter_bpmn` | `package:coim_flutter_bpmn/bpmn.dart` | 10 | +9.27 MiB |
| Read-only Crow's Foot ERD viewer | `coim_flutter_erdviewer` | `package:coim_flutter_erdviewer/erdviewer.dart` | 4 | **+3.88 MiB** |
| Full ERD SDK (viewer + editor) | `coim_flutter_erd` | `package:coim_flutter_erd/erd.dart` | 8 | +5.66 MiB |
| Live read-only BPMN monitoring | `coim_flutter_bpmnviewer` + `coim_flutter_collab` | viewer + presence/comments | 7 | +5.13 MiB |
| Full collaborative BPMN editor | `coim_flutter_bpmn` + `coim_flutter_collab` + `coim_bpmn_collab` | editor + live sync | 14 | +9.49 MiB |

Measurements come from standalone macOS `arm64 --release` consumer builds against release-form archives (`tools/benchmarks/measure_footprint.py`). Viewer-only consumers pull **zero** editing commands, simulation, linting, FEEL, Element Templates, or collaboration packages.

---

## Quick Start

### Lightweight BPMN Viewer

```dart
import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';
import 'package:flutter/material.dart';

Widget buildViewer() => const CoimBpmnViewer.asset('assets/process.bpmn');
```

### Full BPMN SDK

```dart
import 'package:coim_flutter_bpmn/bpmn.dart';
import 'package:flutter/material.dart';

Widget buildEditor() => const CoimBpmnEditor.asset('assets/process.bpmn');
```

### Lightweight ERD Viewer

```dart
import 'package:coim_flutter_erdviewer/erdviewer.dart';
import 'package:flutter/material.dart';

Widget buildErdViewer() => const CoimErdViewer.sql(
  'CREATE TABLE users (id BIGSERIAL PRIMARY KEY, email VARCHAR(255) NOT NULL);',
);
```

### Full ERD SDK

```dart
import 'package:coim_flutter_erd/erd.dart';
import 'package:flutter/material.dart';

Widget buildErdEditor() => const CoimErdEditor.blank();
```

---

## Screenshots

| Desktop BPMN Editor | Desktop ERD Editor |
| :---: | :---: |
| ![Coim BPMN Editor on macOS](docs/assets/screenshots/desktop_bpmn_editor.png) | ![Coim ERD Editor on macOS](docs/assets/screenshots/desktop_erd_editor.png) |

| Tablet (iPadOS) | Smartphone (iOS) |
| :---: | :---: |
| ![Coim BPMN Editor on iPad](docs/assets/screenshots/tablet_bpmn_editor.png) | ![Coim BPMN Viewer on iPhone](docs/assets/screenshots/mobile_bpmn_viewer.png) |

---

## Capabilities

### BPMN 2.0.2
- Lossless XML & BPMNDI round-trip preserving unknown vendor extensions (`coim_bpmn_moddle`)
- Process, Collaboration, Pools/Lanes, SubProcesses (expanded, collapsed, event, ad-hoc, transaction), Boundary Events, Gateways, Data Objects/Stores, Groups, Text Annotations, `color:*` / `bioc:*`
- OMG BPMN 2.0.2 Choreography & Conversation extensions (explicitly distinguished from upstream `bpmn-js` parity)
- Properties panels: Standard BPMN, Camunda 7, Camunda 8 / Zeebe, custom moddle descriptors
- Native JSON Element Templates (load, validate, apply, upgrade, remove)
- Native FEEL expression editor (syntax highlighting, diagnostics, autocomplete — no CodeMirror/JS)
- Native token simulation, `bpmnlint`-compatible linting, structural diagram diffing, auto-layout, SVG & PNG export

### ERD (Entity-Relationship Diagrams)
- Built on the exact same domain-independent `coim_diagram_*` engine (zero BPMN dependencies)
- Tables, columns, PK/FK/unique/composite keys, indexes, check constraints, notes, groups, schemas
- Crow's Foot notation with column-level connection anchors, 1:1, 1:N, M:N junction helpers, self-referencing relationships
- SQL DDL import/export adapters for **PostgreSQL**, **MySQL**, **SQLite**, and **SQL Server**, plus deterministic JSON codec, validator, auto-layout, and SVG/PNG export

### Optional Live Collaboration
- Domain-independent revisioned transaction model with optimistic local editing, idempotent `opId` sequencing, offline queues, explicit semantic conflict handling, and per-user undo/redo
- Ephemeral presence (touch selection badges on mobile, cursors on pointer devices), Follow Collaborator, element-level comment threads, and owner-gated version history
- Optional pure-Dart self-hosted reference server (`coim_collab_server`) with WebSocket transport, pluggable auth, server-side RBAC, snapshots, and JSONL persistence — see [`docs/server-deployment.md`](docs/server-deployment.md)

---

## Supported Platforms

| Platform | Status | Notes |
| --- | --- | --- |
| Android | Supported | Native Canvas, mobile-first touch gestures |
| iOS & iPadOS | Supported | Native Canvas, phone bottom sheets & tablet workspace |
| macOS | Supported | Metal Impeller desktop rendering, keyboard/mouse/trackpad |
| Windows | Supported | Native desktop build & integration test verified in CI |
| Linux | Supported | Native GTK3 desktop build & integration test verified in CI |
| Flutter Web | Not supported | Native-only SDK (docs website uses static HTML/CSS/JS) |

Requires **Dart `^3.14.0`** and **Flutter `>=3.50.0`**.

---

## Complete 19-Package Inventory (4 Acyclic Tiers)

| Tier | Package | Kind | Purpose |
| --- | --- | --- | --- |
| 1 | [`coim_diagram_scene`](packages/coim_diagram_scene) | Pure Dart | Domain-independent scene graph, geometry, spatial index, selection, search |
| 1 | [`coim_bpmn_moddle`](packages/coim_bpmn_moddle) | Pure Dart | BPMN 2.0.2, BPMNDI, Camunda 7, Zeebe & color metamodel + XML codec |
| 1 | [`coim_feel`](packages/coim_feel) | Pure Dart | FEEL parser, diagnostics, syntax tokens & autocomplete |
| 2 | [`coim_diagram_core`](packages/coim_diagram_core) | Pure Dart | Transactional command stack, undo/redo, rules, snapping, routing |
| 2 | [`coim_diagram_flutter_viewer`](packages/coim_diagram_flutter_viewer) | Flutter | Lightweight read-only Canvas renderer, viewport, minimap, overlays |
| 2 | [`coim_bpmn_viewer_core`](packages/coim_bpmn_viewer_core) | Pure Dart | Headless BPMN viewer, importer, diffing & SVG exporter |
| 2 | [`coim_erd_core`](packages/coim_erd_core) | Pure Dart | ERD schema model, 4 SQL dialects, JSON codec, validator & SVG exporter |
| 2 | [`coim_collab_core`](packages/coim_collab_core) | Pure Dart | Revisioned sync protocol, conflict resolver, offline queue, WS transport |
| 3 | [`coim_diagram_flutter`](packages/coim_diagram_flutter) | Flutter | Interactive drag, resize, lasso, bendpoints, direct editing |
| 3 | [`coim_bpmn_modeler`](packages/coim_bpmn_modeler) | Pure Dart | Headless BPMN rules, auto-layout, linter, templates & token simulation |
| 3 | [`coim_erd_modeler`](packages/coim_erd_modeler) | Pure Dart | Headless ERD CRUD, M:N helper, validation & auto-layout |
| 3 | [`coim_flutter_bpmnviewer`](packages/coim_flutter_bpmnviewer) | Flutter | **Public lightweight BPMN viewer** (`CoimBpmnViewer`) |
| 3 | [`coim_flutter_erdviewer`](packages/coim_flutter_erdviewer) | Flutter | **Public lightweight ERD viewer** (`CoimErdViewer`) |
| 3 | [`coim_collab_server`](packages/coim_collab_server) | Pure Dart | Self-hosted WebSocket collaboration reference server |
| 3 | [`coim_flutter_collab`](packages/coim_flutter_collab) | Flutter | Optional collaboration UI (presence, Follow, comments, history) |
| 4 | [`coim_flutter_bpmn`](packages/coim_flutter_bpmn) | Flutter | **Public full BPMN SDK** (`CoimBpmnEditor`, re-exports viewer) |
| 4 | [`coim_flutter_erd`](packages/coim_flutter_erd) | Flutter | **Public full ERD SDK** (`CoimErdEditor`, re-exports viewer) |
| 4 | [`coim_bpmn_collab`](packages/coim_bpmn_collab) | Pure Dart | BPMN `CommandStack` collab adapter & server validator |
| 4 | [`coim_erd_collab`](packages/coim_erd_collab) | Pure Dart | ERD collab adapter & server validator |

---

## Performance Highlights (`macos_arm64`)

See [`docs/benchmarks.md`](docs/benchmarks.md) for full methodology and raw JSON reports:

- **Flutter Profile AOT (10,001 BPMN elements / 5,000 nodes):** `Import + Render` **`166.54 ms`**, Pan UI `p50/p95` **`4.48 / 4.86 ms`** (`100%` within `8.33 ms` 120 Hz budget), Drag preview UI `p50` **`0.27 ms`**.
- **Pure-Dart Native AOT (`HeadlessBpmnViewer` vs `HeadlessBpmnModeler`, 500 nodes / 1,000 elements):** Viewer init `0.123 ms` vs Modeler `0.209 ms`; import median `8.27 ms` vs `8.38 ms`; isolated subprocess peak RSS `57.0 MiB` vs `58.1 MiB`.
- **ERD Native AOT (1,000 tables / 999 relationships):** SQL parse `25.29 ms`, auto-layout `0.55 ms`, scene build `1.17 ms`, JSON round-trip `12.92 ms`.
- **Collaboration Loopback (1,000 burst ops):** `1,000 / 1,000` delivered, `293.2 B/op` avg, cold reconnect catch-up `9.03 ms`.

---

## Documentation & Verification

- [Architecture Guide](docs/architecture.md)
- [Extensibility Guide](docs/extensibility.md)
- [Benchmarks & Footprints](docs/benchmarks.md)
- [Self-Hosted Collaboration Server](docs/server-deployment.md)
- [Upstream BPMN Compatibility Matrix](docs/upstream-compatibility.md)
- [Release & Maintenance](docs/release-and-maintenance.md)
- [Troubleshooting](docs/troubleshooting.md)
- [Migration & Versioning](docs/migration-and-versioning.md)
- [Contributing](CONTRIBUTING.md) · [Code of Conduct](CODE_OF_CONDUCT.md) · [Security Policy](SECURITY.md)

## Roadmap (Not Yet Implemented)

Future domains planned under the same `coim_flutter_<domain>` + `coim_flutter_<domain>viewer` naming convention include DMN, CMMN, UML, Flowchart, Mindmap, and Workflow. These are architectural targets only and are **not** currently implemented or published.

## License & Upstream Attribution

Original Coim source code is licensed under the [MIT License](LICENSE). Behavioral specifications, MIT-licensed moddle JSON descriptors, and differential test suites reference the `bpmn-io` ecosystem; see [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) and `upstream/licenses/` for verbatim notices and pinned revisions.
