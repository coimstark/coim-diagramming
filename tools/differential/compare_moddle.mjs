#!/usr/bin/env node
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';

const ROOT_DIR = path.resolve(import.meta.dirname, '../..');
const UPSTREAM_DIR = path.join(ROOT_DIR, '.upstream');

function inferRootType(filePath) {
  if (!filePath.endsWith('.part.bpmn')) return 'bpmn:Definitions';
  const xml = fs.readFileSync(filePath, 'utf8');
  const tagMatches = xml.match(/<([^\s>?/!]+)/g) || [];
  const rawTag = tagMatches.map((t) => t.slice(1)).find(Boolean);
  if (!rawTag) return 'bpmn:Definitions';
  if (rawTag.includes(':')) {
    const [prefix, local] = rawTag.split(':');
    const cap = local.charAt(0).toUpperCase() + local.slice(1);
    return `${prefix}:${cap}`;
  }
  const cap = rawTag.charAt(0).toUpperCase() + rawTag.slice(1);
  return `bpmn:${cap}`;
}

function collectBpmnFixtures(corpus, dir, mode, maxCount = 999) {
  const results = [];
  if (!fs.existsSync(dir)) {
    throw new Error(`Expected fixture directory does not exist for corpus <${corpus}>: ${dir}`);
  }
  const stack = [dir];
  while (stack.length > 0) {
    const cur = stack.pop();
    for (const entry of fs.readdirSync(cur, { withFileTypes: true })) {
      const full = path.join(cur, entry.name);
      if (entry.isDirectory()) {
        stack.push(full);
      } else if (
        entry.isFile() &&
        (entry.name.endsWith('.bpmn') || entry.name.endsWith('.xml'))
      ) {
        results.push({
          corpus,
          id: path.relative(UPSTREAM_DIR, full),
          path: full,
          mode,
          rootType: inferRootType(full),
        });
      }
    }
  }
  if (results.length === 0) {
    throw new Error(`No fixtures found for corpus <${corpus}> in ${dir}`);
  }
  return results.sort((a, b) => a.id.localeCompare(b.id)).slice(0, maxCount);
}

// Malformed non-XML-1.0 test fixtures that saxen tolerates via custom recovery,
// whereas standard XML 1.0 parsers (package:xml) strictly reject:
// - attrs.bpmn: attribute starting with `.` (`xmlns:.color`, `.color="green"`)
// - invalid-attributes.bpmn: attribute starting with `$` (`$a="b"`)
// - SubProcessBehavior.copy-paste.bpmn: serialized JS debug attr (`$type="..."`)
const STRICT_XML10_REJECTED_FIXTURES = new Set([
  'bpmn-moddle/test/fixtures/bpmn/attrs.bpmn',
  'bpmn-moddle/test/fixtures/bpmn/error/invalid-attributes.bpmn',
  'bpmn-js/test/spec/features/modeling/behavior/SubProcessBehavior.copy-paste.bpmn',
]);

function normalizeDiffValue(val, key, fixtureId = '') {
  if (typeof val === 'string' && key === 'xsi:schemaLocation') {
    return val.replace(/\s+/g, ' ').trim();
  }
  // W3C XML 1.0 §3.3.3 normalizes literal newlines inside attribute values to
  // a single space (`' '`), whereas saxen preserves literal `\n` characters.
  if (
    typeof val === 'string' &&
    key === 'name' &&
    (fixtureId === 'bpmn-js/test/spec/features/ordering/wrong-di-order.bpmn' ||
      fixtureId === 'bpmn-in-color-moddle/test/fixtures/bpmn/bpmn-in-color-sample.bpmn')
  ) {
    return val.replace(/\r?\n/g, ' ');
  }
  return val;
}

function deepDiff(a, b, p = '$', key = '', fixtureId = '') {
  const normA = normalizeDiffValue(a, key, fixtureId);
  const normB = normalizeDiffValue(b, key, fixtureId);
  if (normA === normB) return null;
  if (typeof normA !== typeof normB || normA === null || normB === null) {
    return `${p}: expected ${JSON.stringify(normA)}, got ${JSON.stringify(normB)}`;
  }
  if (Array.isArray(normA) && Array.isArray(normB)) {
    if (normA.length !== normB.length) {
      return `${p}.length: expected ${normA.length}, got ${normB.length}`;
    }
    for (let i = 0; i < normA.length; i++) {
      const d = deepDiff(normA[i], normB[i], `${p}[${i}]`, key, fixtureId);
      if (d) return d;
    }
    return null;
  }
  if (typeof normA === 'object' && typeof normB === 'object') {
    const keysA = Object.keys(normA).sort();
    const keysB = Object.keys(normB).sort();
    if (JSON.stringify(keysA) !== JSON.stringify(keysB)) {
      return `${p} keys differ: expected ${JSON.stringify(keysA)}, got ${JSON.stringify(keysB)}`;
    }
    for (const k of keysA) {
      const d = deepDiff(normA[k], normB[k], `${p}.${k}`, k, fixtureId);
      if (d) return d;
    }
    return null;
  }
  return `${p}: expected ${JSON.stringify(normA)}, got ${JSON.stringify(normB)}`;
}

function runOracleSelfCheck() {
  const base = { $type: 'bpmn:Definitions', attrs: {}, props: { id: 'D1', targetNamespace: 'x' } };
  const mutated = { $type: 'bpmn:Definitions', attrs: {}, props: { id: 'D2', targetNamespace: 'x' } };
  const diff = deepDiff(base, mutated, 'selfCheck');
  if (!diff) {
    throw new Error('Oracle negative-control self-check failed: mutation was not detected!');
  }
}

function main() {
  const verifyOracle = process.argv.includes('--verify-oracle');
  runOracleSelfCheck();
  if (verifyOracle) {
    console.log('Oracle negative-control self-check: PASS');
  }

  const corpora = [
    ['bpmn-js/fixtures', path.join(UPSTREAM_DIR, 'bpmn-js/test/fixtures/bpmn'), 'default'],
    ['bpmn-js/spec', path.join(UPSTREAM_DIR, 'bpmn-js/test/spec'), 'default'],
    ['bpmn-moddle', path.join(UPSTREAM_DIR, 'bpmn-moddle/test/fixtures/bpmn'), 'default'],
    ['camunda-bpmn-moddle', path.join(UPSTREAM_DIR, 'camunda-bpmn-moddle/test/fixtures/xml'), 'camunda'],
    ['zeebe-bpmn-moddle', path.join(UPSTREAM_DIR, 'zeebe-bpmn-moddle/test/fixtures/xml'), 'zeebe'],
    ['bpmn-in-color-moddle', path.join(UPSTREAM_DIR, 'bpmn-in-color-moddle/test/fixtures/bpmn'), 'default'],
  ];

  const items = corpora
    .flatMap(([corpus, dir, mode]) => collectBpmnFixtures(corpus, dir, mode))
    .filter((item) => item.id.endsWith('.bpmn'));

  const payload = JSON.stringify({ items });

  console.log(`Comparing ${items.length} upstream BPMN fixtures across ${corpora.length} corpora against pinned bpmn-moddle...`);

  const oracleOut = execFileSync('node', [path.join(import.meta.dirname, 'moddle_oracle.mjs')], {
    cwd: ROOT_DIR,
    input: payload,
    encoding: 'utf8',
    maxBuffer: 64 * 1024 * 1024,
  });
  const oracle = JSON.parse(oracleOut).results;

  const dartOut = execFileSync(
    'dart',
    ['run', 'packages/coim_bpmn_moddle/tool/diff_runner.dart'],
    {
      cwd: ROOT_DIR,
      input: payload + '\n',
      encoding: 'utf8',
      maxBuffer: 64 * 1024 * 1024,
    },
  );
  const dart = JSON.parse(dartOut).results;

  let passed = 0;
  let strictXml10Rejections = 0;
  const failures = [];
  const corpusStats = new Map();
  const ensureStat = (corpus) => {
    if (!corpusStats.has(corpus)) {
      corpusStats.set(corpus, { total: 0, passed: 0, strictRejected: 0, failed: 0 });
    }
    return corpusStats.get(corpus);
  };

  for (const item of items) {
    const stat = ensureStat(item.corpus);
    stat.total++;
    const o = oracle[item.id];
    const d = dart[item.id];
    if (!o || !d) {
      stat.failed++;
      failures.push({ id: item.id, reason: 'missing result' });
      continue;
    }
    if (STRICT_XML10_REJECTED_FIXTURES.has(item.id)) {
      if (!d.ok) {
        strictXml10Rejections++;
        stat.strictRejected++;
      } else {
        stat.failed++;
        failures.push({
          id: item.id,
          reason: 'expected strict XML 1.0 rejection in Dart, but succeeded',
        });
      }
      continue;
    }
    if (o.ok !== d.ok) {
      stat.failed++;
      failures.push({
        id: item.id,
        reason: `ok mismatch (oracle=${o.ok} err=${o.error}, dart=${d.ok} err=${d.error})`,
      });
      continue;
    }
    if (!o.ok && !d.ok) {
      // Both rejected invalid fixture
      passed++;
      stat.passed++;
      continue;
    }
    const initDiff = deepDiff(o.initial, d.initial, 'initial', '', item.id);
    if (initDiff) {
      stat.failed++;
      failures.push({ id: item.id, reason: initDiff });
      continue;
    }
    const rtDiff = deepDiff(o.roundTrip, d.roundTrip, 'roundTrip', '', item.id);
    if (rtDiff) {
      stat.failed++;
      failures.push({ id: item.id, reason: rtDiff });
      continue;
    }
    passed++;
    stat.passed++;
  }

  for (const [corpus, stat] of corpusStats.entries()) {
    const validCount = stat.total - stat.strictRejected;
    console.log(
      `  - ${corpus}: ${stat.passed}/${validCount} passed` +
      (stat.strictRejected > 0 ? ` (${stat.strictRejected} strict XML 1.0 rejected)` : '') +
      (stat.failed > 0 ? `, ${stat.failed} FAILED` : ''),
    );
  }

  console.log(
    `Differential results: ${passed}/${items.length - strictXml10Rejections} XML 1.0 fixtures passed ` +
    `(${strictXml10Rejections} non-XML-1.0 malformed fixtures rejected strictly by package:xml), ${failures.length} failed.`,
  );
  if (failures.length > 0) {
    console.log('\nFirst 25 failures:');
    for (const f of failures.slice(0, 25)) {
      console.log(`- ${f.id}: ${f.reason}`);
    }
    process.exitCode = 1;
  }
}

main();
