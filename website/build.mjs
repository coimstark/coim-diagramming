import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import { DOC_GROUPS, DOC_PAGES } from './src/docs_data.mjs';
import { GALLERY_SHOWCASES } from './src/gallery_data.mjs';
import { escapeHtml, renderPage } from './src/layout.mjs';
import {
  DOMAIN_LABELS,
  DOMAIN_ORDER,
  DOMAINS,
  PACKAGES,
  RELEASE_TAG,
  REPO_URL,
  SITE_URL,
  VERSION,
} from './src/packages_data.mjs';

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

const releaseDataPath = path.join(HERE, 'src', 'release_status.json');
const releaseStatus = fs.existsSync(releaseDataPath)
  ? JSON.parse(fs.readFileSync(releaseDataPath, 'utf8'))
  : {
      publishedToPubDev: false,
      liveCount: 0,
      queuedCount: 0,
      previewCount: PACKAGES.length,
      packageCount: PACKAGES.length,
      artifacts: [],
      checksumsUrl: `${REPO_URL}/releases/tag/${RELEASE_TAG}`,
      packages: {},
    };

const pkgMetaByName = Object.fromEntries(PACKAGES.map((p) => [p.name, p]));
const liveCount = PACKAGES.filter((p) => p.availability === 'live').length;
const queuedCount = PACKAGES.filter((p) => p.availability === 'queued').length;
const previewCount = PACKAGES.filter((p) => p.availability === 'preview').length;
const publicCount = PACKAGES.filter((p) => p.role === 'public-sdk' || p.role === 'public-viewer').length;
const viewerCount = PACKAGES.filter((p) => p.role === 'public-viewer').length;
const dartCount = PACKAGES.filter((p) => p.kind === 'dart').length;

function statusBadgeHtml(pkg) {
  if (pkg.availability === 'live') {
    return `<span class="badge badge-live">pub.dev v${escapeHtml(pkg.liveVersion)}</span>`;
  }
  if (pkg.availability === 'queued') {
    return `<span class="badge badge-queued">Queued v0.1.0</span>`;
  }
  return `<span class="badge badge-preview">Workspace preview</span>`;
}

function installSnippet(pkg) {
  if (pkg.availability === 'live') {
    return `${pkg.kind === 'flutter' ? 'flutter' : 'dart'} pub add ${pkg.name}`;
  }
  const note = pkg.availability === 'queued'
    ? 'queued for pub.dev 0.1.0 (daily limit)'
    : 'workspace preview — not yet published on pub.dev';
  return `dependencies:\n  ${pkg.name}: # ${note}\n    git:\n      url: ${REPO_URL}.git\n      path: packages/${pkg.name}`;
}

function pkgStatusShort(domainId) {
  const sdk = pkgMetaByName[`coim_flutter_${domainId}`];
  const viewer = pkgMetaByName[`coim_flutter_${domainId}viewer`];
  const fmt = (p) => {
    if (!p) return 'preview';
    if (p.availability === 'live') return `v${p.liveVersion} live`;
    if (p.availability === 'queued') return 'queued 0.1.0';
    return 'workspace preview';
  };
  return `SDK: ${fmt(sdk)} · Viewer: ${fmt(viewer)}`;
}

// 1. Landing Page (/)
const domainRows = DOMAINS.map((d) => {
  const sdkName = `coim_flutter_${d.id}`;
  const viewerName = `coim_flutter_${d.id}viewer`;
  const sdk = pkgMetaByName[sdkName];
  const viewer = pkgMetaByName[viewerName];
  return `<tr>
    <td><a href="/docs/${d.docSlug}/"><strong>${escapeHtml(d.title)}</strong></a></td>
    <td><a href="/api/${sdkName}/index.html"><code>${sdkName}</code></a></td>
    <td><a href="/api/${viewerName}/index.html"><code>${viewerName}</code></a></td>
    <td>${statusBadgeHtml(sdk)} ${statusBadgeHtml(viewer)}</td>
  </tr>`;
}).join('\n');

const landingBody = `
<section class="hero">
  <div class="container hero-grid">
    <div>
      <p class="eyebrow">Coim Developer Components · 8 Domains · ${PACKAGES.length} Packages</p>
      <h1>Native Dart &amp; Flutter diagramming without a WebView.</h1>
      <p class="lead">
        Modular, offline-first SDKs and lightweight read-only viewers across BPMN 2.0.2, ERD, DMN 1.3,
        CMMN 1.1, UML 2.5 (all 14 diagram types), Flowchart, Mind Map, and Workflow — plus optional
        self-hosted live collaboration on Android, iOS, iPadOS, macOS, Windows, and Linux.
      </p>
      <div class="btn-row">
        <a class="btn btn-primary" href="/docs/installation/">Get Started</a>
        <a class="btn btn-secondary" href="/packages/">Browse ${PACKAGES.length} Packages</a>
        <a class="btn btn-secondary" href="/gallery/">Component Gallery</a>
      </div>
      <div class="meta-strip">
        <span>Zero WebView / JS runtime</span>
        <span>MIT License</span>
        <span>Dart ^3.14 · Flutter &gt;=3.50</span>
        <span>Publisher: coim.uk</span>
      </div>
      <div class="status-row" aria-label="Package publication status">
        <span class="status-pill"><span class="status-dot live"></span>${liveCount} live on pub.dev (0.1.0)</span>
        <span class="status-pill"><span class="status-dot queued"></span>${queuedCount} queued 0.1.0</span>
        <span class="status-pill"><span class="status-dot preview"></span>${previewCount} workspace preview</span>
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
    <p class="eyebrow">8 Diagramming Domains · 16 Public Flutter Packages</p>
    <h2>Full SDKs paired with lightweight viewers</h2>
    <p class="lead">Every domain ships a full modeling SDK (primary product, re-exporting its viewer) and a separate read-only viewer with zero editor dependencies. No separate public modeler package.</p>
    <div class="table-wrap">
      <table>
        <thead>
          <tr><th>Domain</th><th>Full SDK</th><th>Lightweight Viewer</th><th>pub.dev Availability</th></tr>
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
        <p class="lead">Coim SDKs never force a network client or app shell. Pass XML, SQL DDL, JSON, Mermaid, OPML, Markdown, XMI, bytes, files, or parsed models straight into controllers.</p>
        <div class="code-wrap"><pre><code>import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';

// Live backend status overlay (zero SDK networking)
final ctrl = CoimBpmnViewerController()..importXml(xmlFromApi);
ctrl.applyExecutionState({'Task_Verify': BpmnElementStatus.active});
ctrl.setBadge('Task_Verify', '2m 14s');
ctrl.focusElement('Task_Verify', zoom: 1.15);

// Read-only viewer widget
CoimBpmnViewer(controller: ctrl);</code></pre></div>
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
    <p class="eyebrow">Pay-For-What-You-Use · Measured macOS ARM64 Baseline</p>
    <h2>Verified viewer-only footprints &amp; large-model speed</h2>
    <div class="table-wrap" style="margin-bottom:20px;">
      <table>
        <thead>
          <tr><th>Consumer</th><th>Package</th><th class="num">coim_* Pkgs</th><th class="num">AOT Delta (macOS)</th></tr>
        </thead>
        <tbody>
          <tr><td>Read-only BPMN viewer</td><td><code>coim_flutter_bpmnviewer</code></td><td class="num">5</td><td class="num"><strong>+4.82 MiB</strong></td></tr>
          <tr><td>Full BPMN 2.0.2 SDK</td><td><code>coim_flutter_bpmn</code></td><td class="num">10</td><td class="num">+9.27 MiB</td></tr>
          <tr><td>Read-only ERD viewer</td><td><code>coim_flutter_erdviewer</code></td><td class="num">4</td><td class="num"><strong>+3.88 MiB</strong></td></tr>
          <tr><td>Full ERD SDK</td><td><code>coim_flutter_erd</code></td><td class="num">8</td><td class="num">+5.66 MiB</td></tr>
        </tbody>
      </table>
    </div>
    <div class="grid-3">
      <div class="card"><h3>166.54 ms</h3><p>Flutter Profile AOT import + first render for <strong>10,001 BPMN elements</strong> (5,000 nodes), down from 11.27 s baseline.</p></div>
      <div class="card"><h3>4.48 / 4.86 ms</h3><p>Pan UI thread <code>p50/p95</code> at 10,001 elements — <strong>100% of frames</strong> within the 8.33 ms 120 Hz budget.</p></div>
      <div class="card"><h3>25.29 ms</h3><p>Native AOT PostgreSQL SQL parse for <strong>1,000 tables &amp; 999 relationships</strong> (<code>0.55 ms</code> auto-layout).</p></div>
    </div>
    <p style="margin-top:16px;font-size:13.5px;color:var(--ink-muted);">Note: Hardware frame timings and AOT deltas are measured on macOS ARM64 Metal Impeller and are not extrapolated to smartphone SoCs or unmeasured newer domains. See <a href="/docs/performance/">full methodology</a>.</p>
  </div>
</section>
`;

writeFile('index.html', renderPage({
  title: 'Native Dart & Flutter Diagramming',
  description: 'Coim native Dart and Flutter diagramming ecosystem: 8 domains (BPMN, ERD, DMN, CMMN, UML 2.5, Flowchart, Mind Map, Workflow), 49 packages, and optional live collaboration.',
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
  description: 'Developer documentation for all 8 Coim native Dart and Flutter diagramming domains.',
  activeNav: 'docs',
  canonicalPath: '/docs/',
  body: `<div class="docs-shell">${renderSidebar('installation')}<article class="docs-article"><p class="eyebrow">Documentation · 8 Domains · ${PACKAGES.length} Packages</p><h1>Coim Developer Docs</h1><p class="lead">Everything you need to embed lightweight viewers, full SDKs across all 8 domains, headless pure-Dart engines, and optional self-hosted collaboration.</p><div class="grid-2">${DOMAINS.map((d) => `<a class="card" href="/docs/${d.docSlug}/" style="color:inherit;text-decoration:none;"><h3>${escapeHtml(d.title)}</h3><p>${escapeHtml(d.summary)}</p><p style="font-size:12px;color:var(--ink-muted);margin:8px 0 0;">${escapeHtml(pkgStatusShort(d.id))}</p></a>`).join('')}</div>${DOC_PAGES[0].html}</article></div>`,
}));

writeFile('search-index.json', JSON.stringify(DOC_PAGES.map((p) => ({
  title: p.title,
  summary: p.summary,
  url: `/docs/${p.slug}/`,
  body: p.html.replace(/<[^>]+>/g, ' ').replace(/\s+/g, ' ').trim(),
}))));

// 3. Gallery (/gallery/)
const galleryCards = GALLERY_SHOWCASES.map((item, i) => {
  const pkg = pkgMetaByName[item.pkg];
  const install = pkg ? installSnippet(pkg) : `# See ${REPO_URL}`;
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
          ${pkg ? statusBadgeHtml(pkg) : ''}
        </div>
      </div>
      <p style="font-size:14px;color:var(--ink-secondary);margin:0 0 12px;">${escapeHtml(item.summary)}</p>
      <div class="tabs" data-panel-tabs>
        <button class="tab-btn active" type="button" data-target="code-${i}">Code</button>
        <button class="tab-btn" type="button" data-target="inst-${i}">Install</button>
        <a class="tab-btn" href="/api/${item.pkg}/index.html">API</a>
      </div>
      <div id="code-${i}" data-panel class="code-wrap"><pre><code>${escapeHtml(item.code)}</code></pre></div>
      <div id="inst-${i}" data-panel class="code-wrap" hidden><pre><code>${escapeHtml(install)}</code></pre></div>
    </div>
  </section>`;
}).join('\n');

const galleryBody = `
<section class="section">
  <div class="container">
    <p class="eyebrow">Component Gallery · All 8 Domains</p>
    <h1>Native editor captures &amp; vector SVG exports</h1>
    <p class="lead">Real screenshots captured from Coim Studio running natively on macOS, iPadOS Simulator, and iOS Simulator across all 8 domains — plus light/dark SVGs exported by each pure-Dart SVG exporter. Coim Flutter SDKs run natively (not in the browser); <a href="/downloads/">see Coim Studio builds</a>.</p>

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

// 4. Packages Catalog (/packages/)
const pkgStatusMap = Object.fromEntries(PACKAGES.map((p) => [p.name, p.availability]));

const domainSectionsHtml = DOMAIN_ORDER.map((domainKey) => {
  const pkgs = PACKAGES.filter((p) => p.domain === domainKey);
  if (!pkgs.length) return '';
  const cards = pkgs.map((p) => {
    const ghUrl = `${REPO_URL}/tree/main/packages/${p.name}`;
    const tierBadge = p.role === 'public-sdk' || p.role === 'public-viewer' ? 'badge badge-accent' : 'badge';
    const pubLink = p.liveVersion
      ? `<a href="https://pub.dev/packages/${p.name}" target="_blank" rel="noopener">pub.dev</a>`
      : '';
    return `
    <div class="card" data-pkg-card data-tags="${p.tags.join(' ')}">
      <div style="display:flex;justify-content:space-between;align-items:center;gap:8px;flex-wrap:wrap;margin-bottom:8px;">
        <code style="font-size:13px;font-weight:700;background:none;border:none;padding:0;">${p.name}</code>
        <span class="${tierBadge}">Tier ${p.tier} · ${p.kind === 'flutter' ? 'Flutter' : 'Pure Dart'}</span>
      </div>
      <div style="margin-bottom:8px;">${statusBadgeHtml(p)}${p.workspaceVersion !== p.liveVersion && p.liveVersion ? ` <span class="badge">ws v${escapeHtml(p.workspaceVersion)}</span>` : ''}</div>
      <p>${escapeHtml(p.desc)}</p>
      ${p.footprint ? `<p style="font-family:var(--font-mono);font-size:12px;color:var(--accent);">Footprint: ${escapeHtml(p.footprint)}</p>` : ''}
      <div style="display:flex;gap:14px;flex-wrap:wrap;font-size:13px;margin-top:10px;">
        <a href="/api/${p.name}/index.html">API Docs</a>
        <a href="${ghUrl}" target="_blank" rel="noopener">Source</a>
        ${pubLink}
      </div>
    </div>`;
  }).join('\n');
  return `<section data-domain-section="${domainKey}">
    <h2 class="domain-heading">${escapeHtml(DOMAIN_LABELS[domainKey] || domainKey)} <span class="badge">${pkgs.length}</span></h2>
    <div class="grid-3">${cards}</div>
  </section>`;
}).join('\n');

const countByTag = (tag) => PACKAGES.filter((p) => p.tags.includes(tag)).length;

const packagesBody = `
<section class="section">
  <div class="container">
    <p class="eyebrow">Package Catalog · ${PACKAGES.length} Packages · 4 Acyclic Tiers</p>
    <h1>Pick only the packages your app needs</h1>
    <p class="lead">Every Coim package enforces strict acyclic dependencies across 8 independent domains, lightweight read-only viewers, full SDKs, headless engines, and optional collaboration.</p>

    <div class="status-row" style="margin-bottom:20px;">
      <span class="status-pill"><span class="status-dot live"></span>${liveCount} live on pub.dev (0.1.0)</span>
      <span class="status-pill"><span class="status-dot queued"></span>${queuedCount} queued 0.1.0 (daily creation limit)</span>
      <span class="status-pill"><span class="status-dot preview"></span>${previewCount} workspace preview (not yet published)</span>
    </div>

    <div id="pkg-chooser" class="chooser-box">
      <h3 style="margin-top:0;">Interactive 8-Domain Package Chooser</h3>
      <div style="display:flex;flex-wrap:wrap;gap:20px;font-size:14px;align-items:center;">
        <label><strong>Domain:</strong>
          <select name="domain" style="margin-left:6px;padding:6px 10px;border:1px solid var(--border);border-radius:var(--radius-sm);background:var(--surface);color:var(--ink);">
            ${DOMAINS.map((d) => `<option value="${d.id}">${escapeHtml(d.title)}</option>`).join('')}
          </select>
        </label>
        <div><strong>Mode:</strong>
          <label style="margin-left:8px;"><input type="radio" name="mode" value="viewer" checked> Viewer-only</label>
          <label style="margin-left:8px;"><input type="radio" name="mode" value="editor"> Full SDK</label>
          <label style="margin-left:8px;"><input type="radio" name="mode" value="headless"> Headless Pure Dart</label>
        </div>
        <label><input type="checkbox" name="collab"> Add live collaboration</label>
      </div>
      <div id="chooser-result"></div>
    </div>
    <script>window.COIM_PKG_STATUS = ${JSON.stringify(pkgStatusMap)};</script>

    <div class="filter-bar" data-pkg-filter>
      <button class="tab-btn active" type="button" data-filter="all">All (${PACKAGES.length})</button>
      <button class="tab-btn" type="button" data-filter="public">Public SDKs (${publicCount})</button>
      <button class="tab-btn" type="button" data-filter="viewer">Viewers (${viewerCount})</button>
      <button class="tab-btn" type="button" data-filter="live">pub.dev Live (${liveCount})</button>
      <button class="tab-btn" type="button" data-filter="queued">Queued 0.1.0 (${queuedCount})</button>
      <button class="tab-btn" type="button" data-filter="preview">Workspace Preview (${previewCount})</button>
      ${DOMAINS.map((d) => `<button class="tab-btn" type="button" data-filter="${d.id}">${escapeHtml(d.short)} (${countByTag(d.id)})</button>`).join('\n      ')}
      <button class="tab-btn" type="button" data-filter="collab">Collaboration (${countByTag('collab')})</button>
      <button class="tab-btn" type="button" data-filter="foundation">Foundation (${countByTag('foundation')})</button>
      <button class="tab-btn" type="button" data-filter="dart">Pure Dart (${dartCount})</button>
    </div>

    ${domainSectionsHtml}
  </div>
</section>`;

writeFile('packages/index.html', renderPage({
  title: 'Packages Catalog',
  description: `All ${PACKAGES.length} Coim diagramming packages across 8 domains and 4 acyclic tiers with honest pub.dev availability status.`,
  activeNav: 'packages',
  canonicalPath: '/packages/',
  body: packagesBody,
}));

// 5. API Reference Index (/api/) & Lean Per-Package Pages (/api/<pkg>/index.html)
const apiPackages = apiCatalog.packages.length
  ? apiCatalog.packages
  : PACKAGES.map((p) => ({
      name: p.name, version: p.workspaceVersion, tier: p.tier, kind: p.kind, description: p.desc,
      libraryCount: '-', symbolCount: '-', libraries: [], types: [],
    }));

const apiByName = Object.fromEntries(apiPackages.map((p) => [p.name, p]));

const apiSectionsHtml = DOMAIN_ORDER.map((domainKey) => {
  const domainPkgs = PACKAGES.filter((p) => p.domain === domainKey)
    .sort((a, b) => a.tier - b.tier || a.name.localeCompare(b.name));
  if (!domainPkgs.length) return '';
  const rows = domainPkgs.map((meta) => {
    const p = apiByName[meta.name] || {
      name: meta.name,
      version: meta.workspaceVersion,
      tier: meta.tier,
      kind: meta.kind,
      libraryCount: '-',
      symbolCount: '-',
      description: meta.desc,
    };
    return `
    <tr data-api-row>
      <td><a href="/api/${p.name}/index.html"><code>${p.name}</code></a></td>
      <td>${statusBadgeHtml(meta)}</td>
      <td>v${escapeHtml(p.version)}</td>
      <td>Tier ${meta.tier}</td>
      <td>${meta.kind === 'flutter' ? 'Flutter' : 'Pure Dart'}</td>
      <td class="num">${p.libraryCount}</td>
      <td class="num">${p.symbolCount ?? '-'}</td>
      <td>${escapeHtml(p.description)}</td>
    </tr>`;
  }).join('\n');
  return `<section data-api-section="${domainKey}">
    <h2 class="domain-heading">${escapeHtml(DOMAIN_LABELS[domainKey] || domainKey)} <span class="badge">${domainPkgs.length}</span></h2>
    <div class="table-wrap">
      <table>
        <thead><tr><th>Package</th><th>Availability</th><th>Workspace</th><th>Tier</th><th>Kind</th><th class="num">Libs</th><th class="num">Symbols</th><th>Description</th></tr></thead>
        <tbody>${rows}</tbody>
      </table>
    </div>
  </section>`;
}).join('\n');

const apiBody = `
<section class="section">
  <div class="container">
    <p class="eyebrow">Public API Reference · Extracted from dart doc</p>
    <h1>API Documentation (${apiPackages.length} Packages)</h1>
    <p class="lead">Compact, searchable API catalog extracted directly from local <code>dart doc</code> output across all 8 domains and 4 acyclic tiers. ${liveCount} packages currently link directly to canonical <code>pub.dev</code> dartdoc; the remaining ${queuedCount + previewCount} are documented from workspace source.</p>
    <input id="api-filter" class="search-input" type="search" placeholder="Filter packages (e.g. dmn, cmmn, uml, flowchart, mindmap, workflow, collab)..." style="max-width:520px;">
    ${apiSectionsHtml}
  </div>
</section>`;

writeFile('api/index.html', renderPage({
  title: 'API Reference',
  description: `Compact dart doc API reference catalog for all ${apiPackages.length} Coim diagramming packages across 8 domains.`,
  activeNav: 'api',
  canonicalPath: '/api/',
  body: apiBody,
}));

for (const p of apiPackages) {
  const meta = pkgMetaByName[p.name] || {
    name: p.name,
    deps: [],
    kind: p.kind,
    availability: 'preview',
    liveVersion: null,
    workspaceVersion: p.version,
    domain: 'foundation',
  };
  const isLive = meta.availability === 'live' && Boolean(meta.liveVersion);
  const installCmd = installSnippet(meta);
  const pubDocBase = isLive ? `https://pub.dev/documentation/${p.name}/${meta.liveVersion}/` : null;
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
    const symCell = pubDocBase
      ? `<a href="${escapeHtml(`${pubDocBase}${t.href}`)}" target="_blank" rel="noopener"><code>${escapeHtml(t.name)}</code></a>`
      : `<code>${escapeHtml(t.name)}</code>`;
    return `<tr data-api-row>
      <td><span class="badge">${kindLabel}</span></td>
      <td>${symCell}<div style="font-size:12px;color:var(--ink-muted);margin-top:2px;"><code>${escapeHtml(t.lib)}</code></div></td>
      <td><div>${escapeHtml(t.desc || '')}</div>${memberHtml}</td>
    </tr>`;
  }).join('\n');

  const pubCta = pubDocBase
    ? `<a class="btn btn-secondary" href="${pubDocBase}" target="_blank" rel="noopener">Full dartdoc on pub.dev &rarr;</a>`
    : `<span class="btn btn-secondary" style="cursor:default;opacity:0.75;">${meta.availability === 'queued' ? 'Queued on pub.dev (0.1.0)' : 'Workspace preview (unpublished)'}</span>`;

  const statusNote = isLive
    ? (meta.workspaceVersion !== meta.liveVersion
      ? `<div class="callout callout-info" style="margin-top:18px;">Version <code>${escapeHtml(meta.liveVersion)}</code> is live on <code>pub.dev</code>; this workspace contains unreleased maturity updates at <code>${escapeHtml(meta.workspaceVersion)}</code>.</div>`
      : '')
    : `<div class="callout callout-info" style="margin-top:18px;">This package is <strong>${meta.availability === 'queued' ? 'queued for 0.1.0 publication on pub.dev' : 'a workspace preview not yet published on pub.dev'}</strong>. Symbol documentation below is extracted directly from workspace source via <code>dart doc</code> (${p.libraryCount} libraries, ${p.symbolCount} symbols).</div>`;

  const pkgApiBody = `
<section class="section">
  <div class="container">
    <p class="eyebrow"><a href="/api/">&larr; API Reference</a> · ${escapeHtml(DOMAIN_LABELS[meta.domain] || meta.domain)} · Tier ${p.tier} · ${p.kind === 'flutter' ? 'Flutter' : 'Pure Dart'}</p>
    <h1><code>${escapeHtml(p.name)}</code> <span class="badge badge-accent">ws v${escapeHtml(p.version)}</span> ${statusBadgeHtml(meta)}</h1>
    <p class="lead">${escapeHtml(p.description)}</p>
    <div class="code-wrap"><pre><code>${escapeHtml(installCmd)}</code></pre></div>
    <p style="font-size:14px;color:var(--ink-secondary);"><strong>Coim dependencies:</strong> ${depsHtml}</p>
    <div class="btn-row">
      <a class="btn btn-primary" href="${ghPkgUrl}" target="_blank" rel="noopener">View Source on GitHub</a>
      ${pubCta}
    </div>
    ${statusNote}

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
    <p class="lead">Run Coim Studio locally across all 8 diagramming domains (Viewer + Editor modes for BPMN, ERD, DMN, CMMN, UML 2.5, Flowchart, Mind Map, and Workflow, plus live WebSocket collaboration and external execution monitoring).</p>

    <div class="callout callout-info">
      <strong>Release artifact scope:</strong> The attached <code>${RELEASE_TAG}</code> binaries below are from the initial <strong>BPMN + ERD + Collaboration</strong> release. To run all <strong>8 domains</strong> (19 Studio modes including DMN, CMMN, UML 14 types, Flowchart, Mind Map, and Workflow), build <code>main</code> from source using the commands below.
    </div>

    <div class="callout" style="margin-top:12px;">
      <strong>Signing &amp; build transparency:</strong> Developer/CI builds are explicitly labeled below. Unsigned macOS/Windows builds may show OS Gatekeeper or SmartScreen warnings, and unsigned iOS builds are simulator/developer builds only — they cannot be installed directly on ordinary physical iPhones without Apple signing.
    </div>

    <div class="table-wrap">
      <table>
        <thead><tr><th>Platform</th><th>Artifact (<code>${RELEASE_TAG}</code>)</th><th>Build Type</th><th>SHA-256 Checksum</th></tr></thead>
        <tbody>${artifactRows}</tbody>
      </table>
    </div>

    <div class="btn-row">
      <a class="btn btn-primary" href="${REPO_URL}/releases" target="_blank" rel="noopener">View GitHub Releases</a>
      <a class="btn btn-secondary" href="/docs/installation/">Installation Guide</a>
    </div>

    <h2 style="margin-top:36px;">Build All 8 Domains from Source (<code>main</code>)</h2>
    <div class="code-wrap"><pre><code>git clone ${REPO_URL}.git
cd coim-diagramming
flutter pub get
cd example
flutter run</code></pre></div>
  </div>
</section>`;

writeFile('downloads/index.html', renderPage({
  title: 'Downloads',
  description: 'Run Coim Studio across all 8 diagramming domains from source or download signed/unsigned v0.1.0 reference binaries.',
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

console.log(`Built website -> ${DIST} (screenshots=${shotCount}, svgs=${svgCount}, apiPages=${apiPackages.length}, docs=${DOC_PAGES.length}, gallery=${GALLERY_SHOWCASES.length}, live=${liveCount}, queued=${queuedCount}, preview=${previewCount})`);
