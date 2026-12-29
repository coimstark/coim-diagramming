import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import { DOC_GROUPS, DOC_PAGES } from './src/docs_data.mjs';
import { addedMiB } from './src/footprint.mjs';
import { GALLERY_SHOWCASES } from './src/gallery_data.mjs';
import { escapeHtml, renderPage } from './src/layout.mjs';
import {
  CORE,
  DOMAINS,
  REPO_URL,
  SDK,
  SITE_URL,
  STUDIO_ARTIFACTS,
  STUDIO_RELEASE,
  VERSION,
} from './src/site_data.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = path.resolve(HERE, '..');
const DIST = path.join(HERE, 'dist');
const ASSETS = path.join(DIST, 'assets');

function ensureDir(dir) {
  fs.mkdirSync(dir, { recursive: true });
}

function writeFile(relPath, content) {
  const full = path.join(DIST, relPath);
  ensureDir(path.dirname(full));
  fs.writeFileSync(full, content, 'utf8');
}

function copyDirIfExists(src, dst) {
  if (!fs.existsSync(src)) return 0;
  ensureDir(dst);
  let count = 0;
  for (const entry of fs.readdirSync(src, { withFileTypes: true })) {
    const s = path.join(src, entry.name);
    const d = path.join(dst, entry.name);
    if (entry.isDirectory()) count += copyDirIfExists(s, d);
    else {
      fs.copyFileSync(s, d);
      count++;
    }
  }
  return count;
}

// Clean & copy static assets
fs.rmSync(DIST, { recursive: true, force: true });
ensureDir(ASSETS);
fs.copyFileSync(path.join(HERE, 'src', 'styles.css'), path.join(ASSETS, 'styles.css'));
fs.copyFileSync(path.join(HERE, 'src', 'client.js'), path.join(ASSETS, 'client.js'));

const shotCount = copyDirIfExists(
  path.join(REPO_ROOT, 'docs', 'assets', 'screenshots'),
  path.join(ASSETS, 'screenshots'),
);
const svgCount = copyDirIfExists(
  path.join(REPO_ROOT, 'docs', 'assets', 'svgs'),
  path.join(ASSETS, 'svgs'),
);
const apiCatalog = JSON.parse(fs.readFileSync(path.join(HERE, 'src', 'api_data.json'), 'utf8'));

const SYMBOL_KIND_LABELS = {
  3: 'class',
  5: 'enum',
  6: 'extension',
  8: 'function',
  13: 'mixin',
  19: 'property',
  20: 'const',
  21: 'typedef',
};

// 1. Landing Page (/)
const domainRows = DOMAINS.map((d) => `<tr>
    <td><a href="/docs/${d.docSlug}/"><strong>${escapeHtml(d.title)}</strong></a></td>
    <td><code>${d.id}_viewer.dart</code></td>
    <td><code>${d.id}_editor.dart</code></td>
    <td>${escapeHtml(d.summary)}</td>
  </tr>`).join('\n');

const landingBody = `
<section class="hero">
  <div class="container hero-grid">
    <div>
      <p class="eyebrow">One Flutter SDK · 8 kinds of diagram</p>
      <h1>Native diagram viewers and editors for Flutter.</h1>
      <p class="lead">
        Show and edit BPMN, ERD, DMN, CMMN, UML, flowchart, mind map, and workflow diagrams on Android, iOS,
        macOS, Windows, and Linux. No WebView, no JavaScript, and an optional self-hosted server for editing together.
      </p>
      <div class="code-wrap"><pre><code>flutter pub add ${SDK}</code></pre></div>
      <div class="btn-row">
        <a class="btn btn-primary" href="/docs/installation/">Get Started</a>
        <a class="btn btn-secondary" href="/packages/">Choose an import</a>
        <a class="btn btn-secondary" href="/gallery/">Component Gallery</a>
      </div>
      <div class="meta-strip">
        <span>Version ${VERSION}</span>
        <span>MIT License</span>
        <span>Dart ^3.14 · Flutter &gt;=3.50</span>
        <span>Publisher: coim.uk</span>
      </div>
    </div>
    <div class="preview-frame">
      <img src="/assets/screenshots/desktop_bpmn_editor.png" alt="Coim BPMN Editor running natively on macOS with palette, canvas, properties panel, and minimap">
      <div class="shot-caption">
        <span>Native macOS Metal Impeller capture · Order Fulfillment</span>
        <a href="/gallery/">View gallery &rarr;</a>
      </div>
    </div>
  </div>
</section>

<section class="section">
  <div class="container">
    <p class="eyebrow">8 domains</p>
    <h2>A viewer and an editor for each</h2>
    <p class="lead">They are separate libraries of one package. Your app compiles only the ones it imports.</p>
    <div class="table-wrap">
      <table>
        <thead>
          <tr><th>Domain</th><th>Viewer</th><th>Editor</th><th>Includes</th></tr>
        </thead>
        <tbody>
          ${domainRows}
        </tbody>
      </table>
    </div>
  </div>
</section>

<section class="section">
  <div class="container">
    <div class="grid-2" style="align-items:start;">
      <div>
        <p class="eyebrow">Application Data Integration</p>
        <h2>Load from APIs, files, bytes, or code</h2>
        <p class="lead">Coim makes no network requests of its own. Pass XML, SQL DDL, JSON, Mermaid, OPML, Markdown, XMI, bytes, files, or parsed models straight into controllers.</p>
        <div class="code-wrap"><pre><code>import 'package:coim_diagram_flutter/bpmn_viewer.dart';

final controller = CoimBpmnViewerController()..importXmlSync(xmlFromApi);
controller.applyExecutionState({'Task_Verify': BpmnElementStatus.active});
controller.setBadge('Task_Verify', '2m 14s');
controller.focusElement('Task_Verify', zoom: 1.15);

CoimBpmnViewer.controller(controller: controller);</code></pre></div>
        <p style="margin-top:12px;"><a href="/docs/application-data-integration/">Read integration recipes &rarr;</a></p>
      </div>
      <div class="preview-frame">
        <img src="/assets/screenshots/desktop_dmn_table.png" alt="Coim DMN 1.3 decision table editor running natively on macOS">
        <div class="shot-caption">
          <span>DMN 1.3 Decision Table · 7 hit policies &amp; native FEEL</span>
          <a href="/gallery/#dmn-table">Inspect in gallery &rarr;</a>
        </div>
      </div>
    </div>
  </div>
</section>

<section class="section">
  <div class="container">
    <p class="eyebrow">Native Studio Captures</p>
    <h2>Built for desktop, tablet, and phone</h2>
    <div class="grid-3">
      <a class="preview-frame" href="/gallery/#uml-sequence" style="color:inherit;text-decoration:none;">
        <img src="/assets/screenshots/desktop_uml_sequence.png" alt="UML 2.5 sequence diagram in Coim Studio" loading="lazy">
        <div class="shot-caption"><span>UML 2.5 Sequence (14 types)</span><span>macOS</span></div>
      </a>
      <a class="preview-frame" href="/gallery/#cmmn-editor" style="color:inherit;text-decoration:none;">
        <img src="/assets/screenshots/desktop_cmmn_editor.png" alt="CMMN 1.1 nested stages and sentries in Coim Studio" loading="lazy">
        <div class="shot-caption"><span>CMMN 1.1 Case Studio</span><span>macOS</span></div>
      </a>
      <a class="preview-frame" href="/gallery/#workflow-editor" style="color:inherit;text-decoration:none;">
        <img src="/assets/screenshots/desktop_workflow_editor.png" alt="Workflow typed ports and execution badges in Coim Studio" loading="lazy">
        <div class="shot-caption"><span>Workflow Typed Ports</span><span>macOS</span></div>
      </a>
    </div>
  </div>
</section>

<section class="section">
  <div class="container">
    <p class="eyebrow">Measured on macOS ARM64</p>
    <h2>Small when you only need a viewer</h2>
    <div class="table-wrap" style="margin-bottom:20px;">
      <table>
        <thead><tr><th>Release app</th><th class="num">Compiled code added</th></tr></thead>
        <tbody>
          <tr><td>BPMN viewer</td><td class="num"><strong>${addedMiB('bpmn_viewer')}</strong></td></tr>
          <tr><td>BPMN editor</td><td class="num">${addedMiB('bpmn_editor')}</td></tr>
        </tbody>
      </table>
    </div>
    <div class="grid-3">
      <div class="card"><h3>166.54 ms</h3><p>Flutter Profile AOT import + first render for <strong>10,001 BPMN elements</strong> (5,000 nodes), down from 11.27 s baseline.</p></div>
      <div class="card"><h3>4.48 / 4.86 ms</h3><p>Pan UI thread <code>p50/p95</code> at 10,001 elements — <strong>100% of frames</strong> within the 8.33 ms 120 Hz budget.</p></div>
      <div class="card"><h3>25.29 ms</h3><p>Native AOT PostgreSQL SQL parse for <strong>1,000 tables &amp; 999 relationships</strong> (<code>0.55 ms</code> auto-layout).</p></div>
    </div>
    <p style="margin-top:16px;font-size:13.5px;color:var(--ink-muted);">Measured on an Apple M4 Max. Phones will differ. See <a href="/docs/performance/">the method and all results</a>.</p>
  </div>
</section>
`;

writeFile('index.html', renderPage({
  title: 'Native Flutter Diagram SDK',
  description: 'Native Flutter viewers and editors for BPMN, ERD, DMN, CMMN, UML, flowchart, mind map, and workflow diagrams, with optional real-time collaboration.',
  activeNav: 'home',
  body: landingBody,
  canonicalPath: '/',
}));

// 2. Docs (/docs/ and /docs/<slug>/) + Search Index
function renderSidebar(activeSlug) {
  const groupsHtml = DOC_GROUPS.map((g) => {
    const links = g.slugs.map((s) => {
      const p = DOC_PAGES.find((d) => d.slug === s);
      if (!p) return '';
      return `<a href="/docs/${p.slug}/"${activeSlug === p.slug ? ' class="active"' : ''}>${escapeHtml(p.title)}</a>`;
    }).join('');
    return `<div class="docs-nav-group"><div class="docs-nav-title">${escapeHtml(g.title)}</div><div class="docs-nav">${links}</div></div>`;
  }).join('');
  return `
  <aside class="docs-sidebar" aria-label="Documentation">
    <input id="docs-search" class="search-input" type="search" placeholder="Search documentation..." aria-label="Search documentation">
    <div id="docs-search-results" style="display:none;background:var(--surface);border:1px solid var(--border);border-radius:var(--radius-sm);margin-bottom:14px;overflow:hidden;"></div>
    <details class="docs-drawer" open>
      <summary>Browse Docs Menu ▾</summary>
      ${groupsHtml}
    </details>
  </aside>`;
}

for (const page of DOC_PAGES) {
  const idx = DOC_PAGES.findIndex((p) => p.slug === page.slug);
  const prev = idx > 0 ? DOC_PAGES[idx - 1] : null;
  const next = idx + 1 < DOC_PAGES.length ? DOC_PAGES[idx + 1] : null;
  const pager = `<div style="display:flex;justify-content:space-between;gap:12px;margin-top:36px;padding-top:18px;border-top:1px solid var(--border);font-size:14px;">
    <div>${prev ? `<a href="/docs/${prev.slug}/">&larr; ${escapeHtml(prev.title)}</a>` : ''}</div>
    <div>${next ? `<a href="/docs/${next.slug}/">${escapeHtml(next.title)} &rarr;</a>` : ''}</div>
  </div>`;
  writeFile(`docs/${page.slug}/index.html`, renderPage({
    title: `${page.title} — Docs`,
    description: page.summary,
    activeNav: 'docs',
    canonicalPath: `/docs/${page.slug}/`,
    body: `<div class="docs-shell">${renderSidebar(page.slug)}<article class="docs-article"><p class="eyebrow">Documentation</p><h1>${escapeHtml(page.title)}</h1><p class="lead">${escapeHtml(page.summary)}</p>${page.html}${pager}</article></div>`,
  }));
}

writeFile('docs/index.html', renderPage({
  title: 'Documentation',
  description: 'Documentation for the Coim Flutter diagram SDK and its optional collaboration server.',
  activeNav: 'docs',
  canonicalPath: '/docs/',
  body: `<div class="docs-shell">${renderSidebar('installation')}<article class="docs-article"><p class="eyebrow">Documentation</p><h1>Coim Developer Docs</h1><p class="lead">How to show, edit, and share diagrams in a Flutter app, and how to process them without one.</p><div class="grid-2">${DOMAINS.map((d) => `<a class="card" href="/docs/${d.docSlug}/" style="color:inherit;text-decoration:none;"><h3>${escapeHtml(d.title)}</h3><p>${escapeHtml(d.summary)}</p></a>`).join('')}</div>${DOC_PAGES[0].html}</article></div>`,
}));

writeFile('search-index.json', JSON.stringify(DOC_PAGES.map((p) => ({
  title: p.title,
  summary: p.summary,
  url: `/docs/${p.slug}/`,
  body: p.html.replace(/<[^>]+>/g, ' ').replace(/\s+/g, ' ').trim(),
}))));

// 3. Gallery (/gallery/)
const galleryCards = GALLERY_SHOWCASES.map((item, i) => {
  const media = item.img
    ? `<img src="${item.img}" alt="${escapeHtml(item.alt)}" loading="lazy">`
    : `<img src="${item.svgLight}" data-light-src="${item.svgLight}" data-dark-src="${item.svgDark}" alt="${escapeHtml(item.alt)}" loading="lazy">`;
  return `
  <section id="${item.id}" class="card" style="padding:0;overflow:hidden;">
    <div class="gallery-media">${media}</div>
    <div style="padding:18px 20px;">
      <div style="display:flex;justify-content:space-between;align-items:center;gap:8px;flex-wrap:wrap;margin-bottom:6px;">
        <h3 style="margin:0;">${escapeHtml(item.title)}</h3>
        <div style="display:flex;gap:6px;flex-wrap:wrap;">
          <span class="badge badge-accent">${escapeHtml(item.badge)}</span>
          <span class="badge">${item.lib}.dart</span>
        </div>
      </div>
      <p style="font-size:14px;color:var(--ink-secondary);margin:0 0 12px;">${escapeHtml(item.summary)}</p>
      <div class="tabs" data-panel-tabs>
        <button class="tab-btn active" type="button" data-target="code-${i}">Code</button>
        <a class="tab-btn" href="/api/${SDK}/index.html">API</a>
      </div>
      <div id="code-${i}" data-panel class="code-wrap"><pre><code>${escapeHtml(item.code)}</code></pre></div>
    </div>
  </section>`;
}).join('\n');

const galleryBody = `
<section class="section">
  <div class="container">
    <p class="eyebrow">Component Gallery · All 8 Domains</p>
    <h1>Native editor captures &amp; vector SVG exports</h1>
    <p class="lead">Real screenshots captured from Coim Studio running natively on macOS, iPadOS Simulator, and iOS Simulator across all 8 domains, plus light and dark SVGs from each SVG exporter. Coim runs natively, not in the browser; <a href="/downloads/">see Coim Studio builds</a>.</p>

    <h2 style="margin-top:28px;">8-Domain Light/Dark SVG Preview Switcher</h2>
    <div class="tabs" data-svg-tabs data-svg-target="live-svg-img" data-svg-caption="live-svg-caption">
      <button class="tab-btn active" type="button" data-light="/assets/svgs/bpmn_order_fulfillment_light.svg" data-dark="/assets/svgs/bpmn_order_fulfillment_dark.svg" data-alt="Order Fulfillment Collaboration BPMN SVG" data-label="BPMN 2.0.2 Order Fulfillment — BpmnSvgExporter">BPMN</button>
      <button class="tab-btn" type="button" data-light="/assets/svgs/bpmn_choreography_light.svg" data-dark="/assets/svgs/bpmn_choreography_dark.svg" data-alt="BPMN Choreography SVG" data-label="BPMN 2.0.2 ChoreographyTask & SubChoreography — BpmnSvgExporter">Choreography</button>
      <button class="tab-btn" type="button" data-light="/assets/svgs/erd_ecommerce_light.svg" data-dark="/assets/svgs/erd_ecommerce_dark.svg" data-alt="PostgreSQL E-Commerce ERD SVG" data-label="PostgreSQL E-Commerce Crow's Foot ERD — ErdSvgExporter">ERD</button>
      <button class="tab-btn" type="button" data-light="/assets/svgs/dmn_credit_light.svg" data-dark="/assets/svgs/dmn_credit_dark.svg" data-alt="DMN 1.3 Credit Rules DRD SVG" data-label="DMN 1.3 Credit Rules DRD — DmnSvgExporter">DMN</button>
      <button class="tab-btn" type="button" data-light="/assets/svgs/cmmn_claim_light.svg" data-dark="/assets/svgs/cmmn_claim_dark.svg" data-alt="CMMN 1.1 Insurance Claim SVG" data-label="CMMN 1.1 Insurance Claim Plan — CmmnSvgExporter">CMMN</button>
      <button class="tab-btn" type="button" data-light="/assets/svgs/uml_class_light.svg" data-dark="/assets/svgs/uml_class_dark.svg" data-alt="UML 2.5 Class Diagram SVG" data-label="UML 2.5 Class Diagram — UmlSvgExporter">UML Class</button>
      <button class="tab-btn" type="button" data-light="/assets/svgs/uml_sequence_light.svg" data-dark="/assets/svgs/uml_sequence_dark.svg" data-alt="UML 2.5 Sequence Diagram SVG" data-label="UML 2.5 Sequence Diagram — UmlSvgExporter">UML Sequence</button>
      <button class="tab-btn" type="button" data-light="/assets/svgs/flowchart_checkout_light.svg" data-dark="/assets/svgs/flowchart_checkout_dark.svg" data-alt="Checkout Flowchart SVG" data-label="Flowchart Checkout Flow — FlowchartSvgExporter">Flowchart</button>
      <button class="tab-btn" type="button" data-light="/assets/svgs/mindmap_ecosystem_light.svg" data-dark="/assets/svgs/mindmap_ecosystem_dark.svg" data-alt="Coim Ecosystem Mind Map SVG" data-label="Coim Ecosystem Mind Map — MindMapSvgExporter">Mind Map</button>
      <button class="tab-btn" type="button" data-light="/assets/svgs/workflow_sync_light.svg" data-dark="/assets/svgs/workflow_sync_dark.svg" data-alt="Order Sync Workflow SVG" data-label="Order Sync Workflow Graph — WorkflowSvgExporter">Workflow</button>
    </div>
    <div class="preview-frame" style="margin-bottom:36px;">
      <img id="live-svg-img" src="/assets/svgs/bpmn_order_fulfillment_light.svg" data-light-src="/assets/svgs/bpmn_order_fulfillment_light.svg" data-dark-src="/assets/svgs/bpmn_order_fulfillment_dark.svg" alt="Order Fulfillment Collaboration BPMN SVG">
      <div class="shot-caption">
        <span id="live-svg-caption">BPMN 2.0.2 Order Fulfillment — BpmnSvgExporter</span>
        <span>Toggle site Dark/Light theme above to compare palettes</span>
      </div>
    </div>

    <h2>All ${GALLERY_SHOWCASES.length} Native Showcases</h2>
    <div class="grid-2">${galleryCards}</div>
  </div>
</section>`;

writeFile('gallery/index.html', renderPage({
  title: 'Component Gallery',
  description: 'Native screenshots and light/dark static SVG previews across all 8 Coim diagramming domains, collaboration, and responsive mobile/tablet layouts.',
  activeNav: 'gallery',
  canonicalPath: '/gallery/',
  body: galleryBody,
}));

// 4. Packages (/packages/)
const importRows = DOMAINS.map((d) => `<tr>
    <td><strong>${escapeHtml(d.title)}</strong></td>
    <td><code>${d.id}_viewer.dart</code></td>
    <td><code>${d.id}_editor.dart</code></td>
    <td><code>${d.id}_collab.dart</code></td>
    <td><code>${d.id}.dart</code> · <code>${d.id}_editing.dart</code></td>
  </tr>`).join('\n');

const packagesBody = `
<section class="section">
  <div class="container">
    <p class="eyebrow">Packages</p>
    <h1>Install one package</h1>
    <p class="lead">Flutter apps need only <code>${SDK}</code>. Choose what to import and the rest is left out of your build.</p>
    <div class="grid-3">
      <div class="card"><h3><code>${SDK}</code></h3><p>The Flutter SDK: viewers, editors, and collaboration widgets.</p>
        <p><a href="https://pub.dev/packages/${SDK}" target="_blank" rel="noopener">pub.dev</a> · <a href="/api/${SDK}/index.html">API</a></p></div>
      <div class="card"><h3><code>${CORE}</code></h3><p>The pure-Dart engine. Installed with the SDK; add it directly only for servers and command-line tools.</p>
        <p><a href="https://pub.dev/packages/${CORE}" target="_blank" rel="noopener">pub.dev</a> · <a href="/api/${CORE}/index.html">API</a></p></div>
      <div class="card"><h3>Collaboration server</h3><p>Optional. Runs as a container or a native executable; it is not a package.</p>
        <p><a href="/docs/server-deployment/">Deploy it</a></p></div>
    </div>

    <div id="pkg-chooser" class="chooser-box" style="margin-top:28px;">
      <h3 style="margin-top:0;">What do you need?</h3>
      <div style="display:flex;flex-wrap:wrap;gap:20px;font-size:14px;align-items:center;">
        <label><strong>Diagram:</strong>
          <select name="domain" style="margin-left:6px;padding:6px 10px;border:1px solid var(--border);border-radius:var(--radius-sm);background:var(--surface);color:var(--ink);">
            ${DOMAINS.map((d) => `<option value="${d.id}">${escapeHtml(d.title)}</option>`).join('')}
          </select>
        </label>
        <div><strong>Use:</strong>
          <label style="margin-left:8px;"><input type="radio" name="mode" value="viewer" checked> Show</label>
          <label style="margin-left:8px;"><input type="radio" name="mode" value="editor"> Edit</label>
          <label style="margin-left:8px;"><input type="radio" name="mode" value="editing"> Process without Flutter</label>
        </div>
        <label><input type="checkbox" name="collab"> Live collaboration</label>
      </div>
      <div id="chooser-result"></div>
    </div>

    <h2>All imports</h2>
    <div class="table-wrap">
      <table>
        <thead><tr><th>Domain</th><th>Show</th><th>Edit</th><th>Collaborate</th><th>Pure Dart (<code>${CORE}</code>)</th></tr></thead>
        <tbody>${importRows}</tbody>
      </table>
    </div>
    <p>For your own diagram types, use <code>diagram_viewer.dart</code> or <code>coim_diagram_flutter.dart</code>. <code>feel.dart</code> and <code>collab.dart</code> contain FEEL and collaboration without a domain.</p>
    <p>Coming from a 0.1.0 package such as <code>coim_flutter_bpmnviewer</code>? See <a href="/docs/migration-and-versioning/">what to import instead</a>.</p>
  </div>
</section>`;

writeFile('packages/index.html', renderPage({
  title: 'Packages',
  description: 'Install coim_diagram_flutter and import only the diagram viewers and editors you use.',
  activeNav: 'packages',
  canonicalPath: '/packages/',
  body: packagesBody,
}));

// 5. API reference (/api/ and /api/<package>/)
const apiCards = apiCatalog.map((p) => `
    <a class="card" href="/api/${p.name}/index.html" style="color:inherit;text-decoration:none;">
      <h3><code>${p.name}</code></h3>
      <p>${escapeHtml(p.description)}</p>
      <p style="font-size:12px;color:var(--ink-muted);">${p.libraries.length} libraries · ${p.types.length} public symbols</p>
    </a>`).join('\n');

writeFile('api/index.html', renderPage({
  title: 'API Reference',
  description: 'Searchable API reference for coim_diagram_flutter and coim_diagram_core.',
  activeNav: 'api',
  canonicalPath: '/api/',
  body: `<section class="section"><div class="container"><p class="eyebrow">API reference</p><h1>API reference</h1><p class="lead">Generated from the source of version ${VERSION}. Symbols link to the full documentation on pub.dev.</p><div class="grid-2">${apiCards}</div></div></section>`,
}));

for (const p of apiCatalog) {
  const dartdoc = `https://pub.dev/documentation/${p.name}/${VERSION}/`;
  const libs = p.libraries.map((lib) => `
    <div class="card">
      <h3><a href="${dartdoc}${lib.href}" target="_blank" rel="noopener"><code>${escapeHtml(lib.name)}.dart</code></a></h3>
      <p>${escapeHtml(lib.desc)}</p>
    </div>`).join('\n');
  const rows = p.types.map((t) => {
    const extra = t.memberCount - t.members.length;
    const members = t.members.length
      ? `<div class="sym-members">${t.members.map((m) => `<span class="sym-tag">${escapeHtml(m)}</span>`).join('')}${extra > 0 ? `<span class="sym-tag">+${extra} more</span>` : ''}</div>`
      : '';
    return `<tr data-api-row>
      <td><span class="badge">${SYMBOL_KIND_LABELS[t.kind] || 'symbol'}</span></td>
      <td><a href="${escapeHtml(`${dartdoc}${t.href}`)}" target="_blank" rel="noopener"><code>${escapeHtml(t.name)}</code></a><div style="font-size:12px;color:var(--ink-muted);margin-top:2px;"><code>${escapeHtml(t.lib)}.dart</code></div></td>
      <td><div>${escapeHtml(t.desc)}</div>${members}</td>
    </tr>`;
  }).join('\n');
  writeFile(`api/${p.name}/index.html`, renderPage({
    title: `${p.name} API`,
    description: p.description,
    activeNav: 'api',
    canonicalPath: `/api/${p.name}/`,
    body: `
<section class="section">
  <div class="container">
    <p class="eyebrow"><a href="/api/">&larr; API reference</a></p>
    <h1><code>${p.name}</code> <span class="badge badge-accent">${VERSION}</span></h1>
    <p class="lead">${escapeHtml(p.description)}</p>
    <div class="btn-row">
      <a class="btn btn-primary" href="${dartdoc}" target="_blank" rel="noopener">Full documentation</a>
      <a class="btn btn-secondary" href="${REPO_URL}/tree/main/packages/${p.name}" target="_blank" rel="noopener">Source</a>
    </div>
    <h2 style="margin-top:32px;">Libraries</h2>
    <div class="grid-3">${libs}</div>
    <h2 style="margin-top:36px;">Symbols</h2>
    <input id="api-filter" class="search-input" type="search" placeholder="Filter classes, enums, functions, members..." aria-label="Filter symbols" style="max-width:420px;">
    <div class="table-wrap">
      <table>
        <thead><tr><th style="width:96px;">Kind</th><th style="width:260px;">Symbol</th><th>Summary and members</th></tr></thead>
        <tbody>${rows}</tbody>
      </table>
    </div>
  </div>
</section>`,
  }));
}

// 6. Downloads (/downloads/)
const artifactRows = STUDIO_ARTIFACTS.map((a) => `
      <tr>
        <td><strong>${escapeHtml(a.platform)}</strong></td>
        <td><a href="${REPO_URL}/releases/download/${STUDIO_RELEASE}/${a.file}">${escapeHtml(a.file)}</a></td>
        <td><span class="badge badge-warn">${escapeHtml(a.build)}</span></td>
        <td style="font-family:var(--font-mono);font-size:11.5px;word-break:break-all;">${a.sha256}</td>
      </tr>`).join('');

const downloadsBody = `
<section class="section">
  <div class="container">
    <p class="eyebrow">Downloads · Coim Studio Reference App</p>
    <h1>Native Demo Applications</h1>
    <p class="lead">Coim Studio shows a viewer and an editor for all 8 domains, live collaboration, and process monitoring. Run it from source for the current version.</p>

    <div class="code-wrap"><pre><code>git clone ${REPO_URL}.git
cd coim-diagramming/example
flutter run</code></pre></div>

    <h2 style="margin-top:36px;">Earlier builds</h2>
    <p>These binaries are from the first release and contain only BPMN, ERD, and collaboration.</p>

    <div class="callout" style="margin-top:12px;">
      <strong>Signing &amp; build transparency:</strong> Developer/CI builds are explicitly labeled below. Unsigned macOS/Windows builds may show OS Gatekeeper or SmartScreen warnings, and unsigned iOS builds are simulator/developer builds only — they cannot be installed directly on ordinary physical iPhones without Apple signing.
    </div>

    <div class="table-wrap">
      <table>
        <thead><tr><th>Platform</th><th>Artifact (<code>${STUDIO_RELEASE}</code>)</th><th>Build Type</th><th>SHA-256 Checksum</th></tr></thead>
        <tbody>${artifactRows}</tbody>
      </table>
    </div>

    <div class="btn-row">
      <a class="btn btn-primary" href="${REPO_URL}/releases" target="_blank" rel="noopener">View GitHub Releases</a>
      <a class="btn btn-secondary" href="/docs/installation/">Installation Guide</a>
    </div>

  </div>
</section>`;

writeFile('downloads/index.html', renderPage({
  title: 'Downloads',
  description: 'Run Coim Studio, the example app for the Coim Flutter diagram SDK.',
  activeNav: 'downloads',
  canonicalPath: '/downloads/',
  body: downloadsBody,
}));

// 7. 404
writeFile('404.html', renderPage({
  title: 'Page Not Found',
  description: 'The requested page could not be found.',
  activeNav: '',
  canonicalPath: '/404.html',
  body: `<section class="section"><div class="container"><p class="eyebrow">404</p><h1>Page not found</h1><p class="lead">The page you requested does not exist on <code>${SITE_URL}</code>.</p><div class="btn-row"><a class="btn btn-primary" href="/">Go Home</a><a class="btn btn-secondary" href="/docs/">Browse Docs</a></div></div></section>`,
}));

console.log(`Built ${DIST} (screenshots=${shotCount}, svgs=${svgCount}, docs=${DOC_PAGES.length}, gallery=${GALLERY_SHOWCASES.length}, api=${apiCatalog.map((p) => p.types.length)})`);
