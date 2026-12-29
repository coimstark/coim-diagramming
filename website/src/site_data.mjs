export const SITE_URL = 'https://diagrams.coim.uk';
export const REPO_URL = 'https://github.com/coimstark/coim-diagramming';
export const SDK = 'coim_diagram_flutter';
export const CORE = 'coim_diagram_core';
/** Published version of both packages. */
export const VERSION = '0.2.0';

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

/** Coim Studio binaries attached to the first release. */
export const STUDIO_RELEASE = 'coim-ecosystem-v0.1.0';
export const STUDIO_ARTIFACTS = [
  { platform: 'Android', file: 'coim-studio-android-release.apk', build: 'Android APK (unsigned/CI)', sha256: '24db4aaa8490b507fcb5dba880241197a7dd81ee650211d71d73ded7ded78a8d' },
  { platform: 'Linux (x64)', file: 'coim-studio-linux-x64.tar.gz', build: 'Linux x64 bundle', sha256: '5433253057c38310f5da951a75ff75487974d409e0ad7ae07650251c60c51df4' },
  { platform: 'macOS (ARM64)', file: 'coim-studio-macos-arm64-unsigned.zip', build: 'macOS ARM64 (unsigned)', sha256: 'f07949d027be1e8943b2f349d023a1a2bcabffd8fb4ac8f898bd424a98ad7ca4' },
  { platform: 'Windows (x64)', file: 'coim-studio-windows-x64-unsigned.zip', build: 'Windows x64 (unsigned)', sha256: '35b6463c6dda162765bd27374ba5d9988877d4e25688097630802b1480c2740c' },
];
