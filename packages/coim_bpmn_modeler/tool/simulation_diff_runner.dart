import 'dart:convert';
import 'dart:io';

import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';

Future<void> main(List<String> args) async {
  final repoRoot = args.isNotEmpty ? args.first : Directory.current.path;
  final scenariosFile = File(
    '$repoRoot/tools/differential/simulation_scenarios.json',
  );
  final fixturesDir =
      '$repoRoot/.upstream/bpmn-js-token-simulation/test/spec/simulator';

  final scenarios = (jsonDecode(
    scenariosFile.readAsStringSync(),
  ) as List<Object?>).cast<Map<String, Object?>>();

  final results = <String, Object?>{};

  for (final scenario in scenarios) {
    final name = scenario['name'] as String;
    final fixture = scenario['fixture'] as String;
    final actions = (scenario['actions'] as List<Object?>)
        .cast<Map<String, Object?>>();

    final xml = File('$fixturesDir/$fixture').readAsStringSync();
    final modeler = HeadlessBpmnModeler();
    await modeler.importXml(xml);

    final sim = BpmnTokenSimulator(
      modeler,
      pauseAtTasks: false,
      pauseAtCatchEvents: true,
      simulateMultiInstance: false,
      autoDrain: true,
      strictGatewayConfig: true,
    );
    sim.reset();

    for (final action in actions) {
      final kind = action['kind'] as String;
      final elementId = action['elementId'] as String;
      final el = modeler.elementRegistry.get(elementId);
      if (el == null) {
        stderr.writeln('$name: element $elementId not found');
        exit(1);
      }

      if (kind == 'waitAtElement') {
        sim.waitAtElement(el);
      } else if (kind == 'setConfig') {
        final rawActive = action['activeOutgoing'];
        if (rawActive is List) {
          sim.setInclusiveGatewayChoices(elementId, rawActive.cast<String>());
        } else if (rawActive is String) {
          sim.setGatewayChoice(elementId, rawActive);
        }
      } else if (kind == 'signal') {
        sim.signal(el);
      } else if (kind == 'trigger') {
        TokenScope? scope;
        final findScopeElId = action['findScopeOnElement'] as String?;
        if (findScopeElId != null) {
          final target = modeler.elementRegistry.get(findScopeElId);
          if (target != null) {
            scope = sim.findScope(element: target);
          }
        }
        final sub = sim.findSubscription(element: el, scope: scope);
        if (sub == null) {
          stderr.writeln('$name: no subscription for $elementId');
          exit(1);
        }
        sim.triggerSubscription(sub);
      }
    }

    final trace = sim.snapshot.trace.map((e) => e.toCanonical()).toList();
    final activeScopes = sim.findScopes().map((s) => s.element.id).toList()
      ..sort();
    final subscriptions =
        sim
            .findSubscriptions()
            .map(
              (s) =>
                  '${s.event.type}:${s.element != null ? s.element!.id : s.scope.element.id}',
            )
            .toList()
          ..sort();

    results[name] = <String, Object?>{
      'trace': trace,
      'activeScopes': activeScopes,
      'subscriptions': subscriptions,
    };

    modeler.dispose();
  }

  stdout.write(
    const JsonEncoder.withIndent('  ')
        .convert(<String, Object?>{'scenarios': results}),
  );
}
