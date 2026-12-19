export const DOC_GROUPS = [
  {
    title: 'Getting Started',
    slugs: ['installation', 'selecting-packages', 'application-data-integration'],
  },
  {
    title: 'Process & Decision',
    slugs: ['bpmn-viewer', 'bpmn-sdk', 'dmn-sdk', 'cmmn-sdk'],
  },
  {
    title: 'Data & Architecture',
    slugs: ['erd-viewer', 'erd-sdk', 'uml-sdk'],
  },
  {
    title: 'General & Automation',
    slugs: ['flowchart-sdk', 'mindmap-sdk', 'workflow-sdk'],
  },
  {
    title: 'Standards & Limits',
    slugs: ['standards-and-interchange'],
  },
  {
    title: 'Architecture & Customization',
    slugs: ['headless-processing', 'programmatic-modeling', 'theming', 'rendering-customization', 'extensibility'],
  },
  {
    title: 'Mobile & Accessibility',
    slugs: ['mobile-integration', 'accessibility'],
  },
  {
    title: 'Collaboration & Ops',
    slugs: ['collaboration', 'server-deployment', 'security-integration'],
  },
  {
    title: 'Quality & Maintenance',
    slugs: ['performance', 'troubleshooting', 'migration-and-versioning'],
  },
];

export const DOC_PAGES = [
  {
    slug: 'installation',
    title: 'Installation & Availability',
    summary: 'Requirements, Dart/Flutter constraints, live pub.dev packages vs queued and workspace-preview packages.',
    html: `
<h2>Requirements</h2>
<ul>
  <li><strong>Dart SDK:</strong> <code>^3.14.0</code></li>
  <li><strong>Flutter SDK:</strong> <code>&gt;=3.50.0</code> (for Flutter packages)</li>
  <li><strong>Platforms:</strong> Android, iOS, iPadOS, macOS, Windows, Linux (Flutter Web is intentionally not supported)</li>
</ul>
<h2>Live on <code>pub.dev</code> (12 of 49 packages at <code>0.1.0</code>)</h2>
<p>Only packages marked <span class="badge badge-live">pub.dev 0.1.0</span> on the <a href="/packages/">Packages catalog</a> are currently installable via <code>pub add</code>:</p>
<div class="code-wrap"><pre><code># Currently live on pub.dev (0.1.0)
flutter pub add coim_flutter_bpmnviewer
dart pub add coim_bpmn_moddle coim_bpmn_viewer_core coim_bpmn_modeler
dart pub add coim_erd_core coim_erd_modeler coim_feel</code></pre></div>
<h2>Queued <code>0.1.0</code> (7) &amp; Workspace Preview (30)</h2>
<p>The remaining 7 initial packages (including <code>coim_flutter_bpmn</code>, <code>coim_flutter_erd</code>, <code>coim_flutter_erdviewer</code>, and collaboration packages) plus the 30 packages for DMN, CMMN, UML, Flowchart, Mind Map, and Workflow are not yet published on <code>pub.dev</code>. Consume them directly from Git while publication waves proceed:</p>
<div class="code-wrap"><pre><code>dependencies:
  coim_flutter_dmn:
    git:
      url: https://github.com/coimstark/coim-diagramming.git
      path: packages/coim_flutter_dmn</code></pre></div>
<h2>Platform Permissions (Collaboration Only)</h2>
<p>Offline viewers and editors require <strong>zero</strong> network permissions. If you enable optional live collaboration:</p>
<ul>
  <li><strong>macOS:</strong> Add <code>&lt;key&gt;com.apple.security.network.client&lt;/key&gt;&lt;true/&gt;</code> to both <code>DebugProfile.entitlements</code> and <code>Release.entitlements</code>.</li>
  <li><strong>Android:</strong> Add <code>&lt;uses-permission android:name="android.permission.INTERNET" /&gt;</code> to <code>AndroidManifest.xml</code>.</li>
</ul>`,
  },
  {
    slug: 'selecting-packages',
    title: 'Selecting Packages',
    summary: 'Pay-for-what-you-use dependency rules comparing viewers, full SDKs, headless engines, and collaboration.',
    html: `
<h2>Viewer vs Full SDK</h2>
<p>Every domain provides exactly two public Flutter packages: a lightweight read-only viewer with zero editor dependencies, and a full SDK that re-exports its viewer.</p>
<div class="table-wrap"><table>
  <thead><tr><th>Scenario</th><th>Package(s)</th><th class="num">coim_* Pkgs</th><th class="num">AOT Delta (macOS)</th></tr></thead>
  <tbody>
    <tr><td>Read-only BPMN display</td><td><code>coim_flutter_bpmnviewer</code></td><td class="num">5</td><td class="num">+4.82 MiB</td></tr>
    <tr><td>Full BPMN authoring</td><td><code>coim_flutter_bpmn</code></td><td class="num">10</td><td class="num">+9.27 MiB</td></tr>
    <tr><td>Read-only ERD display</td><td><code>coim_flutter_erdviewer</code></td><td class="num">4</td><td class="num">+3.88 MiB</td></tr>
    <tr><td>Full ERD authoring</td><td><code>coim_flutter_erd</code></td><td class="num">8</td><td class="num">+5.66 MiB</td></tr>
    <tr><td>Live read-only BPMN monitor</td><td><code>coim_flutter_bpmnviewer</code> + <code>coim_flutter_collab</code></td><td class="num">7</td><td class="num">+5.13 MiB</td></tr>
    <tr><td>Collaborative BPMN editor</td><td><code>coim_flutter_bpmn</code> + <code>coim_flutter_collab</code> + <code>coim_bpmn_collab</code></td><td class="num">14</td><td class="num">+9.49 MiB</td></tr>
  </tbody>
</table></div>
<h2>Hard Isolation Guarantees</h2>
<ul>
  <li>Pure-Dart packages (30) never import <code>package:flutter</code>, <code>dart:ui</code>, <code>dart:html</code>, <code>dart:js</code>, or <code>dart:ffi</code>.</li>
  <li>Generic foundation packages (<code>coim_diagram_*</code>) never import any domain, FEEL, or collaboration package.</li>
  <li>All 8 domains remain mutually isolated (only BPMN and DMN use <code>coim_feel</code>).</li>
  <li>Lightweight viewers never depend on editors, <code>coim_diagram_core</code>, <code>coim_diagram_flutter</code>, FEEL, simulation, templates, or collaboration.</li>
</ul>
<p>Use the 8-domain interactive chooser on the <a href="/packages/">Packages catalog</a>.</p>`,
  },
  {
    slug: 'application-data-integration',
    title: 'API, File & Controller Integration',
    summary: 'Load diagrams from backend APIs, local files, bytes, or programmatic builders and drive live execution monitoring without SDK networking.',
    html: `
<h2>Consistent Constructors Across All 8 Domains</h2>
<p>Every viewer and editor accepts application-supplied strings, bytes, local <code>File</code> handles, parsed domain documents, asset bundles, and external controllers — zero mandatory networking dependencies or app-shell lock-in:</p>
<ul>
  <li><code>.asset(path, assetBundle: ...)</code> — bundled assets</li>
  <li><code>.xml(str)</code> / <code>.sql(str)</code> / <code>.json(str)</code> / <code>.xmi(str)</code> / <code>.mermaid(str)</code> / <code>.markdown(str)</code> / <code>.opml(str)</code> / <code>.freemind(str)</code></li>
  <li><code>.memory(uint8List)</code> — binary API responses</li>
  <li><code>.file(ioFile)</code> — local disk files (errors flow to <code>errorBuilder</code> / <code>onError</code>)</li>
  <li><code>.document(doc)</code> / <code>.schema(doc)</code> — pre-parsed semantic models</li>
  <li><code>.controller(controller: ctrl)</code> — dynamic reloads, navigation, badges, and state management integration</li>
  <li><code>.blank()</code> — empty authoring document (on editors)</li>
</ul>
<h2>External Backend BPMN Execution Monitor</h2>
<div class="code-wrap"><pre><code>final ctrl = CoimBpmnViewerController();
await ctrl.importXml(apiResponseXml);
ctrl.applyExecutionState({
  'Task_Approve': BpmnElementStatus.active,
  'StartEvent_1': BpmnElementStatus.completed,
}, badges: {'Task_Approve': 'SLA 18m'});
ctrl.focusElement('Task_Approve', zoom: 1.15);</code></pre></div>
<h2>ERD Table &amp; Column Explorer</h2>
<div class="code-wrap"><pre><code>final erd = CoimErdViewerController();
erd.importSql(backendDdl, dialect: ErdDialect.postgresql);
erd.focusTable('orders');
erd.focusColumn('orders', 'customer_id');
erd.setTableBadge('orders', '1.2M rows');</code></pre></div>`,
  },
  {
    slug: 'bpmn-viewer',
    title: 'BPMN Viewer',
    summary: 'Lightweight read-only native Flutter BPMN 2.0.2 viewer with overlays, search, minimap, and status markers.',
    html: `
<h2>Constructors</h2>
<p><code>CoimBpmnViewer</code> supports <code>.xml(str, diagramId: ...)</code>, <code>.asset</code>, <code>.memory</code>, <code>.file</code>, <code>.document</code>, and <code>.controller(controller: ...)</code>. <em>(Currently live on <code>pub.dev</code> at <code>0.1.0</code>; <code>0.1.1</code> maturity updates are in the workspace.)</em></p>
<div class="code-wrap"><pre><code>import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';

CoimBpmnViewer.xml(
  processXmlFromApi,
  interactive: true,
  enableSelection: true,
  showMinimap: true,
  showSearch: true,
  emptyBuilder: (_) => const Text('No process loaded'),
  errorBuilder: (_, err) => Text('Parse error: \$err'),
  onElementTap: (element) => debugPrint('\${element.id}: \${element.type}'),
);</code></pre></div>
<h2>Noninteractive Previews</h2>
<p>Set <code>interactive: false, showMinimap: false, showZoomControls: false, showSearch: false</code> to render lightweight BPMN previews inside scrollable lists. Multiple independent viewers coexist cleanly with isolated scene graphs and render caches.</p>`,
  },
  {
    slug: 'bpmn-sdk',
    title: 'Full BPMN SDK',
    summary: 'Complete native Flutter BPMN 2.0.2 authoring with Camunda 7/Zeebe, Element Templates, FEEL, lint, and simulation.',
    html: `
<h2>Quick Start</h2>
<p><code>coim_flutter_bpmn</code> re-exports <code>coim_flutter_bpmnviewer</code> and adds <code>CoimBpmnEditor</code>, <code>CoimBpmnController</code>, Camunda 7/Zeebe properties panels, Element Templates, FEEL editing, linting, diffing, Choreography &amp; Conversation modeling, and native token simulation. <em>(Queued <code>0.1.0</code> / workspace <code>0.1.1</code> — see <a href="/packages/">availability</a>.)</em></p>
<div class="code-wrap"><pre><code>import 'package:coim_flutter_bpmn/bpmn.dart';

final ctrl = CoimBpmnController(
  profile: BpmnModdleProfile.zeebe,
  additionalPackages: [myVendorModdleDescriptor],
)..createDiagram();

CoimBpmnEditor(
  controller: ctrl,
  readOnly: false,
  enableLinting: true,
  enableTokenSimulation: true,
  onError: (err) => debugPrint('Load error: \$err'),
);</code></pre></div>
<p>Supports collapsed <code>SubProcess</code> and <code>SubChoreography</code> drilldown, <code>importBytes</code>, <code>importDefinitions</code>, <code>openDiagramById</code>, <code>drillUp</code>, custom <code>toolbarBuilder</code>/<code>paletteBuilder</code>/<code>inspectorBuilder</code>, and runtime <code>didUpdateWidget</code> reloading.</p>`,
  },
  {
    slug: 'dmn-sdk',
    title: 'DMN 1.3 SDK & Viewer',
    summary: 'DRD modeling, adaptive decision-table editing, BKM/context logic, and live native FEEL evaluation.',
    html: `
<p><span class="badge badge-preview">Workspace Preview</span> Not yet published on <code>pub.dev</code>.</p>
<h2>DRD, Decision Tables &amp; Evaluator</h2>
<ul>
  <li><strong>DRD Canvas:</strong> Create Decisions, InputData, BKMs, Knowledge Sources, Decision Services, and Text Annotations; connect requirements via the <strong>Connect</strong> tool backed by <code>DmnRules.allowedRequirementKind</code>; rename and edit metadata in the <strong>Props</strong> tab.</li>
  <li><strong>Adaptive Table Editor:</strong> Spreadsheet <code>DataTable</code> on tablet/desktop and touch rule cards on smartphone. Tap column headers to edit/delete input &amp; output clauses, reorder rules up/down, edit rule descriptions, and validate FEEL expressions inline.</li>
  <li><strong>Boxed Logic &amp; BKM:</strong> Edit literal FEEL expressions, boxed context entries, and BKM encapsulated logic with formal parameters.</li>
  <li><strong>Mobile Reachability:</strong> Tabbed bottom sheet exposes <strong>Props | Eval | Lint</strong> on phones (<code>&lt;680px</code>).</li>
</ul>
<div class="code-wrap"><pre><code>import 'package:coim_flutter_dmn/dmn.dart';

final ctrl = CoimDmnController()..createBlankDiagram(name: 'Credit Rules');
final inp = ctrl.modeling.createInputData(name: 'Credit Score');
final dec = ctrl.modeling.createDecision(name: 'Risk Tier');
ctrl.modeling.connect(inp.id, dec.id);
final res = ctrl.evaluate({'creditScore': 740});</code></pre></div>`,
  },
  {
    slug: 'cmmn-sdk',
    title: 'CMMN 1.1 SDK & Viewer',
    summary: 'Nested case stages, host-attached entry/exit sentry diamonds, roles, discretionary items, and lifecycle overlays.',
    html: `
<p><span class="badge badge-preview">Workspace Preview</span> Not yet published on <code>pub.dev</code>.</p>
<h2>Case Plan Semantics</h2>
<ul>
  <li><strong>Real Stage Nesting:</strong> Child plan items are parented to their owning stage shape so moving a stage moves its nested children; collapsing a stage hides nested items and shows a <code>+</code> badge.</li>
  <li><strong>Sentries &amp; Criteria:</strong> Entry/exit diamonds attach as <code>host</code> children on tasks/stages. Use the <strong>Connect (Sentry)</strong> tool or the Inspector to edit <code>standardEvent</code> and <code>ifPart</code> conditions.</li>
  <li><strong>Roles &amp; Task Kinds:</strong> Manage case roles, assign <code>roleId</code> to human tasks, switch task/listener kinds, and toggle <code>requiredRule</code>, <code>repetitionRule</code>, <code>manualActivationRule</code>, and <code>isDiscretionary</code>.</li>
  <li><strong>Lifecycle Overlay:</strong> Drive active/completed/enabled states externally via <code>applyCaseLifecycleState(...)</code>.</li>
</ul>
<div class="code-wrap"><pre><code>import 'package:coim_flutter_cmmn/cmmn.dart';

final ctrl = CoimCmmnController()..createBlankCase(name: 'Claim');
final stage = ctrl.modeling.createStage(name: 'Investigation');
final task = ctrl.modeling.createTask(
  name: 'Assess Damage',
  taskKind: CmmnTaskKind.human,
  parentStageId: stage.id,
);
ctrl.applyCaseLifecycleState({task.id: CmmnLifecycleState.active});</code></pre></div>`,
  },
  {
    slug: 'erd-viewer',
    title: 'ERD Viewer',
    summary: "Lightweight read-only Crow's Foot ERD viewer with SQL DDL and JSON loading and zero BPMN dependencies.",
    html: `
<p><span class="badge badge-queued">Queued 0.1.0</span> Workspace version <code>0.1.1</code>; <code>coim_erd_core</code> is already live on <code>pub.dev</code> at <code>0.1.0</code>.</p>
<h2>Constructors</h2>
<ul>
  <li><code>CoimErdViewer.sql(sql, dialect: ErdDialect.postgresql)</code> — PostgreSQL, MySQL, SQLite, SQL Server</li>
  <li><code>CoimErdViewer.json(jsonStr)</code> — deterministic Coim ERD JSON codec</li>
  <li><code>CoimErdViewer.schema(erdSchemaDocument)</code> — pre-parsed <code>ErdSchemaDocument</code></li>
  <li><code>CoimErdViewer.asset(...)</code>, <code>.memory(...)</code>, <code>.file(...)</code>, and <code>.controller(controller: ...)</code></li>
</ul>
<div class="code-wrap"><pre><code>import 'package:coim_flutter_erdviewer/erdviewer.dart';

const CoimErdViewer.sql(
  'CREATE TABLE users (id BIGSERIAL PRIMARY KEY, email VARCHAR(255) NOT NULL UNIQUE);',
  dialect: ErdDialect.postgresql,
);</code></pre></div>`,
  },
  {
    slug: 'erd-sdk',
    title: 'Full ERD SDK',
    summary: 'Adaptive native Flutter ERD modeling with SQL DDL round-trip, composite keys, M:N helpers, and auto-layout.',
    html: `
<p><span class="badge badge-queued">Queued 0.1.0</span> Workspace version <code>0.1.1</code>.</p>
<h2>Quick Start</h2>
<div class="code-wrap"><pre><code>import 'package:coim_flutter_erd/erd.dart';

final ctrl = CoimErdController()..createBlankSchema(name: 'Shop');
final users = ctrl.addTable(name: 'users');
ctrl.modeling.addColumn(users.id, name: 'email', dataType: 'VARCHAR(255)');
ctrl.modeling.materializeManyToMany(tableAId: users.id, tableBId: roles.id);

CoimErdEditor(
  controller: ctrl,
  onColumnTap: (table, col) => debugPrint('\${table.name}.\${col.name}'),
);</code></pre></div>
<p>Supports multi-select deletion, column hit-testing inside the editor, phone Inspector &amp; Validation sheet, and round-trip SQL DDL export across PostgreSQL, MySQL, SQLite, and SQL Server.</p>`,
  },
  {
    slug: 'uml-sdk',
    title: 'UML 2.5 SDK (All 14 Types)',
    summary: 'Shared reusable UmlModel across all 7 structural and 7 behavioral UML diagrams with practical XMI 2.5.',
    html: `
<p><span class="badge badge-preview">Workspace Preview</span> Not yet published on <code>pub.dev</code>.</p>
<h2>All 14 Diagram Types Over One Shared Model</h2>
<p>Structural: Class, Object, Package, Component, Composite Structure, Deployment, Profile. Behavioral: Use Case, Activity, State Machine, Sequence, Communication, Interaction Overview, Timing.</p>
<ul>
  <li><strong>Shared Repository:</strong> Renaming a class updates every diagram referencing it. Search the uncapped Model Browser to place existing elements onto additional views.</li>
  <li><strong>Domain-Specific Inspectors:</strong> Edit attributes, operations, and enum literals on classifiers; quick <code>+ Message</code> and <code>alt/opt/loop/par/break/ref</code> fragment operators on Sequence diagrams; tick/state interval CRUD on Timing waveforms; entry/do/exit actions on States; labels and multiplicities on relationships.</li>
  <li><strong>Rendering:</strong> Hollow/filled diamonds for aggregation/composition, dashed open arrows for async/reply/dependency, and end multiplicities/roles.</li>
</ul>`,
  },
  {
    slug: 'flowchart-sdk',
    title: 'Flowchart & Mermaid SDK',
    summary: '15 standard symbols, custom node catalogs, swimlanes, groups, TD/LR orthogonal & curved routing, Mermaid/DOT.',
    html: `
<p><span class="badge badge-preview">Workspace Preview</span> Not yet published on <code>pub.dev</code>.</p>
<h2>Capabilities</h2>
<ul>
  <li>All 15 standard <code>FlowchartNodeKind</code> symbols plus developer-registered <code>FlowchartNodeCatalog</code> custom nodes with custom fill/stroke hex colors.</li>
  <li>Direction-aware TD/LR orthogonal routing and true cubic bezier <code>curved</code> routing with tangent-aligned arrowheads.</li>
  <li>Mermaid decoder supporting inline node definitions, chained edges (<code>A --&gt; B --&gt; C</code>), dotted/thick arrows (<code>-.-></code>, <code>==&gt;</code>), <code>subgraph ... end</code> groups, and automatic layered layout.</li>
  <li>Swimlanes, groups (bounds synced on move/resize), DOT cluster export, and Connect tool + Inspector.</li>
</ul>
<div class="code-wrap"><pre><code>import 'package:coim_flutter_flowchartviewer/flowchartviewer.dart';

const CoimFlowchartViewer.mermaid('''
flowchart TD
  S(["Start"]) --> C{"Authorized?"}
  C -->|Yes| P["Process"]
  C -.-> N["Notify"]
''');</code></pre></div>`,
  },
  {
    slug: 'mindmap-sdk',
    title: 'Mind Map & Outline SDK',
    summary: 'Dual Canvas + Outline editing, radial/tree/orgChart layouts, keyboard shortcuts, and OPML/Markdown/FreeMind.',
    html: `
<p><span class="badge badge-preview">Workspace Preview</span> Not yet published on <code>pub.dev</code>.</p>
<h2>Dual Canvas &amp; Outline Editing</h2>
<ul>
  <li>5 layout modes: <code>radial</code>, <code>balancedTree</code>, <code>rightTree</code>, <code>leftTree</code>, and <code>orgChart</code>.</li>
  <li>Keyboard flow (guarded against focused <code>EditableText</code>): <code>Tab</code> adds child &amp; selects it, <code>Enter</code> adds sibling &amp; selects it, <code>Delete</code> removes non-root topic, Arrow keys navigate tree.</li>
  <li>Rich Topic Inspector: title, notes, icons, tags, priority (1–5), progress (0–100%), color swatches, cycle-safe reparent dropdown, and cross-topic relationships with labeled arrowheads.</li>
  <li>Codecs: JSON, OPML 2.0 (incl. multi-root wrapping), Markdown (headings + notes), and FreeMind <code>.mm</code> (<code>&lt;richcontent&gt;</code> notes &amp; <code>&lt;icon&gt;</code>).</li>
</ul>`,
  },
  {
    slug: 'workflow-sdk',
    title: 'Workflow & Typed Ports SDK',
    summary: 'Extensible node catalogs, typed port compatibility checks, dynamic schema forms, variables, and execution overlays.',
    html: `
<p><span class="badge badge-preview">Workspace Preview</span> Not yet published on <code>pub.dev</code>.</p>
<h2>Typed-Port Authoring</h2>
<ul>
  <li><strong>Shared Geometry:</strong> <code>WorkflowPortGeometry</code> guarantees pixel-exact port positions across scene building, rendering, and tap hit-testing.</li>
  <li><strong>Canvas + Inspector Connections:</strong> Tap an output port to highlight compatible input ports in green (incompatible in muted red); incompatible taps explain the type mismatch via SnackBar. On phones, connect with 1 tap inside the Node Inspector.</li>
  <li><strong>All 6 Field Kinds:</strong> <code>string</code>, <code>number</code>, <code>boolean</code> (Switch), <code>select</code>, <code>json</code> (live syntax check), and <code>expression</code> (clickable <code>{{var}}</code> chips), with persistent controllers so typing never loses focus or cursor position.</li>
  <li><strong>Graph Rules &amp; Variables:</strong> Enforces <code>port.multiple == false</code>, Tarjan SCC cycle checks (unless <code>allowLoops</code> or loop node), full Variables CRUD, groups, and <code>durationMs</code>/<code>outputPreview</code> execution overlays.</li>
</ul>`,
  },
  {
    slug: 'standards-and-interchange',
    title: 'Standards & Interchange Limits',
    summary: 'Honest coverage matrix detailing lossless round-trips vs practical interchange subsets across all 8 domains.',
    html: `
<div class="table-wrap"><table>
  <thead><tr><th>Domain</th><th>Standard / Format</th><th>Coverage &amp; Honest Limits</th></tr></thead>
  <tbody>
    <tr><td><strong>BPMN 2.0.2</strong></td><td>OMG BPMN 2.0.2 XML + BPMNDI, Camunda 7, Zeebe</td><td>Lossless round-trip of unknown extensions &amp; vendor attributes verified by differential oracles. Choreography &amp; Conversation supported natively (beyond upstream bpmn-js).</td></tr>
    <tr><td><strong>ERD</strong></td><td>PostgreSQL, MySQL, SQLite, SQL Server DDL + JSON</td><td>Covers tables, columns, PK/FK/UK/composite keys, defaults, indexes, check constraints. Exotic procedural triggers/stored procedures are not modeled visually.</td></tr>
    <tr><td><strong>DMN 1.3</strong></td><td>DMN XML + DMNDI + JSON + FEEL</td><td>Covers DRDs, decision tables (7 hit policies + collect aggregators), literal/context expressions, BKM logic, and live <code>FeelEvaluator</code>. Some exotic boxed invocations/relations have simplified UI editing.</td></tr>
    <tr><td><strong>CMMN 1.1</strong></td><td>CMMN XML + CMMNDI + JSON</td><td>Covers cases, nested stages, tasks, milestones, event listeners, sentries (onPart + ifPart), discretionary items, roles, case files. Not a full server-side case execution engine.</td></tr>
    <tr><td><strong>UML 2.5</strong></td><td>JSON + Practical XMI 2.5 Subset</td><td>All 14 diagram types share one <code>UmlModel</code>. Coim-to-Coim XMI round-trips losslessly via embedded <code>&lt;xmi:Extension extender="coim-uml"&gt;</code>. Foreign XMI 2.5 import supports nested packages, generalizations, <code>ownedEnd</code> associations, visibility, and enum literals — complex OMG UMLDI and behavioral XMI profiles are partial.</td></tr>
    <tr><td><strong>Flowchart</strong></td><td>JSON + Mermaid + Graphviz DOT</td><td>Mermaid import handles inline defs, chained edges, dotted/thick arrows, and subgraphs with auto-layout; arbitrary Mermaid theme directives/CSS are ignored. DOT is export-only (clusters included).</td></tr>
    <tr><td><strong>Mind Map</strong></td><td>JSON + OPML 2.0 + Markdown + FreeMind <code>.mm</code></td><td>Markdown supports headings, bullets, and notes. FreeMind supports notes &amp; icons. Proprietary XMind/MindManager binary themes are not supported.</td></tr>
    <tr><td><strong>Workflow</strong></td><td>Coim JSON schema</td><td>Domain-extensible graph contract with typed ports, variables, groups, and validation. Intentionally backend-agnostic (bring your own runner).</td></tr>
  </tbody>
</table></div>`,
  },
  {
    slug: 'headless-processing',
    title: 'Headless Processing',
    summary: 'Pure-Dart XML, SQL DDL, FEEL, SVG export, diffing, linting, and auto-layout pipelines with zero Flutter.',
    html: `
<h2>BPMN XML &amp; SVG (<code>coim_bpmn_moddle</code>, <code>coim_bpmn_viewer_core</code>)</h2>
<div class="code-wrap"><pre><code>import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_viewer_core/coim_bpmn_viewer_core.dart';

final viewer = HeadlessBpmnViewer()..importXmlSync(xmlString);
final svg = viewer.saveSvg();
viewer.dispose();</code></pre></div>
<h2>ERD SQL &amp; Auto-Layout (<code>coim_erd_core</code>, <code>coim_erd_modeler</code>)</h2>
<div class="code-wrap"><pre><code>import 'package:coim_erd_core/coim_erd_core.dart';
import 'package:coim_erd_modeler/coim_erd_modeler.dart';

final parsed = const ErdSqlParser().parse(sql, dialect: ErdDialect.postgresql);
const ErdAutoLayout().layout(parsed.document);
final svg = const ErdSvgExporter().export(parsed.document);</code></pre></div>
<p>Every one of the 8 domains ships a pure-Dart <code>coim_&lt;domain&gt;_core</code> and <code>coim_&lt;domain&gt;_modeler</code> runnable in CLIs, backend validators, and SVG export pipelines.</p>`,
  },
  {
    slug: 'programmatic-modeling',
    title: 'Programmatic Modeling',
    summary: 'Transactional CommandStack modeling, undo/redo, live-shape resolution, and auto-placement.',
    html: `
<p>Every modeling operation updates the semantic model, Diagram Interchange, scene graph, spatial index, and undo/redo history atomically. <code>MoveShapeHandler</code> and <code>ResizeShapeHandler</code> resolve live shapes from <code>ElementRegistry</code> so undo/redo remains consistent even across full scene rebuilds.</p>
<div class="code-wrap"><pre><code>import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

final modeler = HeadlessBpmnModeler()..createDiagram();
final start = modeler.elementRegistry.get('StartEvent_1')! as DiagramShape;
final task = modeler.elementFactory.createBpmnShape(type: 'bpmn:ServiceTask');
modeler.modeling.updateProperties(task, const {'name': 'Audit Invoice'});
modeler.autoPlace.append(start, task);
modeler.undo();
modeler.redo();</code></pre></div>`,
  },
  {
    slug: 'theming',
    title: 'Theming',
    summary: 'Value-equal light/dark palettes across all 8 domains with Material 3 integration.',
    html: `
<p>All 8 domain theme classes (<code>BpmnThemeData</code>, <code>ErdThemeData</code>, <code>DmnThemeData</code>, <code>CmmnThemeData</code>, <code>UmlThemeData</code>, <code>FlowchartThemeData</code>, <code>MindMapThemeData</code>, <code>WorkflowThemeData</code>) implement <code>operator ==</code> and <code>hashCode</code>, so passing inline <code>.light()</code> or <code>.dark()</code> themes never thrashes render caches. All widgets sync theme changes cleanly in <code>didUpdateWidget</code>.</p>`,
  },
  {
    slug: 'rendering-customization',
    title: 'Rendering Customization',
    summary: 'Custom DiagramElementRenderers, foreground painters, element-anchored overlays, and SVG/PNG export.',
    html: `
<ul>
  <li><code>customRenderers</code>: override drawing for specific element types via <code>DiagramElementRenderer</code>.</li>
  <li><code>foregroundPainter</code> / <code>canvasForegroundPainter</code>: paint live overlays (presence cursors, heatmaps, SLA indicators) in canvas space.</li>
  <li><code>overlayBuilder</code> / <code>canvasOverlayBuilder</code>: anchor interactive Flutter widgets to diagram elements.</li>
</ul>
<p>Pure-Dart SVG exporters exist for all 8 domains with safe XML/color sanitization; Flutter viewers and controllers provide high-DPI raster PNG export via <code>DiagramPngExporter</code>.</p>`,
  },
  {
    slug: 'extensibility',
    title: 'Extensibility',
    summary: 'Custom moddle descriptors, lint rules, node catalogs, providers, and collab transports.',
    html: `
<ul>
  <li><strong>Moddle Descriptors:</strong> Pass <code>additionalPackages</code> to <code>BpmnModdle</code>, <code>CoimBpmnViewerController</code>, or <code>CoimBpmnController</code> (or call <code>registerModdlePackage</code> dynamically).</li>
  <li><strong>Custom Node Catalogs:</strong> Register domain node definitions on <code>FlowchartNodeCatalog</code> and <code>WorkflowNodeCatalog</code> — custom colors, ports, and dynamic property schemas appear automatically in toolbars and inspectors.</li>
  <li><strong>Custom Lint Rules &amp; Providers:</strong> Subclass <code>BpmnLintRule</code>, <code>BpmnPaletteProvider</code>, <code>BpmnContextPadProvider</code>, or <code>BpmnPropertiesProvider</code>.</li>
  <li><strong>Custom Collab Transports &amp; Storage:</strong> Implement <code>CollabTransport</code>, <code>CollabAuthProvider</code>, <code>CollabStorage</code>, or <code>CollabServerDomainValidator</code>.</li>
</ul>`,
  },
  {
    slug: 'mobile-integration',
    title: 'Mobile Integration',
    summary: 'Viewport-driven layouts for smartphones, tablets, and desktops with touch-friendly sheets and controls.',
    html: `
<ul>
  <li><strong>Smartphone (&lt; 680 px):</strong> Pinch-zoom, two-finger pan, touch handles, tabbed bottom sheets (DMN <strong>Props | Eval | Lint</strong>, ERD <strong>Inspector | Validation</strong>, CMMN/Flowchart/Workflow inspectors, Mind Map outline), and 1-tap port connections.</li>
  <li><strong>Tablet (680–1079 px):</strong> Balanced split panes, collapsible palettes, stylus and hardware keyboard shortcuts.</li>
  <li><strong>Desktop (&ge; 1080 px):</strong> Persistent palettes, side-by-side inspectors, marquee lasso, scroll-wheel zoom, and full keyboard navigation.</li>
</ul>`,
  },
  {
    slug: 'accessibility',
    title: 'Accessibility',
    summary: 'Semantics layer, keyboard navigation, localization, high contrast, and non-color-only notation.',
    html: `
<ul>
  <li><code>DiagramSemanticsLayer</code> exposes visible shapes and connections to assistive tech.</li>
  <li><code>BpmnLocalizations.delegate</code> supports <code>en</code>, <code>de</code>, and <code>id</code>.</li>
  <li>Keyboard support covers undo/redo, delete, zoom, tab traversal, and Mind Map <code>Tab</code>/<code>Enter</code>/Arrow navigation (guarded against focused <code>EditableText</code>).</li>
</ul>`,
  },
  {
    slug: 'collaboration',
    title: 'Collaboration',
    summary: 'Granular revisioned operations, clean remote undo isolation, offline queues, and server-side validation.',
    html: `
<p>All 8 domains ship optional collaboration adapters (<code>coim_&lt;domain&gt;_collab</code>) sharing <code>coim_collab_core</code>, <code>coim_collab_server</code>, and <code>coim_flutter_collab</code>:</p>
<ul>
  <li><strong>Granular Semantic Ops:</strong> DMN, CMMN, UML (with <code>diagramId</code> scoping &amp; bulk-move dedupe), Flowchart (incl. move/resize sync), Mind Map (tree reparenting &amp; cycle checks), Workflow (port-type validation &amp; move/resize sync), and BPMN emit granular mutations with true <code>inverseMutations</code>.</li>
  <li><strong>Clean Local Undo:</strong> Remote peer operations apply directly to the model under <code>_applyingRemote</code> guards and never pollute the local user's undo stack.</li>
  <li><strong>Server-Side Validation:</strong> Each domain's <code>CollabServerDomainValidator</code> validates snapshots and committed ops (rejecting cycles, root deletes, dangling endpoints, incompatible workflow ports, and invalid table cells).</li>
</ul>`,
  },
  {
    slug: 'server-deployment',
    title: 'Reference Server Deployment',
    summary: 'Self-hosting coim_collab_server with Docker, TLS termination, JSONL persistence, and resource limits.',
    html: `
<div class="code-wrap"><pre><code>docker build -f packages/coim_collab_server/Dockerfile -t coim-collab-server:0.1.0 .
docker run -d --name coim-collab --memory=256m --read-only \\
  -p 127.0.0.1:8080:8080 -v collab_data:/data \\
  -e COIM_EDITOR_TOKEN="replace-with-strong-token" \\
  coim-collab-server:0.1.0</code></pre></div>
<p>See <a href="https://github.com/coimstark/coim-diagramming/blob/main/docs/server-deployment.md" target="_blank" rel="noopener">docs/server-deployment.md</a> for TLS proxy and auth hook examples.</p>`,
  },
  {
    slug: 'security-integration',
    title: 'Security Integration',
    summary: 'XML safety guards, SVG color sanitization, server-side RBAC, and vulnerability reporting.',
    html: `
<ul>
  <li><strong>XML Security:</strong> Blocks DTD/entity expansion and enforces payload size and nesting depth limits.</li>
  <li><strong>SVG Sanitization:</strong> Escapes XML text/attributes and restricts colors to safe hex/functional literals.</li>
  <li><strong>Collab RBAC:</strong> Enforces <code>owner</code>, <code>editor</code>, <code>commenter</code>, and <code>viewer</code> server-side on every mutation.</li>
</ul>`,
  },
  {
    slug: 'performance',
    title: 'Performance',
    summary: 'Measured Flutter Profile AOT frame timings, Native AOT scaling, and release binary footprints.',
    html: `
<h2>Flutter Profile AOT (macOS ARM64, Metal Impeller, 1280&times;800)</h2>
<div class="table-wrap"><table>
  <thead><tr><th>Diagram Size</th><th class="num">Total Els</th><th class="num">Import + Render</th><th class="num">Pan UI p50/p95</th><th class="num">&le;8.33 ms</th><th class="num">Drag UI p50</th></tr></thead>
  <tbody>
    <tr><td>50 nodes</td><td class="num">101</td><td class="num">10.67 ms</td><td class="num">1.50 / 1.80 ms</td><td class="num">100%</td><td class="num">0.65 ms</td></tr>
    <tr><td>250 nodes</td><td class="num">501</td><td class="num">19.65 ms</td><td class="num">2.17 / 2.65 ms</td><td class="num">100%</td><td class="num">0.30 ms</td></tr>
    <tr><td>500 nodes</td><td class="num">1,001</td><td class="num">24.39 ms</td><td class="num">2.11 / 2.54 ms</td><td class="num">100%</td><td class="num">0.56 ms</td></tr>
    <tr><td>2,500 nodes</td><td class="num">5,001</td><td class="num">87.30 ms</td><td class="num">3.22 / 4.12 ms</td><td class="num">100%</td><td class="num">0.30 ms</td></tr>
    <tr><td>5,000 nodes</td><td class="num">10,001</td><td class="num">166.54 ms</td><td class="num">4.48 / 4.86 ms</td><td class="num">100%</td><td class="num">0.27 ms</td></tr>
  </tbody>
</table></div>
<p>Measured on macOS ARM64 Metal Impeller; not extrapolated to smartphone SoCs.</p>`,
  },
  {
    slug: 'troubleshooting',
    title: 'Troubleshooting',
    summary: 'Solutions for SDK constraints, unpublished workspace packages, WebSocket permissions, and missing BPMNDI.',
    html: `
<ul>
  <li><strong><code>pub add</code> says package not found:</strong> Only 12 packages are currently live on <code>pub.dev</code> (<code>0.1.0</code>). Check the <a href="/packages/">availability badge</a> and use Git path dependencies for queued or workspace-preview packages.</li>
  <li><strong>Flutter version mismatch:</strong> Upgrade to Flutter <code>3.50.3</code>+ / Dart <code>3.14.3</code>+.</li>
  <li><strong>Web build fails:</strong> Coim is intentionally native-only (Android, iOS, iPadOS, macOS, Windows, Linux).</li>
  <li><strong>Blank BPMN canvas:</strong> DI-less XML needs <code>BpmnAutoLayout().layoutXml(xml)</code> and bounded layout constraints.</li>
</ul>`,
  },
  {
    slug: 'migration-and-versioning',
    title: 'Migration & 49-Package Publication Plan',
    summary: 'SemVer policy, pre-Coim renames, and the resumable 4-wave pub.dev publication plan.',
    html: `
<h2>Current Publication Waves</h2>
<p><code>tools/release/ecosystem_manifest.json</code> tracks all 49 packages (44 at <code>0.1.0</code>, 5 at <code>0.1.1</code>) respecting <code>pub.dev</code>'s 12 new-packages/day rate limit:</p>
<ul>
  <li><strong>Wave 1 (snapshot <code>22d1d50</code>):</strong> Finish the remaining 7 queued <code>0.1.0</code> packages and transfer all 19 to verified publisher <code>coim.uk</code>.</li>
  <li><strong>Wave 2 (<code>main</code>):</strong> Publish 5 <code>0.1.1</code> updates (incl. <code>coim_feel 0.1.1</code> before DMN) + first 12 new packages (DMN, CMMN, UML core/modeler/viewer).</li>
  <li><strong>Wave 3 (<code>main</code>):</strong> Next 12 new packages (CMMN collab, UML SDK/collab, Flowchart/Mind Map/Workflow foundations &amp; viewers).</li>
  <li><strong>Wave 4 (<code>main</code>):</strong> Final 6 new packages (Flowchart, Mind Map, Workflow full SDKs &amp; collab adapters).</li>
</ul>`,
  },
];
