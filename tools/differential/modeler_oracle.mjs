import { spawn, spawnSync } from 'node:child_process';
import fs from 'node:fs';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(__dirname, '../..');

const bundlePath = path.join(
  __dirname,
  'node_modules/bpmn-js/dist/bpmn-modeler.development.js',
);
const simpleFixturePath = path.join(
  repoRoot,
  '.upstream/bpmn-js/test/fixtures/bpmn/simple.bpmn',
);

function findChromeBinary() {
  const candidates = [
    process.env.CHROME_BIN,
    '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
    '/Applications/Chromium.app/Contents/MacOS/Chromium',
  ].filter(Boolean);

  for (const candidate of candidates) {
    if (fs.existsSync(candidate)) {
      return candidate;
    }
  }

  for (const name of ['google-chrome', 'google-chrome-stable', 'chromium', 'chromium-browser']) {
    const res = spawnSync('which', [name], { encoding: 'utf8' });
    if (res.status === 0 && res.stdout.trim()) {
      return res.stdout.trim();
    }
  }

  throw new Error(
    'No Chrome/Chromium binary found for bpmn-js@18.33.1 differential oracle (set CHROME_BIN).',
  );
}

// Executed verbatim inside headless Chrome against pinned bpmn-js@18.33.1 (`window.BpmnJS`).
const BROWSER_HARNESS = String.raw`
(async () => {
  const INITIAL_XML = ${'`'}<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
                  xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
                  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
                  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
                  targetNamespace="http://bpmn.io/schema/bpmn"
                  id="Definitions_1">
  <bpmn:process id="Process_1" isExecutable="false">
    <bpmn:startEvent id="StartEvent_1"/>
  </bpmn:process>
  <bpmndi:BPMNDiagram id="BPMNDiagram_1">
    <bpmndi:BPMNPlane id="BPMNPlane_1" bpmnElement="Process_1">
      <bpmndi:BPMNShape id="_BPMNShape_StartEvent_2" bpmnElement="StartEvent_1">
        <dc:Bounds height="36.0" width="36.0" x="173.0" y="102.0"/>
      </bpmndi:BPMNShape>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>${'`'};

  async function withModeler(fn) {
    const container = document.createElement('div');
    container.style.width = '1200px';
    container.style.height = '800px';
    document.body.appendChild(container);
    const m = new window.BpmnJS({ container });
    try {
      return await fn(m);
    } finally {
      m.destroy();
      container.remove();
    }
  }

  function inc(map, key) {
    map[key] = (map[key] || 0) + 1;
  }

  function sortObjectKeys(obj) {
    return Object.fromEntries(
      Object.entries(obj).sort(([a], [b]) => a.localeCompare(b)),
    );
  }

  function sortTuples(arr) {
    return arr
      .slice()
      .sort((a, b) => JSON.stringify(a).localeCompare(JSON.stringify(b)));
  }

  function isInstanceOf(bo, type) {
    return Boolean(bo && typeof bo.$instanceOf === 'function' && bo.$instanceOf(type));
  }

  function collectLanes(laneSet, lanesOut, refsOut) {
    if (!laneSet || !laneSet.lanes) return;
    for (const lane of laneSet.lanes) {
      const refs = lane.flowNodeRef || [];
      lanesOut.push({ flowNodeRefCount: refs.length });
      refsOut.push(
        sortTuples(refs.map((fn) => [fn.$type, fn.name || null])),
      );
      if (lane.childLaneSet) {
        collectLanes(lane.childLaneSet, lanesOut, refsOut);
      }
    }
  }

  function collectContainerStats(container, stats) {
    for (const fe of container.flowElements || []) {
      if (fe.categoryValueRef && fe.categoryValueRef.length) {
        stats.flowElementCategoryRefCount += fe.categoryValueRef.length;
      }
      if (fe.properties) {
        for (const prop of fe.properties) {
          if (prop.name === '__targetRef_placeholder') {
            stats.placeholderProperties++;
          }
        }
      }
      if (fe.dataInputAssociations) {
        for (const assoc of fe.dataInputAssociations) {
          if (assoc.targetRef && assoc.targetRef.name === '__targetRef_placeholder') {
            stats.placeholderAssocRefs++;
          }
        }
      }
      if (isInstanceOf(fe, 'bpmn:SubProcess')) {
        collectContainerStats(fe, stats);
      }
    }
  }

  function snapshotModeler(modeler) {
    const canvas = modeler.get('canvas');
    const er = modeler.get('elementRegistry');
    const defs = modeler.getDefinitions();
    const root = canvas.getRootElement();
    const all = er.getAll();

    const shapeCounts = {};
    const connectionCounts = {};
    let labelCount = 0;
    const connections = [];
    const attachedBoundaries = [];
    let defaultFlowsCount = 0;
    const coloredElements = [];
    const elementInventory = [];
    let extensionAttrCount = 0;
    let extensionElementCount = 0;
    let documentationCount = 0;
    const loopCharacteristicsTypes = [];

    for (const el of all) {
      if (el === root) continue;
      if (el.di && el.di.$type === 'bpmndi:BPMNPlane') continue;

      if (el.type === 'label') {
        labelCount++;
        continue;
      }
      const bo = el.businessObject;
      const di = el.di;
      if (el.waypoints) {
        inc(connectionCounts, el.type);
        connections.push([
          el.source ? el.source.type : null,
          el.type,
          el.target ? el.target.type : null,
        ]);
      } else {
        inc(shapeCounts, el.type);
        if (el.host) {
          const defsList = (bo && bo.eventDefinitions) || [];
          attachedBoundaries.push([
            el.host.type,
            defsList[0] ? defsList[0].$type : null,
          ]);
        }
        if (bo && bo.default) {
          defaultFlowsCount++;
        }
      }

      if (bo) {
        const attrs = bo.$attrs || {};
        for (const k of Object.keys(attrs)) {
          if (!k.startsWith('xmlns')) extensionAttrCount++;
        }
        if (bo.extensionElements && Array.isArray(bo.extensionElements.values)) {
          extensionElementCount += bo.extensionElements.values.length;
        }
        if (Array.isArray(bo.documentation)) {
          documentationCount += bo.documentation.length;
        }
        if (bo.loopCharacteristics && bo.loopCharacteristics.$type) {
          loopCharacteristicsTypes.push([el.type, bo.loopCharacteristics.$type]);
        }

        let exp = null;
        if (isInstanceOf(bo, 'bpmn:SubProcess')) {
          exp = Boolean(di && di.isExpanded);
        } else if (isInstanceOf(bo, 'bpmn:Participant')) {
          exp = Boolean(bo.processRef);
        }
        const cancelAct = isInstanceOf(bo, 'bpmn:BoundaryEvent')
          ? bo.cancelActivity !== false
          : null;
        const isInterr = isInstanceOf(bo, 'bpmn:StartEvent')
          ? bo.isInterrupting !== false
          : null;
        const trigByEv = isInstanceOf(bo, 'bpmn:SubProcess')
          ? Boolean(bo.triggeredByEvent)
          : null;
        const forComp = isInstanceOf(bo, 'bpmn:Activity')
          ? Boolean(bo.isForCompensation)
          : null;
        const isHoriz =
          isInstanceOf(bo, 'bpmn:Participant') || isInstanceOf(bo, 'bpmn:Lane')
            ? !(di && di.isHorizontal === false)
            : null;
        const evDef =
          bo.eventDefinitions && bo.eventDefinitions[0]
            ? bo.eventDefinitions[0].$type
            : null;

        elementInventory.push([
          el.type,
          bo.name || null,
          el.parent ? el.parent.type : null,
          exp,
          cancelAct,
          isInterr,
          trigByEv,
          forComp,
          isHoriz,
          evDef,
          (el.incoming || []).length,
          (el.outgoing || []).length,
        ]);
      }

      if (di) {
        const fill = di.get('color:background-color') || di.get('bioc:fill') || null;
        const stroke = di.get('color:border-color') || di.get('bioc:stroke') || null;
        if (fill || stroke) {
          coloredElements.push({ type: el.type, fill, stroke });
        }
      }
    }

    const flowElements = [];
    const participants = [];
    const lanes = [];
    const laneFlowNodeRefs = [];
    const rootElementTypes = {};
    const stats = {
      flowElementCategoryRefCount: 0,
      placeholderAssocRefs: 0,
      placeholderProperties: 0,
    };
    let categoryCount = 0;
    let categoryValueCount = 0;

    for (const re of defs.rootElements || []) {
      inc(rootElementTypes, re.$type);
      if (re.$type === 'bpmn:Process') {
        collectContainerStats(re, stats);
        for (const fe of re.flowElements || []) {
          flowElements.push([fe.$type, fe.name || null]);
        }
        for (const ls of re.laneSets || []) {
          collectLanes(ls, lanes, laneFlowNodeRefs);
        }
      } else if (re.$type === 'bpmn:Collaboration') {
        for (const p of re.participants || []) {
          participants.push({
            name: p.name || null,
            hasProcessRef: Boolean(p.processRef),
          });
        }
        for (const mf of re.messageFlows || []) {
          flowElements.push([mf.$type, mf.name || null]);
        }
      } else if (re.$type === 'bpmn:Category') {
        categoryCount++;
        categoryValueCount += (re.categoryValue || []).length;
      }
    }

    let diShapeCount = 0;
    let diEdgeCount = 0;
    const planeRootTypes = [];
    for (const d of defs.diagrams || []) {
      const plane = d.plane;
      planeRootTypes.push(plane && plane.bpmnElement ? plane.bpmnElement.$type : null);
      const seenDi = new Set();
      for (const pe of (plane && plane.planeElement) || []) {
        const refId = (pe.bpmnElement && pe.bpmnElement.id) || pe.id || '';
        const diKey = pe.$type + ':' + refId;
        if (seenDi.has(diKey)) continue;
        seenDi.add(diKey);
        if (pe.$type === 'bpmndi:BPMNShape') diShapeCount++;
        if (pe.$type === 'bpmndi:BPMNEdge') diEdgeCount++;
      }
    }

    return {
      rootType: root.type,
      diagramCount: (defs.diagrams || []).length,
      planeRootTypes: planeRootTypes.sort(),
      shapeCounts: sortObjectKeys(shapeCounts),
      connectionCounts: sortObjectKeys(connectionCounts),
      labelCount,
      flowElements: sortTuples(flowElements),
      elementInventory: sortTuples(elementInventory),
      participants: sortTuples(participants),
      lanes: sortTuples(lanes),
      laneFlowNodeRefs: sortTuples(laneFlowNodeRefs),
      dataInputPlaceholders: {
        associationRefs: stats.placeholderAssocRefs,
        activityProperties: stats.placeholderProperties,
      },
      categoryCount,
      categoryValueCount,
      flowElementCategoryRefCount: stats.flowElementCategoryRefCount,
      extensionAttrCount,
      extensionElementCount,
      documentationCount,
      loopCharacteristicsTypes: sortTuples(loopCharacteristicsTypes),
      rootElementTypes: sortObjectKeys(rootElementTypes),
      connections: sortTuples(connections),
      attachedBoundaries: sortTuples(attachedBoundaries),
      defaultFlowsCount,
      coloredElements: sortTuples(coloredElements),
      diShapeCount,
      diEdgeCount,
    };
  }

  // ---- Scenarios 1-22 ----

  async function runScenario1() {
    return withModeler(async (m) => {
      await m.importXML(INITIAL_XML);
      const modeling = m.get('modeling');
      const er = m.get('elementRegistry');
      const cs = m.get('commandStack');

      const start = er.get('StartEvent_1');
      const task = modeling.appendShape(start, { type: 'bpmn:Task' }, { x: 320, y: 120 });
      modeling.updateLabel(task, 'Review');
      const gw = modeling.appendShape(task, { type: 'bpmn:ExclusiveGateway' }, { x: 470, y: 120 });
      modeling.updateLabel(gw, 'OK?');
      const end = modeling.appendShape(gw, { type: 'bpmn:EndEvent' }, { x: 600, y: 120 });
      modeling.updateLabel(end, 'Done');
      modeling.updateProperties(gw, { default: gw.outgoing[0].businessObject });

      const beforeUndo = snapshotModeler(m);
      cs.undo();
      const afterUndoDefault = snapshotModeler(m);
      cs.redo();
      const afterRedoDefault = snapshotModeler(m);
      await m.saveXML({ format: true });

      return { beforeUndo, afterUndoDefault, afterRedoDefault };
    });
  }

  async function runScenario2() {
    return withModeler(async (m) => {
      await m.importXML(INITIAL_XML);
      const modeling = m.get('modeling');
      const er = m.get('elementRegistry');
      const bpmnReplace = m.get('bpmnReplace');
      const bpmnFactory = m.get('bpmnFactory');

      const start = er.get('StartEvent_1');
      let task = modeling.appendShape(start, { type: 'bpmn:Task' }, { x: 320, y: 120 });
      modeling.updateLabel(task, 'Handle');
      const doc = bpmnFactory.create('bpmn:Documentation', { text: 'Handle order' });
      const loop = bpmnFactory.create('bpmn:StandardLoopCharacteristics', {
        testBefore: true,
      });
      modeling.updateProperties(task, {
        documentation: [doc],
        loopCharacteristics: loop,
      });
      modeling.appendShape(task, { type: 'bpmn:EndEvent' }, { x: 470, y: 120 });

      task = bpmnReplace.replaceElement(task, { type: 'bpmn:UserTask' });
      task = bpmnReplace.replaceElement(task, { type: 'bpmn:ServiceTask' });

      return snapshotModeler(m);
    });
  }

  async function runScenario3() {
    return withModeler(async (m) => {
      await m.importXML(INITIAL_XML);
      const modeling = m.get('modeling');
      const er = m.get('elementRegistry');
      const canvas = m.get('canvas');

      const start = er.get('StartEvent_1');
      modeling.appendShape(start, { type: 'bpmn:Task' }, { x: 320, y: 120 });

      const pool = modeling.createShape(
        { type: 'bpmn:Participant' },
        { x: 350, y: 150 },
        canvas.getRootElement(),
      );
      modeling.updateLabel(pool, 'Team A');
      const bottomLane = modeling.addLane(pool, 'bottom');
      modeling.splitLane(bottomLane, 2);

      const withLanes = snapshotModeler(m);

      modeling.removeShape(pool);
      const afterPoolDeleted = snapshotModeler(m);

      return { withLanes, afterPoolDeleted };
    });
  }

  async function runScenario4() {
    return withModeler(async (m) => {
      await m.importXML(INITIAL_XML);
      const modeling = m.get('modeling');
      const er = m.get('elementRegistry');
      const cs = m.get('commandStack');

      const start = er.get('StartEvent_1');
      const work = modeling.appendShape(start, { type: 'bpmn:Task' }, { x: 320, y: 120 });
      modeling.updateLabel(work, 'Work');
      const fallback = modeling.createShape(
        { type: 'bpmn:Task' },
        { x: 480, y: 260 },
        start.parent,
      );
      modeling.updateLabel(fallback, 'Fallback');

      const boundary = modeling.createShape(
        {
          type: 'bpmn:BoundaryEvent',
          eventDefinitionType: 'bpmn:TimerEventDefinition',
        },
        { x: work.x + work.width, y: work.y + work.height },
        work,
        { attach: true },
      );
      const boundaryConn = modeling.connect(boundary, fallback);
      const extraTask = modeling.createShape(
        { type: 'bpmn:Task' },
        { x: 640, y: 260 },
        start.parent,
      );
      modeling.reconnectEnd(boundaryConn, extraTask, {
        x: extraTask.x,
        y: extraTask.y + extraTask.height / 2,
      });
      const attachedSnapshot = snapshotModeler(m);

      modeling.removeShape(boundary);
      const afterDelete = snapshotModeler(m);

      cs.undo();
      const afterUndo = snapshotModeler(m);

      return { attachedSnapshot, afterDelete, afterUndo };
    });
  }

  async function runScenario5() {
    return withModeler(async (m) => {
      const xml = await (await fetch('/fixture/simple.bpmn')).text();
      await m.importXML(xml);
      const modeling = m.get('modeling');
      const er = m.get('elementRegistry');

      const sub = er.get('SubProcess_1');
      modeling.updateProperties(sub, {
        name: 'Updated Sub',
        di: {
          'color:background-color': '#bbdefb',
          'color:border-color': '#000080',
        },
      });
      const start = er.get('StartEvent_1');
      modeling.moveElements([start], { x: 20, y: 10 });
      await m.saveXML({ format: true });

      return snapshotModeler(m);
    });
  }

  async function runScenario6() {
    return withModeler(async (m) => {
      await m.importXML(INITIAL_XML);
      const modeling = m.get('modeling');
      const er = m.get('elementRegistry');
      const rules = m.get('bpmnRules');
      const diagramRules = m.get('rules');
      const ef = m.get('elementFactory');
      const canvas = m.get('canvas');

      const root = canvas.getRootElement();
      const start = er.get('StartEvent_1');
      const task1 = modeling.createShape({ type: 'bpmn:Task' }, { x: 260, y: 120 }, root);
      const task2 = modeling.createShape({ type: 'bpmn:Task' }, { x: 420, y: 120 }, root);
      const end = modeling.createShape({ type: 'bpmn:EndEvent' }, { x: 560, y: 120 }, root);
      const ebg = modeling.createShape({ type: 'bpmn:EventBasedGateway' }, { x: 260, y: 260 }, root);
      const recv = modeling.createShape({ type: 'bpmn:ReceiveTask' }, { x: 420, y: 260 }, root);
      const timerCatch = modeling.createShape(
        { type: 'bpmn:IntermediateCatchEvent', eventDefinitionType: 'bpmn:TimerEventDefinition' },
        { x: 420, y: 340 },
        root,
      );
      const linkCatch = modeling.createShape(
        { type: 'bpmn:IntermediateCatchEvent', eventDefinitionType: 'bpmn:LinkEventDefinition' },
        { x: 540, y: 340 },
        root,
      );
      const sub = modeling.createShape(
        { type: 'bpmn:SubProcess', isExpanded: true },
        { x: 420, y: 500 },
        root,
      );
      const subTask = modeling.createShape({ type: 'bpmn:Task' }, { x: 420, y: 500 }, sub);
      const dataObj = modeling.createShape({ type: 'bpmn:DataObjectReference' }, { x: 160, y: 260 }, root);
      const ann = modeling.createShape({ type: 'bpmn:TextAnnotation' }, { x: 260, y: 40 }, root);
      const errorB = ef.createShape({
        type: 'bpmn:BoundaryEvent',
        eventDefinitionType: 'bpmn:ErrorEventDefinition',
      });
      const timerB = ef.createShape({
        type: 'bpmn:BoundaryEvent',
        eventDefinitionType: 'bpmn:TimerEventDefinition',
      });

      const conn = (a, b) => {
        const res = rules.canConnect(a, b);
        return res ? res.type : null;
      };

      return {
        startToTask: conn(start, task1),
        taskToStart: conn(task1, start),
        endToTask: conn(end, task1),
        taskToEnd: conn(task1, end),
        taskToSubTaskCrossScope: conn(task1, subTask),
        ebgToTask: conn(ebg, task1),
        ebgToRecv: conn(ebg, recv),
        ebgToTimer: conn(ebg, timerCatch),
        ebgToLink: conn(ebg, linkCatch),
        dataToTask: conn(dataObj, task1),
        taskToData: conn(task1, dataObj),
        taskToAnn: conn(task1, ann),
        annToData: conn(ann, dataObj),
        attachErrorAtEdge: rules.canAttach(errorB, task1, null, { x: task1.x + task1.width, y: task1.y + task1.height }),
        attachErrorAtCenter: rules.canAttach(errorB, task1, null, { x: task1.x + task1.width / 2, y: task1.y + task1.height / 2 }),
        dropErrorOnProcess: rules.canDrop(errorB, root),
        dropTimerNonCancelingOnProcess: (() => {
          timerB.businessObject.cancelActivity = false;
          return rules.canDrop(timerB, root);
        })(),
        resizeTask: Boolean(rules.canResize(task1)),
        resizeSubValid: Boolean(rules.canResize(sub, { x: sub.x, y: sub.y, width: 140, height: 120 })),
        resizeSubTooSmall: Boolean(rules.canResize(sub, { x: sub.x, y: sub.y, width: 60, height: 50 })),
        resizeAnnEast: Boolean(rules.canResize(ann, null, 'e')),
        resizeAnnNorth: Boolean(rules.canResize(ann, null, 'n')),
        autoResizeSubProcess: Boolean(diagramRules.allowed('element.autoResize', { elements: [task1], target: sub })),
        autoResizeRoot: Boolean(diagramRules.allowed('element.autoResize', { elements: [task1], target: root })),
      };
    });
  }

  async function runScenario7() {
    return withModeler(async (m) => {
      await m.importXML(INITIAL_XML);
      const modeling = m.get('modeling');
      const er = m.get('elementRegistry');
      const cs = m.get('commandStack');

      const start = er.get('StartEvent_1');
      modeling.appendShape(start, { type: 'bpmn:EndEvent' }, { x: 450, y: 120 });
      const flow = start.outgoing[0];
      const midX = (flow.waypoints[0].x + flow.waypoints[flow.waypoints.length - 1].x) / 2;
      const midY = (flow.waypoints[0].y + flow.waypoints[flow.waypoints.length - 1].y) / 2;
      const midTask = modeling.createShape({ type: 'bpmn:Task' }, { x: midX, y: midY + 120 }, start.parent);
      modeling.moveElements([midTask], { x: 0, y: -120 }, start.parent);
      const afterDrop = snapshotModeler(m);
      cs.undo();
      const afterUndo = snapshotModeler(m);
      return { afterDrop, afterUndo };
    });
  }

  async function runScenario8() {
    return withModeler(async (m) => {
      await m.importXML(INITIAL_XML);
      const modeling = m.get('modeling');
      const canvas = m.get('canvas');

      const root = canvas.getRootElement();
      const task = modeling.createShape({ type: 'bpmn:Task' }, { x: 300, y: 200 }, root);
      const timer = modeling.createShape(
        { type: 'bpmn:IntermediateCatchEvent', eventDefinitionType: 'bpmn:TimerEventDefinition' },
        { x: 500, y: 200 },
        root,
      );
      modeling.moveElements([timer], { x: task.x + task.width - (timer.x + timer.width / 2), y: task.y + task.height - (timer.y + timer.height / 2) }, task, { attach: true });
      const attached = task.attachers[0];
      const afterAttach = snapshotModeler(m);
      modeling.moveElements([attached], { x: 140, y: 140 }, root);
      const afterDetach = snapshotModeler(m);
      return { afterAttach, afterDetach };
    });
  }

  async function runScenario9() {
    return withModeler(async (m) => {
      await m.importXML(INITIAL_XML);
      const modeling = m.get('modeling');
      const er = m.get('elementRegistry');
      const cs = m.get('commandStack');

      const start = er.get('StartEvent_1');
      const t1 = modeling.appendShape(start, { type: 'bpmn:Task' }, { x: 300, y: 120 });
      modeling.updateLabel(t1, 'Middle');
      const end = modeling.appendShape(t1, { type: 'bpmn:EndEvent' }, { x: 460, y: 120 });
      modeling.updateLabel(end, 'Finish');

      modeling.removeShape(t1);
      const afterRemove = snapshotModeler(m);
      cs.undo();
      const afterUndo = snapshotModeler(m);
      return { afterRemove, afterUndo };
    });
  }

  async function runScenario10() {
    return withModeler(async (m) => {
      await m.importXML(INITIAL_XML);
      const modeling = m.get('modeling');
      const canvas = m.get('canvas');

      const pool = modeling.createShape({ type: 'bpmn:Participant' }, { x: 400, y: 200 }, canvas.getRootElement());
      const lane2 = modeling.addLane(pool, 'bottom');
      modeling.splitLane(lane2, 2);
      const lane1 = pool.children.find((c) => c.type === 'bpmn:Lane' && c.y < lane2.y);

      const t = modeling.createShape(
        { type: 'bpmn:Task' },
        { x: lane1.x + lane1.width / 2, y: lane1.y + lane1.height / 2 },
        lane1,
      );
      modeling.updateLabel(t, 'TopTask');
      const inFirstLane = snapshotModeler(m);

      modeling.moveElements([t], { x: 0, y: lane2.y + 30 - t.y }, pool);
      const inSecondLane = snapshotModeler(m);
      return { inFirstLane, inSecondLane };
    });
  }

  async function runScenario11() {
    return withModeler(async (m) => {
      await m.importXML(INITIAL_XML);
      const modeling = m.get('modeling');
      const canvas = m.get('canvas');

      const pool = modeling.createShape({ type: 'bpmn:Participant' }, { x: 400, y: 200 }, canvas.getRootElement());
      const bottom = modeling.addLane(pool, 'bottom');
      modeling.resizeLane(bottom, {
        x: bottom.x,
        y: bottom.y - 30,
        width: bottom.width,
        height: bottom.height + 30,
      }, true);
      const balanced = snapshotModeler(m);

      modeling.resizeLane(bottom, {
        x: bottom.x,
        y: bottom.y,
        width: bottom.width,
        height: bottom.height + 40,
      }, false);
      const spaced = snapshotModeler(m);
      return { balanced, spaced };
    });
  }

  async function runScenario12() {
    return withModeler(async (m) => {
      await m.importXML(INITIAL_XML);
      const modeling = m.get('modeling');
      const er = m.get('elementRegistry');
      const bpmnReplace = m.get('bpmnReplace');
      const canvas = m.get('canvas');

      const start = er.get('StartEvent_1');
      const t = modeling.appendShape(start, { type: 'bpmn:Task' }, { x: 320, y: 120 });
      const sub = bpmnReplace.replaceElement(t, { type: 'bpmn:SubProcess', isExpanded: true });
      const expandedSnap = snapshotModeler(m);

      modeling.toggleCollapse(sub);
      const collapsedSnap = snapshotModeler(m);

      const subPlane = er.get(sub.id + '_plane');
      canvas.setRootElement(subPlane);
      const planeActiveRootType = canvas.getRootElement().type;

      const subStart = subPlane.children.find((c) => c.type === 'bpmn:StartEvent');
      modeling.appendShape(subStart, { type: 'bpmn:Task' }, { x: subStart.x + 120, y: subStart.y + 18 });
      const afterEditInPlane = snapshotModeler(m);

      canvas.setRootElement(er.get('Process_1'));
      modeling.toggleCollapse(sub);
      const reExpandedSnap = snapshotModeler(m);

      return {
        expandedSnap,
        collapsedSnap,
        planeActiveRootType,
        afterEditInPlane,
        reExpandedSnap,
      };
    });
  }

  async function runScenario13() {
    return withModeler(async (m) => {
      await m.importXML(INITIAL_XML);
      const modeling = m.get('modeling');
      const er = m.get('elementRegistry');

      const start = er.get('StartEvent_1');
      const sub = modeling.createShape({ type: 'bpmn:SubProcess', isExpanded: true }, { x: 400, y: 200 }, start.parent);
      const inner = modeling.createShape({ type: 'bpmn:Task' }, { x: 400, y: 200 }, sub);
      modeling.updateLabel(inner, 'Inner');
      modeling.createShape({ type: 'bpmn:EndEvent' }, { x: 680, y: 200 }, start.parent);
      modeling.connect(start, sub);
      modeling.toggleCollapse(sub);
      return snapshotModeler(m);
    });
  }

  async function runScenario14() {
    return withModeler(async (m) => {
      await m.importXML(INITIAL_XML);
      const modeling = m.get('modeling');
      const bpmnReplace = m.get('bpmnReplace');
      const ef = m.get('elementFactory');
      const canvas = m.get('canvas');

      const p1 = modeling.createShape(ef.createParticipantShape(), { x: 400, y: 150 }, canvas.getRootElement());
      modeling.updateLabel(p1, 'Sender');
      const p2 = modeling.createShape(ef.createParticipantShape(), { x: 400, y: 450 }, canvas.getRootElement());
      modeling.updateLabel(p2, 'Receiver');
      const t1 = modeling.createShape({ type: 'bpmn:Task' }, { x: 350, y: 150 }, p1);
      const t2 = modeling.createShape({ type: 'bpmn:Task' }, { x: 350, y: 450 }, p2);
      modeling.connect(t1, t2);
      const beforeCollapse = snapshotModeler(m);

      bpmnReplace.replaceElement(p2, { type: 'bpmn:Participant', isExpanded: false });
      const afterCollapse = snapshotModeler(m);
      return { beforeCollapse, afterCollapse };
    });
  }

  async function runScenario15() {
    return withModeler(async (m) => {
      await m.importXML(INITIAL_XML);
      const modeling = m.get('modeling');
      const er = m.get('elementRegistry');

      const start = er.get('StartEvent_1');
      const ebg = modeling.appendShape(start, { type: 'bpmn:EventBasedGateway' }, { x: 280, y: 120 });
      const recv = modeling.createShape({ type: 'bpmn:ReceiveTask' }, { x: 440, y: 120 }, start.parent);
      modeling.createShape(
        { type: 'bpmn:BoundaryEvent', eventDefinitionType: 'bpmn:TimerEventDefinition' },
        { x: recv.x + recv.width, y: recv.y + recv.height },
        recv,
        { attach: true },
      );
      modeling.connect(ebg, recv);
      return snapshotModeler(m);
    });
  }

  async function runScenario16() {
    return withModeler(async (m) => {
      await m.importXML(INITIAL_XML);
      const modeling = m.get('modeling');
      const er = m.get('elementRegistry');
      const cs = m.get('commandStack');

      const start = er.get('StartEvent_1');
      const task = modeling.appendShape(start, { type: 'bpmn:Task' }, { x: 340, y: 120 });
      modeling.updateLabel(task, 'Process Order');
      const dataObj = modeling.createShape({ type: 'bpmn:DataObjectReference' }, { x: 340, y: 260 }, start.parent);
      modeling.updateLabel(dataObj, 'OrderForm');
      const inAssoc = modeling.connect(dataObj, task);
      const withDataIn = snapshotModeler(m);

      const saved = await m.saveXML({ format: true });
      const reimportedSnap = await withModeler(async (m2) => {
        await m2.importXML(saved.xml);
        return snapshotModeler(m2);
      });

      modeling.removeConnection(inAssoc);
      const afterDelete = snapshotModeler(m);
      cs.undo();
      const afterUndo = snapshotModeler(m);
      return { withDataIn, reimportedSnap, afterDelete, afterUndo };
    });
  }

  async function runScenario17() {
    return withModeler(async (m) => {
      await m.importXML(INITIAL_XML);
      const modeling = m.get('modeling');
      const ef = m.get('elementFactory');
      const canvas = m.get('canvas');

      modeling.createShape(ef.createParticipantShape(), { x: 400, y: 150 }, canvas.getRootElement());
      const ds = modeling.createShape({ type: 'bpmn:DataStoreReference' }, { x: 750, y: 150 }, canvas.getRootElement());
      modeling.updateLabel(ds, 'MainDB');
      return snapshotModeler(m);
    });
  }

  async function runScenario18() {
    return withModeler(async (m) => {
      await m.importXML(INITIAL_XML);
      const modeling = m.get('modeling');
      const er = m.get('elementRegistry');

      const start = er.get('StartEvent_1');
      const task = modeling.appendShape(start, { type: 'bpmn:Task' }, { x: 300, y: 120 });
      const compB = modeling.createShape(
        { type: 'bpmn:BoundaryEvent', eventDefinitionType: 'bpmn:CompensateEventDefinition' },
        { x: task.x + 20, y: task.y + task.height },
        task,
        { attach: true },
      );
      const undo1 = modeling.createShape({ type: 'bpmn:Task' }, { x: 300, y: 260 }, start.parent);
      modeling.updateLabel(undo1, 'Rollback1');
      const undo2 = modeling.createShape({ type: 'bpmn:Task' }, { x: 460, y: 260 }, start.parent);
      modeling.updateLabel(undo2, 'Rollback2');

      const assoc = modeling.connect(compB, undo1);
      const linkedFirst = snapshotModeler(m);
      modeling.reconnectEnd(assoc, undo2, { x: undo2.x + undo2.width / 2, y: undo2.y });
      const afterReconnect = snapshotModeler(m);
      modeling.removeConnection(assoc);
      const afterDelete = snapshotModeler(m);
      return { linkedFirst, afterReconnect, afterDelete };
    });
  }

  async function runScenario19() {
    return withModeler(async (m) => {
      await m.importXML(INITIAL_XML);
      const modeling = m.get('modeling');
      const er = m.get('elementRegistry');

      const start = er.get('StartEvent_1');
      const task = modeling.appendShape(start, { type: 'bpmn:Task' }, { x: 320, y: 120 });
      modeling.updateLabel(task, 'GroupedTask');
      const group = modeling.createShape(
        { type: 'bpmn:Group' },
        { x: task.x + task.width / 2, y: task.y + task.height / 2 },
        start.parent,
      );
      modeling.updateLabel(group, 'AuditScope');
      const withGroup = snapshotModeler(m);
      modeling.removeShape(group);
      const afterRemove = snapshotModeler(m);
      return { withGroup, afterRemove };
    });
  }

  async function runScenario20() {
    return withModeler(async (m) => {
      await m.importXML(INITIAL_XML);
      const modeling = m.get('modeling');
      const er = m.get('elementRegistry');
      const bpmnReplace = m.get('bpmnReplace');

      let start = er.get('StartEvent_1');
      start = bpmnReplace.replaceElement(start, {
        type: 'bpmn:StartEvent',
        eventDefinitionType: 'bpmn:MessageEventDefinition',
      });
      let gw = modeling.createShape({ type: 'bpmn:ExclusiveGateway' }, { x: 300, y: 120 }, start.parent);
      gw = bpmnReplace.replaceElement(gw, { type: 'bpmn:ParallelGateway' });
      gw = bpmnReplace.replaceElement(gw, { type: 'bpmn:InclusiveGateway' });
      gw = bpmnReplace.replaceElement(gw, { type: 'bpmn:EventBasedGateway' });

      let task = modeling.createShape({ type: 'bpmn:Task' }, { x: 460, y: 120 }, start.parent);
      task = bpmnReplace.replaceElement(task, { type: 'bpmn:SendTask' });
      task = bpmnReplace.replaceElement(task, { type: 'bpmn:BusinessRuleTask' });
      task = bpmnReplace.replaceElement(task, { type: 'bpmn:CallActivity' });
      task = bpmnReplace.replaceElement(task, { type: 'bpmn:AdHocSubProcess', isExpanded: true });

      let end = modeling.createShape({ type: 'bpmn:EndEvent' }, { x: 700, y: 120 }, start.parent);
      end = bpmnReplace.replaceElement(end, {
        type: 'bpmn:EndEvent',
        eventDefinitionType: 'bpmn:TerminateEventDefinition',
      });
      return snapshotModeler(m);
    });
  }

  async function runScenario21() {
    return withModeler(async (m) => {
      await m.importXML(INITIAL_XML);
      const modeling = m.get('modeling');
      const er = m.get('elementRegistry');
      const copyPaste = m.get('copyPaste');
      const cs = m.get('commandStack');

      const start = er.get('StartEvent_1');
      const t = modeling.appendShape(start, { type: 'bpmn:Task' }, { x: 300, y: 120 });
      modeling.updateLabel(t, 'CopyMe');
      const gw = modeling.appendShape(t, { type: 'bpmn:ExclusiveGateway' }, { x: 450, y: 120 });
      modeling.updateLabel(gw, 'Branch');
      const end = modeling.appendShape(gw, { type: 'bpmn:EndEvent' }, { x: 600, y: 120 });
      modeling.updateProperties(gw, { default: gw.outgoing[0].businessObject });

      copyPaste.copy([t, gw, end]);
      copyPaste.paste({ element: start.parent, point: { x: 380, y: 340 } });
      const afterPaste = snapshotModeler(m);
      cs.undo();
      const afterUndo = snapshotModeler(m);
      return { afterPaste, afterUndo };
    });
  }

  function makePrng(seed) {
    let state = seed >>> 0;
    return () => {
      state = (Math.imul(1664525, state) + 1013904223) >>> 0;
      return state / 4294967296;
    };
  }

  async function runScenario22() {
    const seeds = [101, 202, 303];
    const traces = {};

    for (const seed of seeds) {
      traces['seed_' + seed] = await withModeler(async (m) => {
        const rand = makePrng(seed);
        await m.importXML(INITIAL_XML);
        const modeling = m.get('modeling');
        const er = m.get('elementRegistry');
        const bpmnReplace = m.get('bpmnReplace');
        const cs = m.get('commandStack');

        const root = () => er.get('Process_1');
        const shapes = [er.get('StartEvent_1')];

        for (let step = 0; step < 12; step++) {
          const choice = Math.floor(rand() * 4);
          const anchor = shapes[Math.floor(rand() * shapes.length)];
          if (choice === 0 && anchor && anchor.type !== 'bpmn:EndEvent') {
            const types = ['bpmn:Task', 'bpmn:UserTask', 'bpmn:ServiceTask', 'bpmn:ExclusiveGateway'];
            const targetType = types[Math.floor(rand() * types.length)];
            const created = modeling.appendShape(
              anchor,
              { type: targetType },
              { x: 240 + step * 90, y: 120 + (step % 3) * 80 },
            );
            modeling.updateLabel(created, 'Step_' + seed + '_' + step);
            shapes.push(created);
          } else if (choice === 1 && anchor) {
            modeling.updateLabel(anchor, 'Renamed_' + step);
          } else if (choice === 2 && anchor && anchor.type === 'bpmn:Task') {
            const rep = bpmnReplace.replaceElement(anchor, { type: 'bpmn:ScriptTask' });
            const idx = shapes.indexOf(anchor);
            if (idx !== -1) shapes[idx] = rep;
          } else {
            const created = modeling.createShape(
              { type: 'bpmn:Task' },
              { x: 220 + step * 80, y: 340 },
              root(),
            );
            modeling.updateLabel(created, 'Free_' + seed + '_' + step);
            shapes.push(created);
          }
        }

        const endSnap = snapshotModeler(m);
        cs.undo();
        cs.undo();
        const afterUndo2 = snapshotModeler(m);
        cs.redo();
        cs.redo();
        const afterRedo2 = snapshotModeler(m);

        const saved = await m.saveXML({ format: true });
        const reimported = await withModeler(async (reimp) => {
          await reimp.importXML(saved.xml);
          return snapshotModeler(reimp);
        });

        return { endSnap, afterUndo2, afterRedo2, reimported };
      });
    }

    return traces;
  }

  try {
    const results = {
      append_label_undo_redo: await runScenario1(),
      replace_morph_preserve: await runScenario2(),
      collaboration_lanes_lifecycle: await runScenario3(),
      boundary_attach_and_reconnect: await runScenario4(),
      import_complex_mutate_save: await runScenario5(),
      rules_rejection_matrix: await runScenario6(),
      drop_on_flow_insert_and_undo: await runScenario7(),
      attach_and_detach_intermediate_events: await runScenario8(),
      remove_element_flow_stitching: await runScenario9(),
      lane_flow_node_refs_and_nested_lanes: await runScenario10(),
      lane_resize_balanced_and_space: await runScenario11(),
      subprocess_collapse_expand_drilldown: await runScenario12(),
      subprocess_collapse_connection_reconnect: await runScenario13(),
      participant_collapse_message_flow_reconnect: await runScenario14(),
      event_based_gateway_and_receive_task: await runScenario15(),
      data_object_and_data_input_output_associations: await runScenario16(),
      data_store_collaboration_reparenting: await runScenario17(),
      compensation_boundary_lifecycle: await runScenario18(),
      group_category_value_refs: await runScenario19(),
      replace_morph_all_categories: await runScenario20(),
      copy_paste_connected_subgraph: await runScenario21(),
      seeded_randomized_command_sequences: await runScenario22(),
    };
    await fetch('/result', {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify(results),
    });
  } catch (err) {
    await fetch('/error', {
      method: 'POST',
      headers: { 'content-type': 'text/plain' },
      body: (err && err.stack) ? err.stack : String(err),
    });
  }
})();
`;

const chromeBin = findChromeBinary();
const bundleBytes = fs.readFileSync(bundlePath);
const simpleFixtureBytes = fs.readFileSync(simpleFixturePath);
const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'bpmn-oracle-chrome-'));

let chromeProc = null;
let settled = false;
let resultJson = null;
let errorText = null;

function shutdown(code) {
  if (chromeProc && chromeProc.exitCode === null && chromeProc.signalCode === null) {
    try {
      chromeProc.kill('SIGTERM');
    } catch {}
  } else {
    try {
      fs.rmSync(tmpDir, { recursive: true, force: true });
    } catch {}
    if (errorText) {
      console.error(errorText);
      process.exit(code);
    } else if (resultJson !== null) {
      process.stdout.write(resultJson, () => process.exit(code));
      return;
    }
    process.exit(code);
  }
}

const server = http.createServer((req, res) => {
  if (req.url === '/bpmn-modeler.development.js') {
    res.writeHead(200, { 'content-type': 'application/javascript; charset=utf-8' });
    res.end(bundleBytes);
    return;
  }
  if (req.url === '/fixture/simple.bpmn') {
    res.writeHead(200, { 'content-type': 'application/xml; charset=utf-8' });
    res.end(simpleFixtureBytes);
    return;
  }
  if (req.url === '/result' && req.method === 'POST') {
    const chunks = [];
    req.on('data', (c) => chunks.push(c));
    req.on('end', () => {
      resultJson = Buffer.concat(chunks).toString('utf8');
      res.writeHead(200);
      res.end('ok');
      settled = true;
      server.close();
      shutdown(0);
    });
    return;
  }
  if (req.url === '/error' && req.method === 'POST') {
    const chunks = [];
    req.on('data', (c) => chunks.push(c));
    req.on('end', () => {
      errorText = Buffer.concat(chunks).toString('utf8');
      res.writeHead(200);
      res.end('ok');
      settled = true;
      server.close();
      shutdown(1);
    });
    return;
  }
  res.writeHead(200, { 'content-type': 'text/html; charset=utf-8' });
  res.end(`<!doctype html>
<html>
<head><meta charset="utf-8"><title>bpmn-js 18.33.1 oracle</title></head>
<body>
<script src="/bpmn-modeler.development.js"></script>
<script>${BROWSER_HARNESS}</script>
</body>
</html>`);
});

await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
const port = server.address().port;

chromeProc = spawn(
  chromeBin,
  [
    '--headless=new',
    '--disable-gpu',
    '--no-first-run',
    '--no-default-browser-check',
    '--no-sandbox',
    '--disable-dev-shm-usage',
    `--user-data-dir=${tmpDir}`,
    `http://127.0.0.1:${port}/`,
  ],
  { stdio: ['ignore', 'ignore', 'pipe'] },
);

const chromeStderr = [];
chromeProc.stderr.on('data', (c) => chromeStderr.push(c.toString('utf8')));

const timeout = setTimeout(() => {
  if (!settled) {
    errorText = 'Timed out after 45s waiting for Chrome bpmn-js@18.33.1 oracle.\n' + chromeStderr.join('');
    settled = true;
    server.close();
    shutdown(1);
  }
}, 45000);

chromeProc.on('exit', (code, signal) => {
  clearTimeout(timeout);
  try {
    fs.rmSync(tmpDir, { recursive: true, force: true });
  } catch {}
  if (!settled) {
    settled = true;
    server.close();
    console.error(
      `Chrome exited prematurely (code=${code}, signal=${signal}):\n${chromeStderr.join('')}`,
    );
    process.exit(1);
  }
  if (errorText) {
    console.error(errorText);
    process.exit(1);
  }
  if (resultJson !== null) {
    process.stdout.write(resultJson, () => process.exit(0));
    return;
  }
  process.exit(1);
});
