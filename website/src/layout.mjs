import { REPO_URL, SITE_URL, VERSION } from './packages_data.mjs';

export function escapeHtml(str) {
  return String(str)
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');
}

export function renderPage({ title, description, activeNav, body, canonicalPath = '/' }) {
  const nav = [
    { id: 'docs', href: '/docs/', label: 'Docs' },
    { id: 'gallery', href: '/gallery/', label: 'Gallery' },
    { id: 'packages', href: '/packages/', label: 'Packages' },
    { id: 'api', href: '/api/', label: 'API' },
    { id: 'downloads', href: '/downloads/', label: 'Downloads' },
  ];

  const navHtml = nav
    .map((item) => `<a href="${item.href}"${activeNav === item.id ? ' class="active"' : ''}>${item.label}</a>`)
    .join('\n      ');

  return `<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>${escapeHtml(title)} — Coim Diagramming</title>
  <meta name="description" content="${escapeHtml(description)}">
  <link rel="canonical" href="${SITE_URL}${canonicalPath}">
  <meta property="og:title" content="${escapeHtml(title)} — Coim Diagramming">
  <meta property="og:description" content="${escapeHtml(description)}">
  <meta property="og:type" content="website">
  <meta property="og:url" content="${SITE_URL}${canonicalPath}">
  <link rel="stylesheet" href="/assets/styles.css">
  <script defer src="/assets/client.js"></script>
</head>
<body>
  <a class="skip-link" href="#main">Skip to content</a>
  <header class="site-header">
    <div class="header-inner">
      <a class="brand" href="/">
        <span class="brand-mark" aria-hidden="true">C</span>
        <span>Coim</span>
        <span class="brand-sub">Diagramming</span>
      </a>
      <nav id="site-nav" class="nav-links" aria-label="Primary">
        ${navHtml}
      </nav>
      <div class="header-actions">
        <a class="icon-btn" href="${REPO_URL}" target="_blank" rel="noopener">GitHub</a>
        <button id="theme-toggle" class="icon-btn" type="button" aria-label="Switch theme">Dark</button>
        <button id="menu-toggle" class="icon-btn menu-toggle" type="button" aria-expanded="false" aria-controls="site-nav" aria-label="Toggle navigation">Menu</button>
      </div>
    </div>
  </header>
  <main id="main">
    ${body}
  </main>
  <footer class="site-footer">
    <div class="container footer-grid">
      <div>
        <strong>Coim Diagramming</strong> · 8 domains · 49 packages · Native Dart &amp; Flutter (zero WebView, zero JS runtime)
        <div style="margin-top:4px;">Original Coim code licensed under MIT. Upstream notices in <a href="${REPO_URL}/blob/main/THIRD_PARTY_NOTICES.md" target="_blank" rel="noopener">THIRD_PARTY_NOTICES.md</a>.</div>
      </div>
      <div class="footer-links">
        <a href="/docs/">Docs</a>
        <a href="/gallery/">Gallery</a>
        <a href="/packages/">Packages</a>
        <a href="/api/">API</a>
        <a href="/downloads/">Downloads</a>
        <a href="https://pub.dev/publishers/coim.uk/packages" target="_blank" rel="noopener">pub.dev</a>
        <a href="${REPO_URL}" target="_blank" rel="noopener">GitHub</a>
      </div>
    </div>
  </footer>
</body>
</html>
`;
}
