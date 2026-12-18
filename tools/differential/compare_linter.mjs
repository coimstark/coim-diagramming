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

const oracle = runJson('node', [path.join(__dirname, 'linter_oracle.mjs')], __dirname);
const dart = runJson(
  'dart',
  ['run', 'packages/coim_bpmn_modeler/tool/linter_diff_runner.dart', repoRoot],
  repoRoot,
);

const names = Object.keys(oracle);
if (names.length < 205) {
  console.error(`Expected at least 205 linter fixtures, got ${names.length}`);
  process.exit(1);
}

let failed = 0;
let totalReportsMatched = 0;
for (const fixture of names) {
  const oSet = new Set(oracle[fixture].map((e) => `${e.rule}|${e.id}|${e.category}`));
  const dSet = new Set(dart[fixture].map((e) => `${e.rule}|${e.id}|${e.category}`));
  const missingInDart = [...oSet].filter((x) => !dSet.has(x)).sort();
  const extraInDart = [...dSet].filter((x) => !oSet.has(x)).sort();

  if (missingInDart.length === 0 && extraInDart.length === 0) {
    totalReportsMatched += oSet.size;
  } else {
    failed++;
    console.log(`FAIL ${fixture}:`);
    if (missingInDart.length > 0) console.log(`  missing in dart: ${JSON.stringify(missingInDart)}`);
    if (extraInDart.length > 0) console.log(`  extra in dart  : ${JSON.stringify(extraInDart)}`);
  }
}

console.log(
  `\nSummary: ${names.length - failed}/${names.length} linter differential fixtures passed (${totalReportsMatched} exact rule reports matched).`,
);

if (verifyOracle) {
  const target = 'flow_structure_violations';
  const oSet = new Set(oracle[target].map((e) => `${e.rule}|${e.id}|${e.category}`));
  const mutatedList = dart[target].slice(1);
  const mSet = new Set(mutatedList.map((e) => `${e.rule}|${e.id}|${e.category}`));
  if (oSet.size === mSet.size && [...oSet].every((x) => mSet.has(x))) {
    console.error('NEGATIVE_CONTROL_FAIL: Oracle failed to detect injected lint mutation!');
    process.exit(1);
  }
  console.log('NEGATIVE_CONTROL_PASS (detected injected lint mutation)');
}

process.exit(failed > 0 ? 1 : 0);
