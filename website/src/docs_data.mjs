export const DOC_GROUPS = [
  {
    title: 'Getting Started',
    slugs: ['installation', 'selecting-packages'],
  },
  {
    title: 'Public Flutter SDKs',
    slugs: ['bpmn-viewer', 'bpmn-sdk', 'erd-viewer', 'erd-sdk'],
  },
  {
    title: 'Headless & Architecture',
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
    title: 'Installation',
    summary: 'Requirements, Dart/Flutter constraints, and installing Coim packages from pub.dev.',
    html: `
<h2>Requirements</h2>
<ul>
  <li><strong>Dart SDK:</strong> <code>^3.14.0</code></li>
  <li><strong>Flutter SDK:</strong> <code>&gt;=3.50.0</code> (for Flutter packages)</li>
  <li><strong>Platforms:</strong> Android, iOS, iPadOS, macOS, Windows, Linux (Flutter Web is intentionally not supported)</li>
</ul>
<h2>Install a Public Flutter Package</h2>
<p>Every diagram domain publishes exactly two public Flutter packages: a lightweight read-only viewer and a full SDK that re-exports its viewer.</p>
<div class="code-wrap"><pre><code># Lightweight BPMN 2.0.2 viewer (zero editor/simulation/FEEL deps)
flutter pub add coim_flutter_bpmnviewer

# Full BPMN 2.0.2 SDK (re-exports coim_flutter_bpmnviewer)
flutter pub add coim_flutter_bpmn

# Lightweight Crow's Foot ERD viewer (zero editor/BPMN deps)
flutter pub add coim_flutter_erdviewer

# Full ERD SDK (re-exporting coim_flutter_erdviewer)
flutter pub add coim_flutter_erd</code></pre></div>
<h2>Install Headless Pure-Dart Packages</h2>
<p>For CLIs, validation pipelines, SVG export, and backend services (zero Flutter dependency):</p>
<div class="code-wrap"><pre><code>dart pub add coim_bpmn_moddle coim_bpmn_viewer_core
dart pub add coim_bpmn_modeler
dart pub add coim_erd_core coim_erd_modeler</code></pre></div>
<h2>Platform Permissions (Collaboration Only)</h2>
<p>Offline viewers and editors require <strong>zero</strong> network permissions. If you enable optional live collaboration:</p>
<ul>
  <li><strong>macOS:</strong> Add <code>&lt;key&gt;com.apple.security.network.client&lt;/key&gt;&lt;true/&gt;</code> to both <code>DebugProfile.entitlements</code> and <code>Release.entitlements</code>.</li>
  <li><strong>Android:</strong> Add <code>&lt;uses-permission android:name="android.permission.INTERNET" /&gt;</code> to <code>android/app/src/main/AndroidManifest.xml</code>.</li>
</ul>`,
  },
  {
    slug: 'selecting-packages',
    title: 'Selecting Packages',
    summary: 'Pay-for-what-you-use dependency rules comparing viewers, full SDKs, headless engines, and collaboration.',
    html: `
<h2>Viewer vs Full SDK</h2>
<p>Viewers are first-class packages with zero editing engine dependencies — not editors with toolbars hidden.</p>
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
  <li>Pure-Dart packages never import <code>package:flutter</code>, <code>dart:ui</code>, <code>dart:html</code>, <code>dart:js</code>, or <code>dart:ffi</code>.</li>
  <li>Generic foundation packages (<code>coim_diagram_*</code>) never import BPMN, ERD, FEEL, or collaboration.</li>
  <li>ERD packages never depend on BPMN or FEEL.</li>
  <li>Viewer packages never depend on <code>coim_diagram_core</code>, <code>coim_diagram_flutter</code>, modelers, FEEL, templates, simulation, or collaboration.</li>
</ul>
<p>Try the interactive chooser on the <a href="/packages/">Packages catalog</a>.</p>`,
  },
  {
    slug: 'bpmn-viewer',
    title: 'BPMN Viewer',
    summary: 'Lightweight read-only native Flutter BPMN 2.0.2 viewer with overlays, search, minimap, and status markers.',
    html: `
<h2>Constructors</h2>
<p><code>CoimBpmnViewer</code> supports five input constructors:</p>
<ul>
  <li><code>CoimBpmnViewer.xml(xmlString)</code></li>
  <li><code>CoimBpmnViewer.asset('assets/process.bpmn')</code></li>
  <li><code>CoimBpmnViewer.memory(uint8List)</code></li>
  <li><code>CoimBpmnViewer.document(bpmnDefinitions)</code></li>
  <li><code>CoimBpmnViewer.controller(controller: viewerController)</code></li>
</ul>
<h2>Minimal Example</h2>
<div class="code-wrap"><pre><code>import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';
import 'package:flutter/material.dart';

class ProcessPreview extends StatelessWidget {
  const ProcessPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Order Flow')),
      body: CoimBpmnViewer.asset(
        'assets/order_fulfillment.bpmn',
        interactive: true,
        enableSelection: true,
        showMinimap: true,
        showSearch: true,
        onElementTap: (element) {
          debugPrint('Tapped: \${element.id} (\${element.type})');
        },
      ),
    );
  }
}</code></pre></div>
<h2>Noninteractive Previews &amp; Multi-Viewer Lists</h2>
<p>Set <code>interactive: false, showMinimap: false, showZoomControls: false, showSearch: false</code> to embed crisp static BPMN cards inside scrolling lists or dashboards. Multiple independent viewers coexist cleanly on the same screen with isolated scene graphs and render caches.</p>`,
  },
  {
    slug: 'bpmn-sdk',
    title: 'Full BPMN SDK',
    summary: 'Complete native Flutter BPMN 2.0.2 authoring with Camunda 7/Zeebe, Element Templates, FEEL, lint, and simulation.',
    html: `
<h2>Overview</h2>
<p><code>coim_flutter_bpmn</code> re-exports all of <code>coim_flutter_bpmnviewer</code> and adds <code>CoimBpmnEditor</code>, <code>CoimBpmnController</code>, palette/context pad providers, properties panels, JSON Element Templates, FEEL editing, linting, diffing, auto-layout, Choreography &amp; Conversation modeling, and native token simulation.</p>
<h2>Quick Start</h2>
<div class="code-wrap"><pre><code>import 'package:coim_flutter_bpmn/bpmn.dart';
import 'package:flutter/material.dart';

class ProcessEditorPage extends StatefulWidget {
  const ProcessEditorPage({super.key});
  @override
  State&lt;ProcessEditorPage&gt; createState() => _ProcessEditorPageState();
}

class _ProcessEditorPageState extends State&lt;ProcessEditorPage&gt; {
  final _controller = CoimBpmnController(
    profile: BpmnModdleProfile.zeebe,
  )..createDiagram();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CoimBpmnEditor(
        controller: _controller,
        enableLinting: true,
        enableTokenSimulation: true,
      ),
    );
  }
}</code></pre></div>
<h2>Included Subsystems</h2>
<ul>
  <li><strong>Properties Panels:</strong> Standard BPMN 2.0.2, Camunda 7, Camunda 8 / Zeebe, custom moddle extensions.</li>
  <li><strong>Element Templates:</strong> Load local JSON templates, validate constraints, bind properties, upgrade versions, undo/redo cleanly.</li>
  <li><strong>FEEL Editor:</strong> Pure-Dart tokenizer, parser diagnostics, syntax highlighting, and cursor-aware completion via <code>coim_feel</code>.</li>
  <li><strong>Token Simulation:</strong> Visual playback for processes, collaborations, parallel/inclusive/event-based gateways, subprocesses, boundary events, errors, escalations, and compensation.</li>
</ul>`,
  },
  {
    slug: 'erd-viewer',
    title: 'ERD Viewer',
    summary: "Lightweight read-only Crow's Foot ERD viewer with SQL DDL and JSON loading and zero BPMN dependencies.",
    html: `
<h2>Quick Start</h2>
<div class="code-wrap"><pre><code>import 'package:coim_flutter_erdviewer/erdviewer.dart';
import 'package:flutter/material.dart';

class SchemaPreview extends StatelessWidget {
  const SchemaPreview({super.key});

  @override
  Widget build(BuildContext context) {
    const sql = '''
CREATE TABLE users (
  id BIGSERIAL PRIMARY KEY,
  email VARCHAR(255) NOT NULL UNIQUE
);
CREATE TABLE orders (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  total NUMERIC(12,2) NOT NULL
);
''';
    return const Scaffold(
      body: CoimErdViewer.sql(sql, dialect: ErdDialect.postgresql),
    );
  }
}</code></pre></div>
<p><code>coim_flutter_erdviewer</code> pulls strictly 4 <code>coim_*</code> packages with <strong>zero</strong> BPMN, FEEL, editing engine, or collaboration dependencies.</p>
<h2>Supported Input Formats</h2>
<ul>
  <li><code>CoimErdViewer.sql(...)</code> — PostgreSQL, MySQL, SQLite, SQL Server</li>
  <li><code>CoimErdViewer.json(...)</code> — Deterministic Coim ERD JSON codec</li>
  <li><code>CoimErdViewer.document(...)</code> — Pre-parsed <code>ErdSchemaDocument</code></li>
  <li><code>CoimErdViewer.asset(...)</code>, <code>.memory(...)</code>, and <code>.controller(...)</code></li>
</ul>`,
  },
  {
    slug: 'erd-sdk',
    title: 'Full ERD SDK',
    summary: 'Adaptive native Flutter ERD modeling with SQL DDL round-trip, composite keys, M:N helpers, and auto-layout.',
    html: `
<h2>Quick Start</h2>
<div class="code-wrap"><pre><code>import 'package:coim_flutter_erd/erd.dart';
import 'package:flutter/material.dart';

class SchemaEditorPage extends StatefulWidget {
  const SchemaEditorPage({super.key});
  @override
  State&lt;SchemaEditorPage&gt; createState() => _SchemaEditorPageState();
}

class _SchemaEditorPageState extends State&lt;SchemaEditorPage&gt; {
  final _controller = CoimErdController()..createBlankSchema(name: 'Shop');

  @override
  void initState() {
    super.initState();
    final users = _controller.addTable(name: 'users');
    _controller.addColumn(users.id, name: 'email', type: 'VARCHAR(255)');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: CoimErdEditor(controller: _controller));
  }
}</code></pre></div>
<h2>Dialect Adapters</h2>
<p>Import and export SQL DDL across <strong>PostgreSQL</strong>, <strong>MySQL</strong>, <strong>SQLite</strong>, and <strong>SQL Server</strong> while preserving unsupported dialect options in extension maps. Includes deterministic Crow's Foot SVG export and PNG export.</p>`,
  },
  {
    slug: 'headless-processing',
    title: 'Headless Processing',
    summary: 'Pure-Dart BPMN XML, SVG export, diffing, linting, auto-layout, and SQL DDL pipelines with zero Flutter.',
    html: `
<h2>BPMN XML Round-Trip (<code>coim_bpmn_moddle</code>)</h2>
<div class="code-wrap"><pre><code>import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';

void main() {
  final moddle = BpmnModdle.withZeebe();
  final parsed = moddle.fromXmlSync(xmlString);
  final exported = moddle.toXmlSync(parsed.rootElement as BpmnDefinitions, format: true);
  print(exported.xml);
}</code></pre></div>
<h2>Headless BPMN SVG Export &amp; Diff (<code>coim_bpmn_viewer_core</code>)</h2>
<div class="code-wrap"><pre><code>import 'package:coim_bpmn_viewer_core/coim_bpmn_viewer_core.dart';

void main() {
  final viewer = HeadlessBpmnViewer()..importXmlSync(xmlString);
  final svg = viewer.saveSvg();
  print('SVG bytes: \${svg.length}');
  viewer.dispose();
}</code></pre></div>
<h2>Headless ERD SQL &amp; Auto-Layout</h2>
<div class="code-wrap"><pre><code>import 'package:coim_erd_core/coim_erd_core.dart';
import 'package:coim_erd_modeler/coim_erd_modeler.dart';

void main() {
  final parsed = const ErdSqlParser().parse(sql, dialect: ErdDialect.postgresql);
  const ErdAutoLayout().layout(parsed.document);
  final svg = const ErdSvgExporter().export(parsed.document);
  print('Tables: \${parsed.document.tables.length}, SVG: \${svg.length}B');
}</code></pre></div>`,
  },
  {
    slug: 'programmatic-modeling',
    title: 'Programmatic Modeling',
    summary: 'Transactional CommandStack modeling, undo/redo, auto-placement, and ERD M:N materialization.',
    html: `
<h2>BPMN Programmatic Editing</h2>
<div class="code-wrap"><pre><code>import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

void main() {
  final modeler = HeadlessBpmnModeler()..createDiagram();
  final start = modeler.elementRegistry.get('StartEvent_1')! as DiagramShape;
  final task = modeler.elementFactory.createBpmnShape(type: 'bpmn:ServiceTask');
  modeler.modeling.updateProperties(task, const {'name': 'Audit Invoice'});
  modeler.autoPlace.append(start, task);
  modeler.undo();
  modeler.redo();
  modeler.dispose();
}</code></pre></div>
<h2>ERD Programmatic Editing</h2>
<div class="code-wrap"><pre><code>import 'package:coim_erd_modeler/coim_erd_modeler.dart';

void main() {
  final modeler = HeadlessErdModeler()..createBlankSchema(name: 'RBAC');
  final users = modeler.erdModeling.createTable(name: 'users', x: 80, y: 80);
  final roles = modeler.erdModeling.createTable(name: 'roles', x: 420, y: 80);
  modeler.erdModeling.materializeManyToMany(tableAId: users.id, tableBId: roles.id);
  modeler.dispose();
}</code></pre></div>
<p>Every modeling operation updates the semantic model, Diagram Interchange, scene graph, spatial index, and undo/redo history atomically.</p>`,
  },
  {
    slug: 'theming',
    title: 'Theming',
    summary: 'Built-in light/dark palettes, Material 3 integration, and custom BPMN/ERD theme tokens.',
    html: `
<h2>Light &amp; Dark Themes</h2>
<div class="code-wrap"><pre><code>final viewer = CoimBpmnViewer.xml(
  xml,
  theme: isDark ? BpmnThemeData.dark() : BpmnThemeData.light(),
);

final erdViewer = CoimErdViewer.sql(
  sql,
  theme: isDark ? ErdThemeData.dark() : ErdThemeData.light(),
);</code></pre></div>
<p>Both <code>BpmnThemeData</code> and <code>ErdThemeData</code> support color customization for canvas background, grid dots, shapes, strokes, text, selection highlights, badges, and Crow's Foot strokes while keeping accessible contrast.</p>
<p><code>color:background-color</code>, <code>color:border-color</code>, and <code>bioc:*</code> BPMNDI extensions remain honored and are preserved across round-trips.</p>`,
  },
  {
    slug: 'rendering-customization',
    title: 'Rendering Customization',
    summary: 'Custom DiagramElementRenderers, foreground painters, element-anchored overlays, and SVG/PNG export.',
    html: `
<h2>Extension Slots</h2>
<p>Both viewers and editors expose clean composition slots without coupling core packages to your domain overlays:</p>
<ul>
  <li><code>customRenderers</code>: prepend custom <code>DiagramElementRenderer</code> implementations to override drawing for specific element types.</li>
  <li><code>foregroundPainter</code> / <code>canvasForegroundPainter</code>: paint live overlays (presence cursors, SLA heatmaps, coverage highlights) in canvas coordinates.</li>
  <li><code>overlayBuilder</code> / <code>canvasOverlayBuilder</code>: anchor interactive Flutter widgets (comment pins, runtime counters, warning badges) to diagram elements.</li>
</ul>
<h2>Exporting SVG &amp; PNG</h2>
<p>Pure-Dart SVG export runs anywhere via <code>BpmnSvgExporter</code> and <code>ErdSvgExporter</code> with safe color sanitization. High-DPI PNG export is provided by Flutter viewer/editor controllers without requiring a WebView or server.</p>`,
  },
  {
    slug: 'mobile-integration',
    title: 'Mobile Integration',
    summary: 'Adaptive smartphone, tablet, and desktop layouts with zoom-independent touch handles and gesture disambiguation.',
    html: `
<h2>Viewport-Driven Adaptation</h2>
<p>Coim adapts layouts based on available constraints rather than OS names:</p>
<ul>
  <li><strong>Smartphone (&lt; 680 px):</strong> Tap-to-select, double-tap label editing, long-press context actions, pinch-to-zoom, two-finger pan, floating contextual bars, searchable palette sheets, and bottom-sheet properties editors.</li>
  <li><strong>Tablet (680–1079 px):</strong> Collapsible palette, split properties sheets, stylus &amp; hardware keyboard shortcut support.</li>
  <li><strong>Desktop (&ge; 1080 px):</strong> Persistent palette, side-by-side properties/lint tabs, marquee lasso, scroll-wheel zoom, and keyboard navigation.</li>
</ul>
<p>Touch targets remain comfortably sized regardless of canvas zoom level, and edge auto-scrolling engages automatically while dragging elements near viewport edges.</p>`,
  },
  {
    slug: 'accessibility',
    title: 'Accessibility',
    summary: 'Semantic tree nodes, keyboard navigation, localization delegates, high contrast, and reduced clutter.',
    html: `
<h2>Built-In Accessibility Features</h2>
<ul>
  <li>Diagram elements expose semantic labels and focus metadata through Flutter's semantics layer.</li>
  <li>Use <code>BpmnLocalizations.delegate</code> and <code>BpmnLocalizations.supportedLocales</code> in <code>MaterialApp</code> for localized SDK chrome.</li>
  <li>Desktop keyboard shortcuts support undo/redo, delete, copy/paste, select all, zoom controls, and arrow nudging.</li>
  <li>Both light and dark themes keep legible typography and distinct stroke weights, never relying on color alone for BPMN gateways, events, or Crow's Foot cardinalities.</li>
</ul>`,
  },
  {
    slug: 'collaboration',
    title: 'Collaboration',
    summary: 'Revisioned operations, optimistic local editing, semantic conflict resolution, offline queues, and presence.',
    html: `
<h2>Design Overview</h2>
<p>Coim uses an authoritative revisioned transaction model (<code>coim_collab_core</code>) instead of naive whole-XML last-write-wins or global document locks:</p>
<ul>
  <li><strong>Optimistic local edits</strong> apply immediately on the client and reconcile deterministically against authoritative server revisions.</li>
  <li><strong>Idempotency:</strong> every operation carries a unique <code>opId</code> so retries and duplicates never double-apply.</li>
  <li><strong>Offline queues &amp; recovery:</strong> edits made while offline queue safely and surface unresolved semantic conflicts in <code>CoimCollabConflictBanner</code> (Retry or Dismiss — never silently dropped).</li>
  <li><strong>Ephemeral presence:</strong> remote selections (touch-aware badges on mobile, cursors on pointer devices), Follow Collaborator mode, and drag previews stay separate from durable operation logs.</li>
</ul>
<h2>Live Read-Only Monitoring</h2>
<p>Combine <code>coim_flutter_bpmnviewer</code> (or <code>coim_flutter_erdviewer</code>) with <code>coim_flutter_collab</code> and <code>CollabReadOnlyBridge</code> to observe live collaborative edits with zero editing UI or editor dependencies.</p>`,
  },
  {
    slug: 'server-deployment',
    title: 'Reference Server Deployment',
    summary: 'Self-hosting coim_collab_server with Docker, TLS termination, JSONL persistence, and resource limits.',
    html: `
<h2>Self-Hosted Pure-Dart Server</h2>
<p><code>coim_collab_server</code> is an optional MIT-licensed pure-Dart WebSocket server with zero mandatory Coim cloud dependencies. Standalone viewers and editors work completely offline without it.</p>
<div class="code-wrap"><pre><code># Build minimal non-root AOT container from repository root
docker build -f packages/coim_collab_server/Dockerfile -t coim-collab-server:0.1.0 .

# Run behind a TLS reverse proxy with persistent storage and 256 MiB limit
docker run -d --name coim-collab --memory=256m --read-only \\
  -p 127.0.0.1:8080:8080 \\
  -v collab_data:/data \\
  -e COIM_EDITOR_TOKEN="replace-with-strong-token" \\
  -e COIM_VIEWER_TOKEN="replace-with-viewer-token" \\
  coim-collab-server:0.1.0</code></pre></div>
<h2>Production Checklist</h2>
<ul>
  <li>Terminate TLS (<code>wss://</code>) in Nginx, Caddy, or Traefik with WebSocket <code>Upgrade</code> headers and <code>120s</code> read timeout.</li>
  <li>Replace <code>StaticTokenAuthProvider</code> with your JWT/OIDC <code>CollabAuthProvider</code> implementation.</li>
  <li>Plug in <code>BpmnCollabServerValidator</code> and/or <code>ErdCollabServerValidator</code> for server-side structural validation.</li>
  <li>Back up the <code>/data</code> volume containing <code>FileSystemCollabStorage</code> JSONL logs and periodic snapshots.</li>
</ul>
<p>Full guide: <a href="https://github.com/coimstark/coim-diagramming/blob/main/docs/server-deployment.md" target="_blank" rel="noopener">docs/server-deployment.md</a>.</p>`,
  },
  {
    slug: 'security-integration',
    title: 'Security Integration',
    summary: 'XML safety guards, SVG color sanitization, server-side RBAC, and vulnerability reporting.',
    html: `
<h2>Hardened Parsers &amp; Exporters</h2>
<ul>
  <li><strong>XML Security (<code>coim_bpmn_moddle</code>):</strong> Blocks DTD/entity expansion attacks and enforces maximum payload size and nesting depth limits.</li>
  <li><strong>SVG Sanitization (<code>coim_bpmn_viewer_core</code>, <code>coim_erd_core</code>):</strong> Escapes XML text/attributes and restricts CSS color values to safe hex, <code>rgb()/hsl()</code>, and named literals (blocking <code>url()</code>, <code>expression()</code>, and script injection).</li>
</ul>
<h2>Collaboration Authorization</h2>
<p>All roles (<code>owner</code>, <code>editor</code>, <code>commenter</code>, <code>viewer</code>) are enforced server-side on every mutation, comment, and history restore — never solely through hidden client buttons. Configure <code>maxOpsPerSecond</code> and payload limits on <code>CollabServer</code>.</p>
<p>Report security vulnerabilities privately via <a href="https://github.com/coimstark/coim-diagramming/security/advisories/new" target="_blank" rel="noopener">GitHub Security Advisories</a>.</p>`,
  },
  {
    slug: 'extensibility',
    title: 'Extensibility',
    summary: 'Registering custom moddle descriptors, lint rules, renderers, palette/context-pad/properties providers, and templates.',
    html: `
<h2>Extension Points</h2>
<ul>
  <li><strong>Custom Moddle Descriptors:</strong> Pass <code>additionalPackages</code> to <code>BpmnModdle</code>, <code>CoimBpmnViewerController</code>, or <code>CoimBpmnController</code>.</li>
  <li><strong>Custom Lint Rules:</strong> Subclass <code>BpmnLintRule</code> and pass via <code>customLintRules</code>.</li>
  <li><strong>Custom Renderers:</strong> Register <code>DiagramElementRenderer</code> instances on <code>customRenderers</code>.</li>
  <li><strong>UI Providers:</strong> Extend <code>BpmnPaletteProvider</code>, <code>BpmnContextPadProvider</code>, or <code>BpmnPropertiesProvider</code> with explicit priorities.</li>
  <li><strong>Custom Collab Transports &amp; Storage:</strong> Implement <code>CollabTransport</code>, <code>CollabAuthProvider</code>, <code>CollabStorage</code>, or <code>CollabServerDomainValidator</code>.</li>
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
<h2>Ecosystem Native AOT Highlights (macOS ARM64)</h2>
<ul>
  <li><strong>BPMN 500-node Viewer vs Modeler (5 warmups + 20 alternating runs):</strong> Viewer init <code>0.123 ms</code> vs Modeler <code>0.209 ms</code>; import median <code>8.27 ms</code> vs <code>8.38 ms</code>; isolated subprocess peak RSS <code>57.0 MiB</code> vs <code>58.1 MiB</code>.</li>
  <li><strong>ERD 1,000 tables / 999 relationships:</strong> SQL parse <code>25.29 ms</code>, auto-layout <code>0.55 ms</code>, scene build <code>1.17 ms</code>, JSON round-trip <code>12.92 ms</code>.</li>
  <li><strong>Collab 1,000 burst ops:</strong> <code>1,000/1,000</code> delivered, <code>293.2 B/op</code> avg, cold reconnect catch-up <code>9.03 ms</code>.</li>
</ul>
<p>Note: Hardware frame timings reflect macOS ARM64 Metal Impeller and are not extrapolated to smartphone SoCs.</p>`,
  },
  {
    slug: 'troubleshooting',
    title: 'Troubleshooting',
    summary: 'Solutions for SDK constraints, WebSocket permissions, label overlaps, and missing BPMNDI.',
    html: `
<h2>Common Issues</h2>
<ul>
  <li><strong>Flutter version mismatch:</strong> Upgrade to Flutter <code>3.50.3</code>+ / Dart <code>3.14.3</code>+.</li>
  <li><strong>Web build fails:</strong> Coim is intentionally native-only (Android, iOS, iPadOS, macOS, Windows, Linux).</li>
  <li><strong>Blank BPMN canvas:</strong> Check <code>result.warnings</code>; DI-less XML needs <code>BpmnAutoLayout().layoutXml(xml)</code> and bounded layout constraints.</li>
  <li><strong>macOS sandbox blocks WebSocket:</strong> Enable <code>com.apple.security.network.client</code> in both entitlements files.</li>
  <li><strong>Android blocks WebSocket:</strong> Add <code>INTERNET</code> permission and use <code>wss://</code> in production.</li>
  <li><strong>Conflicts banner appears:</strong> Offline edits conflicted with concurrent authoritative edits — use Review to Retry or Dismiss.</li>
</ul>`,
  },
  {
    slug: 'migration-and-versioning',
    title: 'Migration & Versioning',
    summary: 'SemVer policy across 19 packages, migration from bpmn-dart, and OIDC tag publishing conventions.',
    html: `
<h2>Package Renames from <code>baseline-bpmn-dart-v0.1.0</code></h2>
<div class="table-wrap"><table>
  <thead><tr><th>Pre-Coim Package</th><th>Coim Package(s)</th></tr></thead>
  <tbody>
    <tr><td><code>diagram_core</code></td><td><code>coim_diagram_scene</code> + <code>coim_diagram_core</code></td></tr>
    <tr><td><code>diagram_flutter</code></td><td><code>coim_diagram_flutter_viewer</code> + <code>coim_diagram_flutter</code></td></tr>
    <tr><td><code>bpmn_moddle</code></td><td><code>coim_bpmn_moddle</code></td></tr>
    <tr><td><code>bpmn_modeler</code></td><td><code>coim_bpmn_viewer_core</code> + <code>coim_feel</code> + <code>coim_bpmn_modeler</code></td></tr>
    <tr><td><code>bpmn_flutter</code></td><td><code>coim_flutter_bpmnviewer</code> or <code>coim_flutter_bpmn</code></td></tr>
  </tbody>
</table></div>
<h2>Tag Conventions</h2>
<ul>
  <li><strong>Per-package OIDC publishing:</strong> <code>&lt;package_name&gt;-v&lt;version&gt;</code> (e.g. <code>coim_flutter_bpmn-v0.1.1</code>).</li>
  <li><strong>Ecosystem GitHub release:</strong> <code>coim-ecosystem-v&lt;version&gt;</code> (disjoint so GitHub releases never trigger duplicate pub uploads).</li>
</ul>`,
  },
  {
    slug: 'application-data-integration',
    title: 'Backend API, File & Controller Integration',
    summary: 'Load diagrams from APIs, local files, bytes, or programmatic builders and drive live execution monitoring without SDK networking.',
    html: `
<h2>Beyond <code>.asset()</code></h2>
<p>Every Coim viewer and full SDK accepts application-supplied strings, bytes, local <code>File</code> handles, parsed domain documents, and programmatic controllers with zero mandatory networking dependencies.</p>
<pre><code>// External backend BPMN execution monitor
final ctrl = CoimBpmnViewerController();
ctrl.importXml(apiResponseXml);
ctrl.applyExecutionState(apiStatuses);
ctrl.setBadge('Task_Approve', 'SLA 18m');
ctrl.focusElement('Task_Approve', zoom: 1.15);

// ERD table &amp; column explorer
final erd = CoimErdViewerController();
erd.importSql(backendDdl, dialect: ErdDialect.postgresql);
erd.focusTable('orders');
erd.focusColumn('orders', 'customer_id');
erd.setTableBadge('orders', '1.2M rows');</code></pre>
<h2>All 8 Domains (Workspace Preview)</h2>
<p>DMN 1.3 (<code>coim_flutter_dmn</code>), CMMN 1.1 (<code>coim_flutter_cmmn</code>), UML 2.5 covering all 14 diagram types (<code>coim_flutter_uml</code>), Flowchart (<code>coim_flutter_flowchart</code>), Mind Map (<code>coim_flutter_mindmap</code>), and Workflow (<code>coim_flutter_workflow</code>) share identical viewer/editor/controller conventions. These 30 new packages and the <code>0.1.1</code> BPMN/ERD/FEEL updates currently live in the repository workspace and are not yet published on <code>pub.dev</code>.</p>`,
  },
];
