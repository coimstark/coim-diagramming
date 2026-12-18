#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';

const ROOT_DIR = path.resolve(import.meta.dirname, '../..');
const UPSTREAM_CLONE_DIR = path.join(ROOT_DIR, '.upstream');
const UPSTREAM_META_DIR = path.join(ROOT_DIR, 'upstream');
const AUDIT_DIR = path.join(UPSTREAM_META_DIR, 'audit');
const MANIFEST_PATH = path.join(UPSTREAM_META_DIR, 'manifest.json');

function ensureDir(dir) {
  fs.mkdirSync(dir, { recursive: true });
}

function readJson(filePath) {
  return JSON.parse(fs.readFileSync(filePath, 'utf8'));
}

function writeJson(filePath, data) {
  fs.writeFileSync(filePath, JSON.stringify(data, null, 2) + '\n');
}

function walkFiles(dir, predicate = () => true) {
  const results = [];
  if (!fs.existsSync(dir)) return results;
  const stack = [dir];
  while (stack.length > 0) {
    const current = stack.pop();
    const entries = fs.readdirSync(current, { withFileTypes: true });
    for (const entry of entries) {
      if (entry.name === '.git' || entry.name === 'node_modules') continue;
      const fullPath = path.join(current, entry.name);
      if (entry.isDirectory()) {
        stack.push(fullPath);
      } else if (entry.isFile() && predicate(fullPath)) {
        results.push(fullPath);
      }
    }
  }
  return results.sort();
}

function countFilesInSubdir(repoDir, subdir) {
  const target = path.join(repoDir, subdir);
  if (!fs.existsSync(target)) return 0;
  return walkFiles(target).length;
}

function hasBrowserDependency(source) {
  const patterns = [
    /from\s+['"]tiny-svg['"]/,
    /from\s+['"]min-dom['"]/,
    /from\s+['"]min-dash['"]/, // min-dash itself is pure JS, don't flag it alone
  ];
  const domPatterns = [
    /['"]tiny-svg['"]/,
    /['"]min-dom['"]/,
    /\bdocument\.(createElement|createElementNS|querySelector|getElementById|body|addEventListener)/,
    /\bwindow\.(addEventListener|getComputedStyle|innerWidth|innerHeight|devicePixelRatio)/,
    /\bSVGElement\b|\bHTMLElement\b|\bDOMParser\b|\bXMLSerializer\b/,
    /createSVGElement|svgCreate|svgAttr|svgAppend|domQuery|domClasses|domEvent/,
  ];
  void patterns;
  return domPatterns.some((re) => re.test(source));
}

function extractDiModuleMetadata(indexSource) {
  const initMatch = indexSource.match(/__init__\s*:\s*\[([^\]]*)\]/s);
  const dependsMatch = indexSource.match(/__depends__\s*:\s*\[([^\]]*)\]/s);
  const parseList = (raw) => {
    if (!raw) return [];
    return raw
      .split(',')
      .map((s) => s.replace(/\/\*[\s\S]*?\*\/|\/\/.*/g, '').trim())
      .map((s) => s.replace(/^['"]|['"]$/g, ''))
      .filter(Boolean);
  };
  return {
    init: parseList(initMatch?.[1]),
    depends: parseList(dependsMatch?.[1]),
  };
}

function extractMatches(source, regex) {
  const set = new Set();
  for (const m of source.matchAll(regex)) {
    if (m[1]) set.add(m[1]);
  }
  return [...set].sort();
}

function buildReposOverview(manifest) {
  const overview = [];
  for (const repo of manifest.repositories) {
    const repoDir = path.join(UPSTREAM_CLONE_DIR, repo.name);
    const pkgPath = path.join(repoDir, 'package.json');
    const pkg = fs.existsSync(pkgPath) ? readJson(pkgPath) : {};

    let licenseFirstLines = [];
    if (repo.licenseFile) {
      const licFull = path.join(ROOT_DIR, repo.licenseFile);
      if (fs.existsSync(licFull)) {
        licenseFirstLines = fs
          .readFileSync(licFull, 'utf8')
          .split(/\r?\n/)
          .slice(0, 20);
      }
    }

    overview.push({
      name: repo.name,
      category: repo.category,
      url: repo.url,
      commit: repo.commit,
      version: repo.version,
      recentTags: repo.recentTags,
      licenseSpdx: repo.license,
      licenseFile: repo.licenseFile,
      licenseFirstLines,
      exports: pkg.exports ?? null,
      main: pkg.main ?? null,
      module: pkg.module ?? null,
      dependencies: pkg.dependencies ?? {},
      peerDependencies: pkg.peerDependencies ?? {},
      directorySummary: {
        lib: countFilesInSubdir(repoDir, 'lib'),
        src: countFilesInSubdir(repoDir, 'src'),
        resources: countFilesInSubdir(repoDir, 'resources'),
        test: countFilesInSubdir(repoDir, 'test'),
        dist: countFilesInSubdir(repoDir, 'dist'),
      },
    });
  }
  return overview;
}

function buildMetamodelDescriptors() {
  const descriptorPaths = [];
  const repoDirs = fs
    .readdirSync(UPSTREAM_CLONE_DIR, { withFileTypes: true })
    .filter((d) => d.isDirectory())
    .map((d) => d.name)
    .sort();

  for (const repoName of repoDirs) {
    const resDir = path.join(UPSTREAM_CLONE_DIR, repoName, 'resources');
    const jsonFiles = walkFiles(resDir, (p) => p.endsWith('.json'));
    for (const file of jsonFiles) {
      try {
        const parsed = readJson(file);
        if (parsed && typeof parsed === 'object' && parsed.uri && Array.isArray(parsed.types)) {
          descriptorPaths.push({
            repo: repoName,
            relativePath: path.relative(UPSTREAM_CLONE_DIR, file),
            data: parsed,
          });
        }
      } catch {
        // Ignore non-JSON or non-descriptor JSON files
      }
    }
  }

  const descriptors = descriptorPaths.map(({ repo, relativePath, data }) => {
    const types = data.types || [];
    const enumerations = (data.enumerations || []).map((e) => ({
      name: e.name,
      literalCount: (e.literalValues || []).length,
      literals: (e.literalValues || []).map((l) => l.name),
    }));

    const specialFeatures = {
      isAttr: 0,
      isMany: 0,
      isReference: 0,
      isBody: 0,
      redefines: 0,
      default: 0,
      serialize: 0,
      xmlSerialize: 0,
    };

    const typeSummaries = types.map((t) => {
      const props = t.properties || [];
      for (const p of props) {
        if (p.isAttr) specialFeatures.isAttr++;
        if (p.isMany) specialFeatures.isMany++;
        if (p.isReference) specialFeatures.isReference++;
        if (p.isBody) specialFeatures.isBody++;
        if (p.redefines) specialFeatures.redefines++;
        if (p.default !== undefined) specialFeatures.default++;
        if (p.serialize) specialFeatures.serialize++;
        if (p.xml?.serialize) specialFeatures.xmlSerialize++;
      }
      return {
        name: t.name,
        superClass: t.superClass || [],
        isAbstract: Boolean(t.isAbstract),
        propertyCount: props.length,
      };
    });

    const abstractTypesCount = typeSummaries.filter((t) => t.isAbstract).length;

    return {
      repo,
      relativePath,
      name: data.name,
      prefix: data.prefix,
      uri: data.uri,
      xml: data.xml ?? null,
      associationsCount: (data.associations || []).length,
      enumerationsCount: enumerations.length,
      enumerations,
      typesCount: types.length,
      abstractTypesCount,
      concreteTypesCount: types.length - abstractTypesCount,
      specialFeatures,
      types: typeSummaries,
    };
  });

  return {
    descriptorCount: descriptors.length,
    descriptors,
  };
}

function buildDiagramJsInventory() {
  const libDir = path.join(UPSTREAM_CLONE_DIR, 'diagram-js', 'lib');
  const allJs = walkFiles(libDir, (p) => p.endsWith('.js'));

  const coreGroups = {};
  const features = {};

  for (const filePath of allJs) {
    const rel = path.relative(libDir, filePath);
    const source = fs.readFileSync(filePath, 'utf8');
    const browserDep = hasBrowserDependency(source);

    if (rel.startsWith('features/')) {
      const parts = rel.split(path.sep);
      const featureName = parts[1];
      if (!features[featureName]) {
        features[featureName] = {
          name: featureName,
          files: [],
          init: [],
          depends: [],
          commands: [],
          rules: [],
          browserDependent: false,
        };
      }
      const feat = features[featureName];
      feat.files.push(rel);
      if (browserDep) feat.browserDependent = true;

      if (path.basename(rel) === 'index.js' && parts.length === 3) {
        const meta = extractDiModuleMetadata(source);
        feat.init = meta.init;
        feat.depends = meta.depends;
      }

      const cmds = extractMatches(
        source,
        /registerHandler\(\s*['"]([^'"]+)['"]/g,
      );
      const rules = extractMatches(
        source,
        /addRule\(\s*['"]([^'"]+)['"]/g,
      );
      feat.commands = [...new Set([...feat.commands, ...cmds])].sort();
      feat.rules = [...new Set([...feat.rules, ...rules])].sort();
    } else {
      const topGroup = rel.includes(path.sep) ? rel.split(path.sep)[0] : 'root';
      if (!coreGroups[topGroup]) coreGroups[topGroup] = [];
      coreGroups[topGroup].push({
        path: rel,
        browserDependent: browserDep,
      });
    }
  }

  return {
    totalFiles: allJs.length,
    coreGroups,
    featureCount: Object.keys(features).length,
    features: Object.values(features).sort((a, b) => a.name.localeCompare(b.name)),
  };
}

function parseModulesFromViewerFile(filePath) {
  if (!fs.existsSync(filePath)) return [];
  const src = fs.readFileSync(filePath, 'utf8');
  const importMap = new Map();
  for (const m of src.matchAll(/import\s+(\w+)\s+from\s+['"]([^'"]+)['"]/g)) {
    importMap.set(m[1], m[2]);
  }
  const modules = [];
  for (const m of src.matchAll(/\._(\w*modules)\s*=\s*\[([\s\S]*?)\]/gi)) {
    const items = m[2]
      .split(',')
      .map((s) => s.replace(/\/\*[\s\S]*?\*\/|\/\/.*/g, '').trim())
      .filter(Boolean)
      .map((id) => ({
        symbol: id,
        source: importMap.get(id) ?? id,
      }));
    modules.push({ property: `_${m[1]}`, items });
  }
  return modules;
}

function buildBpmnJsInventory() {
  const libDir = path.join(UPSTREAM_CLONE_DIR, 'bpmn-js', 'lib');
  const allJs = walkFiles(libDir, (p) => p.endsWith('.js'));

  const entryClasses = {};
  for (const file of [
    'BaseViewer.js',
    'Viewer.js',
    'NavigatedViewer.js',
    'BaseModeler.js',
    'Modeler.js',
  ]) {
    const full = path.join(libDir, file);
    if (fs.existsSync(full)) {
      entryClasses[file] = parseModulesFromViewerFile(full);
    }
  }

  // Extract BpmnRenderer handlers
  const rendererPath = path.join(libDir, 'draw', 'BpmnRenderer.js');
  const rendererSrc = fs.existsSync(rendererPath) ? fs.readFileSync(rendererPath, 'utf8') : '';
  const rendererHandlers = extractMatches(rendererSrc, /['"](bpmn:[^'"]+)['"]\s*:/g);

  // Extract PathMap keys
  const pathMapPath = path.join(libDir, 'draw', 'PathMap.js');
  const pathMapSrc = fs.existsSync(pathMapPath) ? fs.readFileSync(pathMapPath, 'utf8') : '';
  const pathMapKeys = extractMatches(pathMapSrc, /['"]([A-Z0-9_]+)['"]\s*:\s*\{/g);

  // Extract BpmnRules rule names
  const rulesPath = path.join(libDir, 'features', 'rules', 'BpmnRules.js');
  const rulesSrc = fs.existsSync(rulesPath) ? fs.readFileSync(rulesPath, 'utf8') : '';
  const bpmnRules = extractMatches(rulesSrc, /addRule\(\s*['"]([^'"]+)['"]/g);

  // Extract ReplaceOptions & PopupEntries keys
  const replaceOptPath = path.join(libDir, 'features', 'replace', 'ReplaceOptions.js');
  const replaceOptSrc = fs.existsSync(replaceOptPath) ? fs.readFileSync(replaceOptPath, 'utf8') : '';
  const replaceOptionGroups = extractMatches(replaceOptSrc, /export\s+(?:var|const)\s+(\w+)\s*=/g);
  const popupEntriesPath = path.join(libDir, 'features', 'popup-menu', 'PopupEntries.js');
  const popupEntriesSrc = fs.existsSync(popupEntriesPath) ? fs.readFileSync(popupEntriesPath, 'utf8') : '';
  const replaceOptionActions = [
    ...new Set([
      ...extractMatches(replaceOptSrc, /actionName\s*:\s*['"]([^'"]+)['"]/g),
      ...extractMatches(replaceOptSrc, /fromPopupEntry\(\s*['"]([^'"]+)['"]/g),
      ...extractMatches(popupEntriesSrc, /['"]([a-z0-9-]+)['"]\s*:\s*\{/g),
    ]),
  ].sort();

  // Extract Palette and ContextPad entries
  const palettePath = path.join(libDir, 'features', 'palette', 'PaletteProvider.js');
  const paletteSrc = fs.existsSync(palettePath) ? fs.readFileSync(palettePath, 'utf8') : '';
  const paletteEntries = extractMatches(paletteSrc, /['"](create\.[^'"]+|hand-tool|lasso-tool|space-tool|global-connect-tool)['"]\s*:/g);

  const contextPadPath = path.join(libDir, 'features', 'context-pad', 'ContextPadProvider.js');
  const contextPadSrc = fs.existsSync(contextPadPath) ? fs.readFileSync(contextPadPath, 'utf8') : '';
  const contextPadEntries = extractMatches(contextPadSrc, /['"](append\.[^'"]+|replace|delete|connect|text-annotation)['"]\s*:/g);

  const features = {};
  const modelingCmds = [];
  const modelingBehaviors = [];

  for (const filePath of allJs) {
    const rel = path.relative(libDir, filePath);
    const source = fs.readFileSync(filePath, 'utf8');
    const browserDep = hasBrowserDependency(source);

    if (rel.startsWith('features/')) {
      const parts = rel.split(path.sep);
      const featureName = parts[1];
      if (!features[featureName]) {
        features[featureName] = {
          name: featureName,
          files: [],
          init: [],
          depends: [],
          commands: [],
          browserDependent: false,
        };
      }
      const feat = features[featureName];
      feat.files.push(rel);
      if (browserDep) feat.browserDependent = true;

      if (path.basename(rel) === 'index.js' && parts.length === 3) {
        const meta = extractDiModuleMetadata(source);
        feat.init = meta.init;
        feat.depends = meta.depends;
      }

      const cmds = extractMatches(source, /registerHandler\(\s*['"]([^'"]+)['"]/g);
      feat.commands = [...new Set([...feat.commands, ...cmds])].sort();

      if (rel.startsWith('features/modeling/cmd/')) {
        modelingCmds.push({
          file: path.basename(rel),
          path: rel,
          browserDependent: browserDep,
        });
      } else if (rel.startsWith('features/modeling/behavior/')) {
        modelingBehaviors.push({
          file: path.basename(rel),
          path: rel,
          browserDependent: browserDep,
        });
      }
    }
  }

  return {
    totalFiles: allJs.length,
    entryClasses,
    importFiles: walkFiles(path.join(libDir, 'import'), (p) => p.endsWith('.js')).map((p) =>
      path.relative(libDir, p),
    ),
    draw: {
      files: walkFiles(path.join(libDir, 'draw'), (p) => p.endsWith('.js')).map((p) =>
        path.relative(libDir, p),
      ),
      rendererHandlers,
      pathMapKeys,
    },
    rules: bpmnRules,
    replaceOptions: {
      groups: replaceOptionGroups,
      actions: replaceOptionActions,
    },
    paletteEntries,
    contextPadEntries,
    modelingCommands: modelingCmds,
    modelingBehaviors,
    featureCount: Object.keys(features).length,
    features: Object.values(features).sort((a, b) => a.name.localeCompare(b.name)),
  };
}

function buildEcosystemInventory() {
  // 1. bpmn-js-headless (uses src/ or lib/)
  const headlessRoot = path.join(UPSTREAM_CLONE_DIR, 'bpmn-js-headless');
  const headlessDir = fs.existsSync(path.join(headlessRoot, 'src'))
    ? path.join(headlessRoot, 'src')
    : path.join(headlessRoot, 'lib');
  const headlessFiles = walkFiles(headlessDir, (p) => p.endsWith('.js'));
  const headlessEntry = {};
  for (const f of headlessFiles) {
    headlessEntry[path.relative(headlessRoot, f)] = parseModulesFromViewerFile(f);
  }

  // 2. bpmn-auto-layout (TypeScript & JS)
  const autoLayoutDir = path.join(UPSTREAM_CLONE_DIR, 'bpmn-auto-layout');
  const autoLayoutLib = walkFiles(
    path.join(autoLayoutDir, 'lib'),
    (p) => p.endsWith('.ts') || p.endsWith('.js'),
  ).map((p) => path.relative(autoLayoutDir, p));
  const autoLayoutTests = walkFiles(
    path.join(autoLayoutDir, 'test'),
    (p) => p.endsWith('.ts') || p.endsWith('.js'),
  ).map((p) => path.relative(autoLayoutDir, p));
  const autoLayoutNotes = [];
  for (const f of walkFiles(
    autoLayoutDir,
    (p) => p.endsWith('.ts') || p.endsWith('.js') || p.endsWith('.md'),
  )) {
    const content = fs.readFileSync(f, 'utf8');
    const lines = content.split(/\r?\n/);
    lines.forEach((line, idx) => {
      if (/\b(TODO|FIXME|it\.skip|describe\.skip)\b/i.test(line)) {
        autoLayoutNotes.push({
          file: path.relative(autoLayoutDir, f),
          line: idx + 1,
          text: line.trim().slice(0, 140),
        });
      }
    });
  }

  // 3. bpmn-js-properties-panel
  const ppDir = path.join(UPSTREAM_CLONE_DIR, 'bpmn-js-properties-panel');
  const ppSrcSubdirs = fs.existsSync(path.join(ppDir, 'src'))
    ? fs
        .readdirSync(path.join(ppDir, 'src'), { withFileTypes: true })
        .filter((d) => d.isDirectory())
        .map((d) => d.name)
        .sort()
    : [];
  const ppProviderDir = fs.existsSync(path.join(ppDir, 'src', 'provider'))
    ? path.join(ppDir, 'src', 'provider')
    : path.join(ppDir, 'lib', 'provider');
  const ppProviders = fs.existsSync(ppProviderDir)
    ? fs
        .readdirSync(ppProviderDir, { withFileTypes: true })
        .filter((d) => d.isDirectory())
        .map((d) => {
          const files = walkFiles(path.join(ppProviderDir, d.name), (p) => p.endsWith('.js') || p.endsWith('.jsx'));
          return {
            name: d.name,
            fileCount: files.length,
            files: files.map((f) => path.relative(ppDir, f)),
          };
        })
    : [];

  // 4. bpmnlint
  const lintDir = path.join(UPSTREAM_CLONE_DIR, 'bpmnlint');
  const lintRules = walkFiles(path.join(lintDir, 'rules'), (p) => p.endsWith('.js')).map((p) =>
    path.basename(p, '.js'),
  );
  const lintConfigs = walkFiles(path.join(lintDir, 'config'), (p) => p.endsWith('.js')).map((p) =>
    path.basename(p, '.js'),
  );
  const lintLib = walkFiles(path.join(lintDir, 'lib'), (p) => p.endsWith('.js')).map((p) =>
    path.relative(lintDir, p),
  );

  // 5. bpmn-js-token-simulation (lib/ and src/)
  const simRoot = path.join(UPSTREAM_CLONE_DIR, 'bpmn-js-token-simulation');
  const simDir = path.join(simRoot, 'lib');
  const simSimulatorFiles = walkFiles(path.join(simDir, 'simulator'), (p) => p.endsWith('.js')).map((p) =>
    path.relative(simDir, p),
  );
  const simFeatureFiles = walkFiles(path.join(simDir, 'features'), (p) => p.endsWith('.js')).map((p) =>
    path.relative(simDir, p),
  );
  const simSrcFiles = walkFiles(path.join(simRoot, 'src'), (p) => p.endsWith('.js')).map((p) =>
    path.relative(simRoot, p),
  );
  const simEvents = [];
  for (const f of walkFiles(simDir, (p) => p.endsWith('.js'))) {
    const src = fs.readFileSync(f, 'utf8');
    simEvents.push(...extractMatches(src, /([A-Z0-9_]+_EVENT)\s*=/g));
    simEvents.push(...extractMatches(src, /['"](tokenSimulation\.[^'"]+)['"]/g));
  }

  // 6. minimap (diagram-js-minimap; bpmn-js-minimap does not exist upstream)
  const diagramMinimapFiles = walkFiles(
    path.join(UPSTREAM_CLONE_DIR, 'diagram-js-minimap', 'lib'),
    (p) => p.endsWith('.js'),
  ).map((p) => path.relative(UPSTREAM_CLONE_DIR, p));

  // 7. bpmn-js-differ
  const differDir = path.join(UPSTREAM_CLONE_DIR, 'bpmn-js-differ');
  const differFiles = walkFiles(path.join(differDir, 'lib'), (p) => p.endsWith('.js')).map((p) =>
    path.relative(differDir, p),
  );

  // 8. bpmn-font (dynamically check source/raw, source/symbols, raw, assets, dist)
  const fontDir = path.join(UPSTREAM_CLONE_DIR, 'bpmn-font');
  const svgSearchDir = fs.existsSync(path.join(fontDir, 'source', 'symbols'))
    ? path.join(fontDir, 'source', 'symbols')
    : fs.existsSync(path.join(fontDir, 'raw'))
      ? path.join(fontDir, 'raw')
      : fontDir;
  const fontSvgs = walkFiles(svgSearchDir, (p) => p.endsWith('.svg')).map((p) =>
    path.relative(svgSearchDir, p).replace(/\.svg$/, ''),
  );
  let fontGlyphMap = [];
  const cssPath = path.join(fontDir, 'dist', 'css', 'bpmn-codes.css');
  if (fs.existsSync(cssPath)) {
    const css = fs.readFileSync(cssPath, 'utf8');
    for (const m of css.matchAll(/\.(bpmn-icon-[a-z0-9-]+):before\s*\{\s*content:\s*['"]\\([0-9a-f]+)['"]/gi)) {
      fontGlyphMap.push({ name: m[1], codepoint: m[2] });
    }
  }

  // 9. diagram-js-direct-editing
  const directEditingFiles = walkFiles(
    path.join(UPSTREAM_CLONE_DIR, 'diagram-js-direct-editing', 'lib'),
    (p) => p.endsWith('.js'),
  ).map((p) => path.relative(UPSTREAM_CLONE_DIR, p));

  // 10. bpmn-js-examples
  const examplesDir = path.join(UPSTREAM_CLONE_DIR, 'bpmn-js-examples');
  const examples = fs.existsSync(examplesDir)
    ? fs
        .readdirSync(examplesDir, { withFileTypes: true })
        .filter((d) => d.isDirectory() && !d.name.startsWith('.'))
        .map((d) => d.name)
        .sort()
    : [];

  return {
    bpmnJsHeadless: {
      files: headlessFiles.map((f) => path.relative(headlessRoot, f)),
      entries: headlessEntry,
    },
    bpmnAutoLayout: {
      libFiles: autoLayoutLib,
      testFiles: autoLayoutTests,
      limitationsAndTodos: autoLayoutNotes,
    },
    bpmnJsPropertiesPanel: {
      srcSubdirs: ppSrcSubdirs,
      providers: ppProviders,
    },
    bpmnlint: {
      rules: lintRules,
      configs: lintConfigs,
      libFiles: lintLib,
    },
    bpmnJsTokenSimulation: {
      simulatorFiles: simSimulatorFiles,
      featureFiles: simFeatureFiles,
      srcFiles: simSrcFiles,
      events: [...new Set(simEvents)].sort(),
    },
    minimap: {
      aliasNote: 'bpmn-js-minimap does not exist upstream; diagram-js-minimap provides minimap support for bpmn-js.',
      diagramJsMinimapFiles: diagramMinimapFiles,
    },
    bpmnJsDiffer: {
      libFiles: differFiles,
    },
    bpmnFont: {
      svgBaseDir: path.relative(fontDir, svgSearchDir),
      svgGlyphCount: fontSvgs.length,
      svgGlyphs: fontSvgs,
      cssGlyphCount: fontGlyphMap.length,
      cssGlyphs: fontGlyphMap,
    },
    diagramJsDirectEditing: {
      libFiles: directEditingFiles,
    },
    bpmnJsExamples: {
      count: examples.length,
      directories: examples,
    },
  };
}

function buildFixturesInventory() {
  const byRepo = {};
  let totalFixtures = 0;
  let totalBytes = 0;

  const repoDirs = fs
    .readdirSync(UPSTREAM_CLONE_DIR, { withFileTypes: true })
    .filter((d) => d.isDirectory())
    .map((d) => d.name)
    .sort();

  for (const repoName of repoDirs) {
    const testDir = path.join(UPSTREAM_CLONE_DIR, repoName, 'test');
    const files = walkFiles(testDir, (p) => p.endsWith('.bpmn') || p.endsWith('.xml'));
    if (files.length === 0) continue;

    let repoBytes = 0;
    const relFiles = files.map((f) => {
      const size = fs.statSync(f).size;
      repoBytes += size;
      return {
        path: path.relative(path.join(UPSTREAM_CLONE_DIR, repoName), f),
        bytes: size,
      };
    });

    totalFixtures += files.length;
    totalBytes += repoBytes;
    byRepo[repoName] = {
      count: files.length,
      totalBytes: repoBytes,
      files: relFiles,
    };
  }

  return {
    totalFixtures,
    totalBytes,
    byRepo,
  };
}

function buildCompatibilityMatrix({
  metamodel,
  diagramJs,
  bpmnJs,
  ecosystem,
}) {
  const entries = [];

  for (const d of metamodel.descriptors) {
    entries.push({
      id: `metamodel:${d.name}`,
      upstreamRepo: d.repo,
      upstreamModule: d.name,
      upstreamPath: d.relativePath,
      category: 'metamodel_descriptor',
      browserDependent: false,
      portStrategy: 'codegen',
      targetPackage: 'bpmn_moddle',
      status: 'audited',
      notes: `${d.typesCount} types (${d.abstractTypesCount} abstract), ${d.enumerationsCount} enums`,
    });
  }

  for (const [group, files] of Object.entries(diagramJs.coreGroups)) {
    const anyBrowser = files.some((f) => f.browserDependent);
    entries.push({
      id: `diagram-js:core/${group}`,
      upstreamRepo: 'diagram-js',
      upstreamModule: `core/${group}`,
      upstreamPath: `lib/${group === 'root' ? '' : group}`,
      category: 'diagram_core_module',
      browserDependent: anyBrowser,
      portStrategy: anyBrowser ? 'native_replacement' : 'direct_port',
      targetPackage: anyBrowser ? 'diagram_flutter' : 'diagram_core',
      status: 'audited',
      notes: `${files.length} source file(s)`,
    });
  }

  for (const feat of diagramJs.features) {
    entries.push({
      id: `diagram-js:feature/${feat.name}`,
      upstreamRepo: 'diagram-js',
      upstreamModule: feat.name,
      upstreamPath: `lib/features/${feat.name}`,
      category: 'diagram_feature',
      browserDependent: feat.browserDependent,
      portStrategy: feat.browserDependent ? 'mobile_adapted' : 'direct_port',
      targetPackage: feat.browserDependent ? 'diagram_flutter' : 'diagram_core',
      status: 'audited',
      notes: `commands: ${feat.commands.length}, rules: ${feat.rules.length}`,
    });
  }

  for (const feat of bpmnJs.features) {
    entries.push({
      id: `bpmn-js:feature/${feat.name}`,
      upstreamRepo: 'bpmn-js',
      upstreamModule: feat.name,
      upstreamPath: `lib/features/${feat.name}`,
      category: 'bpmn_feature',
      browserDependent: feat.browserDependent,
      portStrategy: feat.browserDependent ? 'mobile_adapted' : 'direct_port',
      targetPackage: feat.browserDependent ? 'bpmn_flutter' : 'bpmn_modeler',
      status: 'audited',
      notes: `commands: ${feat.commands.length}, files: ${feat.files.length}`,
    });
  }

  entries.push({
    id: 'bpmn-js:draw',
    upstreamRepo: 'bpmn-js',
    upstreamModule: 'draw',
    upstreamPath: 'lib/draw',
    category: 'bpmn_rendering',
    browserDependent: true,
    portStrategy: 'native_replacement',
    targetPackage: 'bpmn_flutter',
    status: 'audited',
    notes: `${bpmnJs.draw.rendererHandlers.length} renderer handlers, ${bpmnJs.draw.pathMapKeys.length} PathMap glyphs`,
  });

  entries.push({
    id: 'bpmn-js:import',
    upstreamRepo: 'bpmn-js',
    upstreamModule: 'import',
    upstreamPath: 'lib/import',
    category: 'bpmn_import',
    browserDependent: false,
    portStrategy: 'direct_port',
    targetPackage: 'bpmn_modeler',
    status: 'audited',
    notes: `${bpmnJs.importFiles.length} importer file(s)`,
  });

  for (const rule of ecosystem.bpmnlint.rules) {
    entries.push({
      id: `bpmnlint:rule/${rule}`,
      upstreamRepo: 'bpmnlint',
      upstreamModule: rule,
      upstreamPath: `rules/${rule}.js`,
      category: 'lint_rule',
      browserDependent: false,
      portStrategy: 'direct_port',
      targetPackage: 'bpmn_modeler',
      status: 'audited',
      notes: 'bpmnlint validation rule',
    });
  }

  for (const simFile of ecosystem.bpmnJsTokenSimulation.simulatorFiles) {
    entries.push({
      id: `token-simulation:${simFile}`,
      upstreamRepo: 'bpmn-js-token-simulation',
      upstreamModule: simFile,
      upstreamPath: `lib/simulator/${simFile}`,
      category: 'token_simulation',
      browserDependent: false,
      portStrategy: 'direct_port',
      targetPackage: 'bpmn_modeler',
      status: 'audited',
      notes: 'headless token simulation core/behavior',
    });
  }

  for (const extra of [
    ['bpmn-auto-layout', 'lib', 'layout', false, 'direct_port', 'bpmn_modeler', 'auto-layout engine'],
    ['bpmn-js-differ', 'lib', 'differ', false, 'direct_port', 'bpmn_modeler', 'semantic/graphical diff engine'],
    ['diagram-js-minimap', 'lib', 'minimap', true, 'native_replacement', 'bpmn_flutter', 'canonical upstream minimap (bpmn-js-minimap alias)'],
    ['bpmn-js-properties-panel', 'src/provider', 'properties_panel', true, 'mobile_adapted', 'bpmn_flutter', 'properties providers and fields'],
    ['diagram-js-direct-editing', 'lib', 'direct_editing', true, 'mobile_adapted', 'diagram_flutter', 'inline label editing'],
    ['bpmn-font', 'source/symbols', 'icon_glyphs', false, 'native_replacement', 'bpmn_flutter', 'BPMN icon font and raw SVG glyphs'],
  ]) {
    entries.push({
      id: `${extra[0]}:${extra[2]}`,
      upstreamRepo: extra[0],
      upstreamModule: extra[2],
      upstreamPath: extra[1],
      category: extra[2],
      browserDependent: extra[3],
      portStrategy: extra[4],
      targetPackage: extra[5],
      status: 'audited',
      notes: extra[6],
    });
  }

  return {
    generatedAt: new Date().toISOString(),
    totalEntries: entries.length,
    entries,
  };
}

function buildThirdPartyNotices(manifest) {
  const lines = [
    '# Third-Party Notices and Upstream Attribution',
    '',
    'This repository ports, derives behavioral specifications from, and cross-tests against',
    'the `bpmn-io` and `nikku` open-source ecosystems. Exact pinned revisions are recorded in',
    '`upstream/manifest.json`, and full verbatim license files are archived in `upstream/licenses/`.',
    '',
    '## Important License Highlights',
    '',
    '- **bpmn.io License (bpmn-js, bpmn-font):** Require retaining the `bpmn.io` copyright notice',
    '  and, for `bpmn-js` derived visual displays, the visible `bpmn.io` project watermark/link',
    '  requirements per the upstream `bpmn-js` license.',
    '- **MIT License (diagram-js, bpmn-moddle, moddle, moddle-xml, bpmn-auto-layout, bpmnlint, etc.):**',
    '  Require retaining copyright and permission notices in copies/substantial portions.',
    '',
    '## Pinned Upstream Repositories',
    '',
    '| Repository | Version | Commit | License | License Archive |',
    '| --- | --- | --- | --- | --- |',
  ];

  for (const repo of manifest.repositories) {
    lines.push(
      `| ${repo.name} | ${repo.version ?? 'n/a'} | \`${repo.commit.slice(0, 12)}\` | ${repo.license ?? 'See file'} | ${repo.licenseFile ?? 'missing'} |`,
    );
  }

  lines.push('', '## Verbatim License Texts', '');

  for (const repo of manifest.repositories) {
    lines.push(`### ${repo.name}`, '');
    if (repo.licenseFile) {
      const licPath = path.join(ROOT_DIR, repo.licenseFile);
      if (fs.existsSync(licPath)) {
        lines.push('```text', fs.readFileSync(licPath, 'utf8').trim(), '```', '');
      }
    } else {
      lines.push('_No LICENSE file present in repository root._', '');
    }
  }

  return lines.join('\n');
}

function main() {
  if (!fs.existsSync(MANIFEST_PATH)) {
    throw new Error(`Missing ${MANIFEST_PATH}. Run tools/upstream/sync.mjs --pin first.`);
  }
  ensureDir(AUDIT_DIR);

  const manifest = readJson(MANIFEST_PATH);
  const reposOverview = buildReposOverview(manifest);
  const metamodel = buildMetamodelDescriptors();
  const diagramJs = buildDiagramJsInventory();
  const bpmnJs = buildBpmnJsInventory();
  const ecosystem = buildEcosystemInventory();
  const fixtures = buildFixturesInventory();
  const compatibilityMatrix = buildCompatibilityMatrix({
    metamodel,
    diagramJs,
    bpmnJs,
    ecosystem,
  });
  const notices = buildThirdPartyNotices(manifest);

  writeJson(path.join(AUDIT_DIR, 'repos_overview.json'), reposOverview);
  writeJson(path.join(AUDIT_DIR, 'metamodel_descriptors.json'), metamodel);
  writeJson(path.join(AUDIT_DIR, 'diagram_js_inventory.json'), diagramJs);
  writeJson(path.join(AUDIT_DIR, 'bpmn_js_inventory.json'), bpmnJs);
  writeJson(path.join(AUDIT_DIR, 'ecosystem_inventory.json'), ecosystem);
  writeJson(path.join(AUDIT_DIR, 'fixtures_inventory.json'), fixtures);
  writeJson(path.join(UPSTREAM_META_DIR, 'compatibility_matrix.json'), compatibilityMatrix);
  fs.writeFileSync(path.join(ROOT_DIR, 'THIRD_PARTY_NOTICES.md'), notices);

  console.log('Audit complete:');
  console.log(`- Repositories: ${reposOverview.length}`);
  console.log(`- Metamodel descriptors: ${metamodel.descriptorCount}`);
  console.log(`- diagram-js files: ${diagramJs.totalFiles}, features: ${diagramJs.featureCount}`);
  console.log(`- bpmn-js files: ${bpmnJs.totalFiles}, features: ${bpmnJs.featureCount}, rules: ${bpmnJs.rules.length}, renderers: ${bpmnJs.draw.rendererHandlers.length}, pathMap: ${bpmnJs.draw.pathMapKeys.length}`);
  console.log(`- bpmnlint rules: ${ecosystem.bpmnlint.rules.length}`);
  console.log(`- token-simulation simulator files: ${ecosystem.bpmnJsTokenSimulation.simulatorFiles.length}`);
  console.log(`- fixtures: ${fixtures.totalFixtures} (${fixtures.totalBytes} bytes)`);
  console.log(`- compatibility matrix entries: ${compatibilityMatrix.totalEntries}`);
}

main();
