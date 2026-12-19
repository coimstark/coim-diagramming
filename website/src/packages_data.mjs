export const SITE_URL = 'https://diagrams.coim.uk';
export const REPO_URL = 'https://github.com/coimstark/coim-diagramming';
export const RELEASE_TAG = 'coim-ecosystem-v0.1.0';
export const VERSION = '0.1.0';

export const PACKAGES = [
  // Tier 1
  {
    name: 'coim_diagram_scene', tier: 1, kind: 'dart', role: 'foundation',
    label: 'Scene Foundation',
    desc: 'Domain-independent pure-Dart diagram scene graph, geometry, spatial index, selection, search, and read-only canvas contracts.',
    deps: [],
    tags: ['all', 'foundation', 'dart'],
  },
  {
    name: 'coim_bpmn_moddle', tier: 1, kind: 'dart', role: 'bpmn',
    label: 'BPMN Metamodel',
    desc: 'Pure-Dart BPMN 2.0.2 metamodel with BPMNDI, Camunda 7, Zeebe, and color descriptors plus lossless streaming XML parsing and export.',
    deps: [],
    tags: ['all', 'bpmn', 'dart'],
  },
  {
    name: 'coim_feel', tier: 1, kind: 'dart', role: 'bpmn',
    label: 'FEEL Tooling',
    desc: 'Pure-Dart FEEL expression parser, syntax diagnostics, semantic highlighter tokens, and context-aware autocomplete engine.',
    deps: [],
    tags: ['all', 'bpmn', 'dart'],
  },
  // Tier 2
  {
    name: 'coim_diagram_core', tier: 2, kind: 'dart', role: 'foundation',
    label: 'Editing Engine',
    desc: 'Pure-Dart generic diagram modeling engine with transactional command stack, undo/redo, rules, snapping, routing, and extension services.',
    deps: ['coim_diagram_scene'],
    tags: ['all', 'foundation', 'dart'],
  },
  {
    name: 'coim_diagram_flutter_viewer', tier: 2, kind: 'flutter', role: 'foundation',
    label: 'Flutter Viewer Core',
    desc: 'Lightweight native Flutter read-only diagram canvas with layered CustomPainters, viewport culling, pan/zoom, overlays, and accessibility.',
    deps: ['coim_diagram_scene'],
    tags: ['all', 'foundation', 'flutter', 'viewer'],
  },
  {
    name: 'coim_bpmn_viewer_core', tier: 2, kind: 'dart', role: 'bpmn',
    label: 'Headless BPMN Viewer',
    desc: 'Headless pure-Dart BPMN 2.0.2 viewer, importer, BPMNDI geometry resolver, diffing, and standalone SVG exporter with zero editing deps.',
    deps: ['coim_bpmn_moddle', 'coim_diagram_scene'],
    tags: ['all', 'bpmn', 'viewer', 'dart'],
  },
  {
    name: 'coim_erd_core', tier: 2, kind: 'dart', role: 'erd',
    label: 'ERD Core & SQL',
    desc: "Pure-Dart ERD schema model, PostgreSQL/MySQL/SQLite/SQL Server SQL DDL parser and exporter, JSON codec, validator, and Crow's Foot SVG export.",
    deps: ['coim_diagram_scene'],
    tags: ['all', 'erd', 'viewer', 'dart'],
  },
  {
    name: 'coim_collab_core', tier: 2, kind: 'dart', role: 'collab',
    label: 'Collab Core',
    desc: 'Domain-independent pure-Dart collaboration core with revisioned ops, optimistic reconciliation, offline queue, presence, and WebSocket transport.',
    deps: ['coim_diagram_scene'],
    tags: ['all', 'collab', 'dart'],
  },
  // Tier 3
  {
    name: 'coim_diagram_flutter', tier: 3, kind: 'flutter', role: 'foundation',
    label: 'Flutter Edit Layer',
    desc: 'Native Flutter interactive diagram editing layer with drag, resize, lasso, space tool, bendpoints, alignment guides, and direct editing.',
    deps: ['coim_diagram_core', 'coim_diagram_flutter_viewer'],
    tags: ['all', 'foundation', 'flutter'],
  },
  {
    name: 'coim_bpmn_modeler', tier: 3, kind: 'dart', role: 'bpmn',
    label: 'Headless BPMN Modeler',
    desc: 'Headless pure-Dart BPMN 2.0.2 modeler with rules, behaviors, auto-layout, bpmnlint engine, element templates, and token simulation.',
    deps: ['coim_bpmn_moddle', 'coim_bpmn_viewer_core', 'coim_diagram_core', 'coim_feel'],
    tags: ['all', 'bpmn', 'dart'],
  },
  {
    name: 'coim_erd_modeler', tier: 3, kind: 'dart', role: 'erd',
    label: 'Headless ERD Modeler',
    desc: 'Headless pure-Dart ERD modeling engine with undo/redo commands, table/column/relationship CRUD, validation, and deterministic auto-layout.',
    deps: ['coim_diagram_core', 'coim_erd_core'],
    tags: ['all', 'erd', 'dart'],
  },
  {
    name: 'coim_flutter_bpmnviewer', tier: 3, kind: 'flutter', role: 'public',
    label: 'Public BPMN Viewer',
    desc: 'Lightweight native Flutter BPMN 2.0.2 viewer with pan/zoom, search, minimap, overlays, and zero editor, simulation, or WebView deps.',
    deps: ['coim_bpmn_moddle', 'coim_bpmn_viewer_core', 'coim_diagram_flutter_viewer', 'coim_diagram_scene'],
    tags: ['all', 'public', 'bpmn', 'viewer', 'flutter'],
    footprint: '+4.82 MiB (5 coim_* pkgs)',
  },
  {
    name: 'coim_flutter_erdviewer', tier: 3, kind: 'flutter', role: 'public',
    label: 'Public ERD Viewer',
    desc: "Lightweight native Flutter Crow's Foot ERD viewer with SQL/JSON loading, column inspection, search, and zero editor or BPMN dependencies.",
    deps: ['coim_diagram_flutter_viewer', 'coim_diagram_scene', 'coim_erd_core'],
    tags: ['all', 'public', 'erd', 'viewer', 'flutter'],
    footprint: '+3.88 MiB (4 coim_* pkgs)',
  },
  {
    name: 'coim_collab_server', tier: 3, kind: 'dart', role: 'collab',
    label: 'Collab Server',
    desc: 'Lightweight pure-Dart self-hosted WebSocket collaboration server with auth hooks, RBAC, idempotent sequencing, snapshots, and JSONL storage.',
    deps: ['coim_collab_core'],
    tags: ['all', 'collab', 'dart'],
  },
  {
    name: 'coim_flutter_collab', tier: 3, kind: 'flutter', role: 'collab',
    label: 'Flutter Collab UI',
    desc: 'Optional native Flutter collaboration UI with presence painter, participant bar, Follow mode, comment threads, conflict banner, and history.',
    deps: ['coim_collab_core', 'coim_diagram_flutter_viewer', 'coim_diagram_scene'],
    tags: ['all', 'collab', 'flutter'],
  },
  // Tier 4
  {
    name: 'coim_flutter_bpmn', tier: 4, kind: 'flutter', role: 'public',
    label: 'Public Full BPMN SDK',
    desc: 'Full native Flutter BPMN 2.0.2 SDK (re-exporting the viewer) with editor, properties, Camunda/Zeebe, templates, FEEL, lint, and simulation.',
    deps: ['coim_flutter_bpmnviewer', 'coim_bpmn_modeler', 'coim_diagram_flutter', 'coim_feel'],
    tags: ['all', 'public', 'bpmn', 'flutter'],
    footprint: '+9.27 MiB (10 coim_* pkgs)',
  },
  {
    name: 'coim_flutter_erd', tier: 4, kind: 'flutter', role: 'public',
    label: 'Public Full ERD SDK',
    desc: 'Full native Flutter ERD SDK (re-exporting the viewer) with adaptive modeling, SQL import/export, relationships, auto-layout, and diagnostics.',
    deps: ['coim_flutter_erdviewer', 'coim_erd_modeler', 'coim_diagram_flutter'],
    tags: ['all', 'public', 'erd', 'flutter'],
    footprint: '+5.66 MiB (8 coim_* pkgs)',
  },
  {
    name: 'coim_bpmn_collab', tier: 4, kind: 'dart', role: 'collab',
    label: 'BPMN Collab Adapter',
    desc: 'Pure-Dart BPMN collaboration adapter mapping CommandStack transactions to revisioned ops plus server-side BPMN structural validation.',
    deps: ['coim_bpmn_modeler', 'coim_collab_core', 'coim_collab_server'],
    tags: ['all', 'bpmn', 'collab', 'dart'],
  },
  {
    name: 'coim_erd_collab', tier: 4, kind: 'dart', role: 'collab',
    label: 'ERD Collab Adapter',
    desc: 'Pure-Dart ERD collaboration adapter mapping schema mutations to revisioned ops plus server-side ERD structural validation.',
    deps: ['coim_erd_modeler', 'coim_collab_core', 'coim_collab_server'],
    tags: ['all', 'erd', 'collab', 'dart'],
  },
  // Additional 6 domains (workspace preview — not yet published to pub.dev)
  ...['dmn', 'cmmn', 'uml', 'flowchart', 'mindmap', 'workflow'].flatMap((d) => {
    const label = { dmn: 'DMN 1.3', cmmn: 'CMMN 1.1', uml: 'UML 2.5 (14)', flowchart: 'Flowchart', mindmap: 'Mind Map', workflow: 'Workflow' }[d];
    return [
      { name: `coim_${d}_core`, tier: 2, kind: 'dart', role: d, label: `${label} Core`, desc: `Pure-Dart ${label} semantic model, codecs, validator, scene builder, and SVG exporter (workspace preview).`, deps: ['coim_diagram_scene'], tags: ['all', d, 'viewer', 'dart'] },
      { name: `coim_${d}_modeler`, tier: 3, kind: 'dart', role: d, label: `${label} Modeler`, desc: `Pure-Dart ${label} modeling engine with undo/redo, rules, and layout (workspace preview).`, deps: [`coim_${d}_core`, 'coim_diagram_core', ...(d === 'dmn' ? ['coim_feel'] : [])], tags: ['all', d, 'dart'] },
      { name: `coim_flutter_${d}viewer`, tier: 3, kind: 'flutter', role: 'public', label: `Public ${label} Viewer`, desc: `Lightweight native Flutter ${label} viewer with zero editor or WebView deps (workspace preview).`, deps: [`coim_${d}_core`, 'coim_diagram_flutter_viewer', 'coim_diagram_scene'], tags: ['all', 'public', d, 'viewer', 'flutter'] },
      { name: `coim_flutter_${d}`, tier: 4, kind: 'flutter', role: 'public', label: `Public Full ${label} SDK`, desc: `Full native Flutter ${label} SDK re-exporting its viewer (workspace preview).`, deps: [`coim_flutter_${d}viewer`, `coim_${d}_modeler`, 'coim_diagram_flutter', ...(d === 'dmn' ? ['coim_feel'] : [])], tags: ['all', 'public', d, 'flutter'] },
      { name: `coim_${d}_collab`, tier: 4, kind: 'dart', role: 'collab', label: `${label} Collab Adapter`, desc: `Pure-Dart ${label} collaboration adapter and server validator (workspace preview).`, deps: [`coim_${d}_modeler`, 'coim_collab_core', 'coim_collab_server'], tags: ['all', d, 'collab', 'dart'] },
    ];
  }),
];
