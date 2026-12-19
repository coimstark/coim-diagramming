# Coim Diagramming

Native **Dart & Flutter** diagramming ecosystem — **zero WebView, zero embedded browser, zero JavaScript runtime** in production.

**Coim** is the umbrella vendor brand for modular, pay-for-what-you-use, offline-first developer components. Coim Diagramming provides **8 complete native diagramming domains** (49 workspace packages across 4 acyclic dependency tiers) plus optional real-time collaboration across **Android, iOS, iPadOS, macOS, Windows, and Linux**.

- **Website & Docs:** [https://diagrams.coim.uk](https://diagrams.coim.uk)
- **Repository:** [https://github.com/coimstark/coim-diagramming](https://github.com/coimstark/coim-diagramming)
- **Verified pub.dev Publisher:** `coim.uk`
- **License:** MIT (original Coim code) · see [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md)

---

## 8 Diagramming Domains (49 Packages)

Each domain exposes **two public Flutter packages**: a **full SDK** (primary product, re-exporting its viewer) and a **lightweight read-only viewer**.

| Domain | Full SDK | Lightweight Viewer | Core Capabilities | `pub.dev` Status |
| --- | --- | --- | --- | --- |
| **BPMN 2.0.2** | `coim_flutter_bpmn` | `coim_flutter_bpmnviewer` | Process, Collaboration, Choreography, Conversation, Camunda 7/Zeebe, FEEL, Templates, Simulation, Lint, Diff, Auto-Layout | Viewer `0.1.0` live; full SDK `0.1.0` queued (`0.1.1` local) |
| **ERD** | `coim_flutter_erd` | `coim_flutter_erdviewer` | Crow's Foot, PostgreSQL/MySQL/SQLite/SQL Server DDL round-trip, Logical/Physical, column anchors & exploration | `0.1.0` queued (`0.1.1` local) |
| **DMN 1.3** | `coim_flutter_dmn` | `coim_flutter_dmnviewer` | DRD, Decision Tables (7 hit policies), Literal/Context FEEL expressions, live native evaluator & phone card editor | Workspace preview (`0.1.0`) |
| **CMMN 1.1** | `coim_flutter_cmmn` | `coim_flutter_cmmnviewer` | Cases, nested stages, tasks, milestones, event listeners, entry/exit sentries, roles, discretionary items, lifecycle monitor | Workspace preview (`0.1.0`) |
| **UML 2.5 (all 14)** | `coim_flutter_uml` | `coim_flutter_umlviewer` | All 14 Structural & Behavioral types over a shared reusable `UmlModel` repository, practical XMI 2.5 & JSON codecs | Workspace preview (`0.1.0`) |
| **Flowchart** | `coim_flutter_flowchart` | `coim_flutter_flowchartviewer` | 15 standard symbols, custom node catalogs, swimlanes, groups, TD/LR orthogonal & curved routing, Mermaid/DOT | Workspace preview (`0.1.0`) |
| **Mind Map** | `coim_flutter_mindmap` | `coim_flutter_mindmapviewer` | Radial/balanced/tree/orgChart layouts, collapse/expand, dual Canvas + Outline editor, OPML/Markdown/FreeMind | Workspace preview (`0.1.0`) |
| **Workflow** | `coim_flutter_workflow` | `coim_flutter_workflowviewer` | Custom node catalog, typed ports & compatibility, dynamic 6-kind schema forms, variables, Tarjan SCC loop checks, execution overlays | Workspace preview (`0.1.0`) |

> **Honest publication status:** **12** of the original 19 `0.1.0` packages are live on `pub.dev`; **7** `0.1.0` packages are queued behind `pub.dev`'s daily new-package creation limit (`tools/release/publication_ledger.json`, snapshot `22d1d50`). **30** new domain packages (plus 5 `0.1.1` updates) live in this workspace (`tools/release/ecosystem_manifest.json`) and are **not yet published** on `pub.dev`. See [`docs/release-and-maintenance.md`](docs/release-and-maintenance.md) for the resumable 4-wave publication plan.

---

## Developer Integration Examples (Beyond `.asset()`)

### 1. External Backend API BPMN Execution Monitoring (Zero SDK Networking)

```dart
import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';
import 'package:flutter/material.dart';

class ExecutionMonitor extends StatefulWidget {
  const ExecutionMonitor({super.key, required this.xmlFromApi, required this.statusFromApi});
  final String xmlFromApi;
  final Map<String, BpmnElementStatus> statusFromApi;

  @override
  State<ExecutionMonitor> createState() => _ExecutionMonitorState();
}

class _ExecutionMonitorState extends State<ExecutionMonitor> {
  final _ctrl = CoimBpmnViewerController();

  @override
  void initState() {
    super.initState();
    _ctrl.importXml(widget.xmlFromApi);
    _ctrl.applyExecutionState(widget.statusFromApi);
    _ctrl.setBadge('Task_Verify', '2m 14s');
    _ctrl.focusElement('Task_Verify', zoom: 1.15);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CoimBpmnViewer(controller: _ctrl);
}
```

### 2. ERD Table & Column Exploration from API DDL

```dart
import 'package:coim_flutter_erdviewer/erdviewer.dart';

final erd = CoimErdViewerController();
erd.importSql(ddlFromBackend, dialect: ErdDialect.postgresql);
erd.focusTable('orders');
erd.focusColumn('orders', 'customer_id');
erd.setTableBadge('orders', '1.2M rows');
```

### 3. Loading from Local `File` or In-Memory Bytes

```dart
await bpmnController.importFile(File('/path/to/process.bpmn'));
await erdController.importFile(File('/path/to/schema.sql'));
dmnController.importBytes(rawBytes); // auto-detects JSON or DMN XML
```

### 4. Programmatic DMN Evaluation & Modeling

```dart
import 'package:coim_flutter_dmn/dmn.dart';

final dmn = CoimDmnController()..createBlankDiagram(name: 'Credit Rules');
final dec = dmn.modeling.createDecision(name: 'Tier');
dmn.modeling.updateInputClause(dec.id, 0, label: 'Score', expression: 'score', typeRef: 'number');
dmn.modeling.setRuleCell(dec.id, ruleIndex: 0, isInput: true, columnIndex: 0, expression: '>= 700');
dmn.modeling.setRuleCell(dec.id, ruleIndex: 0, isInput: false, columnIndex: 0, expression: '"prime"');
final result = dmn.evaluate({'score': 740}); // outputs['tier'] == 'prime'
```

### 5. All 14 UML Diagrams with Shared Semantic Elements

```dart
import 'package:coim_flutter_uml/uml.dart';

final uml = CoimUmlController()..createBlankModel(name: 'Shop');
final order = uml.modeling.createElement(name: 'Order', kind: UmlElementKind.umlClass);
final seq = uml.modeling.createDiagram(name: 'Checkout', kind: UmlDiagramKind.sequenceDiagram);
uml.modeling.placeExistingElement(order.id, seq.id);
uml.modeling.renameElement(order.id, 'PurchaseOrder'); // updates both views!
final xmi = uml.exportXmi();
```

---

## Architecture & Measured Footprints

Baseline standalone macOS `arm64 --release` consumer deltas (`tools/benchmarks/measure_footprint.py`):

| Consumer | `coim_*` Pkgs | AOT Delta (`macos_arm64`) |
| --- | ---: | ---: |
| `coim_flutter_bpmnviewer` | 5 | **+4.82 MiB** |
| `coim_flutter_bpmn` | 10 | +9.27 MiB |
| `coim_flutter_erdviewer` | 4 | **+3.88 MiB** |
| `coim_flutter_erd` | 8 | +5.66 MiB |

Viewer-only packages strictly exclude editing engines, `coim_diagram_core`, `coim_diagram_flutter`, `coim_feel`, simulation, templates, and collaboration packages.

---

## Coim Studio (`example/`)

Run `cd example && flutter run` to explore all **19 Studio modes** — both **Viewer** and **Editor** for all 8 domains (BPMN, ERD, DMN, CMMN, UML 2.5, Flowchart, Mind Map, Workflow), plus side-by-side live WebSocket collaboration (BPMN & ERD) and external-backend execution monitoring.

## Documentation & API Catalog

- Full documentation and interactive 8-domain package chooser: [https://diagrams.coim.uk](https://diagrams.coim.uk)
- Compact API catalog across all 49 packages: `python3 tools/docs/generate_api_docs.py` -> `website/src/api_data.json`
- Static website build: `node website/build.mjs` -> `website/dist/`
- Change-aware CI selector: `tools/ci/select_affected_packages.py`

## License & Attribution

Original Coim source code is licensed under the [MIT License](LICENSE). See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for upstream `bpmn.io`, OMG specification references, and bundled asset attributions.
