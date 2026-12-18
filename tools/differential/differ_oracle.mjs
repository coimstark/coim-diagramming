import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { BpmnModdle } from 'bpmn-moddle';
import { diff } from 'bpmn-js-differ';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(__dirname, '../..');
const upstreamDiffFixtures = path.join(
  repoRoot,
  '.upstream/bpmn-js-differ/test/fixtures',
);
const fixtures = JSON.parse(
  fs.readFileSync(path.join(__dirname, 'phase5b_fixtures.json'), 'utf8'),
);

const UPSTREAM_PAIRS = {
  upstream_add: ['add/before.bpmn', 'add/after.bpmn'],
  upstream_change: ['change/before.bpmn', 'change/after.bpmn'],
  upstream_change_reverse: ['change/after.bpmn', 'change/before.bpmn'],
  upstream_change_type: ['change/type-change.before.bpmn', 'change/type-change.after.bpmn'],
  upstream_collaboration: ['collaboration/before.bpmn', 'collaboration/after.bpmn'],
  upstream_collaboration_msg: [
    'collaboration/message-flow-before.bpmn',
    'collaboration/message-flow-after.bpmn',
  ],
  upstream_custom_camunda: ['custom/camunda/before.bpmn', 'custom/camunda/after.bpmn'],
  upstream_custom_data_object: ['custom/data-object/before.bpmn', 'custom/data-object/after.bpmn'],
  upstream_data_objects: ['data-objects/before.bpmn', 'data-objects/after.bpmn'],
  upstream_different_collaboration: [
    'different-collaboration/before.bpmn',
    'different-collaboration/after.bpmn',
  ],
  upstream_event_definition: ['event-definition/before.bpmn', 'event-definition/after.bpmn'],
  upstream_extension_c7: ['extension-elements/c7.before.bpmn', 'extension-elements/c7.after.bpmn'],
  upstream_extension_signavio: [
    'extension-elements/signavio.before.bpmn',
    'extension-elements/signavio.after.bpmn',
  ],
  upstream_incoming_outgoing_add: [
    'incoming-outgoing/add-task.before.bpmn',
    'incoming-outgoing/add-task.after.bpmn',
  ],
  upstream_incoming_outgoing_reconnect: [
    'incoming-outgoing/reconnect.before.bpmn',
    'incoming-outgoing/reconnect.after.bpmn',
  ],
  upstream_lanes_create: ['lanes/create-laneset-before.bpmn', 'lanes/create-laneset-after.bpmn'],
  upstream_lanes_remove: ['lanes/create-laneset-after.bpmn', 'lanes/create-laneset-before.bpmn'],
  upstream_layout_change: ['layout-change/before.bpmn', 'layout-change/after.bpmn'],
  upstream_pizza_collaboration: ['pizza-collaboration/old.bpmn', 'pizza-collaboration/new.bpmn'],
  upstream_pizza_start: [
    'pizza-collaboration/start-event-old.bpmn',
    'pizza-collaboration/start-event-new.bpmn',
  ],
  upstream_remove: ['remove/before.bpmn', 'remove/after.bpmn'],
  upstream_signavio_collapsed: [
    'signavio-collapsed/before.collapsed.bpmn',
    'signavio-collapsed/after.expanded.bpmn',
  ],
  upstream_sub_processes: ['sub-processes/before.bpmn', 'sub-processes/after.bpmn'],
};

const moddle = new BpmnModdle();
const output = {};

async function summarize(beforeXml, afterXml) {
  const { rootElement: before } = await moddle.fromXML(beforeXml);
  const { rootElement: after } = await moddle.fromXML(afterXml);
  const res = diff(before, after);

  const changedKeys = Object.keys(res._changed).sort();
  const changedAttrs = {};
  for (const id of changedKeys) {
    changedAttrs[id] = Object.keys(res._changed[id].attrs || {}).sort();
  }

  return {
    added: Object.keys(res._added).sort(),
    removed: Object.keys(res._removed).sort(),
    changed: changedKeys,
    changedAttrs,
    layoutChanged: Object.keys(res._layoutChanged).sort(),
  };
}

for (const [name, scenario] of Object.entries(fixtures.differScenarios)) {
  output[name] = await summarize(scenario.before, scenario.after);
}

for (const [name, [beforeRel, afterRel]] of Object.entries(UPSTREAM_PAIRS)) {
  const beforeXml = fs.readFileSync(path.join(upstreamDiffFixtures, beforeRel), 'utf8');
  const afterXml = fs.readFileSync(path.join(upstreamDiffFixtures, afterRel), 'utf8');
  output[name] = await summarize(beforeXml, afterXml);
}

process.stdout.write(JSON.stringify(output, null, 2));
