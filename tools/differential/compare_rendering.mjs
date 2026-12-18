import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(__dirname, '../..');

const verifyOracle = process.argv.includes('--verify-oracle');
let outDir = null;
for (let i = 2; i < process.argv.length; i++) {
  if (process.argv[i] === '--out-dir' && process.argv[i + 1]) {
    outDir = path.resolve(process.argv[++i]);
  }
}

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

const oracleArgs = [path.join(__dirname, 'rendering_oracle.mjs')];
const dartArgs = [
  'run',
  'packages/coim_bpmn_modeler/tool/rendering_diff_runner.dart',
  repoRoot,
];
if (outDir) {
  fs.mkdirSync(outDir, { recursive: true });
  oracleArgs.push('--out-dir', outDir);
  dartArgs.push('--out-dir', outDir);
}

const oracle = runJson('node', oracleArgs, __dirname);
const dart = runJson('dart', dartArgs, repoRoot);

function compareFixture(name, oraFx, dartFx) {
  const failures = [];
  if (!oraFx) {
    failures.push(`${name}: missing in oracle`);
    return failures;
  }
  if (!dartFx) {
    failures.push(`${name}: missing in native SVG output`);
    return failures;
  }
  if (dartFx.hasScriptTag || dartFx.hasJavascriptUri) {
    failures.push(`${name}: unsafe script or javascript: URI detected in SVG`);
  }
  if (!Array.isArray(dartFx.viewBox) || dartFx.viewBox.length !== 4 || dartFx.viewBox[2] <= 0 || dartFx.viewBox[3] <= 0) {
    failures.push(`${name}: invalid SVG viewBox ${JSON.stringify(dartFx.viewBox)}`);
  }

  // Compare every visible element from bpmn-js@18.33.1
  for (const [elId, oEl] of Object.entries(oraFx.elements)) {
    const dEl = dartFx.elements[elId];
    if (!dEl) {
      failures.push(`${name}/${elId} (${oEl.type}): missing in native SVG`);
      continue;
    }

    if (oEl.isLabel) {
      // External label: verify text tokens & anchor proximity
      const oText = (oEl.text || '').trim();
      const dText = (dEl.text || '').trim();
      if (oText && !dText) {
        failures.push(`${name}/${elId}: label text missing (oracle="${oText}")`);
      }
      if (oEl.modelBounds && dEl.modelBounds) {
        const oCx = oEl.modelBounds.x + oEl.modelBounds.width / 2;
        const dCx = dEl.modelBounds.x + dEl.modelBounds.width / 2;
        const dxCenter = Math.abs(oCx - dCx);
        const dy = Math.abs(oEl.modelBounds.y - dEl.modelBounds.y);
        if (dxCenter > 10 || dy > 10) {
          failures.push(
            `${name}/${elId}: label center drift dx=${dxCenter.toFixed(1)}, dy=${dy.toFixed(1)}`,
          );
        }
      }
      continue;
    }

    if (oEl.isConnection) {
      const oPolyPts = oEl.modelBounds;
      const dPolyPts = dEl.svgBounds || dEl.modelBounds;
      if (oPolyPts && dPolyPts) {
        for (const k of ['x', 'y', 'width', 'height']) {
          const diff = Math.abs(oPolyPts[k] - dPolyPts[k]);
          if (diff > 4.0) {
            failures.push(
              `${name}/${elId}: connection ${k} diff=${diff.toFixed(2)} (oracle=${oPolyPts[k]} vs native=${dPolyPts[k]})`,
            );
          }
        }
      }
      if (dEl.primitives.polylines < 1 && dEl.primitives.paths < 1) {
        failures.push(`${name}/${elId}: connection missing stroke geometry`);
      }
    } else {
      // Shapes: compare model bounds + rendered SVG primitive bounds
      for (const k of ['x', 'y', 'width', 'height']) {
        const diff = Math.abs(oEl.modelBounds[k] - dEl.modelBounds[k]);
        if (diff > 2.0) {
          failures.push(
            `${name}/${elId}: shape model ${k} diff=${diff.toFixed(2)} (oracle=${oEl.modelBounds[k]} vs native=${dEl.modelBounds[k]})`,
          );
        }
      }
      if (dEl.svgBounds && oEl.modelBounds) {
        const dx = Math.abs(oEl.modelBounds.x - dEl.svgBounds.x);
        const dy = Math.abs(oEl.modelBounds.y - dEl.svgBounds.y);
        // Allow small stroke/badge overhang (e.g. DataObject arrow at x=5 or rotated Cancel cross)
        if (dx > 15 || dy > 15) {
          failures.push(
            `${name}/${elId}: SVG geometry anchor drift dx=${dx.toFixed(1)}, dy=${dy.toFixed(1)}`,
          );
        }
      }
      // Internal label presence check when oracle rendered <text>
      if (oEl.text && !dEl.text) {
        failures.push(
          `${name}/${elId}: internal shape text missing (oracle="${oEl.text}")`,
        );
      }
    }
  }

  // Reverse check: ensure native SVG does not invent unexpected elements absent from upstream oracle
  for (const [elId, dEl] of Object.entries(dartFx.elements)) {
    if (!oraFx.elements[elId]) {
      failures.push(`${name}/${elId} (${dEl.type}): extra unexpected element in native SVG`);
    }
  }

  // Domain-specific symbol/marker assertions on rich fixtures
  if (name === '01_all_events') {
    const startTimer = dartFx.elements.Start_Timer;
    if (!startTimer || startTimer.primitives.paths < 13) {
      failures.push(`${name}/Start_Timer: expected >= 13 paths (hands + 12 ticks), got ${startTimer?.primitives?.paths}`);
    }
    const startMult = dartFx.elements.Start_Mult;
    if (!startMult || startMult.primitives.paths < 1) {
      failures.push(`${name}/Start_Mult: missing EVENT_MULTIPLE path`);
    }
    const startPMult = dartFx.elements.Start_PMult;
    if (!startPMult || startPMult.primitives.paths < 1) {
      failures.push(`${name}/Start_PMult: missing EVENT_PARALLEL_MULTIPLE path`);
    }
    const bndNonInt = dartFx.elements.Bnd_Timer_NonInt;
    if (!bndNonInt || bndNonInt.primitives.circles < 3) {
      failures.push(`${name}/Bnd_Timer_NonInt: expected >= 3 circles (outer, inner, timer clock)`);
    }
  }
  if (name === '02_all_activities') {
    const svc = dartFx.elements.T_Service;
    if (!svc || svc.primitives.paths < 3) {
      failures.push(`${name}/T_Service: expected 2 gears + multi-instance marker paths, got ${svc?.primitives?.paths}`);
    }
    const recInst = dartFx.elements.T_Receive_Inst;
    if (!recInst || recInst.primitives.circles < 1) {
      failures.push(`${name}/T_Receive_Inst: instantiating ReceiveTask missing circle`);
    }
    const call = dartFx.elements.T_Call;
    if (!call || call.primitives.rects < 2 || call.primitives.paths < 2) {
      failures.push(`${name}/T_Call: expected CallActivity box + sub-process marker box + seq marker`);
    }
  }
  if (name === '03_gateways_pools_lanes') {
    const mfInit = dartFx.elements.MF_Init;
    if (!mfInit || !mfInit.hasMessageEnvelope) {
      failures.push(`${name}/MF_Init: missing initiating message envelope`);
    }
    const mfReply = dartFx.elements.MF_Reply;
    if (!mfReply || !mfReply.hasMessageEnvelope) {
      failures.push(`${name}/MF_Reply: missing non-initiating message envelope`);
    }
    const ebgPar = dartFx.elements.GW_EBG_ParInst;
    if (!ebgPar || ebgPar.primitives.polygons < 1 || ebgPar.primitives.paths < 1) {
      failures.push(`${name}/GW_EBG_ParInst: missing parallel event-based gateway paths`);
    }
  }
  if (name === '04_data_artifacts_colors') {
    const tColor = dartFx.elements.T_Color;
    if (!tColor || !tColor.fillColors.includes('#e0f2fe') || !tColor.strokeColors.includes('#0369a1')) {
      failures.push(`${name}/T_Color: color preservation failed (fills=${tColor?.fillColors}, strokes=${tColor?.strokeColors})`);
    }
    const coll = dartFx.elements.Data_Coll;
    if (!coll || coll.primitives.paths < 2) {
      failures.push(`${name}/Data_Coll: collection DataObject missing collection stripes path`);
    }
    const dataIn = dartFx.elements.Data_In;
    const dataOut = dartFx.elements.Data_Out;
    if (!dataIn || dataIn.primitives.paths < 3 || !dataOut || dataOut.primitives.paths < 2) {
      failures.push(`${name}: DataInput/DataOutput arrow/collection paths incomplete`);
    }
  }

  return failures;
}

const fixtureNames = Object.keys(oracle);
if (fixtureNames.length < 6) {
  console.error(`Expected at least 6 rendering fixtures, found ${fixtureNames.length}`);
  process.exit(1);
}

let failedCount = 0;
for (const name of fixtureNames) {
  const failures = compareFixture(name, oracle[name], dart[name]);
  if (failures.length === 0) {
    console.log(
      `PASS ${name} (oracleElements=${oracle[name].elementCount}, nativeElements=${dart[name].elementCount})`,
    );
  } else {
    failedCount++;
    console.log(`FAIL ${name}:`);
    for (const f of failures.slice(0, 15)) {
      console.log(`  - ${f}`);
    }
  }
}

console.log(
  `\nSummary: ${fixtureNames.length - failedCount}/${fixtureNames.length} rendering regression fixtures passed.`,
);

if (verifyOracle) {
  const mutated = JSON.parse(JSON.stringify(dart['01_all_events']));
  delete mutated.elements.Start_Timer;
  mutated.elements.Start_Msg.modelBounds.x += 40;
  mutated.elements.Spurious_Extra = {
    id: 'Spurious_Extra',
    type: 'bpmn:Task',
    isConnection: false,
    isLabel: false,
    modelBounds: { x: 0, y: 0, width: 100, height: 80 },
  };
  const ncDiffs = compareFixture('01_all_events', oracle['01_all_events'], mutated);
  if (ncDiffs.length < 3) {
    console.error(
      `NEGATIVE_CONTROL_FAIL: Expected >= 3 detected regressions (missing, drift, extra), got ${ncDiffs.length}: ${JSON.stringify(ncDiffs)}`,
    );
    process.exit(1);
  }
  console.log(`NEGATIVE_CONTROL_PASS (detected ${ncDiffs.length} injected rendering regressions)`);
}

process.exit(failedCount > 0 ? 1 : 0);
