import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import { DOC_GROUPS, DOC_PAGES } from './src/docs_data.mjs';
import { GALLERY_SHOWCASES } from './src/gallery_data.mjs';
import { escapeHtml, renderPage } from './src/layout.mjs';
import { PACKAGES, RELEASE_TAG, REPO_URL, SITE_URL, VERSION } from './src/packages_data.mjs';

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
const apiCatalogPath = path.join(HERE, 'src', 'api_data.json');
const apiCatalog = fs.existsSync(apiCatalogPath)
  ? JSON.parse(fs.readFileSync(apiCatalogPath, 'utf8'))
  : { packages: [] };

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

// Load optional release metadata (updated after GitHub Release & live pub.dev publish)
const releaseDataPath = path.join(HERE, 'src', 'release_status.json');
const releaseStatus = fs.existsSync(releaseDataPath)
  ? JSON.parse(fs.readFileSync(releaseDataPath, 'utf8'))
  : {
      publishedToPubDev: false,
      releasePublished: false,
      artifacts: [],
      checksumsUrl: `${REPO_URL}/releases/tag/${RELEASE_TAG}`,
    };

// 1. Landing Page (/)
const landingBody = `
<section class="hero">
  <div class="container hero-grid">
    <div>
      <p class="eyebrow">Coim Developer Components · v${VERSION}</p>
      <h1>Native Dart &amp; Flutter diagramming without a WebView.</h1>
      <p class="lead">
        Modular, offline-first BPMN 2.0.2 and Entity-Relationship Diagram (ERD) SDKs,
        lightweight read-only viewers, headless pure-Dart engines, and optional live collaboration —
        built natively on Flutter Canvas for Android, iOS, iPadOS, macOS, Windows, and Linux.
      </p>
      <div class="btn-row">
        <a class="btn btn-primary" href="/docs/installation/">Get Started</a>
        <a class="btn btn-secondary" href="/packages/">Explore 19 Packages</a>
        <a class="btn btn-secondary" href="/gallery/">Component Gallery</a>
      </div>
      <div class="meta-strip">
        <span>Zero WebView / JS runtime</span>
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
    <p class="eyebrow">Pay-For-What-You-Use</p>
    <h2>Lightweight viewers, full domain SDKs</h2>
    <p class="lead">Each domain ships two public Flutter packages: a read-only viewer with zero editor dependencies, and a full SDK that re-exports its viewer. No separate modeler package.</p>
    <div class="table-wrap">
      <table>
        <thead>
          <tr><th>Use Case</th><th>Package</th><th>Import</th><th class="num">coim_* Pkgs</th><th class="num">AOT Delta (macOS)</th></tr>
        </thead>
        <tbody>
          <tr><td>Read-only BPMN viewer</td><td><code>coim_flutter_bpmnviewer</code></td><td><code>bpmnviewer.dart</code></td><td class="num">5</td><td class="num"><strong>+4.82 MiB</strong></td></tr>
          <tr><td>Full BPMN 2.0.2 SDK</td><td><code>coim_flutter_bpmn</code></td><td><code>bpmn.dart</code></td><td class="num">10</td><td class="num">+9.27 MiB</td></tr>
          <tr><td>Read-only ERD viewer</td><td><code>coim_flutter_erdviewer</code></td><td><code>erdviewer.dart</code></td><td class="num">4</td><td class="num"><strong>+3.88 MiB</strong></td></tr>
          <tr><td>Full ERD SDK</td><td><code>coim_flutter_erd</code></td><td><code>erd.dart</code></td><td class="num">8</td><td class="num">+5.66 MiB</td></tr>
          <tr><td>Live read-only monitor</td><td><code>coim_flutter_bpmnviewer</code> + <code>coim_flutter_collab</code></td><td>viewer + presence</td><td class="num">7</td><td class="num">+5.13 MiB</td></tr>
          <tr><td>Collab BPMN editor</td><td><code>coim_flutter_bpmn</code> + collab</td><td>editor + sync</td><td class="num">14</td><td class="num">+9.49 MiB</td></tr>
        </tbody>
      </table>
    </div>
  </div>
</section>

<section class="section">
  <div class="container">
    <div class="grid-3">
      <div class="card">
        <h3>BPMN 2.0.2</h3>
        <p>Lossless XML &amp; BPMNDI round-trip, Process, Collaboration, Pools/Lanes, SubProcesses, Choreography &amp; Conversation, Camunda 7 &amp; Zeebe, JSON Element Templates, FEEL editor, linting, and token simulation.</p>
        <p><a href="/docs/bpmn-sdk/">Read BPMN docs &rarr;</a></p>
      </div>
      <div class="card">
        <h3>Crow's Foot ERD</h3>
        <p>Built on the exact same domain-independent <code>coim_diagram_*</code> core with zero BPMN dependencies. Supports PostgreSQL, MySQL, SQLite, and SQL Server DDL round-trip, JSON codec, composite keys, and auto-layout.</p>
        <p><a href="/docs/erd-sdk/">Read ERD docs &rarr;</a></p>
      </div>
      <div class="card">
        <h3>Optional Live Collaboration</h3>
        <p>Revisioned operations, optimistic local editing, offline queues, semantic conflict handling, touch-aware presence, Follow mode, comments, version history, and a self-hosted pure-Dart WebSocket server.</p>
        <p><a href="/docs/collaboration/">Read collab docs &rarr;</a></p>
      </div>
    </div>
  </div>
</section>

<section class="section">
  <div class="container">
    <div class="grid-2" style="align-items:start;">
      <div>
        <p class="eyebrow">Quick Integration</p>
        <h2>Drop into any Flutter widget tree</h2>
        <p class="lead">No mandatory state management framework, no app shell lock-in, and zero network calls for offline viewers and editors.</p>
        <div class="code-wrap"><pre><code>import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';

// Read-only BPMN viewer (zero editor/FEEL/simulation deps)
CoimBpmnViewer.asset('assets/process.bpmn');

import 'package:coim_flutter_erd/erd.dart';

// Full ERD editor (zero BPMN deps)
CoimErdEditor.sql('CREATE TABLE users (id BIGSERIAL PRIMARY KEY);');</code></pre></div>
      </div>
      <div class="preview-frame">
        <img src="/assets/screenshots/desktop_erd_editor.png" alt="Coim ERD Editor showing schema-grouped PostgreSQL tables with Crow's Foot relationships">
        <div class="shot-caption">
          <span>PostgreSQL E-Commerce schema · Physical &amp; Logical views</span>
          <a href="/downloads/">Get native demo &rarr;</a>
        </div>
      </div>
    </div>
  </div>
</section>

<section class="section">
  <div class="container">
    <p class="eyebrow">Measured Performance · macOS ARM64</p>
    <h2>Built for large diagrams</h2>
    <div class="grid-3">
      <div class="card"><h3>166.54 ms</h3><p>Flutter Profile AOT import + first render for <strong>10,001 BPMN elements</strong> (5,000 nodes), down from 11.27 s baseline.</p></div>
      <div class="card"><h3>4.48 / 4.86 ms</h3><p>Pan UI thread <code>p50/p95</code> at 10,001 elements — <strong>100% of frames</strong> within the 8.33 ms 120 Hz budget.</p></div>
      <div class="card"><h3>25.29 ms</h3><p>Native AOT PostgreSQL SQL parse for <strong>1,000 tables &amp; 999 relationships</strong> (<code>0.55 ms</code> auto-layout).</p></div>
    </div>
    <p style="margin-top:16px;font-size:13.5px;color:var(--ink-muted);">Note: Hardware frame timings are measured on macOS ARM64 Metal Impeller and are not extrapolated to smartphone SoCs. See <a href="/docs/performance/">full methodology</a>.</p>
  </div>
</section>
`;

writeFile('index.html', renderPage({
  title: 'Native Dart & Flutter Diagramming',
  description: 'Coim native Dart and Flutter diagramming ecosystem: BPMN 2.0.2, ERD, lightweight viewers, full SDKs, and optional live collaboration.',
  activeNav: 'home',
  body: landingBody,
  canonicalPath: '/',
}));

// 2. Docs (/docs/ and /docs/<slug>/) + Search Index
function renderSidebar(activeSlug) {
  const groupsHtml = DOC_GROUPS.map((g) => {
    const links = g.slugs.map((s) => {
      const p = DOC_PAGES.find((d) => d.slug === s);
      return `<a href="/docs/${p.slug}/"${activeSlug === p.slug ? ' class="active"' : ''}>${escapeHtml(p.title)}</a>`;
    }).join('');
    return `<div class="docs-nav-group"><div class="docs-nav-title">${escapeHtml(g.title)}</div><div class="docs-nav">${links}</div></div>`;
  }).join('');
  return `
  <aside class="docs-sidebar" aria-label="Documentation">
    <input id="docs-search" class="search-input" type="search" placeholder="Search documentation..." aria-label="Search documentation">
    <div id="docs-search-results" style="display:none;background:var(--surface);border:1px solid var(--border);border-radius:var(--radius-sm);margin-bottom:14px;overflow:hidden;"></div>
    ${groupsHtml}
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

// /docs/ index redirects cleanly by rendering Installation with overview
writeFile('docs/index.html', renderPage({
  title: 'Documentation',
  description: 'Complete developer documentation for Coim native Dart and Flutter diagramming packages.',
  activeNav: 'docs',
  canonicalPath: '/docs/',
  body: `<div class="docs-shell">${renderSidebar('installation')}<article class="docs-article"><p class="eyebrow">Documentation · v${VERSION}</p><h1>Coim Developer Docs</h1><p class="lead">Everything you need to embed lightweight viewers, full BPMN 2.0.2 and ERD SDKs, headless engines, and optional self-hosted collaboration.</p><div class="grid-2">${DOC_PAGES.slice(0, 6).map((p) => `<a class="card" href="/docs/${p.slug}/" style="color:inherit;text-decoration:none;"><h3>${escapeHtml(p.title)}</h3><p>${escapeHtml(p.summary)}</p></a>`).join('')}</div>${DOC_PAGES[0].html}</article></div>`,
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
    <div style="background:var(--surface-subtle);border-bottom:1px solid var(--border);">${media}</div>
    <div style="padding:18px 20px;">
      <div style="display:flex;justify-content:space-between;align-items:center;gap:8px;flex-wrap:wrap;margin-bottom:6px;">
        <h3 style="margin:0;">${escapeHtml(item.title)}</h3>
        <span class="badge badge-accent">${escapeHtml(item.badge)}</span>
      </div>
      <p style="font-size:14px;color:var(--ink-secondary);margin:0 0 12px;">${escapeHtml(item.summary)}</p>
      <div class="tabs" data-panel-tabs>
        <button class="tab-btn active" type="button" data-target="code-${i}">Code</button>
        <button class="tab-btn" type="button" data-target="inst-${i}">Install</button>
        <a class="tab-btn" href="/api/${item.pkg}/index.html">API</a>
      </div>
      <div id="code-${i}" data-panel class="code-wrap"><pre><code>${escapeHtml(item.code)}</code></pre></div>
      <div id="inst-${i}" data-panel class="code-wrap" hidden><pre><code>${escapeHtml(item.install)}</code></pre></div>
    </div>
  </section>`;
}).join('\n');

const galleryBody = `
<section class="section">
  <div class="container">
    <p class="eyebrow">Component Gallery</p>
    <h1>Native captures &amp; static SVG exports</h1>
    <p class="lead">Real screenshots captured from Coim Studio running natively on macOS, iPadOS Simulator, and iOS Simulator — plus static light/dark SVGs exported by <code>BpmnSvgExporter</code> and <code>ErdSvgExporter</code>. Coim Flutter SDKs run natively (not in the browser); <a href="/downloads/">download Coim Studio</a> for interactive demos.</p>

    <h2 style="margin-top:28px;">Interactive SVG Preview Switcher</h2>
    <div class="tabs" data-svg-tabs data-svg-target="live-svg-img" data-svg-caption="live-svg-caption">
      <button class="tab-btn active" type="button" data-light="/assets/svgs/bpmn_order_fulfillment_light.svg" data-dark="/assets/svgs/bpmn_order_fulfillment_dark.svg" data-alt="Order Fulfillment Collaboration BPMN SVG" data-label="BPMN 2.0.2 Order Fulfillment Collaboration — pure-Dart BpmnSvgExporter">Order Fulfillment</button>
      <button class="tab-btn" type="button" data-light="/assets/svgs/bpmn_choreography_light.svg" data-dark="/assets/svgs/bpmn_choreography_dark.svg" data-alt="BPMN Choreography SVG" data-label="BPMN 2.0.2 ChoreographyTask & SubChoreography — pure-Dart BpmnSvgExporter">Choreography</button>
      <button class="tab-btn" type="button" data-light="/assets/svgs/bpmn_conversation_light.svg" data-dark="/assets/svgs/bpmn_conversation_dark.svg" data-alt="BPMN Conversation SVG" data-label="BPMN 2.0.2 Conversation & ConversationLinks — pure-Dart BpmnSvgExporter">Conversation</button>
      <button class="tab-btn" type="button" data-light="/assets/svgs/erd_ecommerce_light.svg" data-dark="/assets/svgs/erd_ecommerce_dark.svg" data-alt="PostgreSQL E-Commerce ERD SVG" data-label="PostgreSQL E-Commerce Crow's Foot ERD — pure-Dart ErdSvgExporter">ERD E-Commerce</button>
      <button class="tab-btn" type="button" data-light="/assets/svgs/erd_saas_mysql_light.svg" data-dark="/assets/svgs/erd_saas_mysql_dark.svg" data-alt="MySQL SaaS ERD SVG" data-label="MySQL SaaS Multi-Tenant Crow's Foot ERD — pure-Dart ErdSvgExporter">ERD SaaS</button>
    </div>
    <div class="preview-frame" style="margin-bottom:36px;">
      <img id="live-svg-img" src="/assets/svgs/bpmn_order_fulfillment_light.svg" data-light-src="/assets/svgs/bpmn_order_fulfillment_light.svg" data-dark-src="/assets/svgs/bpmn_order_fulfillment_dark.svg" alt="Order Fulfillment Collaboration BPMN SVG">
      <div class="shot-caption">
        <span id="live-svg-caption">BPMN 2.0.2 Order Fulfillment Collaboration — pure-Dart BpmnSvgExporter</span>
        <span>Toggle site Dark/Light theme above to compare palettes</span>
      </div>
    </div>

    <h2>All 15 Showcases</h2>
    <div class="grid-2">${galleryCards}</div>
  </div>
</section>`;

writeFile('gallery/index.html', renderPage({
  title: 'Component Gallery',
  description: 'Screenshots, light/dark static SVG previews, and verified integration snippets across BPMN, ERD, collaboration, and responsive form factors.',
  activeNav: 'gallery',
  canonicalPath: '/gallery/',
  body: galleryBody,
}));

// 4. Packages Catalog (/packages/)
const pkgCards = PACKAGES.map((p) => {
  const pubUrl = `https://pub.dev/packages/${p.name}`;
  const ghUrl = `${REPO_URL}/tree/main/packages/${p.name}`;
  const badgeClass = p.role === 'public' ? 'badge badge-accent' : 'badge';
  return `
  <div class="card" data-pkg-card data-tags="${p.tags.join(' ')}">
    <div style="display:flex;justify-content:space-between;align-items:center;gap:8px;flex-wrap:wrap;margin-bottom:8px;">
      <code style="font-size:13.5px;font-weight:700;background:none;border:none;padding:0;">${p.name}</code>
      <span class="${badgeClass}">Tier ${p.tier} · ${p.kind === 'flutter' ? 'Flutter' : 'Pure Dart'}</span>
    </div>
    <p>${escapeHtml(p.desc)}</p>
    ${p.footprint ? `<p style="font-family:var(--font-mono);font-size:12px;color:var(--accent);">Footprint: ${escapeHtml(p.footprint)}</p>` : ''}
    <div style="display:flex;gap:14px;flex-wrap:wrap;font-size:13px;margin-top:10px;">
      <a href="/api/${p.name}/index.html">API Docs</a>
      <a href="${ghUrl}" target="_blank" rel="noopener">Source</a>
      <a href="${pubUrl}" target="_blank" rel="noopener">pub.dev</a>
    </div>
  </div>`;
}).join('\n');

const packagesBody = `
<section class="section">
  <div class="container">
    <p class="eyebrow">Package Catalog · 19 Packages · 4 Acyclic Tiers</p>
    <h1>Pick only the packages your app needs</h1>
    <p class="lead">Every Coim package enforces strict acyclic dependencies across read-only viewers, full modeling SDKs, headless engines, and optional collaboration.</p>

    <div id="pkg-chooser" class="chooser-box">
      <h3 style="margin-top:0;">Interactive Package Chooser</h3>
      <div style="display:flex;flex-wrap:wrap;gap:20px;font-size:14px;align-items:center;">
        <div><strong>Domain:</strong>
          <label style="margin-left:8px;"><input type="radio" name="domain" value="bpmn" checked> BPMN 2.0.2</label>
          <label style="margin-left:8px;"><input type="radio" name="domain" value="erd"> ERD</label>
        </div>
        <div><strong>Mode:</strong>
          <label style="margin-left:8px;"><input type="radio" name="mode" value="viewer" checked> Viewer-only</label>
          <label style="margin-left:8px;"><input type="radio" name="mode" value="editor"> Full SDK</label>
          <label style="margin-left:8px;"><input type="radio" name="mode" value="headless"> Headless Pure Dart</label>
        </div>
        <label><input type="checkbox" name="collab"> Add live collaboration</label>
      </div>
      <div id="chooser-result"></div>
    </div>

    <div class="filter-bar" data-pkg-filter>
      <button class="tab-btn active" type="button" data-filter="all">All (19)</button>
      <button class="tab-btn" type="button" data-filter="public">Public SDKs (4)</button>
      <button class="tab-btn" type="button" data-filter="viewer">Viewers (4)</button>
      <button class="tab-btn" type="button" data-filter="bpmn">BPMN (7)</button>
      <button class="tab-btn" type="button" data-filter="erd">ERD (5)</button>
      <button class="tab-btn" type="button" data-filter="collab">Collaboration (5)</button>
      <button class="tab-btn" type="button" data-filter="foundation">Foundation (4)</button>
      <button class="tab-btn" type="button" data-filter="dart">Pure Dart (12)</button>
    </div>

    <div class="grid-3">${pkgCards}</div>
  </div>
</section>`;

writeFile('packages/index.html', renderPage({
  title: 'Packages Catalog',
  description: 'All 19 Coim diagramming packages organized into 4 acyclic tiers with interactive viewer vs full SDK chooser.',
  activeNav: 'packages',
  canonicalPath: '/packages/',
  body: packagesBody,
}));

// 5. API Reference Index (/api/) & Lean Per-Package Pages (/api/<pkg>/index.html)
const apiPackages = apiCatalog.packages.length
  ? apiCatalog.packages
  : PACKAGES.map((p) => ({
      name: p.name, version: VERSION, tier: p.tier, kind: p.kind, description: p.desc,
      libraryCount: '-', symbolCount: '-', libraries: [], types: [],
    }));

const apiRows = apiPackages.map((p) => `
  <tr data-api-row>
    <td><a href="/api/${p.name}/index.html"><code>${p.name}</code></a></td>
    <td>v${escapeHtml(p.version)}</td>
    <td>Tier ${p.tier}</td>
    <td>${p.kind === 'flutter' ? 'Flutter' : 'Pure Dart'}</td>
    <td class="num">${p.libraryCount}</td>
    <td class="num">${p.symbolCount ?? '-'}</td>
    <td>${escapeHtml(p.description)}</td>
  </tr>`).join('\n');

const pubDocsNote = releaseStatus.publishedToPubDev
  ? `Each package page links directly to its full canonical dartdoc site on <code>pub.dev</code>.`
  : `Canonical per-symbol dartdoc HTML will go live on <code>pub.dev/documentation/&lt;pkg&gt;/${VERSION}/</code> immediately after <code>pub.dev</code> publication.`;

const apiBody = `
<section class="section">
  <div class="container">
    <p class="eyebrow">Public API Reference · Extracted from dart doc</p>
    <h1>API Documentation (v${VERSION})</h1>
    <p class="lead">Compact, searchable API index extracted directly from <code>dart doc</code> output for all 19 Coim <code>${VERSION}</code> packages. ${pubDocsNote}</p>
    <input id="api-filter" class="search-input" type="search" placeholder="Filter packages (e.g. bpmn, erd, collab, feel)..." style="max-width:420px;">
    <div class="table-wrap">
      <table>
        <thead><tr><th>Package</th><th>Version</th><th>Tier</th><th>Kind</th><th class="num">Libs</th><th class="num">Symbols</th><th>Description</th></tr></thead>
        <tbody>${apiRows}</tbody>
      </table>
    </div>
  </div>
</section>`;

writeFile('api/index.html', renderPage({
  title: 'API Reference',
  description: 'Compact dart doc API reference catalog for all 19 Coim diagramming packages.',
  activeNav: 'api',
  canonicalPath: '/api/',
  body: apiBody,
}));

const pkgMetaByName = Object.fromEntries(PACKAGES.map((p) => [p.name, p]));
for (const p of apiPackages) {
  const meta = pkgMetaByName[p.name] || { deps: [], kind: p.kind };
  const installCmd = `${p.kind === 'flutter' ? 'flutter' : 'dart'} pub add ${p.name}`;
  const pubDocBase = `https://pub.dev/documentation/${p.name}/${p.version}/`;
  const ghPkgUrl = `${REPO_URL}/tree/main/packages/${p.name}`;
  const depsHtml = meta.deps && meta.deps.length
    ? meta.deps.map((d) => `<a href="/api/${d}/index.html"><code>${d}</code></a>`).join(' · ')
    : '<span style="color:var(--ink-muted);">None (leaf Tier 1 package)</span>';
  const libsHtml = (p.libraries || []).map((lib) => `
    <div class="card">
      <h3><code>${escapeHtml(lib.name)}</code></h3>
      <p>${escapeHtml(lib.desc || 'Exported library.')}</p>
    </div>`).join('\n');
  const typeRows = (p.types || []).map((t) => {
    const kindLabel = SYMBOL_KIND_LABELS[t.kind] || 'symbol';
    const members = t.members || [];
    const extra = (t.memberCount || 0) - members.length;
    const memberHtml = members.length
      ? `<div class="sym-members">${members.map((m) => `<span class="sym-tag">${escapeHtml(m)}</span>`).join('')}${extra > 0 ? `<span class="sym-tag">+${extra} more</span>` : ''}</div>`
      : '';
    const symUrl = `${pubDocBase}${t.href}`;
    return `<tr data-api-row>
      <td><span class="badge">${kindLabel}</span></td>
      <td><a href="${escapeHtml(symUrl)}" target="_blank" rel="noopener"><code>${escapeHtml(t.name)}</code></a><div style="font-size:12px;color:var(--ink-muted);margin-top:2px;"><code>${escapeHtml(t.lib)}</code></div></td>
      <td><div>${escapeHtml(t.desc || '')}</div>${memberHtml}</td>
    </tr>`;
  }).join('\n');
  const pubBadgeNote = releaseStatus.publishedToPubDev
    ? `<a class="btn btn-secondary" href="${pubDocBase}" target="_blank" rel="noopener">Full dartdoc on pub.dev &rarr;</a>`
    : `<a class="btn btn-secondary" href="${pubDocBase}" target="_blank" rel="noopener">pub.dev docs (pending publish)</a>`;

  const pkgApiBody = `
<section class="section">
  <div class="container">
    <p class="eyebrow"><a href="/api/">&larr; API Reference</a> · Tier ${p.tier} · ${p.kind === 'flutter' ? 'Flutter' : 'Pure Dart'}</p>
    <h1><code>${escapeHtml(p.name)}</code> <span class="badge badge-accent">v${escapeHtml(p.version)}</span></h1>
    <p class="lead">${escapeHtml(p.description)}</p>
    <div class="code-wrap" style="max-width:460px;"><pre><code>${installCmd}</code></pre></div>
    <p style="font-size:14px;color:var(--ink-secondary);"><strong>Coim dependencies:</strong> ${depsHtml}</p>
    <div class="btn-row">
      <a class="btn btn-primary" href="${ghPkgUrl}" target="_blank" rel="noopener">View Source on GitHub</a>
      ${pubBadgeNote}
    </div>
    ${!releaseStatus.publishedToPubDev ? `<div class="callout callout-info" style="margin-top:18px;">Full multi-page HTML docs for <code>${escapeHtml(p.name)}</code> will be hosted at <code>${pubDocBase}</code> once published to <code>pub.dev</code>. The complete exported symbol catalog below is extracted directly from local <code>dart doc</code> output (${p.libraryCount} libraries, ${p.symbolCount} total symbols).</div>` : ''}

    ${libsHtml ? `<h2 style="margin-top:32px;">Libraries (${(p.libraries || []).length})</h2><div class="grid-2">${libsHtml}</div>` : ''}

    <h2 style="margin-top:36px;">Exported Symbols (${(p.types || []).length} top-level)</h2>
    <input id="api-filter" class="search-input" type="search" placeholder="Filter classes, enums, functions, members..." style="max-width:420px;">
    <div class="table-wrap">
      <table>
        <thead><tr><th style="width:96px;">Kind</th><th style="width:260px;">Symbol</th><th>Summary &amp; Members</th></tr></thead>
        <tbody>${typeRows}</tbody>
      </table>
    </div>
  </div>
</section>`;

  writeFile(`api/${p.name}/index.html`, renderPage({
    title: `${p.name} API`,
    description: p.description,
    activeNav: 'api',
    canonicalPath: `/api/${p.name}/index.html`,
    body: pkgApiBody,
  }));
}

// 6. Downloads (/downloads/)
const artifactRows = releaseStatus.artifacts.length
  ? releaseStatus.artifacts.map((a) => `
      <tr>
        <td><strong>${escapeHtml(a.platform)}</strong></td>
        <td><a href="${escapeHtml(a.url)}">${escapeHtml(a.file)}</a></td>
        <td><span class="badge ${a.signed ? 'badge-accent' : 'badge-warn'}">${escapeHtml(a.buildLabel)}</span></td>
        <td style="font-family:var(--font-mono);font-size:11.5px;word-break:break-all;">${escapeHtml(a.sha256)}</td>
      </tr>`).join('')
  : `<tr><td colspan="4" style="color:var(--ink-muted);">Native release artifacts are attached to the official GitHub Release: <a href="${REPO_URL}/releases" target="_blank" rel="noopener">${REPO_URL}/releases</a>.</td></tr>`;

const downloadsBody = `
<section class="section">
  <div class="container">
    <p class="eyebrow">Downloads · Coim Studio Reference App</p>
    <h1>Native Demo Applications</h1>
    <p class="lead">Test Coim's 7 reference modes (BPMN Viewer, BPMN Editor, ERD Viewer, ERD Editor, Collaborative BPMN, Collaborative ERD, Live Read-Only Monitor) natively on your platform.</p>

    <div class="callout">
      <strong>Signing &amp; build transparency:</strong> Developer/CI builds are explicitly labeled below. Unsigned macOS/Windows builds may show OS Gatekeeper or SmartScreen warnings, and unsigned iOS builds are simulator/developer builds only — they cannot be installed directly on ordinary physical iPhones without Apple signing.
    </div>

    <div class="table-wrap">
      <table>
        <thead><tr><th>Platform</th><th>Artifact</th><th>Build Type</th><th>SHA-256 Checksum</th></tr></thead>
        <tbody>${artifactRows}</tbody>
      </table>
    </div>

    <div class="btn-row">
      <a class="btn btn-primary" href="${REPO_URL}/releases" target="_blank" rel="noopener">View GitHub Releases</a>
      <a class="btn btn-secondary" href="/docs/installation/">Install SDK via pub.dev</a>
    </div>

    <h2 style="margin-top:36px;">Build from Source</h2>
    <div class="code-wrap"><pre><code>git clone ${REPO_URL}.git
cd coim-diagramming
flutter pub get
cd example
flutter run</code></pre></div>
  </div>
</section>`;

writeFile('downloads/index.html', renderPage({
  title: 'Downloads',
  description: 'Download Coim Studio native reference builds and inspect SHA-256 checksums and signing status.',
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

console.log(`Built website -> ${DIST} (screenshots=${shotCount}, svgs=${svgCount}, apiPages=${apiPackages.length}, docs=${DOC_PAGES.length}, gallery=${GALLERY_SHOWCASES.length})`);
