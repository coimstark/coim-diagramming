import 'dart:convert';
import 'dart:io';

import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';

const Map<String, List<String>> _upstreamPairs = <String, List<String>>{
  'upstream_add': <String>['add/before.bpmn', 'add/after.bpmn'],
  'upstream_change': <String>['change/before.bpmn', 'change/after.bpmn'],
  'upstream_change_reverse': <String>[
    'change/after.bpmn',
    'change/before.bpmn',
  ],
  'upstream_change_type': <String>[
    'change/type-change.before.bpmn',
    'change/type-change.after.bpmn',
  ],
  'upstream_collaboration': <String>[
    'collaboration/before.bpmn',
    'collaboration/after.bpmn',
  ],
  'upstream_collaboration_msg': <String>[
    'collaboration/message-flow-before.bpmn',
    'collaboration/message-flow-after.bpmn',
  ],
  'upstream_custom_camunda': <String>[
    'custom/camunda/before.bpmn',
    'custom/camunda/after.bpmn',
  ],
  'upstream_custom_data_object': <String>[
    'custom/data-object/before.bpmn',
    'custom/data-object/after.bpmn',
  ],
  'upstream_data_objects': <String>[
    'data-objects/before.bpmn',
    'data-objects/after.bpmn',
  ],
  'upstream_different_collaboration': <String>[
    'different-collaboration/before.bpmn',
    'different-collaboration/after.bpmn',
  ],
  'upstream_event_definition': <String>[
    'event-definition/before.bpmn',
    'event-definition/after.bpmn',
  ],
  'upstream_extension_c7': <String>[
    'extension-elements/c7.before.bpmn',
    'extension-elements/c7.after.bpmn',
  ],
  'upstream_extension_signavio': <String>[
    'extension-elements/signavio.before.bpmn',
    'extension-elements/signavio.after.bpmn',
  ],
  'upstream_incoming_outgoing_add': <String>[
    'incoming-outgoing/add-task.before.bpmn',
    'incoming-outgoing/add-task.after.bpmn',
  ],
  'upstream_incoming_outgoing_reconnect': <String>[
    'incoming-outgoing/reconnect.before.bpmn',
    'incoming-outgoing/reconnect.after.bpmn',
  ],
  'upstream_lanes_create': <String>[
    'lanes/create-laneset-before.bpmn',
    'lanes/create-laneset-after.bpmn',
  ],
  'upstream_lanes_remove': <String>[
    'lanes/create-laneset-after.bpmn',
    'lanes/create-laneset-before.bpmn',
  ],
  'upstream_layout_change': <String>[
    'layout-change/before.bpmn',
    'layout-change/after.bpmn',
  ],
  'upstream_pizza_collaboration': <String>[
    'pizza-collaboration/old.bpmn',
    'pizza-collaboration/new.bpmn',
  ],
  'upstream_pizza_start': <String>[
    'pizza-collaboration/start-event-old.bpmn',
    'pizza-collaboration/start-event-new.bpmn',
  ],
  'upstream_remove': <String>['remove/before.bpmn', 'remove/after.bpmn'],
  'upstream_signavio_collapsed': <String>[
    'signavio-collapsed/before.collapsed.bpmn',
    'signavio-collapsed/after.expanded.bpmn',
  ],
  'upstream_sub_processes': <String>[
    'sub-processes/before.bpmn',
    'sub-processes/after.bpmn',
  ],
};

Map<String, Object?> _summarize(
  BpmnDiffer differ,
  String beforeXml,
  String afterXml,
) {
  final res = differ.diffXml(beforeXml, afterXml);
  final changedAttrs = <String, List<String>>{};
  final changedKeys = res.changed.keys.toList()..sort();
  for (final id in changedKeys) {
    changedAttrs[id] = res.changed[id]!.attrs.keys.toList()..sort();
  }
  return <String, Object?>{
    'added': res.added.keys.toList()..sort(),
    'removed': res.removed.keys.toList()..sort(),
    'changed': changedKeys,
    'changedAttrs': changedAttrs,
    'layoutChanged': res.layoutChanged.keys.toList()..sort(),
  };
}

void main(List<String> args) {
  final repoRoot = args.isNotEmpty ? args.first : Directory.current.path;
  final fixturesFile = File(
    '$repoRoot/tools/differential/phase5b_fixtures.json',
  );
  final fixtures =
      jsonDecode(fixturesFile.readAsStringSync()) as Map<String, Object?>;
  final scenarios = fixtures['differScenarios']! as Map<String, Object?>;

  const differ = BpmnDiffer();
  final output = <String, Object?>{};

  for (final entry in scenarios.entries) {
    final scenario = entry.value! as Map<String, Object?>;
    output[entry.key] = _summarize(
      differ,
      scenario['before']! as String,
      scenario['after']! as String,
    );
  }

  final upstreamDir = '$repoRoot/.upstream/bpmn-js-differ/test/fixtures';
  for (final entry in _upstreamPairs.entries) {
    final beforeXml = File('$upstreamDir/${entry.value[0]}').readAsStringSync();
    final afterXml = File('$upstreamDir/${entry.value[1]}').readAsStringSync();
    output[entry.key] = _summarize(differ, beforeXml, afterXml);
  }

  stdout.write(const JsonEncoder.withIndent('  ').convert(output));
}
