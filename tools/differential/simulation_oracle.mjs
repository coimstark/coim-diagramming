import fs from 'node:fs';
import module from 'node:module';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(__dirname, '../..');
const simRoot = path.join(repoRoot, '.upstream/bpmn-js-token-simulation');
const fixturesDir = path.join(simRoot, 'test/spec/simulator');
const nmRoot = path.join(__dirname, 'node_modules');

// Suppress Node's MODULE_TYPELESS_PACKAGE_JSON reparsing warnings for unmodified upstream ESM sources.
const origEmitWarning = process.emitWarning;
process.emitWarning = (warning, ...args) => {
  if (typeof warning === 'string' && warning.includes('type')) return;
  if (warning && warning.code === 'MODULE_TYPELESS_PACKAGE_JSON') return;
  return origEmitWarning.call(process, warning, ...args);
};

module.registerHooks({
  resolve(specifier, context, nextResolve) {
    if (specifier.startsWith('.')) {
      const base = path.dirname(new URL(context.parentURL).pathname);
      for (const candidate of [
        path.resolve(base, specifier),
        path.resolve(base, specifier + '.js'),
        path.resolve(base, specifier, 'index.js'),
      ]) {
        if (fs.existsSync(candidate) && fs.statSync(candidate).isFile()) {
          return { shortCircuit: true, url: pathToFileURL(candidate).href };
        }
      }
    }
    if (
      specifier.startsWith('bpmn-js/') ||
      specifier.startsWith('diagram-js/') ||
      specifier === 'ids' ||
      specifier === 'min-dash'
    ) {
      const fixed =
        (specifier.startsWith('bpmn-js/lib/') ||
          specifier.startsWith('diagram-js/lib/')) &&
        !specifier.endsWith('.js')
          ? specifier + '.js'
          : specifier;
      return nextResolve(fixed, {
        ...context,
        parentURL: pathToFileURL(path.join(nmRoot, 'bpmn-js/package.json')).href,
      });
    }
    return nextResolve(specifier, context);
  },
});

const { default: BpmnHeadless } = await import('bpmn-js-headless/lib/Modeler');
const { default: SimulatorModule } = await import(
  pathToFileURL(path.join(simRoot, 'lib/simulator/index.js')).href
);

const scenarios = JSON.parse(
  fs.readFileSync(path.join(__dirname, 'simulation_scenarios.json'), 'utf8'),
);

const results = {};

for (const scenario of scenarios) {
  const xml = fs.readFileSync(path.join(fixturesDir, scenario.fixture), 'utf8');
  const modeler = new BpmnHeadless({ additionalModules: [SimulatorModule] });
  await modeler.importXML(xml);

  const simulator = modeler.get('simulator');
  const elementRegistry = modeler.get('elementRegistry');

  const trace = [];
  simulator.on('trace', (e) => {
    trace.push([
      e.action,
      (e.element && e.element.id) || 'null',
      (e.scope && e.scope.id) || 'null',
    ].join(':'));
  });

  simulator.reset();

  for (const action of scenario.actions) {
    const el = elementRegistry.get(action.elementId);
    if (!el) {
      throw new Error(`${scenario.name}: element ${action.elementId} not found`);
    }
    if (action.kind === 'waitAtElement') {
      simulator.waitAtElement(el);
    } else if (action.kind === 'setConfig') {
      const activeOutgoing = Array.isArray(action.activeOutgoing)
        ? action.activeOutgoing.map((id) => elementRegistry.get(id))
        : elementRegistry.get(action.activeOutgoing);
      simulator.setConfig(el, { activeOutgoing });
    } else if (action.kind === 'signal') {
      simulator.signal({ element: el });
    } else if (action.kind === 'trigger') {
      let scope = null;
      if (action.findScopeOnElement) {
        scope = simulator.findScope({
          element: elementRegistry.get(action.findScopeOnElement),
        });
      }
      const sub = simulator.findSubscription({
        element: el,
        ...(scope ? { scope } : {}),
      });
      if (!sub) {
        throw new Error(`${scenario.name}: no subscription for ${action.elementId}`);
      }
      simulator.trigger(sub);
    } else {
      throw new Error(`${scenario.name}: unknown action kind ${action.kind}`);
    }
  }

  const activeScopes = simulator
    .findScopes({})
    .map((s) => s.element.id)
    .sort();
  const subscriptions = simulator
    .findSubscriptions({})
    .map((s) => `${s.event.type}:${s.element ? s.element.id : s.scope.element.id}`)
    .sort();

  results[scenario.name] = {
    trace,
    activeScopes,
    subscriptions,
  };
}

process.stdout.write(JSON.stringify({ scenarios: results }, null, 2));
