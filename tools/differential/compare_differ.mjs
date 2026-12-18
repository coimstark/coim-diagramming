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
    maxBuffer: 16 * 1024 * 1024,
  });
  if (res.status !== 0) {
    console.error(`Command failed: ${cmd} ${args.join(' ')}`);
    console.error(res.stderr || res.stdout);
    process.exit(res.status || 1);
  }
  return JSON.parse(res.stdout);
}

const oracle = runJson('node', [path.join(__dirname, 'differ_oracle.mjs')], __dirname);
const dart = runJson(
  'dart',
  ['run', 'packages/coim_bpmn_modeler/tool/differ_diff_runner.dart', repoRoot],
  repoRoot,
);

const names = Object.keys(oracle);
if (names.length < 25) {
  console.error(`Expected at least 25 differ scenarios, got ${names.length}`);
  process.exit(1);
}

let failed = 0;
for (const scenario of names) {
  const oJson = JSON.stringify(oracle[scenario]);
  const dJson = JSON.stringify(dart[scenario]);
  if (oJson === dJson) {
    console.log(`PASS ${scenario}`);
  } else {
    failed++;
    console.log(`FAIL ${scenario}:`);
    console.log(`  oracle=${oJson}`);
    console.log(`  dart  =${dJson}`);
  }
}

console.log(
  `\nSummary: ${names.length - failed}/${names.length} differ differential scenarios passed.`,
);

if (verifyOracle) {
  const mutated = JSON.parse(JSON.stringify(dart));
  mutated.upstream_add.added = [];
  if (JSON.stringify(oracle.upstream_add) === JSON.stringify(mutated.upstream_add)) {
    console.error('NEGATIVE_CONTROL_FAIL: Oracle failed to detect injected differ mutation!');
    process.exit(1);
  }
  console.log('NEGATIVE_CONTROL_PASS (detected injected differ mutation)');
}

process.exit(failed > 0 ? 1 : 0);
