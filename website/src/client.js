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

    // Package catalog filters (hide empty domain sections too)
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
          document.querySelectorAll('[data-domain-section]').forEach(function (sec) {
            const visible = Array.from(sec.querySelectorAll('[data-pkg-card]')).some(function (c) { return c.style.display !== 'none'; });
            sec.style.display = visible ? '' : 'none';
          });
        });
      });
    });

    // Interactive 8-domain package chooser (reads honest availability map injected on page)
    const chooser = document.getElementById('pkg-chooser');
    if (chooser) {
      const out = document.getElementById('chooser-result');
      const statusMap = window.COIM_PKG_STATUS || {};
      const specs = {
        bpmn: { viewer: ['coim_flutter_bpmnviewer'], editor: ['coim_flutter_bpmn'], headless: ['coim_bpmn_moddle', 'coim_bpmn_modeler'], collab: ['coim_bpmn_collab'], vNote: 'Read-only native BPMN 2.0.2 viewer (+4.82 MiB AOT delta; zero editor/FEEL/simulation deps).', eNote: 'Full BPMN 2.0.2 SDK re-exporting its viewer (+9.27 MiB AOT delta).', hNote: 'Pure-Dart BPMN XML, auto-layout, lint, diff, and token simulation.' },
        erd: { viewer: ['coim_flutter_erdviewer'], editor: ['coim_flutter_erd'], headless: ['coim_erd_core', 'coim_erd_modeler'], collab: ['coim_erd_collab'], vNote: "Read-only Crow's Foot ERD viewer (+3.88 MiB AOT delta; zero BPMN deps).", eNote: 'Full ERD SDK re-exporting its viewer (+5.66 MiB AOT delta; zero BPMN deps).', hNote: 'Pure-Dart PostgreSQL/MySQL/SQLite/SQL Server SQL DDL parser, exporter & modeler.' },
        dmn: { viewer: ['coim_flutter_dmnviewer'], editor: ['coim_flutter_dmn'], headless: ['coim_dmn_core', 'coim_dmn_modeler'], collab: ['coim_dmn_collab'], vNote: 'Read-only DMN 1.3 DRD viewer with zero editor/FEEL deps.', eNote: 'Full DMN 1.3 SDK with decision table editor, BKM logic, and live FEEL evaluation.', hNote: 'Pure-Dart DMN 1.3 XML/JSON codecs, modeling, and FEEL evaluator.' },
        cmmn: { viewer: ['coim_flutter_cmmnviewer'], editor: ['coim_flutter_cmmn'], headless: ['coim_cmmn_core', 'coim_cmmn_modeler'], collab: ['coim_cmmn_collab'], vNote: 'Read-only CMMN 1.1 viewer with nested stages and lifecycle overlays.', eNote: 'Full CMMN 1.1 SDK with stage nesting UX, sentry diamonds, and case roles.', hNote: 'Pure-Dart CMMN 1.1 XML/JSON codecs, modeling, and validator.' },
        uml: { viewer: ['coim_flutter_umlviewer'], editor: ['coim_flutter_uml'], headless: ['coim_uml_core', 'coim_uml_modeler'], collab: ['coim_uml_collab'], vNote: 'Read-only UML 2.5 viewer across all 14 diagram types.', eNote: 'Full UML 2.5 SDK with shared UmlModel, sequence/timing/class/state inspectors.', hNote: 'Pure-Dart UML 2.5 model, JSON + practical XMI 2.5 codec, and modeler.' },
        flowchart: { viewer: ['coim_flutter_flowchartviewer'], editor: ['coim_flutter_flowchart'], headless: ['coim_flowchart_core', 'coim_flowchart_modeler'], collab: ['coim_flowchart_collab'], vNote: 'Read-only Flowchart viewer supporting Mermaid, JSON, and custom catalogs.', eNote: 'Full Flowchart SDK with all 15 kinds, swimlanes, groups, and Connect tool.', hNote: 'Pure-Dart Flowchart model, Mermaid/DOT codecs, and auto-layout.' },
        mindmap: { viewer: ['coim_flutter_mindmapviewer'], editor: ['coim_flutter_mindmap'], headless: ['coim_mindmap_core', 'coim_mindmap_modeler'], collab: ['coim_mindmap_collab'], vNote: 'Read-only Mind Map viewer with Markdown, OPML, and FreeMind loading.', eNote: 'Full Mind Map SDK with dual Canvas + Outline editing and Topic Inspector.', hNote: 'Pure-Dart Mind Map tree, radial/tree/orgChart layout, and codecs.' },
        workflow: { viewer: ['coim_flutter_workflowviewer'], editor: ['coim_flutter_workflow'], headless: ['coim_workflow_core', 'coim_workflow_modeler'], collab: ['coim_workflow_collab'], vNote: 'Read-only Workflow viewer with typed ports and execution overlays.', eNote: 'Full Workflow SDK with interactive typed-port connections and Variables CRUD.', hNote: 'Pure-Dart Workflow graph processor, port rules, and validator.' },
      };
      const update = function () {
        const domain = chooser.querySelector('[name="domain"]').value;
        const mode = chooser.querySelector('[name="mode"]:checked').value;
        const collab = chooser.querySelector('[name="collab"]').checked;
        const s = specs[domain];
        const pkgs = s[mode].slice();
        let note = mode === 'viewer' ? s.vNote : (mode === 'editor' ? s.eNote : s.hNote);
        if (collab) {
          pkgs.push('coim_flutter_collab');
          if (mode !== 'viewer') pkgs.push.apply(pkgs, s.collab);
          note += ' Includes optional live collaboration packages.';
        }
        const allLive = pkgs.every(function (p) { return statusMap[p] === 'live'; });
        const tool = mode === 'headless' ? 'dart' : 'flutter';
        let installBlock;
        if (allLive) {
          installBlock = '<pre style="padding:10px 14px;font-size:12.5px;">' + tool + ' pub add ' + pkgs.join(' ') + '</pre>';
        } else {
          const lines = pkgs.map(function (p) {
            if (statusMap[p] === 'live') return '  ' + p + ': ^0.1.0 # live on pub.dev';
            const tag = statusMap[p] === 'queued' ? 'queued 0.1.0' : 'workspace preview';
            return '  ' + p + ': # ' + tag + '\n    git:\n      url: https://github.com/coimstark/coim-diagramming.git\n      path: packages/' + p;
          }).join('\n');
          installBlock = '<p style="margin:4px 0 6px;font-size:12.5px;color:var(--warn-ink);">One or more selected packages are not yet published on pub.dev. Use git path dependencies from the repository:</p><pre style="padding:10px 14px;font-size:12px;">dependencies:\n' + lines + '</pre>';
        }
        out.innerHTML = '<div style="margin-top:12px;"><strong>Recommended:</strong> ' +
          pkgs.map(function (p) { return '<code>' + p + '</code>'; }).join(' + ') +
          '<p style="margin:6px 0 8px;font-size:13.5px;color:var(--ink-secondary);">' + note + '</p>' + installBlock + '</div>';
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

    // API reference filter (also hides empty domain sections on /api/)
    const apiFilter = document.getElementById('api-filter');
    if (apiFilter) {
      apiFilter.addEventListener('input', function () {
        const q = apiFilter.value.trim().toLowerCase();
        document.querySelectorAll('[data-api-row]').forEach(function (el) {
          el.style.display = (!q || el.textContent.toLowerCase().includes(q)) ? '' : 'none';
        });
        document.querySelectorAll('[data-api-section]').forEach(function (sec) {
          const visible = Array.from(sec.querySelectorAll('[data-api-row]')).some(function (r) { return r.style.display !== 'none'; });
          sec.style.display = visible ? '' : 'none';
        });
      });
    }
  });
})();
