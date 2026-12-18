# Changelog

## 0.1.0 — 2026-12-19

Initial public launch of the **Coim Native Diagramming Ecosystem** (`19` packages across `4` acyclic tiers, MIT license for original Coim code):

### Public Consumer Packages
- **`coim_flutter_bpmnviewer`** — Lightweight native Flutter BPMN 2.0.2 viewer (zero editor, simulation, FEEL, Element Template, or collaboration dependencies).
- **`coim_flutter_bpmn`** — Full native Flutter BPMN 2.0.2 SDK (re-exporting `coim_flutter_bpmnviewer`) with adaptive editor, properties panels (Standard, Camunda 7, Camunda 8/Zeebe), native JSON Element Templates, FEEL editor, `bpmnlint`-compatible linting, structural diffing, auto-layout, Choreography & Conversation support, and native token simulation.
- **`coim_flutter_erdviewer`** — Lightweight native Flutter Crow's Foot ERD viewer (zero editor or BPMN dependencies).
- **`coim_flutter_erd`** — Full native Flutter ERD SDK (re-exporting `coim_flutter_erdviewer`) with adaptive schema editing, PostgreSQL/MySQL/SQLite/SQL Server SQL DDL import/export, JSON codec, validation, and auto-layout.

### Shared Foundation, Headless & Collaboration Packages
- **Tier 1:** `coim_diagram_scene`, `coim_bpmn_moddle`, `coim_feel`
- **Tier 2:** `coim_diagram_core`, `coim_diagram_flutter_viewer`, `coim_bpmn_viewer_core`, `coim_erd_core`, `coim_collab_core`
- **Tier 3:** `coim_diagram_flutter`, `coim_bpmn_modeler`, `coim_erd_modeler`, `coim_collab_server`, `coim_flutter_collab`
- **Tier 4:** `coim_bpmn_collab`, `coim_erd_collab`

### Highlights & Release Fixes
- Fixed `Msg_Confirm_di` message-flow label overlap in the reference Order Fulfillment BPMN diagram.
- Corrected ecosystem benchmark methodology to Native AOT with equal warmups, alternating timed iterations, separated init vs import timing, and isolated subprocess RSS.
- Wired real runtime collaboration controllers, transports, and widgets into AOT footprint probes (`app_06_collab_bpmn` and `app_07_live_readonly_bpmn_viewer`).
- Added self-hosted multi-stage Dart AOT container (`packages/coim_collab_server/Dockerfile`) and deployment guide (`docs/server-deployment.md`).
- Added OIDC automated package publishing workflow (`.github/workflows/publish-package.yml`) using disjoint `<package>-v<version>` tags.
- Updated package metadata, standalone READMEs, licensing/upstream attribution, and honest `flutter: ">=3.50.0"` constraints across all 19 packages.
