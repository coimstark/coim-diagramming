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
    maxBuffer: 64 * 1024 * 1024,
  });
  if (res.status !== 0) {
    console.error(`Command failed: ${cmd} ${args.join(' ')}`);
    console.error(res.stderr || res.stdout);
    process.exit(res.status || 1);
  }
  return JSON.parse(res.stdout);
}

/**
 * Canonicalizes opaque random scope IDs in sequential first-appearance order
 * (`S0`, `S1`, ...), matching upstream `SimulatorSpec.js` alpha-equivalence
 * `verifyTrace`. Does NOT hide missing/reordered events or wrong element/scope IDs.
 */
function canonicalizeTrace(trace) {
  const scopeMap = new Map([['null', 'null']]);
  let nextIdx = 0;
  return trace.map((entry) => {
    const parts = entry.split(':');
    const action = parts[0];
    const elementId = parts[1];
    const rawScopeId = parts.slice(2).join(':');
    if (!scopeMap.has(rawScopeId)) {
      scopeMap.set(rawScopeId, `S${nextIdx++}`);
    }
    return `${action}:${elementId}:${scopeMap.get(rawScopeId)}`;
  });
}

function compareScenario(name, ora, dart) {
  const diffs = [];
  if (!ora) {
    diffs.push(`${name}: missing in oracle`);
    return diffs;
  }
  if (!dart) {
    diffs.push(`${name}: missing in native output`);
    return diffs;
  }

  const oraTrace = canonicalizeTrace(ora.trace);
  const dartTrace = canonicalizeTrace(dart.trace);

  if (oraTrace.length !== dartTrace.length) {
    diffs.push(
      `${name}: trace length oracle=${oraTrace.length} vs native=${dartTrace.length}`,
    );
  }
  const minLen = Math.min(oraTrace.length, dartTrace.length);
  for (let i = 0; i < minLen; i++) {
    if (oraTrace[i] !== dartTrace[i]) {
      diffs.push(
        `${name}: trace[${i}] oracle="${oraTrace[i]}" vs native="${dartTrace[i]}"`,
      );
      break;
    }
  }

  const oraActive = JSON.stringify(ora.activeScopes);
  const dartActive = JSON.stringify(dart.activeScopes);
  if (oraActive !== dartActive) {
    diffs.push(`${name}: activeScopes oracle=${oraActive} vs native=${dartActive}`);
  }

  const oraSubs = JSON.stringify(ora.subscriptions);
  const dartSubs = JSON.stringify(dart.subscriptions);
  if (oraSubs !== dartSubs) {
    diffs.push(`${name}: subscriptions oracle=${oraSubs} vs native=${dartSubs}`);
  }

  return diffs;
}

const oracle = runJson(
  'node',
  ['--no-warnings', path.join(__dirname, 'simulation_oracle.mjs')],
  __dirname,
);
const dart = runJson(
  'dart',
  ['run', 'packages/coim_bpmn_modeler/tool/simulation_diff_runner.dart', repoRoot],
  repoRoot,
);

const scenarioNames = Object.keys(oracle.scenarios);
let failed = 0;

for (const name of scenarioNames) {
  const diffs = compareScenario(name, oracle.scenarios[name], dart.scenarios[name]);
  if (diffs.length === 0) {
    console.log(
      `PASS ${name} (${oracle.scenarios[name].trace.length} trace events)`,
    );
  } else {
    failed++;
    console.log(`FAIL ${name}:`);
    for (const d of diffs) {
      console.log(`  - ${d}`);
    }
  }
}

console.log(
  `\nSummary: ${scenarioNames.length - failed}/${scenarioNames.length} simulation differential scenarios passed.`,
);

if (verifyOracle) {
  const mutatedTrace = JSON.parse(JSON.stringify(dart.scenarios.simple));
  mutatedTrace.trace.pop();
  const d1 = compareScenario('simple', oracle.scenarios.simple, mutatedTrace);

  const mutatedActive = JSON.parse(JSON.stringify(dart.scenarios.catch_event));
  mutatedActive.activeScopes.push('GhostTask');
  const d2 = compareScenario(
    'catch_event',
    oracle.scenarios.catch_event,
    mutatedActive,
  );

  if (d1.length === 0 || d2.length === 0) {
    console.error(
      `NEGATIVE_CONTROL_FAIL: Expected detection for both trace and scope mutations (d1=${d1.length}, d2=${d2.length})`,
    );
    process.exit(1);
  }
  console.log('NEGATIVE_CONTROL_PASS (detected injected trace + activeScope mutations)');
}

process.exit(failed > 0 ? 1 : 0);
