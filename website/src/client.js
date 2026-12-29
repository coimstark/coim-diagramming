(function () {
  const root = document.documentElement;
  const saved = localStorage.getItem('coim-theme');
  if (saved === 'dark' || (!saved && window.matchMedia('(prefers-color-scheme: dark)').matches)) {
    root.setAttribute('data-theme', 'dark');
  }

  function updateThemeButton() {
    const btn = document.getElementById('theme-toggle');
    if (!btn) return;
    const isDark = root.getAttribute('data-theme') === 'dark';
    btn.textContent = isDark ? 'Light' : 'Dark';
    btn.setAttribute('aria-label', isDark ? 'Switch to light theme' : 'Switch to dark theme');
  }

  function syncThemeSvgs() {
    const isDark = root.getAttribute('data-theme') === 'dark';
    document.querySelectorAll('img[data-light-src][data-dark-src]').forEach(function (img) {
      const explicit = img.getAttribute('data-override-theme');
      const useDark = explicit ? explicit === 'dark' : isDark;
      img.src = useDark ? img.getAttribute('data-dark-src') : img.getAttribute('data-light-src');
    });
  }

  document.addEventListener('DOMContentLoaded', function () {
    updateThemeButton();
    syncThemeSvgs();

    const themeBtn = document.getElementById('theme-toggle');
    if (themeBtn) {
      themeBtn.addEventListener('click', function () {
        const next = root.getAttribute('data-theme') === 'dark' ? 'light' : 'dark';
        root.setAttribute('data-theme', next);
        localStorage.setItem('coim-theme', next);
        updateThemeButton();
        syncThemeSvgs();
      });
    }

    const menuBtn = document.getElementById('menu-toggle');
    const nav = document.getElementById('site-nav');
    if (menuBtn && nav) {
      menuBtn.addEventListener('click', function () {
        const open = nav.classList.toggle('open');
        menuBtn.setAttribute('aria-expanded', open ? 'true' : 'false');
      });
    }

    // Collapse docs sidebar drawer on narrow viewports so article heading starts above the fold
    const docsDrawer = document.querySelector('.docs-drawer');
    if (docsDrawer && window.innerWidth <= 900) {
      docsDrawer.removeAttribute('open');
    }

    // Copy buttons on code blocks
    document.querySelectorAll('.code-wrap').forEach(function (wrap) {
      const pre = wrap.querySelector('pre');
      if (!pre || wrap.querySelector('.copy-btn')) return;
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.className = 'copy-btn';
      btn.textContent = 'Copy';
      btn.addEventListener('click', function () {
        navigator.clipboard.writeText(pre.innerText).then(function () {
          btn.textContent = 'Copied';
          setTimeout(function () { btn.textContent = 'Copy'; }, 1400);
        });
      });
      wrap.appendChild(btn);
    });

    // Docs sidebar filter + search index
    const searchInput = document.getElementById('docs-search');
    if (searchInput) {
      const resultsBox = document.getElementById('docs-search-results');
      let searchIndex = null;
      fetch('/search-index.json').then(function (r) { return r.json(); }).then(function (data) { searchIndex = data; }).catch(function () {});
      searchInput.addEventListener('input', function () {
        const q = searchInput.value.trim().toLowerCase();
        document.querySelectorAll('.docs-nav a').forEach(function (a) {
          const match = !q || a.textContent.toLowerCase().includes(q);
          a.style.display = match ? 'block' : 'none';
        });
        if (!resultsBox) return;
        if (!q || !searchIndex) { resultsBox.innerHTML = ''; resultsBox.style.display = 'none'; return; }
        const hits = searchIndex.filter(function (entry) {
          return (entry.title + ' ' + entry.summary + ' ' + entry.body).toLowerCase().includes(q);
        }).slice(0, 8);
        resultsBox.style.display = 'block';
        resultsBox.innerHTML = hits.length
          ? hits.map(function (h) {
              return '<a href="' + h.url + '" style="display:block;padding:6px 8px;border-bottom:1px solid var(--border);font-size:13px;"><strong>' + h.title + '</strong><br><span style="color:var(--ink-muted);font-size:12px;">' + h.summary + '</span></a>';
            }).join('')
          : '<div style="padding:8px;font-size:12px;color:var(--ink-muted);">No matching docs.</div>';
      });
    }

    // Gallery SVG preview switcher + theme toggle
    document.querySelectorAll('[data-svg-tabs]').forEach(function (group) {
      const targetImg = document.getElementById(group.getAttribute('data-svg-target'));
      const caption = document.getElementById(group.getAttribute('data-svg-caption'));
      if (!targetImg) return;
      group.querySelectorAll('button[data-light]').forEach(function (btn) {
        btn.addEventListener('click', function () {
          group.querySelectorAll('button[data-light]').forEach(function (b) { b.classList.remove('active'); });
          btn.classList.add('active');
          targetImg.setAttribute('data-light-src', btn.getAttribute('data-light'));
          targetImg.setAttribute('data-dark-src', btn.getAttribute('data-dark'));
          targetImg.alt = btn.getAttribute('data-alt') || targetImg.alt;
          if (caption) caption.textContent = btn.getAttribute('data-label') || '';
          syncThemeSvgs();
        });
      });
    });

    // Import chooser
    const chooser = document.getElementById('pkg-chooser');
    if (chooser) {
      const out = document.getElementById('chooser-result');
      const update = function () {
        const domain = chooser.querySelector('[name="domain"]').value;
        const mode = chooser.querySelector('[name="mode"]:checked').value;
        const headless = mode === 'editing';
        const pkg = headless ? 'coim_diagram_core' : 'coim_diagram_flutter';
        const libs = [domain + '_' + mode];
        // A viewer follows a session without a domain adapter.
        if (chooser.querySelector('[name="collab"]').checked) {
          libs.push(mode === 'viewer' ? 'collab' : domain + '_collab');
        }
        out.innerHTML = '<pre style="margin-top:12px;"><code>' + (headless ? 'dart' : 'flutter') + ' pub add ' + pkg +
          '\n\n' + libs.map(function (lib) { return "import 'package:" + pkg + '/' + lib + ".dart';"; }).join('\n') + '</code></pre>';
      };
      chooser.addEventListener('change', update);
      update();
    }

    // Inline tab switchers (e.g. code vs install)
    document.querySelectorAll('[data-panel-tabs]').forEach(function (wrap) {
      wrap.querySelectorAll('button[data-target]').forEach(function (btn) {
        btn.addEventListener('click', function () {
          wrap.querySelectorAll('button[data-target]').forEach(function (b) { b.classList.remove('active'); });
          btn.classList.add('active');
          const id = btn.getAttribute('data-target');
          wrap.parentElement.querySelectorAll('[data-panel]').forEach(function (p) {
            p.hidden = p.id !== id;
          });
        });
      });
    });

    // API reference filter
    const apiFilter = document.getElementById('api-filter');
    if (apiFilter) {
      apiFilter.addEventListener('input', function () {
        const q = apiFilter.value.trim().toLowerCase();
        document.querySelectorAll('[data-api-row]').forEach(function (el) {
          el.style.display = (!q || el.textContent.toLowerCase().includes(q)) ? '' : 'none';
        });
      });
    }
  });
})();
