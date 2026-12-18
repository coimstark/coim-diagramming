import 'package:bpmn_moddle/bpmn_moddle.dart';
import 'package:bpmn_modeler/bpmn_modeler.dart';
import 'package:diagram_core/diagram_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../controller/bpmn_modeler_controller.dart';
import '../l10n/bpmn_localizations.dart';
import '../rendering/bpmn_icon.dart';

/// Resolves applicable [BpmnReplaceOption] morph variants for [element].
List<BpmnReplaceOption> resolveReplaceOptionsForElement(DiagramElement element) {
  final bo = getBusinessObject(element);
  if (bo == null) return const <BpmnReplaceOption>[];

  if (bo.instanceOf('bpmn:SequenceFlow')) {
    return BpmnReplaceOptions.sequenceFlow;
  }
  if (bo.instanceOf('bpmn:StartEvent')) {
    return BpmnReplaceOptions.startEvent;
  }
  if (bo.instanceOf('bpmn:IntermediateCatchEvent') ||
      bo.instanceOf('bpmn:IntermediateThrowEvent')) {
    return BpmnReplaceOptions.intermediateEvent;
  }
  if (bo.instanceOf('bpmn:BoundaryEvent')) {
    return BpmnReplaceOptions.boundaryEvent;
  }
  if (bo.instanceOf('bpmn:EndEvent')) {
    return BpmnReplaceOptions.endEvent;
  }
  if (bo.instanceOf('bpmn:Gateway')) {
    return BpmnReplaceOptions.gateway;
  }
  if (bo.instanceOf('bpmn:Transaction')) {
    return BpmnReplaceOptions.subProcessExpanded;
  }
  if (bo.instanceOf('bpmn:SubProcess')) {
    return isExpanded(element)
        ? BpmnReplaceOptions.subProcessExpanded
        : const <BpmnReplaceOption>[
            BpmnReplaceOption(
              label: 'Sub-process (expanded)',
              actionName: 'replace-with-expanded-subprocess',
              target: BpmnReplaceTarget(
                type: 'bpmn:SubProcess',
                isExpanded: true,
              ),
            ),
            ...BpmnReplaceOptions.task,
          ];
  }
  if (bo.instanceOf('bpmn:Participant')) {
    return isExpanded(element)
        ? BpmnReplaceOptions.participantExpanded
        : BpmnReplaceOptions.participantCollapsed;
  }
  if (bo.instanceOf('bpmn:Activity')) {
    return BpmnReplaceOptions.task;
  }
  return const <BpmnReplaceOption>[];
}

/// Searchable morph/replace popup sheet or dialog (`bpmn-js` ReplaceMenuProvider).
class BpmnReplaceMenu extends StatefulWidget {
  const BpmnReplaceMenu({
    super.key,
    required this.controller,
    required this.target,
    this.onReplaced,
  });

  final BpmnModelerController controller;
  final DiagramElement target;
  final VoidCallback? onReplaced;

  @override
  State<BpmnReplaceMenu> createState() => _BpmnReplaceMenuState();
}

class _BpmnReplaceMenuState extends State<BpmnReplaceMenu> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = BpmnLocalizations.of(context);
    final all = resolveReplaceOptionsForElement(widget.target);
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? all
        : all.where((o) => o.label.toLowerCase().contains(q)).toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search, size: 18),
              hintText: l10n.changeElementTypeHint,
              isDense: true,
              border: const OutlineInputBorder(),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Flexible(
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              final opt = filtered[index];
              final tgt = widget.target;
              return ListTile(
                dense: true,
                minVerticalPadding: 8,
                leading: BpmnSymbolIcon(
                  type: opt.target.type,
                  eventDefinitionType: opt.target.eventDefinitionType,
                  size: 22,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                title: Text(opt.label),
                onTap: () {
                  if (tgt is DiagramShape) {
                    widget.controller.replaceElement(tgt, opt.target);
                  } else if (tgt is DiagramConnection &&
                      opt.target.sequenceFlowVariant != null) {
                    _applySequenceFlowMorph(
                      tgt,
                      opt.target.sequenceFlowVariant!,
                    );
                  }
                  widget.onReplaced?.call();
                },
              );
            },
          ),
        ),
      ],
    );
  }

  void _applySequenceFlowMorph(DiagramConnection flow, String variant) {
    final bo = getBusinessObject(flow);
    final src = flow.source;
    final srcBo = getBusinessObject(src);
    if (bo == null) return;
    if (variant == 'default' && src != null) {
      widget.controller.updateProperties(src, <String, Object?>{'default': bo});
      widget.controller.updateProperties(
        flow,
        <String, Object?>{'conditionExpression': null},
      );
    } else if (variant == 'conditional') {
      if (src != null && srcBo != null && identical(srcBo.get('default'), bo)) {
        widget.controller
            .updateProperties(src, <String, Object?>{'default': null});
      }
      final expr = widget.controller.modeler.bpmnFactory.create<ModdleElement>(
        'bpmn:FormalExpression',
        <String, Object?>{'body': ''},
      )..moddleParent = bo;
      widget.controller.updateProperties(
        flow,
        <String, Object?>{'conditionExpression': expr},
      );
    } else {
      if (src != null && srcBo != null && identical(srcBo.get('default'), bo)) {
        widget.controller
            .updateProperties(src, <String, Object?>{'default': null});
      }
      widget.controller.updateProperties(
        flow,
        <String, Object?>{'conditionExpression': null},
      );
    }
  }
}
