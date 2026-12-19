import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const releaseStatus = JSON.parse(
  fs.readFileSync(path.join(HERE, 'release_status.json'), 'utf8'),
);

export const SITE_URL = 'https://diagrams.coim.uk';
export const REPO_URL = 'https://github.com/coimstark/coim-diagramming';
export const RELEASE_TAG = 'coim-ecosystem-v0.1.0';
export const VERSION = '0.1.0';

export const DOMAINS = [
  { id: 'bpmn', title: 'BPMN 2.0.2', short: 'BPMN', docSlug: 'bpmn-sdk', summary: 'Lossless XML & BPMNDI, Process, Collaboration, Choreography & Conversation, Camunda 7/Zeebe, Templates, FEEL, Lint, Token Simulation.' },
  { id: 'erd', title: 'ERD', short: 'ERD', docSlug: 'erd-sdk', summary: "Crow's Foot entity-relationship modeling with PostgreSQL, MySQL, SQLite, and SQL Server DDL round-trip, composite keys, and auto-layout." },
  { id: 'dmn', title: 'DMN 1.3', short: 'DMN', docSlug: 'dmn-sdk', summary: 'DRD diagramming, DMNDI XML/JSON, 7 hit policies, adaptive decision-table editor, boxed expressions, and live native FEEL evaluation.' },
  { id: 'cmmn', title: 'CMMN 1.1', short: 'CMMN', docSlug: 'cmmn-sdk', summary: 'Cases, nested stages, tasks, milestones, event listeners, entry/exit sentry diamonds, roles, discretionary items, and lifecycle overlays.' },
  { id: 'uml', title: 'UML 2.5 (14 Types)', short: 'UML', docSlug: 'uml-sdk', summary: 'All 7 structural and 7 behavioral UML diagrams over one shared reusable UmlModel with practical XMI 2.5 and JSON round-trip.' },
  { id: 'flowchart', title: 'Flowchart', short: 'Flowchart', docSlug: 'flowchart-sdk', summary: '15 standard symbols, custom node catalogs, swimlanes, groups, TD/LR orthogonal & curved routing, Mermaid import/export, and DOT export.' },
  { id: 'mindmap', title: 'Mind Map', short: 'Mind Map', docSlug: 'mindmap-sdk', summary: 'Radial, tree, and orgChart layouts with dual Canvas + Outline editing, keyboard shortcuts, notes/icons/progress, and OPML/Markdown/FreeMind.' },
  { id: 'workflow', title: 'Workflow Graphs', short: 'Workflow', docSlug: 'workflow-sdk', summary: 'Extensible node catalogs, typed input/output ports, compatibility checks, dynamic schema forms, variables, groups, and execution overlays.' },
];

export const DOMAIN_ORDER = ['foundation', 'feel', 'collab', 'bpmn', 'erd', 'dmn', 'cmmn', 'uml', 'flowchart', 'mindmap', 'workflow'];

export const DOMAIN_LABELS = {
  foundation: 'Generic Foundation (Domain-Independent)',
  feel: 'FEEL Expression Language',
  collab: 'Optional Live Collaboration Core',
  bpmn: 'BPMN 2.0.2',
  erd: 'ERD (Entity-Relationship)',
  dmn: 'DMN 1.3 (Decision Tables)',
  cmmn: 'CMMN 1.1 (Case Management)',
  uml: 'UML 2.5 (All 14 Diagram Types)',
  flowchart: 'Flowchart & Mermaid',
  mindmap: 'Mind Map & Outline',
  workflow: 'Workflow & Typed Ports',
};

const BASE_PACKAGES = [
  // Foundation
  { name: 'coim_diagram_scene', tier: 1, kind: 'dart', role: 'foundation', domain: 'foundation', desc: 'Domain-independent pure-Dart diagram scene graph, geometry, spatial index, selection, search, and read-only canvas contracts.', deps: [] },
  { name: 'coim_diagram_core', tier: 2, kind: 'dart', role: 'foundation', domain: 'foundation', desc: 'Pure-Dart generic diagram modeling engine with transactional CommandStack, undo/redo, live-shape resolution, rules, snapping, and routing.', deps: ['coim_diagram_scene'] },
  { name: 'coim_diagram_flutter_viewer', tier: 2, kind: 'flutter', role: 'foundation', domain: 'foundation', desc: 'Lightweight native Flutter read-only diagram canvas with layered CustomPainters, viewport culling, pan/zoom, overlays, and accessibility.', deps: ['coim_diagram_scene'] },
  { name: 'coim_diagram_flutter', tier: 3, kind: 'flutter', role: 'foundation', domain: 'foundation', desc: 'Native Flutter interactive diagram editing layer with drag, resize, lasso, space tool, bendpoints, alignment guides, and direct editing.', deps: ['coim_diagram_core', 'coim_diagram_flutter_viewer'] },
  // FEEL
  { name: 'coim_feel', tier: 1, kind: 'dart', role: 'feel', domain: 'feel', desc: 'Pure-Dart FEEL lexer, parser, syntax diagnostics, semantic highlighter tokens, autocomplete engine, and FeelEvaluator (0.1.1 in workspace).', deps: [] },
  // Collab foundation
  { name: 'coim_collab_core', tier: 2, kind: 'dart', role: 'collab', domain: 'collab', desc: 'Domain-independent pure-Dart collaboration core with revisioned ops, optimistic reconciliation, offline queue, presence, and WebSocket transport.', deps: ['coim_diagram_scene'] },
  { name: 'coim_collab_server', tier: 3, kind: 'dart', role: 'collab', domain: 'collab', desc: 'Lightweight pure-Dart self-hosted WebSocket collaboration server with auth hooks, RBAC, idempotent sequencing, snapshots, and JSONL storage.', deps: ['coim_collab_core'] },
  { name: 'coim_flutter_collab', tier: 3, kind: 'flutter', role: 'collab', domain: 'collab', desc: 'Optional native Flutter collaboration UI with presence painter, participant bar, Follow mode, comment threads, conflict banner, and history.', deps: ['coim_collab_core', 'coim_diagram_flutter_viewer', 'coim_diagram_scene'] },
  // BPMN
  { name: 'coim_bpmn_moddle', tier: 1, kind: 'dart', role: 'core', domain: 'bpmn', desc: 'Pure-Dart BPMN 2.0.2 metamodel with BPMNDI, Camunda 7, Zeebe, and color descriptors plus lossless streaming XML parsing and export.', deps: [] },
  { name: 'coim_bpmn_viewer_core', tier: 2, kind: 'dart', role: 'core', domain: 'bpmn', desc: 'Headless pure-Dart BPMN 2.0.2 viewer, importer, BPMNDI geometry resolver, diffing, and standalone SVG exporter with zero editing deps.', deps: ['coim_bpmn_moddle', 'coim_diagram_scene'] },
  { name: 'coim_bpmn_modeler', tier: 3, kind: 'dart', role: 'modeler', domain: 'bpmn', desc: 'Headless pure-Dart BPMN 2.0.2 modeler with rules, behaviors, auto-layout, bpmnlint engine, element templates, and token simulation.', deps: ['coim_bpmn_moddle', 'coim_bpmn_viewer_core', 'coim_diagram_core', 'coim_feel'] },
  { name: 'coim_flutter_bpmnviewer', tier: 3, kind: 'flutter', role: 'public-viewer', domain: 'bpmn', desc: 'Lightweight native Flutter BPMN 2.0.2 viewer with pan/zoom, search, minimap, execution badges, and zero editor, simulation, or WebView deps.', deps: ['coim_bpmn_moddle', 'coim_bpmn_viewer_core', 'coim_diagram_flutter_viewer', 'coim_diagram_scene'], footprint: '+4.82 MiB (5 coim_* pkgs)' },
  { name: 'coim_flutter_bpmn', tier: 4, kind: 'flutter', role: 'public-sdk', domain: 'bpmn', desc: 'Full native Flutter BPMN 2.0.2 SDK (re-exporting its viewer) with editor, properties, Camunda/Zeebe, templates, FEEL, lint, and simulation.', deps: ['coim_flutter_bpmnviewer', 'coim_bpmn_modeler', 'coim_diagram_flutter', 'coim_feel'], footprint: '+9.27 MiB (10 coim_* pkgs)' },
  { name: 'coim_bpmn_collab', tier: 4, kind: 'dart', role: 'collab', domain: 'bpmn', desc: 'Pure-Dart BPMN collaboration adapter mapping CommandStack transactions to granular revisioned ops plus server-side BPMN validation.', deps: ['coim_bpmn_modeler', 'coim_collab_core', 'coim_collab_server'] },
  // ERD
  { name: 'coim_erd_core', tier: 2, kind: 'dart', role: 'core', domain: 'erd', desc: "Pure-Dart ERD schema model, PostgreSQL/MySQL/SQLite/SQL Server SQL DDL parser and exporter, JSON codec, validator, and Crow's Foot SVG export.", deps: ['coim_diagram_scene'] },
  { name: 'coim_erd_modeler', tier: 3, kind: 'dart', role: 'modeler', domain: 'erd', desc: 'Headless pure-Dart ERD modeling engine with undo/redo commands, table/column/relationship CRUD, validation, and deterministic auto-layout.', deps: ['coim_diagram_core', 'coim_erd_core'] },
  { name: 'coim_flutter_erdviewer', tier: 3, kind: 'flutter', role: 'public-viewer', domain: 'erd', desc: "Lightweight native Flutter Crow's Foot ERD viewer with SQL/JSON/file loading, column inspection, search, and zero editor or BPMN deps.", deps: ['coim_diagram_flutter_viewer', 'coim_diagram_scene', 'coim_erd_core'], footprint: '+3.88 MiB (4 coim_* pkgs)' },
  { name: 'coim_flutter_erd', tier: 4, kind: 'flutter', role: 'public-sdk', domain: 'erd', desc: 'Full native Flutter ERD SDK (re-exporting its viewer) with adaptive modeling, SQL round-trip, relationships, auto-layout, and diagnostics.', deps: ['coim_flutter_erdviewer', 'coim_erd_modeler', 'coim_diagram_flutter'], footprint: '+5.66 MiB (8 coim_* pkgs)' },
  { name: 'coim_erd_collab', tier: 4, kind: 'dart', role: 'collab', domain: 'erd', desc: 'Pure-Dart ERD collaboration adapter mapping schema mutations to revisioned ops plus server-side ERD structural validation.', deps: ['coim_erd_modeler', 'coim_collab_core', 'coim_collab_server'] },
  // 6 additional domains
  ...[
    { d: 'dmn', label: 'DMN 1.3', extra: ['coim_feel'], coreDesc: 'DMN 1.3 semantic model, DRD/DMNDI XML & JSON codecs, validator, scene builder, and SVG exporter.', modDesc: 'DMN modeling engine with decision tables, clauses, rule reordering, literal/context logic, and waypoint rerouting.', viewerDesc: 'Read-only native Flutter DMN 1.3 DRD viewer with decision-table inspection, zoom/minimap, and zero editor/FEEL deps.', sdkDesc: 'Full DMN 1.3 SDK with DRD Connect, adaptive table editor (grid/phone cards), BKM/context logic, and live FEEL evaluation.', collabDesc: 'Granular DMN collaboration ops (table cells, clauses, requirements, metadata) and server-side table validator.' },
    { d: 'cmmn', label: 'CMMN 1.1', extra: [], coreDesc: 'CMMN 1.1 semantic model, nested stage containment, host-attached criteria, XML/JSON codecs, and vector SVG exporter.', modDesc: 'CMMN modeling engine with reparenting, cycle checks, roles CRUD, sentry/criterion authoring, and recursive auto-layout.', viewerDesc: 'Read-only native Flutter CMMN 1.1 viewer with nested stages, collapse badges, sentry connectors, and lifecycle overlays.', sdkDesc: 'Full CMMN 1.1 SDK with stage nesting UX, sentry connect tool, roles management, and full property inspector.', collabDesc: 'Granular CMMN collaboration ops with reparenting, parentMap, and server-side cycle/sentry validator.' },
    { d: 'uml', label: 'UML 2.5', extra: [], coreDesc: 'Shared UmlModel covering all 14 diagram types with JSON + practical XMI 2.5 codec and rich UML SVG exporter.', modDesc: 'UML modeling engine for classifiers, attributes/operations/literals, sequence messages, timing intervals, and view reuse.', viewerDesc: 'Read-only native Flutter UML 2.5 viewer supporting all 14 diagram types, diamonds, multiplicities, and diagram tabs.', sdkDesc: 'Full UML 2.5 SDK with untruncated palettes, searchable model browser, sequence/timing/state/edge inspectors, and Connect tool.', collabDesc: 'Diagram-scoped granular UML collaboration ops with bulk-move dedupe, resize sync, and server validator.' },
    { d: 'flowchart', label: 'Flowchart', extra: [], coreDesc: '15-kind Flowchart model, custom node catalogs, TD/LR & curved routing, Mermaid/DOT codecs, and SVG exporter.', modDesc: 'Flowchart modeling engine with node/edge/swimlane/group CRUD, bounds sync, default routing, and auto-layout.', viewerDesc: 'Read-only native Flutter Flowchart viewer supporting Mermaid/JSON/file loading, cubic curves, and custom catalog colors.', sdkDesc: 'Full Flowchart SDK with all 15 kinds, custom catalog menu, swimlanes/groups, Connect tool, TD/LR toggle, and inspector.', collabDesc: 'Granular Flowchart collaboration ops with move/resize sync and server-side endpoint/cardinality validator.' },
    { d: 'mindmap', label: 'Mind Map', extra: [], coreDesc: 'Hierarchical Mind Map tree, radial/tree/orgChart layouts, OPML/Markdown/FreeMind codecs, and rich SVG exporter.', modDesc: 'Mind Map modeling engine with child/sibling/reorder/reparent, cross-links, and cycle-safe tree validation.', viewerDesc: 'Read-only native Flutter Mind Map viewer with Markdown/OPML/FreeMind loading, colors, badges, and cross-link labels.', sdkDesc: 'Full Mind Map SDK with dual Canvas + Outline editing, Tab/Enter/Arrow shortcuts, cross-links, and Topic Inspector.', collabDesc: 'Granular Mind Map collaboration ops with tree parentMap and server validator rejecting root delete or cycles.' },
    { d: 'workflow', label: 'Workflow', extra: [], coreDesc: 'Extensible workflow graph, shared WorkflowPortGeometry, Tarjan SCC cycle checker, validator, and rich SVG exporter.', modDesc: 'Workflow modeling engine enforcing port multiplicity & compatibility, variables, groups, and resize sync.', viewerDesc: 'Read-only native Flutter Workflow viewer with typed ports, compatibility highlight rings, and execution badges.', sdkDesc: 'Full Workflow SDK with interactive canvas/inspector typed-port connections, 6 field kinds, Variables CRUD, and full catalog.', collabDesc: 'Granular Workflow collaboration ops with move/resize sync and server validator enforcing port type compatibility.' },
  ].flatMap(({ d, label, extra, coreDesc, modDesc, viewerDesc, sdkDesc, collabDesc }) => [
    { name: `coim_${d}_core`, tier: 2, kind: 'dart', role: 'core', domain: d, desc: coreDesc, deps: ['coim_diagram_scene'] },
    { name: `coim_${d}_modeler`, tier: 3, kind: 'dart', role: 'modeler', domain: d, desc: modDesc, deps: [`coim_${d}_core`, 'coim_diagram_core', ...extra] },
    { name: `coim_flutter_${d}viewer`, tier: 3, kind: 'flutter', role: 'public-viewer', domain: d, desc: viewerDesc, deps: [`coim_${d}_core`, 'coim_diagram_flutter_viewer', 'coim_diagram_scene'] },
    { name: `coim_flutter_${d}`, tier: 4, kind: 'flutter', role: 'public-sdk', domain: d, desc: sdkDesc, deps: [`coim_flutter_${d}viewer`, `coim_${d}_modeler`, 'coim_diagram_flutter', ...extra] },
    { name: `coim_${d}_collab`, tier: 4, kind: 'dart', role: 'collab', domain: d, desc: collabDesc, deps: [`coim_${d}_modeler`, 'coim_collab_core', 'coim_collab_server'] },
  ]),
];

export const PACKAGES = BASE_PACKAGES.map((p) => {
  const st = (releaseStatus.packages && releaseStatus.packages[p.name]) || {
    workspaceVersion: VERSION,
    liveVersion: null,
    availability: 'preview',
    pubDevStatus: 'workspace_unpublished',
    pendingTransfer: false,
  };
  const tags = new Set(['all', p.domain, p.kind, p.role, st.availability]);
  if (p.role === 'public-sdk' || p.role === 'public-viewer') tags.add('public');
  if (p.role === 'public-viewer') tags.add('viewer');
  return {
    ...p,
    workspaceVersion: st.workspaceVersion,
    liveVersion: st.liveVersion,
    availability: st.availability,
    pubDevStatus: st.pubDevStatus,
    pendingTransfer: Boolean(st.pendingTransfer),
    tags: Array.from(tags),
  };
});
