#!/usr/bin/env node
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { setTimeout as delay } from 'node:timers/promises';

const ROOT_DIR = path.resolve(import.meta.dirname, '../..');
const UPSTREAM_CLONE_DIR = path.join(ROOT_DIR, '.upstream');
const UPSTREAM_META_DIR = path.join(ROOT_DIR, 'upstream');
const LICENSES_DIR = path.join(UPSTREAM_META_DIR, 'licenses');
const MANIFEST_PATH = path.join(UPSTREAM_META_DIR, 'manifest.json');

const PRIMARY_REPOS = [
  'https://github.com/bpmn-io/bpmn-js',
  'https://github.com/bpmn-io/diagram-js',
  'https://github.com/bpmn-io/bpmn-moddle',
  'https://github.com/bpmn-io/moddle',
  'https://github.com/bpmn-io/moddle-xml',
  'https://github.com/bpmn-io/bpmn-auto-layout',
  'https://github.com/bpmn-io/bpmn-js-headless',
  'https://github.com/bpmn-io/bpmn-js-properties-panel',
  'https://github.com/bpmn-io/bpmnlint',
  'https://github.com/bpmn-io/bpmn-js-token-simulation',
  'https://github.com/bpmn-io/diagram-js-minimap',
  'https://github.com/bpmn-io/bpmn-js-differ',
  'https://github.com/bpmn-io/bpmn-font',
  'https://github.com/bpmn-io/bpmn-js-examples',
  'https://github.com/bpmn-io/diagram-js-direct-editing',
];

const CURATED_ECOSYSTEM_REPOS = [
  'https://github.com/bpmn-io/diagram-js-grid',
  'https://github.com/bpmn-io/diagram-js-origin',
  'https://github.com/bpmn-io/bpmn-in-color-moddle',
  'https://github.com/camunda/camunda-bpmn-moddle',
  'https://github.com/camunda/zeebe-bpmn-moddle',
  'https://github.com/nikku/didi',
  'https://github.com/bpmn-io/ids',
  'https://github.com/bpmn-io/object-refs',
  'https://github.com/bpmn-io/path-intersection',
];

const REQUIRED_DISCOVERED_REPOS = new Set([
  'bpmn-in-color-moddle',
  'camunda-bpmn-moddle',
  'zeebe-bpmn-moddle',
  'didi',
  'ids',
  'object-refs',
  'path-intersection',
]);

const UPSTREAM_ALIASES = {
  'bpmn-js-minimap': {
    resolvedTo: 'diagram-js-minimap',
    reason:
      'https://github.com/bpmn-io/bpmn-js-minimap does not exist on GitHub or npm; upstream bpmn-io provides diagram-js-minimap for bpmn-js.',
  },
};

function repoNameFromUrl(url) {
  const clean = url.replace(/\.git$/, '').replace(/\/+$/, '');
  return clean.split('/').pop();
}

function runGit(args, cwd = ROOT_DIR) {
  return execFileSync('git', args, {
    cwd,
    encoding: 'utf8',
    stdio: ['ignore', 'pipe', 'pipe'],
  }).trim();
}

async function runWithRetry(fn, label, maxAttempts = 4) {
  let lastErr;
  for (let attempt = 1; attempt <= maxAttempts; attempt++) {
    try {
      return await fn();
    } catch (err) {
      lastErr = err;
      const stderr = err?.stderr ? String(err.stderr).trim() : err?.message;
      console.warn(`[retry ${attempt}/${maxAttempts}] ${label}: ${stderr}`);
      if (attempt < maxAttempts) {
        const waitMs = 2000 * 2 ** (attempt - 1);
        await delay(waitMs);
      }
    }
  }
  throw lastErr;
}

async function cloneRepo(url, targetDir) {
  const name = repoNameFromUrl(url);
  if (fs.existsSync(path.join(targetDir, '.git'))) {
    console.log(`[skip] ${name} already cloned`);
    return;
  }
  fs.mkdirSync(path.dirname(targetDir), { recursive: true });

  await runWithRetry(async () => {
    if (fs.existsSync(targetDir)) {
      fs.rmSync(targetDir, { recursive: true, force: true });
    }
    runGit(['clone', '--depth', '1', '--single-branch', url, targetDir]);
  }, `clone ${url}`);

  console.log(`[cloned] ${name}`);
}

function normalizeGitHubRepoUrl(rawUrl) {
  if (!rawUrl || typeof rawUrl !== 'string') return null;
  let u = rawUrl.trim();
  if (u.startsWith('git+')) u = u.slice(4);
  if (u.startsWith('git://github.com/')) {
    u = 'https://github.com/' + u.slice('git://github.com/'.length);
  }
  if (u.startsWith('ssh://git@github.com/')) {
    u = 'https://github.com/' + u.slice('ssh://git@github.com/'.length);
  }
  if (u.startsWith('git@github.com:')) {
    u = 'https://github.com/' + u.slice('git@github.com:'.length);
  }
  if (!u.startsWith('https://github.com/')) return null;
  u = u.replace(/\.git$/, '').replace(/\/+$/, '');
  const parts = u.slice('https://github.com/'.length).split('/');
  if (parts.length < 2) return null;
  const owner = parts[0];
  const repo = parts[1];
  if (owner !== 'bpmn-io' && owner !== 'nikku' && owner !== 'camunda') return null;
  return `https://github.com/${owner}/${repo}`;
}

async function fetchNpmRepoUrl(pkgName) {
  return runWithRetry(async () => {
    const encoded = pkgName.startsWith('@') ? `@${encodeURIComponent(pkgName.slice(1))}` : encodeURIComponent(pkgName);
    const res = await fetch(`https://registry.npmjs.org/${encoded}/latest`, {
      headers: { Accept: 'application/json' },
    });
    if (!res.ok) {
      throw new Error(`npm HTTP ${res.status} for ${pkgName}`);
    }
    const data = await res.json();
    const repoField = typeof data.repository === 'string' ? data.repository : data.repository?.url;
    return normalizeGitHubRepoUrl(repoField);
  }, `npm lookup ${pkgName}`, 3);
}

function readPackageJson(repoDir) {
  const pkgPath = path.join(repoDir, 'package.json');
  if (!fs.existsSync(pkgPath)) return null;
  try {
    return JSON.parse(fs.readFileSync(pkgPath, 'utf8'));
  } catch {
    return null;
  }
}

async function discoverTransitiveRepos(primaryUrls) {
  const knownByName = new Map();
  for (const url of [...primaryUrls, ...CURATED_ECOSYSTEM_REPOS]) {
    knownByName.set(repoNameFromUrl(url), url);
  }

  const candidatePkgs = new Set();
  for (const url of primaryUrls) {
    const dir = path.join(UPSTREAM_CLONE_DIR, repoNameFromUrl(url));
    const pkg = readPackageJson(dir);
    if (!pkg) continue;
    const depMaps = [
      pkg.dependencies || {},
      pkg.peerDependencies || {},
      pkg.optionalDependencies || {},
    ];
    for (const map of depMaps) {
      for (const depName of Object.keys(map)) {
        if (
          depName.startsWith('@bpmn-io/') ||
          depName.startsWith('bpmn-') ||
          depName.startsWith('diagram-js') ||
          depName.startsWith('moddle') ||
          depName === 'didi' ||
          depName === 'ids' ||
          depName === 'object-refs' ||
          depName === 'path-intersection'
        ) {
          candidatePkgs.add(depName);
        }
      }
    }
    // Check devDependencies specifically for moddle descriptor packages (e.g. camunda/zeebe)
    for (const depName of Object.keys(pkg.devDependencies || {})) {
      if (depName.endsWith('-bpmn-moddle') || depName === 'bpmn-moddle') {
        candidatePkgs.add(depName);
      }
    }
  }

  const discoveredUrls = new Set(CURATED_ECOSYSTEM_REPOS);
  for (const pkgName of [...candidatePkgs].sort()) {
    const shortName = pkgName.includes('/') ? pkgName.split('/').pop() : pkgName;
    if (knownByName.has(shortName)) continue;
    try {
      const repoUrl = await fetchNpmRepoUrl(pkgName);
      if (repoUrl) {
        const repoName = repoNameFromUrl(repoUrl);
        if (!knownByName.has(repoName)) {
          knownByName.set(repoName, repoUrl);
          discoveredUrls.add(repoUrl);
          console.log(`[discovered] ${pkgName} -> ${repoUrl}`);
        }
      }
    } catch (err) {
      console.warn(`[warn] could not resolve npm package ${pkgName}: ${err.message}`);
    }
  }

  return [...discoveredUrls].sort();
}

function findLicenseFile(repoDir) {
  const entries = fs.readdirSync(repoDir);
  const candidates = entries.filter((e) => /^license(\.(md|txt))?$/i.test(e));
  if (candidates.length > 0) return candidates[0];
  return null;
}

function collectRepoMetadata(url, category) {
  const name = repoNameFromUrl(url);
  const repoDir = path.join(UPSTREAM_CLONE_DIR, name);
  const commit = runGit(['rev-parse', 'HEAD'], repoDir);
  let branch = '';
  try {
    branch = runGit(['rev-parse', '--abbrev-ref', 'HEAD'], repoDir);
  } catch {
    branch = 'HEAD';
  }
  let recentTags = [];
  try {
    const tagOut = runGit(['tag', '--sort=-creatordate'], repoDir);
    recentTags = tagOut ? tagOut.split('\n').filter(Boolean).slice(0, 10) : [];
  } catch {
    recentTags = [];
  }
  if (recentTags.length === 0) {
    try {
      const remoteTags = runGit(
        ['ls-remote', '--tags', '--refs', '--sort=-version:refname', url],
        repoDir,
      );
      recentTags = remoteTags
        ? remoteTags
            .split('\n')
            .filter(Boolean)
            .slice(0, 10)
            .map((line) => line.split('\t')[1]?.replace(/^refs\/tags\//, ''))
            .filter(Boolean)
        : [];
    } catch {
      recentTags = [];
    }
  }

  const pkg = readPackageJson(repoDir);
  const licenseFile = findLicenseFile(repoDir);
  if (licenseFile) {
    fs.mkdirSync(LICENSES_DIR, { recursive: true });
    fs.copyFileSync(
      path.join(repoDir, licenseFile),
      path.join(LICENSES_DIR, `${name}-LICENSE`),
    );
  }

  return {
    name,
    category,
    url,
    commit,
    branch,
    version: pkg?.version ?? null,
    recentTags,
    license: pkg?.license ?? null,
    licenseFile: licenseFile ? `upstream/licenses/${name}-LICENSE` : null,
    dependencies: pkg?.dependencies ?? {},
    peerDependencies: pkg?.peerDependencies ?? {},
    optionalDependencies: pkg?.optionalDependencies ?? {},
  };
}

async function checkoutFromManifest() {
  if (!fs.existsSync(MANIFEST_PATH)) {
    throw new Error(`Manifest not found at ${MANIFEST_PATH}. Run with --pin first.`);
  }
  const manifest = JSON.parse(fs.readFileSync(MANIFEST_PATH, 'utf8'));
  for (const repo of manifest.repositories) {
    const repoDir = path.join(UPSTREAM_CLONE_DIR, repo.name);
    await cloneRepo(repo.url, repoDir);
    await runWithRetry(async () => {
      try {
        runGit(['checkout', '--quiet', repo.commit], repoDir);
      } catch {
        runGit(['fetch', '--depth', '1', 'origin', repo.commit], repoDir);
        runGit(['checkout', '--quiet', repo.commit], repoDir);
      }
    }, `checkout ${repo.name}@${repo.commit}`);
    console.log(`[checked out] ${repo.name} @ ${repo.commit.slice(0, 10)}`);
  }
}

async function main() {
  const args = new Set(process.argv.slice(2));
  const shouldCheckout = args.has('--checkout');
  const shouldPin = args.has('--pin') || (!shouldCheckout && !fs.existsSync(MANIFEST_PATH));

  if (shouldCheckout) {
    await checkoutFromManifest();
    return;
  }

  console.log('=== Cloning 15 primary upstream repositories ===');
  for (const url of PRIMARY_REPOS) {
    await cloneRepo(url, path.join(UPSTREAM_CLONE_DIR, repoNameFromUrl(url)));
  }

  console.log('=== Discovering and cloning transitive bpmn-io/nikku repositories ===');
  const discoveredRepos = await discoverTransitiveRepos(PRIMARY_REPOS);
  const clonedDiscovered = [];
  const unresolvedDiscovered = [];
  for (const url of discoveredRepos) {
    const name = repoNameFromUrl(url);
    try {
      await cloneRepo(url, path.join(UPSTREAM_CLONE_DIR, name));
      clonedDiscovered.push(url);
    } catch (err) {
      if (REQUIRED_DISCOVERED_REPOS.has(name)) {
        throw err;
      }
      console.warn(`[warn] skipping optional discovered repo ${url}: ${err.message}`);
      unresolvedDiscovered.push({ name, url, error: err.message });
    }
  }

  if (shouldPin) {
    fs.mkdirSync(UPSTREAM_META_DIR, { recursive: true });
    fs.mkdirSync(LICENSES_DIR, { recursive: true });

    const repositories = [];
    const seen = new Set();

    for (const url of PRIMARY_REPOS) {
      const name = repoNameFromUrl(url);
      seen.add(name);
      repositories.push(collectRepoMetadata(url, 'primary'));
    }
    for (const url of clonedDiscovered) {
      const name = repoNameFromUrl(url);
      if (seen.has(name)) continue;
      seen.add(name);
      repositories.push(collectRepoMetadata(url, 'discovered'));
    }

    const manifest = {
      generatedAt: new Date().toISOString(),
      nodeVersion: process.version,
      aliases: UPSTREAM_ALIASES,
      unresolvedDiscovered,
      repositories,
    };
    fs.writeFileSync(MANIFEST_PATH, JSON.stringify(manifest, null, 2) + '\n');
    console.log(`[pinned] ${repositories.length} repositories to ${MANIFEST_PATH}`);
  }
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
