import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { BpmnModdle } from 'bpmn-moddle';
import { layoutProcess } from 'bpmn-auto-layout';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(__dirname, '../..');
const upstreamDir = path.join(repoRoot, '.upstream/bpmn-auto-layout/test/fixtures');
const fixtures = JSON.parse(
  fs.readFileSync(path.join(__dirname, 'phase5b_fixtures.json'), 'utf8'),
);

const moddle = new BpmnModdle();
const output = {};

function overlaps(a, b) {
  return (
    a.x < b.x + b.width &&
    a.x + a.width > b.x &&
    a.y < b.y + b.height &&
    a.y + a.height > b.y
  );
}

async function inspectUpstream(name, xml) {
  try {
    const res = await layoutProcess(xml);
    const outXml = typeof res === 'string' ? res : res.xml;
    const { rootElement } = await moddle.fromXML(outXml);

    const shapeIds = [];
    const edgeIds = [];
    let allBoundsPositiveFinite = true;
    let allEdgesHaveMin2Waypoints = true;
    const flowNodesByParent = new Map();

    for (const diag of rootElement.diagrams || []) {
      const plane = diag.plane;
      if (!plane) continue;
      for (const pe of plane.planeElement || []) {
        const el = pe.bpmnElement;
        const id = el?.id;
        if (!id) continue;
        if (pe.$instanceOf('bpmndi:BPMNShape')) {
          shapeIds.push(id);
          const b = pe.bounds;
          if (
            !b ||
            !Number.isFinite(b.x) ||
            !Number.isFinite(b.y) ||
            !Number.isFinite(b.width) ||
            !Number.isFinite(b.height) ||
            b.width <= 0 ||
            b.height <= 0
          ) {
            allBoundsPositiveFinite = false;
          } else if (
            el.$instanceOf('bpmn:FlowNode') &&
            !el.$instanceOf('bpmn:BoundaryEvent')
          ) {
            const pKey = el.$parent?.id || '__root__';
            if (!flowNodesByParent.has(pKey)) flowNodesByParent.set(pKey, []);
            flowNodesByParent.get(pKey).push(b);
          }
        } else if (pe.$instanceOf('bpmndi:BPMNEdge')) {
          edgeIds.push(id);
          const wps = pe.waypoint || [];
          if (
            wps.length < 2 ||
            wps.some((w) => !Number.isFinite(w.x) || !Number.isFinite(w.y))
          ) {
            allEdgesHaveMin2Waypoints = false;
          }
        }
      }
    }

    let siblingFlowNodeOverlapCount = 0;
    for (const list of flowNodesByParent.values()) {
      for (let i = 0; i < list.length; i++) {
        for (let j = i + 1; j < list.length; j++) {
          if (overlaps(list[i], list[j])) siblingFlowNodeOverlapCount++;
        }
      }
    }

    output[name] = {
      supported: true,
      shapeIds: [...new Set(shapeIds)].sort(),
      edgeIds: [...new Set(edgeIds)].sort(),
      allBoundsPositiveFinite,
      allEdgesHaveMin2Waypoints,
      siblingFlowNodeOverlapCount,
    };
  } catch (err) {
    output[name] = {
      supported: false,
      error: String(err?.message || err),
    };
  }
}

for (const [name, xml] of Object.entries(fixtures.autoLayoutFixtures)) {
  await inspectUpstream(name, xml);
}

const upstreamFiles = fs
  .readdirSync(upstreamDir)
  .filter((f) => f.endsWith('.bpmn'))
  .sort();

for (const file of upstreamFiles) {
  const xml = fs.readFileSync(path.join(upstreamDir, file), 'utf8');
  await inspectUpstream(`upstream/${file}`, xml);
}

process.stdout.write(JSON.stringify(output, null, 2));
