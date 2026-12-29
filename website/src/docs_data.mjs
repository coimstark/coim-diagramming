import { addedMiB } from './footprint.mjs';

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
    title: 'Standards',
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
    title: 'Collaboration & Security',
    slugs: ['collaboration', 'server-deployment', 'security-integration'],
  },
  {
    title: 'Reference',
    slugs: ['performance', 'troubleshooting', 'migration-and-versioning'],
  },
];

export const DOC_PAGES = [
  {
    slug: 'installation',
    title: 'Installation',
    summary: 'Add one package and show your first diagram.',
    html: `
<div class="code-wrap"><pre><code>flutter pub add coim_diagram_flutter</code></pre></div>
<p>You need Flutter 3.50 (Dart 3.14) or later. Coim runs on Android, iOS, macOS, Windows, and Linux. Flutter web is not supported.</p>
<h2>Show a diagram</h2>
<div class="code-wrap"><pre><code>import 'package:coim_diagram_flutter/bpmn_viewer.dart';
import 'package:flutter/material.dart';

void main() => runApp(const MaterialApp(
  home: Scaffold(body: CoimBpmnViewer.asset('assets/order.bpmn')),
));</code></pre></div>
<h2>Edit a diagram</h2>
<div class="code-wrap"><pre><code>import 'package:coim_diagram_flutter/bpmn_editor.dart';

const CoimBpmnEditor.blank();</code></pre></div>
<p>The other seven domains work the same way. <a href="/docs/selecting-packages/">Choose an import</a>.</p>
<h2>Without Flutter</h2>
<p>For servers and command-line tools, use the engine directly: <code>dart pub add coim_diagram_core</code>. See <a href="/docs/headless-processing/">Headless processing</a>.</p>
<h2>Permissions</h2>
<p>Viewers and editors need no permissions. Only live collaboration uses the network:</p>
<ul>
  <li><strong>macOS:</strong> add <code>com.apple.security.network.client</code> to both entitlements files.</li>
  <li><strong>Android:</strong> add <code>android.permission.INTERNET</code> to <code>AndroidManifest.xml</code>.</li>
</ul>`,
  },
  {
    slug: 'selecting-packages',
    title: 'Choosing Imports',
    summary: 'Import only the viewers and editors your app uses.',
    html: `
<p><code>coim_diagram_flutter</code> is one package with separate libraries. Your app compiles only the libraries it imports, so a BPMN viewer does not carry the BPMN editor or the other seven domains.</p>
<div class="table-wrap"><table>
  <thead><tr><th>Library</th><th>Contents</th></tr></thead>
  <tbody>
    <tr><td><code>&lt;domain&gt;_viewer.dart</code></td><td>Shows one kind of diagram</td></tr>
    <tr><td><code>&lt;domain&gt;_editor.dart</code></td><td>Shows and edits it; includes the viewer library</td></tr>
    <tr><td><code>&lt;domain&gt;_collab.dart</code></td><td>Shares its edits with other people</td></tr>
    <tr><td><code>diagram_viewer.dart</code></td><td>Read-only canvas for your own diagram types</td></tr>
    <tr><td><code>coim_diagram_flutter.dart</code></td><td>Interactive canvas for your own diagram types</td></tr>
    <tr><td><code>collab.dart</code></td><td>Collaboration session and widgets, for following a document in a viewer</td></tr>
    <tr><td><code>feel.dart</code></td><td>FEEL parser and evaluator</td></tr>
  </tbody>
</table></div>
<p>Domains: <code>bpmn</code>, <code>erd</code>, <code>dmn</code>, <code>cmmn</code>, <code>uml</code>, <code>flowchart</code>, <code>mindmap</code>, and <code>workflow</code>.</p>
<h2>What it costs</h2>
<p>Compiled code added to a macOS arm64 release app:</p>
<div class="table-wrap"><table>
  <thead><tr><th>App</th><th class="num">Added</th></tr></thead>
  <tbody>
    <tr><td>BPMN viewer</td><td class="num">${addedMiB('bpmn_viewer')}</td></tr>
    <tr><td>BPMN editor</td><td class="num">${addedMiB('bpmn_editor')}</td></tr>
  </tbody>
</table></div>
<p>Use the <a href="/packages/">import chooser</a> to get the exact lines.</p>`,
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
    summary: 'Show BPMN processes, highlight running steps, and react to taps.',
    html: `
<p>Create a <code>CoimBpmnViewer</code> with <code>.xml</code>, <code>.asset</code>, <code>.memory</code>, <code>.file</code>, <code>.document</code>, or <code>.controller</code>.</p>
<div class="code-wrap"><pre><code>import 'package:coim_diagram_flutter/bpmn_viewer.dart';

CoimBpmnViewer.xml(
  processXmlFromApi,
  showMinimap: true,
  onElementTap: (element) => debugPrint(element.id),
  errorBuilder: (_, error) => Text('Could not read the process: $error'),
);</code></pre></div>
<h2>Switch documents and highlight steps</h2>
<p>Keep a controller to load another document, mark finished and active steps, add badges, or move to an element.</p>
<div class="code-wrap"><pre><code>final controller = CoimBpmnViewerController();
await controller.importXml(xml);
controller.applyExecutionState({
  'OrderReceived': BpmnElementStatus.completed,
  'ReviewOrder': BpmnElementStatus.active,
});
controller.setBadge('ReviewOrder', '18 min');
controller.focusElement('ReviewOrder', zoom: 1.15);

CoimBpmnViewer.controller(controller: controller);</code></pre></div>
<h2>Previews</h2>
<p>For a static preview in a list, set <code>interactive</code>, <code>showMinimap</code>, <code>showZoomControls</code>, and <code>showSearch</code> to <code>false</code>.</p>`,
  },
  {
    slug: 'bpmn-sdk',
    title: 'BPMN Editor',
    summary: 'Edit BPMN 2.0.2 with Camunda 7 and Zeebe properties, templates, FEEL, linting, and simulation.',
    html: `
<div class="code-wrap"><pre><code>import 'package:coim_diagram_flutter/bpmn_editor.dart';

final controller = CoimBpmnController(profile: BpmnModdleProfile.zeebe)
  ..createDiagram();

CoimBpmnEditor(
  controller: controller,
  enableLinting: true,
  enableTokenSimulation: true,
);</code></pre></div>
<p>The editor covers processes, collaborations, choreographies, and conversations. It includes a palette, a context menu, a properties panel, element templates, linting with quick fixes, comparison of two diagrams, automatic layout, and token simulation.</p>
<p>Load documents with <code>importXmlSync</code>, <code>importBytes</code>, or <code>importDefinitions</code>. Open collapsed subprocesses in place, and replace the toolbar, palette, or inspector with <code>toolbarBuilder</code>, <code>paletteBuilder</code>, and <code>inspectorBuilder</code>. See <a href="/docs/extensibility/">Extensibility</a> for custom properties, rules, and rendering.</p>`,
  },
  {
    slug: 'dmn-sdk',
    title: 'DMN Viewer & Editor',
    summary: 'DRD modeling, adaptive decision-table editing, BKM/context logic, and live native FEEL evaluation.',
    html: `
<h2>DRD, Decision Tables &amp; Evaluator</h2>
<ul>
  <li><strong>DRD Canvas:</strong> Create Decisions, InputData, BKMs, Knowledge Sources, Decision Services, and Text Annotations; connect requirements via the <strong>Connect</strong> tool backed by <code>DmnRules.allowedRequirementKind</code>; rename and edit metadata in the <strong>Props</strong> tab.</li>
  <li><strong>Adaptive Table Editor:</strong> Spreadsheet <code>DataTable</code> on tablet/desktop and touch rule cards on smartphone. Tap column headers to edit/delete input &amp; output clauses, reorder rules up/down, edit rule descriptions, and validate FEEL expressions inline.</li>
  <li><strong>Boxed Logic &amp; BKM:</strong> Edit literal FEEL expressions, boxed context entries, and BKM encapsulated logic with formal parameters.</li>
  <li><strong>Mobile Reachability:</strong> Tabbed bottom sheet exposes <strong>Props | Eval | Lint</strong> on phones (<code>&lt;680px</code>).</li>
</ul>
<div class="code-wrap"><pre><code>import 'package:coim_diagram_flutter/dmn_editor.dart';

final ctrl = CoimDmnController()..createBlankDiagram(name: 'Credit Rules');
final inp = ctrl.modeling.createInputData(name: 'Credit Score');
final dec = ctrl.modeling.createDecision(name: 'Risk Tier');
ctrl.modeling.connect(inp.id, dec.id);
final res = ctrl.evaluate({'creditScore': 740});</code></pre></div>`,
  },
  {
    slug: 'cmmn-sdk',
    title: 'CMMN Viewer & Editor',
    summary: 'Nested case stages, host-attached entry/exit sentry diamonds, roles, discretionary items, and lifecycle overlays.',
    html: `
<h2>Case Plan Semantics</h2>
<ul>
  <li><strong>Real Stage Nesting:</strong> Child plan items are parented to their owning stage shape so moving a stage moves its nested children; collapsing a stage hides nested items and shows a <code>+</code> badge.</li>
  <li><strong>Sentries &amp; Criteria:</strong> Entry/exit diamonds attach as <code>host</code> children on tasks/stages. Use the <strong>Connect (Sentry)</strong> tool or the Inspector to edit <code>standardEvent</code> and <code>ifPart</code> conditions.</li>
  <li><strong>Roles &amp; Task Kinds:</strong> Manage case roles, assign <code>roleId</code> to human tasks, switch task/listener kinds, and toggle <code>requiredRule</code>, <code>repetitionRule</code>, <code>manualActivationRule</code>, and <code>isDiscretionary</code>.</li>
  <li><strong>Lifecycle Overlay:</strong> Drive active/completed/enabled states externally via <code>applyCaseLifecycleState(...)</code>.</li>
</ul>
<div class="code-wrap"><pre><code>import 'package:coim_diagram_flutter/cmmn_editor.dart';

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
    summary: 'Show a database schema in Crow\'s Foot notation from SQL or JSON.',
    html: `
<div class="code-wrap"><pre><code>import 'package:coim_diagram_flutter/erd_viewer.dart';

const CoimErdViewer.sql(
  'CREATE TABLE users (id BIGSERIAL PRIMARY KEY, email VARCHAR(255) NOT NULL UNIQUE);',
  dialect: ErdDialect.postgresql,
);</code></pre></div>
<p>PostgreSQL, MySQL, SQLite, and SQL Server are supported. You can also use <code>.json</code>, <code>.schema</code>, <code>.asset</code>, <code>.memory</code>, <code>.file</code>, and <code>.controller</code>.</p>
<h2>Find tables and columns</h2>
<div class="code-wrap"><pre><code>final controller = CoimErdViewerController();
controller.importSql(ddl, dialect: ErdDialect.postgresql);
controller.focusColumn('orders', 'customer_id');
controller.setTableBadge('orders', '1.2M rows');</code></pre></div>`,
  },
  {
    slug: 'erd-sdk',
    title: 'ERD Editor',
    summary: 'Design a schema and move it between PostgreSQL, MySQL, SQLite, and SQL Server.',
    html: `
<div class="code-wrap"><pre><code>import 'package:coim_diagram_flutter/erd_editor.dart';

final controller = CoimErdController()..createBlankSchema(name: 'Shop');
final users = controller.addTable(name: 'users');
controller.modeling.addColumn(users.id, name: 'email', dataType: 'VARCHAR(255)');

CoimErdEditor(controller: controller);

final sql = controller.exportSql(dialect: ErdDialect.mysql);</code></pre></div>
<p>The editor supports composite keys, indexes, check constraints, notes, groups, many-to-many helpers, validation, and automatic layout. The inspector becomes a sheet on phones.</p>`,
  },
  {
    slug: 'uml-sdk',
    title: 'UML Viewer & Editor',
    summary: 'Shared reusable UmlModel across all 7 structural and 7 behavioral UML diagrams with practical XMI 2.5.',
    html: `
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
    title: 'Flowchart Viewer & Editor',
    summary: '15 standard symbols, custom node catalogs, swimlanes, groups, TD/LR orthogonal & curved routing, Mermaid/DOT.',
    html: `
<h2>Capabilities</h2>
<ul>
  <li>All 15 standard <code>FlowchartNodeKind</code> symbols plus developer-registered <code>FlowchartNodeCatalog</code> custom nodes with custom fill/stroke hex colors.</li>
  <li>Direction-aware TD/LR orthogonal routing and true cubic bezier <code>curved</code> routing with tangent-aligned arrowheads.</li>
  <li>Mermaid decoder supporting inline node definitions, chained edges (<code>A --&gt; B --&gt; C</code>), dotted/thick arrows (<code>-.-></code>, <code>==&gt;</code>), <code>subgraph ... end</code> groups, and automatic layered layout.</li>
  <li>Swimlanes, groups (bounds synced on move/resize), DOT cluster export, and Connect tool + Inspector.</li>
</ul>
<div class="code-wrap"><pre><code>import 'package:coim_diagram_flutter/flowchart_viewer.dart';

const CoimFlowchartViewer.mermaid('''
flowchart TD
  S(["Start"]) --> C{"Authorized?"}
  C -->|Yes| P["Process"]
  C -.-> N["Notify"]
''');</code></pre></div>`,
  },
  {
    slug: 'mindmap-sdk',
    title: 'Mind Map Viewer & Editor',
    summary: 'Dual Canvas + Outline editing, radial/tree/orgChart layouts, keyboard shortcuts, and OPML/Markdown/FreeMind.',
    html: `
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
    title: 'Workflow Viewer & Editor',
    summary: 'Extensible node catalogs, typed port compatibility checks, dynamic schema forms, variables, and execution overlays.',
    html: `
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
    summary: 'Parse, validate, lay out, and export diagrams in pure Dart.',
    html: `
<div class="code-wrap"><pre><code>dart pub add coim_diagram_core</code></pre></div>
<p>Every domain has <code>&lt;domain&gt;.dart</code> for documents, validation, and SVG, and <code>&lt;domain&gt;_editing.dart</code> for changes and layout. Nothing here needs Flutter.</p>
<h2>BPMN</h2>
<div class="code-wrap"><pre><code>import 'package:coim_diagram_core/bpmn_editing.dart';

final laidOut = const BpmnAutoLayout().layoutXml(xmlWithoutLayout);
final modeler = HeadlessBpmnModeler()..importXmlSync(laidOut.xml);
final issues = BpmnLinter().lint(modeler.definitions!).issues;
final svg = const BpmnSvgExporter().export(modeler);
modeler.dispose();</code></pre></div>
<h2>ERD</h2>
<div class="code-wrap"><pre><code>import 'package:coim_diagram_core/erd_editing.dart';

final parsed = const ErdSqlParser().parse(sql, dialect: ErdDialect.postgresql);
const ErdAutoLayout().layout(parsed.document);
final svg = const ErdSvgExporter().export(parsed.document);</code></pre></div>`,
  },
  {
    slug: 'programmatic-modeling',
    title: 'Programmatic Modeling',
    summary: 'Transactional CommandStack modeling, undo/redo, live-shape resolution, and auto-placement.',
    html: `
<p>Every modeling operation updates the semantic model, Diagram Interchange, scene graph, spatial index, and undo/redo history atomically. <code>MoveShapeHandler</code> and <code>ResizeShapeHandler</code> resolve live shapes from <code>ElementRegistry</code> so undo/redo remains consistent even across full scene rebuilds.</p>
<div class="code-wrap"><pre><code>import 'package:coim_diagram_core/bpmn_editing.dart';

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
  <li><strong>Custom Collab Transports &amp; Storage:</strong> Implement <code>CollabTransport</code>, <code>CollabAuthProvider</code>, <code>CollabStorage</code>, or <code>CollabDomainValidator</code>.</li>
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
    summary: 'Edit together with presence, comments, history, and offline work.',
    html: `
<p>Collaboration is optional. Apps that do not import a <code>_collab.dart</code> library contain no collaboration code. You host the <a href="/docs/server-deployment/">server</a> yourself.</p>
<div class="code-wrap"><pre><code>import 'package:coim_diagram_flutter/bpmn_collab.dart';
import 'package:coim_diagram_flutter/bpmn_editor.dart';

final controller = CoimBpmnController()..createDiagram();
final session = CollabSessionController(
  documentId: 'order-process',
  domain: 'bpmn',
  clientId: 'alice-laptop',
  userId: 'alice',
  displayName: 'Alice',
  transport: WebSocketCollabTransport(
    uri: Uri.parse('wss://collab.example.com/collab'),
    authToken: token,
  ),
  adapter: BpmnCollabAdapter(
    modeler: controller.modeler,
    documentId: 'order-process',
    clientId: 'alice-laptop',
    userId: 'alice',
  ),
);
await session.connect();</code></pre></div>
<ul>
  <li><strong>Undo stays personal.</strong> Undo reverts your own changes, not other people's.</li>
  <li><strong>Offline edits are kept</strong> and sent when the connection returns.</li>
  <li><strong>The server checks every edit</strong> against the rules of the diagram and the role of the user.</li>
  <li><strong>Conflicts are shown, not hidden.</strong> <code>CoimCollabConflictBanner</code> lets the user retry or dismiss them.</li>
</ul>
<h2>Follow without editing</h2>
<p>A viewer can follow a session through <code>collab.dart</code> and <code>CollabReadOnlyBridge</code>, without any editing code.</p>
<h2>Versions</h2>
<p>Client and server must use the same protocol version. A mismatch is refused with a clear error, so upgrade them together.</p>
<p>See the <a href="https://github.com/coimstark/coim-diagramming/blob/main/docs/collaboration.md" target="_blank" rel="noopener">collaboration guide</a> for the widgets and conflict rules.</p>`,
  },
  {
    slug: 'server-deployment',
    title: 'Collaboration Server',
    summary: 'Run the optional server as a container or a native executable.',
    html: `
<p>The server needs no database, Flutter, or other service. It validates all eight diagram domains and stores documents on disk.</p>
<div class="code-wrap"><pre><code>git clone https://github.com/coimstark/coim-diagramming.git && cd coim-diagramming
docker build -f packages/coim_collab_server/Dockerfile -t coim-collab-server:0.2.0 .
docker run -d --read-only --memory 256m \\
  -p 127.0.0.1:8080:8080 -v collab_data:/data \\
  -e COIM_EDITOR_TOKEN="$COIM_EDITOR_TOKEN" \\
  coim-collab-server:0.2.0</code></pre></div>
<p>Clients connect to <code>/collab</code>, and <code>/health</code> reports status. The server refuses to start without credentials.</p>
<h2>Users and roles</h2>
<p>Set one token per role with <code>COIM_OWNER_TOKEN</code>, <code>COIM_EDITOR_TOKEN</code>, <code>COIM_COMMENTER_TOKEN</code>, or <code>COIM_VIEWER_TOKEN</code>, or list individual users in a file passed with <code>--auth-file</code>.</p>
<div class="callout callout-info"><strong>Every valid token can read every document.</strong> Run separate servers for groups that must not see each other's work, or embed the server with your own access rules.</div>
<h2>In production</h2>
<ul>
  <li>Terminate TLS in a reverse proxy that forwards WebSocket upgrades.</li>
  <li>Run one instance per data directory, and back that directory up.</li>
  <li>Upgrade the server together with your apps.</li>
</ul>
<p>The <a href="https://github.com/coimstark/coim-diagramming/blob/main/docs/server-deployment.md" target="_blank" rel="noopener">deployment guide</a> lists every option and shows how to connect your own sign-in.</p>`,
  },
  {
    slug: 'security-integration',
    title: 'Security',
    summary: 'What the SDK and the server protect against, and what is left to you.',
    html: `
<ul>
  <li><strong>Imports:</strong> XML with DTDs or entities is rejected, and size and nesting are limited.</li>
  <li><strong>SVG export:</strong> text is escaped and only safe color values are written.</li>
  <li><strong>Network:</strong> the SDK makes no requests and sends no telemetry.</li>
  <li><strong>Server:</strong> tokens, roles, rate limits, and message size are enforced on the server. TLS and access rules per document are yours to add.</li>
</ul>
<p>Report vulnerabilities through <a href="https://github.com/coimstark/coim-diagramming/security/advisories/new" target="_blank" rel="noopener">GitHub security advisories</a>.</p>`,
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
<p>Measured on an Apple M4 Max with Metal. Phones will differ.</p>
<h2>Release size</h2>
<div class="table-wrap"><table>
  <thead><tr><th>macOS arm64 release app</th><th class="num">Compiled code added</th></tr></thead>
  <tbody>
    <tr><td>BPMN viewer</td><td class="num">${addedMiB('bpmn_viewer')}</td></tr>
    <tr><td>BPMN editor</td><td class="num">${addedMiB('bpmn_editor')}</td></tr>
  </tbody>
</table></div>
<p>The <a href="https://github.com/coimstark/coim-diagramming/blob/main/docs/benchmarks.md" target="_blank" rel="noopener">benchmark report</a> describes the method and lists every result.</p>`,
  },
  {
    slug: 'troubleshooting',
    title: 'Troubleshooting',
    summary: 'Common problems and how to fix them.',
    html: `
<ul>
  <li><strong>Version mismatch in <code>pub get</code>:</strong> upgrade to Flutter 3.50 or later.</li>
  <li><strong>The web build fails:</strong> Coim supports Android, iOS, macOS, Windows, and Linux only.</li>
  <li><strong>The BPMN canvas is blank:</strong> the file may have no layout. Run <code>const BpmnAutoLayout().layoutXml(xml)</code> first, and give the widget a bounded size.</li>
  <li><strong><code>Unsupported document format</code>:</strong> Coim JSON needs a <code>format</code> key. See <a href="/docs/migration-and-versioning/">Documents</a>.</li>
  <li><strong>The app is larger than expected:</strong> import <code>_viewer.dart</code> instead of <code>_editor.dart</code> where you only show diagrams.</li>
  <li><strong>Collaboration stays offline:</strong> check the network permission, the <code>/collab</code> path, the token, and that the proxy forwards WebSocket upgrades.</li>
</ul>`,
  },
  {
    slug: 'migration-and-versioning',
    title: 'Moving to 0.2',
    summary: 'Replace the 0.1.0 packages, and what to expect from versions and document formats.',
    html: `
<p>Version 0.1.0 was split into many packages. Replace them all with <code>coim_diagram_flutter</code> and change the imports; class names stay the same.</p>
<div class="table-wrap"><table>
  <thead><tr><th>0.1.0 package</th><th>Import from coim_diagram_flutter</th><th>Or, in pure Dart, from coim_diagram_core</th></tr></thead>
  <tbody>
    <tr><td><code>coim_flutter_bpmnviewer</code></td><td><code>bpmn_viewer.dart</code></td><td></td></tr>
    <tr><td><code>coim_diagram_flutter_viewer</code></td><td><code>diagram_viewer.dart</code></td><td></td></tr>
    <tr><td><code>coim_diagram_flutter</code></td><td><code>coim_diagram_flutter.dart</code></td><td></td></tr>
    <tr><td><code>coim_diagram_core</code></td><td><code>coim_diagram_flutter.dart</code></td><td><code>coim_diagram_core.dart</code></td></tr>
    <tr><td><code>coim_diagram_scene</code></td><td><code>diagram_viewer.dart</code></td><td><code>scene.dart</code></td></tr>
    <tr><td><code>coim_bpmn_moddle</code></td><td><code>bpmn_viewer.dart</code></td><td><code>bpmn.dart</code></td></tr>
    <tr><td><code>coim_bpmn_viewer_core</code></td><td><code>bpmn_viewer.dart</code></td><td><code>bpmn.dart</code></td></tr>
    <tr><td><code>coim_bpmn_modeler</code></td><td><code>bpmn_editor.dart</code></td><td><code>bpmn_editing.dart</code></td></tr>
    <tr><td><code>coim_erd_core</code></td><td><code>erd_viewer.dart</code></td><td><code>erd.dart</code></td></tr>
    <tr><td><code>coim_erd_modeler</code></td><td><code>erd_editor.dart</code></td><td><code>erd_editing.dart</code></td></tr>
    <tr><td><code>coim_feel</code></td><td><code>feel.dart</code></td><td><code>feel.dart</code></td></tr>
    <tr><td><code>coim_collab_core</code></td><td><code>collab.dart</code></td><td><code>collab.dart</code></td></tr>
  </tbody>
</table></div>
<p>The old releases stay available on pub.dev but receive no updates.</p>
<h2>Documents</h2>
<p>BPMN, DMN, CMMN, XMI, SQL, Mermaid, OPML, and Markdown are unaffected; prefer them for storage and exchange. Coim's own JSON now names its format, and importers reject documents without it:</p>
<div class="code-wrap"><pre><code>{ "format": "coim-flowchart/1.0", "id": "login", "nodes": [], "edges": [] }</code></pre></div>
<p>The formats are <code>coim-erd/1.0</code>, <code>coim-dmn/1.0</code>, <code>coim-cmmn/1.0</code>, <code>coim-uml/1.0</code>, <code>coim-flowchart/1.0</code>, <code>coim-mindmap/1.0</code>, and <code>coim-workflow/1.0</code>.</p>
<h2>Versions</h2>
<p>Both packages are released together with the same version. Before 1.0, a minor release such as 0.3.0 may contain breaking changes; a patch release does not. The collaboration server has its own version.</p>`,
  },
];
