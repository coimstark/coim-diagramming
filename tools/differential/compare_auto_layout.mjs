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

const oracle = runJson('node', [path.join(__dirname, 'auto_layout_oracle.mjs')], __dirname);
const dart = runJson(
  'dart',
  ['run', 'packages/coim_bpmn_modeler/tool/auto_layout_diff_runner.dart', repoRoot],
  repoRoot,
);

const names = Object.keys(oracle);
if (names.length < 160) {
  console.error(`Expected at least 160 auto-layout fixtures, got ${names.length}`);
  process.exit(1);
}

let failed = 0;
let upstreamSupportedCount = 0;
let upstreamUnsupportedDartOk = 0;

for (const name of names) {
  const o = oracle[name];
  const d = dart[name];
  const issues = [];

  if (d.error) issues.push(`dart threw: ${d.error}`);
  if (!d.importedCleanly) issues.push('dart failed clean HeadlessBpmnModeler import');
  if (!d.allBoundsPositiveFinite) issues.push('dart produced invalid shape bounds');
  if (!d.allEdgesHaveMin2Waypoints) issues.push('dart produced invalid edge waypoints');
  if (d.siblingFlowNodeOverlapCount !== 0) {
    issues.push(`dart has ${d.siblingFlowNodeOverlapCount} overlapping sibling flow nodes`);
  }

  if (o.supported) {
    upstreamSupportedCount++;
    const dShapeSet = new Set(d.shapeIds);
    const dEdgeSet = new Set(d.edgeIds);
    const missingShapes = o.shapeIds.filter((id) => !dShapeSet.has(id));
    const missingEdges = o.edgeIds.filter((id) => !dEdgeSet.has(id));
    if (missingShapes.length > 0) {
      issues.push(`missing upstream shapeIds in dart: ${JSON.stringify(missingShapes)}`);
    }
    if (missingEdges.length > 0) {
      issues.push(`missing upstream edgeIds in dart: ${JSON.stringify(missingEdges)}`);
    }
  } else {
    if (!d.error && (d.warnings || []).includes('NO_ROOT_ELEMENT')) {
      upstreamUnsupportedDartOk++;
    } else if (!d.error && d.shapeIds.length > 0) {
      upstreamUnsupportedDartOk++;
    } else if (!d.error) {
      issues.push('dart produced zero shapes for collaboration/process fixture');
    }
  }

  if (issues.length > 0) {
    failed++;
    console.log(`FAIL ${name} (upstreamSupported=${o.supported}):`);
    for (const msg of issues) console.log(`  - ${msg}`);
  }
}

console.log(
  `\nSummary: ${names.length - failed}/${names.length} auto-layout differential fixtures passed ` +
    `(upstreamSupported=${upstreamSupportedCount}, upstreamUnsupportedDartSucceeded=${upstreamUnsupportedDartOk}).`,
);

if (verifyOracle) {
  const mutated = JSON.parse(JSON.stringify(dart.linear));
  mutated.shapeIds = [];
  const dSet = new Set(mutated.shapeIds);
  const missing = oracle.linear.shapeIds.filter((id) => !dSet.has(id));
  if (missing.length === 0) {
    console.error('NEGATIVE_CONTROL_FAIL: Oracle failed to detect missing shapeIds!');
    process.exit(1);
  }
  console.log('NEGATIVE_CONTROL_PASS (detected missing shapeIds / invalid layout)');
}

process.exit(failed > 0 ? 1 : 0);
