import fs from 'node:fs';
import { createRequire } from 'node:module';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { BpmnModdle } from 'bpmn-moddle';

const require = createRequire(import.meta.url);
const { Linter } = require('bpmnlint');
const NodeResolver = require('bpmnlint/lib/resolver/node-resolver');
const recommendedConfig = require('bpmnlint/config/recommended');

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(__dirname, '../..');
const upstreamLintRulesDir = path.join(repoRoot, '.upstream/bpmnlint/test/rules');
const fixtures = JSON.parse(
  fs.readFileSync(path.join(__dirname, 'phase5b_fixtures.json'), 'utf8'),
);

const all29Config = {
  rules: {
    ...recommendedConfig.rules,
    'conditional-event': 'warn',
    'standard-size': 'warn',
  },
};

function collectBpmnFiles(dir, prefix = '') {
  const out = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true }).sort((a, b) => a.name.localeCompare(b.name))) {
    const rel = prefix ? `${prefix}/${entry.name}` : entry.name;
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      out.push(...collectBpmnFiles(full, rel));
    } else if (entry.name.endsWith('.bpmn')) {
      out.push([rel, full]);
    }
  }
  return out;
}

const moddle = new BpmnModdle();
const resolver = new NodeResolver();

async function runLint(xml, config) {
  try {
    const { rootElement } = await moddle.fromXML(xml);
    const linter = new Linter({ config, resolver });
    const reports = await linter.lint(rootElement);
    const flat = [];

    for (const [ruleId, entries] of Object.entries(reports)) {
      for (const item of entries) {
        flat.push({
          rule: ruleId,
          id: item.id ?? null,
          category: item.category === 'warn' ? 'warning' : item.category,
        });
      }
    }

    flat.sort((a, b) =>
      `${a.rule}|${a.id}|${a.category}`.localeCompare(
        `${b.rule}|${b.id}|${b.category}`,
      ),
    );
    return flat;
  } catch (err) {
    return [{ rule: '__xml_error', id: null, category: 'error' }];
  }
}

const output = {};

for (const [name, xml] of Object.entries(fixtures.linterFixtures)) {
  output[name] = await runLint(xml, recommendedConfig);
}

for (const [rel, full] of collectBpmnFiles(upstreamLintRulesDir)) {
  const xml = fs.readFileSync(full, 'utf8');
  output[`upstream/${rel}`] = await runLint(xml, all29Config);
}

const customSizeConfig = {
  rules: {
    ...recommendedConfig.rules,
    'conditional-event': 'warn',
    'standard-size': ['warn', { 'bpmn:Task': { width: 120, height: 80 } }],
  },
};
output['custom_option/standard-size/valid-config.bpmn'] = await runLint(
  fs.readFileSync(path.join(upstreamLintRulesDir, 'standard-size/valid-config.bpmn'), 'utf8'),
  customSizeConfig,
);
output['custom_option/standard-size/valid-elements.bpmn'] = await runLint(
  fs.readFileSync(path.join(upstreamLintRulesDir, 'standard-size/valid-elements.bpmn'), 'utf8'),
  customSizeConfig,
);

process.stdout.write(JSON.stringify(output, null, 2));
