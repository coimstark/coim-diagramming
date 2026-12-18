#!/usr/bin/env node
import fs from 'node:fs';
import { createRequire } from 'node:module';
import { BpmnModdle } from 'bpmn-moddle';

const require = createRequire(import.meta.url);
const colorPackage = require('bpmn-in-color-moddle/resources/bpmn-in-color.json');
const camundaPackage = require('camunda-bpmn-moddle/resources/camunda.json');
const zeebePackage = require('zeebe-bpmn-moddle/resources/zeebe.json');

function normalizeValue(val, isRef) {
  if (val === undefined || val === null) return null;
  if (Array.isArray(val)) {
    return val.map((item) => normalizeValue(item, isRef));
  }
  if (isRef && typeof val === 'object' && val.$descriptor) {
    const idProp = val.$descriptor.idProperty;
    return idProp ? (val.get(idProp.name) ?? null) : null;
  }
  if (typeof val === 'object' && val.$descriptor) {
    return normalizeElement(val);
  }
  if (typeof val === 'number') {
    if (Number.isFinite(val) && Math.floor(val) === val) {
      return Math.trunc(val);
    }
    return val;
  }
  return val;
}

function normalizeElement(el) {
  const desc = el.$descriptor;
  if (desc.isGeneric) {
    const attrs = {};
    for (const key of Object.keys(el).sort()) {
      if (key.startsWith('$')) continue;
      if (el[key] !== undefined) attrs[key] = el[key];
    }
    const out = {
      $type: el.$type,
      attrs,
    };
    if (el.$body !== undefined) {
      out.body = el.$body;
    }
    if (Array.isArray(el.$children) && el.$children.length > 0) {
      out.children = el.$children.map((c) => normalizeElement(c));
    }
    return out;
  }

  const attrs = {};
  const rawAttrs = el.$attrs || {};
  for (const key of Object.keys(rawAttrs).sort()) {
    const val = rawAttrs[key];
    if (val !== undefined) attrs[key] = val;
  }

  const props = {};
  for (const p of desc.properties) {
    if (p.isVirtual) continue;
    if (!Object.prototype.hasOwnProperty.call(el, p.name)) continue;
    const raw = el[p.name];
    if (raw === undefined || raw === null) continue;
    if (p.isMany && Array.isArray(raw) && raw.length === 0) continue;
    props[p.name] = normalizeValue(raw, p.isReference);
  }

  const sortedProps = {};
  for (const key of Object.keys(props).sort()) {
    sortedProps[key] = props[key];
  }

  return {
    $type: el.$type,
    attrs,
    props: sortedProps,
  };
}

async function runFile(filePath, mode, rootType = 'bpmn:Definitions') {
  const xml = fs.readFileSync(filePath, 'utf8');
  const additional = { color: colorPackage };
  if (mode === 'camunda') additional.camunda = camundaPackage;
  if (mode === 'zeebe') additional.zeebe = zeebePackage;
  if (mode === 'all') {
    additional.camunda = camundaPackage;
    additional.zeebe = zeebePackage;
  }
  const moddle = new BpmnModdle(additional);

  try {
    const parsed1 = await moddle.fromXML(xml, rootType);
    const serialized = await moddle.toXML(parsed1.rootElement, { format: true });
    const parsed2 = await moddle.fromXML(serialized.xml, rootType);
    return {
      ok: true,
      initial: normalizeElement(parsed1.rootElement),
      roundTrip: normalizeElement(parsed2.rootElement),
      initialWarningCount: (parsed1.warnings || []).length,
      roundTripWarningCount: (parsed2.warnings || []).length,
    };
  } catch (err) {
    return {
      ok: false,
      error: err?.message || String(err),
      warningCount: (err?.warnings || []).length,
    };
  }
}

async function main() {
  const input = JSON.parse(fs.readFileSync(0, 'utf8'));
  const results = {};
  for (const item of input.items) {
    results[item.id] = await runFile(
      item.path,
      item.mode,
      item.rootType || 'bpmn:Definitions',
    );
  }
  process.stdout.write(JSON.stringify({ results }) + '\n');
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
