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
        }).slice(0, 6);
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

    // Package catalog filters
    document.querySelectorAll('[data-pkg-filter]').forEach(function (bar) {
      bar.querySelectorAll('button[data-filter]').forEach(function (btn) {
        btn.addEventListener('click', function () {
          bar.querySelectorAll('button[data-filter]').forEach(function (b) { b.classList.remove('active'); });
          btn.classList.add('active');
          const f = btn.getAttribute('data-filter');
          document.querySelectorAll('[data-pkg-card]').forEach(function (card) {
            const tags = (card.getAttribute('data-tags') || '').split(' ');
            card.style.display = (f === 'all' || tags.includes(f)) ? '' : 'none';
          });
        });
      });
    });

    // Interactive package chooser
    const chooser = document.getElementById('pkg-chooser');
    if (chooser) {
      const out = document.getElementById('chooser-result');
      const update = function () {
        const domain = chooser.querySelector('[name="domain"]:checked').value;
        const mode = chooser.querySelector('[name="mode"]:checked').value;
        const collab = chooser.querySelector('[name="collab"]').checked;
        let pkgs = [];
        let note = '';
        if (domain === 'bpmn') {
          if (mode === 'viewer') {
            pkgs = ['coim_flutter_bpmnviewer'];
            note = 'Read-only native BPMN 2.0.2 viewer (+4.82 MiB AOT delta; zero editor/FEEL/simulation deps).';
          } else if (mode === 'editor') {
            pkgs = ['coim_flutter_bpmn'];
            note = 'Full BPMN 2.0.2 SDK re-exporting the viewer (+9.27 MiB AOT delta).';
          } else {
            pkgs = ['coim_bpmn_moddle', 'coim_bpmn_modeler'];
            note = 'Pure-Dart headless BPMN XML, auto-layout, lint, diff, and simulation (zero Flutter).';
          }
          if (collab) {
            pkgs.push('coim_flutter_collab');
            if (mode !== 'viewer') pkgs.push('coim_bpmn_collab');
            note += ' Added optional live collaboration packages.';
          }
        } else {
          if (mode === 'viewer') {
            pkgs = ['coim_flutter_erdviewer'];
            note = 'Read-only Crow\'s Foot ERD viewer (+3.88 MiB AOT delta; zero editor or BPMN deps).';
          } else if (mode === 'editor') {
            pkgs = ['coim_flutter_erd'];
            note = 'Full ERD SDK re-exporting the viewer (+5.66 MiB AOT delta; zero BPMN deps).';
          } else {
            pkgs = ['coim_erd_core', 'coim_erd_modeler'];
            note = 'Pure-Dart SQL DDL parser/exporter (PostgreSQL, MySQL, SQLite, SQL Server) & modeler.';
          }
          if (collab) {
            pkgs.push('coim_flutter_collab');
            if (mode !== 'viewer') pkgs.push('coim_erd_collab');
            note += ' Added optional live collaboration packages.';
          }
        }
        const tool = mode === 'headless' ? 'dart' : 'flutter';
        out.innerHTML = '<div style="margin-top:12px;"><strong>Recommended:</strong> ' +
          pkgs.map(function (p) { return '<code>' + p + '</code>'; }).join(' + ') +
          '<p style="margin:6px 0 8px;font-size:13.5px;color:var(--ink-secondary);">' + note + '</p>' +
          '<pre style="padding:10px 14px;font-size:12.5px;">' + tool + ' pub add ' + pkgs.join(' ') + '</pre></div>';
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
