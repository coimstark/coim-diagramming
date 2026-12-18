import { spawnSync } from 'node:child_process';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(__dirname, '../..');
const verifyOracle = process.argv.includes('--verify-oracle');

function runJson(cmd, args, cwd) {
  const res = spawnSync(cmd, args, {
    cwd,
    encoding: 'utf8',
    maxBuffer: 32 * 1024 * 1024,
  });
  if (res.status !== 0) {
    console.error(`Command failed: ${cmd} ${args.join(' ')}`);
    console.error(res.stderr || res.stdout);
    process.exit(res.status || 1);
  }
  return JSON.parse(res.stdout);
}

function diffValues(a, b, p = '$') {
  if (a === b) return [];
  if (typeof a !== typeof b || a === null || b === null) {
    return [`${p}: oracle=${JSON.stringify(a)} vs dart=${JSON.stringify(b)}`];
  }
  if (Array.isArray(a) || Array.isArray(b)) {
    if (!Array.isArray(a) || !Array.isArray(b)) {
      return [`${p}: array vs non-array`];
    }
    if (a.length !== b.length) {
      return [
        `${p}.length: oracle=${a.length} vs dart=${b.length}\n  oracle=${JSON.stringify(a)}\n  dart  =${JSON.stringify(b)}`,
      ];
    }
    const diffs = [];
    for (let i = 0; i < a.length; i++) {
      diffs.push(...diffValues(a[i], b[i], `${p}[${i}]`));
    }
    return diffs;
  }
  if (typeof a === 'object') {
    const keys = new Set([...Object.keys(a), ...Object.keys(b)]);
    const diffs = [];
    for (const k of keys) {
      if (!(k in a)) {
        diffs.push(`${p}.${k}: missing in oracle (dart=${JSON.stringify(b[k])})`);
      } else if (!(k in b)) {
        diffs.push(`${p}.${k}: missing in dart (oracle=${JSON.stringify(a[k])})`);
      } else {
        diffs.push(...diffValues(a[k], b[k], `${p}.${k}`));
      }
    }
    return diffs;
  }
  return [`${p}: oracle=${JSON.stringify(a)} vs dart=${JSON.stringify(b)}`];
}

const oracle = runJson('node', [path.join(__dirname, 'modeler_oracle.mjs')], __dirname);
const dart = runJson(
  'dart',
  ['run', 'packages/coim_bpmn_modeler/tool/modeler_diff_runner.dart', repoRoot],
  repoRoot,
);

let failed = 0;
const scenarioNames = Object.keys(oracle);
if (scenarioNames.length < 22) {
  console.error(`Expected at least 22 scenarios, found ${scenarioNames.length}`);
  process.exit(1);
}

for (const scenario of scenarioNames) {
  const diffs = diffValues(oracle[scenario], dart[scenario], scenario);
  if (diffs.length === 0) {
    console.log(`PASS ${scenario}`);
  } else {
    failed++;
    console.log(`FAIL ${scenario}:`);
    for (const d of diffs.slice(0, 12)) {
      console.log(`  - ${d}`);
    }
  }
}

console.log(
  `\nSummary: ${scenarioNames.length - failed}/${scenarioNames.length} differential scenarios passed.`,
);

if (verifyOracle) {
  const mutated = JSON.parse(JSON.stringify(dart));
  mutated.rules_rejection_matrix.ebgToTask = 'bpmn:SequenceFlow';
  const ncDiffs = diffValues(
    oracle.rules_rejection_matrix,
    mutated.rules_rejection_matrix,
    'rules_rejection_matrix',
  );
  if (ncDiffs.length === 0) {
    console.error('NEGATIVE_CONTROL_FAIL: Oracle failed to detect injected rule mutation!');
    process.exit(1);
  }
  const mutatedUndo = JSON.parse(JSON.stringify(dart));
  mutatedUndo.append_label_undo_redo.beforeUndo.defaultFlowsCount = 99;
  const ncDiffs2 = diffValues(
    oracle.append_label_undo_redo,
    mutatedUndo.append_label_undo_redo,
    'append_label_undo_redo',
  );
  if (ncDiffs2.length === 0) {
    console.error('NEGATIVE_CONTROL_FAIL: Oracle failed to detect injected state mutation!');
    process.exit(1);
  }
  console.log('NEGATIVE_CONTROL_PASS (detected rule + state mutations)');
}

process.exit(failed > 0 ? 1 : 0);
