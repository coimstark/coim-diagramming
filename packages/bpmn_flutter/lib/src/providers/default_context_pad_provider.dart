import 'package:bpmn_modeler/bpmn_modeler.dart';
import 'package:diagram_core/diagram_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../controller/bpmn_extension_contracts.dart';
import '../controller/bpmn_modeler_controller.dart';
import '../widgets/bpmn_replace_menu.dart';

/// Default BPMN contextual action provider
/// (`bpmn-js/lib/features/context-pad/ContextPadProvider.js`).
class DefaultBpmnContextPadProvider extends BpmnContextPadProvider {
  const DefaultBpmnContextPadProvider();

  @override
  int get priority => 1000;

  @override
  List<BpmnContextPadEntry> getEntries(
    BpmnModelerController controller,
    List<DiagramElement> elements,
  ) {
    if (controller.readOnly || elements.isEmpty) {
      return const <BpmnContextPadEntry>[];
    }

    if (elements.length > 1) {
      return <BpmnContextPadEntry>[
        BpmnContextPadEntry(
          id: 'align-left',
          group: 'align',
          label: 'Align Left',
          iconData: Icons.align_horizontal_left,
          onTap: (ctrl, _) => ctrl.alignSelected(AlignDirection.left),
        ),
        BpmnContextPadEntry(
          id: 'align-middle',
          group: 'align',
          label: 'Align Middle',
          iconData: Icons.align_vertical_center,
          onTap: (ctrl, _) => ctrl.alignSelected(AlignDirection.middle),
        ),
        BpmnContextPadEntry(
          id: 'duplicate-selected',
          group: 'edit',
          label: 'Duplicate',
          iconData: Icons.copy_outlined,
          onTap: (ctrl, _) => ctrl.duplicateSelected(),
        ),
        BpmnContextPadEntry(
          id: 'delete-selected',
          group: 'edit',
          label: 'Delete Selected',
          iconData: Icons.delete_outline,
          isDestructive: true,
          onTap: (ctrl, els) => ctrl.modeling.removeElements(
            List<DiagramElement>.of(els),
          ),
        ),
      ];
    }

    final el = elements.single;
    final bo = getBusinessObject(el);
    if (bo == null) return const <BpmnContextPadEntry>[];

    final entries = <BpmnContextPadEntry>[];

    if (el is DiagramShape && el is! DiagramLabel) {
      // Quick-append entries for non-End FlowNodes
      if (bo.instanceOf('bpmn:FlowNode') &&
          !bo.instanceOf('bpmn:EndEvent') &&
          !isEventSubProcess(bo)) {
        entries.addAll(<BpmnContextPadEntry>[
          BpmnContextPadEntry(
            id: 'append.task',
            group: 'model',
            label: 'Append Task',
            iconType: 'bpmn:Task',
            onTap: (ctrl, _) => ctrl.appendShape(el, type: 'bpmn:Task'),
          ),
          BpmnContextPadEntry(
            id: 'append.gateway',
            group: 'model',
            label: 'Append Exclusive Gateway',
            iconType: 'bpmn:ExclusiveGateway',
            onTap: (ctrl, _) =>
                ctrl.appendShape(el, type: 'bpmn:ExclusiveGateway'),
          ),
          BpmnContextPadEntry(
            id: 'append.intermediate-event',
            group: 'model',
            label: 'Append Intermediate Event',
            iconType: 'bpmn:IntermediateThrowEvent',
            onTap: (ctrl, _) =>
                ctrl.appendShape(el, type: 'bpmn:IntermediateThrowEvent'),
          ),
          BpmnContextPadEntry(
            id: 'append.end-event',
            group: 'model',
            label: 'Append End Event',
            iconType: 'bpmn:EndEvent',
            onTap: (ctrl, _) => ctrl.appendShape(el, type: 'bpmn:EndEvent'),
          ),
        ]);
      }

      if (!bo.instanceOf('bpmn:TextAnnotation') &&
          !bo.instanceOf('bpmn:Group') &&
          !bo.instanceOf('bpmn:Lane')) {
        entries.add(
          BpmnContextPadEntry(
            id: 'connect',
            group: 'connect',
            label: 'Connect',
            iconData: Icons.trending_flat,
            onTap: (ctrl, _) => ctrl.interaction.startConnect(el),
          ),
        );
      }

      if (!bo.instanceOf('bpmn:TextAnnotation')) {
        entries.add(
          BpmnContextPadEntry(
            id: 'append.text-annotation',
            group: 'connect',
            label: 'Annotate',
            iconType: 'bpmn:TextAnnotation',
            onTap: (ctrl, _) =>
                ctrl.appendShape(el, type: 'bpmn:TextAnnotation'),
          ),
        );
      }

      if (bo.instanceOf('bpmn:Lane') ||
          (bo.instanceOf('bpmn:Participant') &&
              (el.children.any((c) => isBpmn(c, 'bpmn:Lane'))))) {
        final laneTarget = bo.instanceOf('bpmn:Lane')
            ? el
            : el.children.whereType<DiagramShape>().firstWhere(
                  (c) => isBpmn(c, 'bpmn:Lane'),
                );
        entries.addAll(<BpmnContextPadEntry>[
          BpmnContextPadEntry(
            id: 'lane-insert-above',
            group: 'lane',
            label: 'Add Lane Above',
            iconData: Icons.vertical_align_top,
            onTap: (ctrl, _) => ctrl.modeling.addLane(laneTarget, 'top'),
          ),
          BpmnContextPadEntry(
            id: 'lane-insert-below',
            group: 'lane',
            label: 'Add Lane Below',
            iconData: Icons.vertical_align_bottom,
            onTap: (ctrl, _) => ctrl.modeling.addLane(laneTarget, 'bottom'),
          ),
          BpmnContextPadEntry(
            id: 'lane-divide-two',
            group: 'lane',
            label: 'Split into 2 Lanes',
            iconData: Icons.splitscreen,
            onTap: (ctrl, _) => ctrl.modeling.splitLane(laneTarget, 2),
          ),
        ]);
      }

      if (bo.instanceOf('bpmn:Activity') && !isEventSubProcess(bo)) {
        entries.add(
          BpmnContextPadEntry(
            id: 'attach.boundary-event',
            group: 'model',
            label: 'Attach Boundary Event',
            iconType: 'bpmn:BoundaryEvent',
            eventDefinitionType: 'bpmn:TimerEventDefinition',
            onTap: (ctrl, _) => ctrl.attachBoundaryEvent(
              el,
              eventDefinitionType: 'bpmn:TimerEventDefinition',
            ),
          ),
        );
      }

      if (controller.canDrillInto(el)) {
        entries.add(
          BpmnContextPadEntry(
            id: 'drilldown',
            group: 'navigate',
            label: 'Open Sub-Process',
            iconData: Icons.open_in_new,
            onTap: (ctrl, _) => ctrl.drillInto(el),
          ),
        );
      }

      if (!el.isRoot) {
        entries.add(
          BpmnContextPadEntry(
            id: 'duplicate',
            group: 'edit',
            label: 'Duplicate',
            iconData: Icons.copy_outlined,
            onTap: (ctrl, _) => ctrl.duplicateSelected(),
          ),
        );
      }

      if (resolveReplaceOptionsForElement(el).isNotEmpty) {
        entries.add(
          BpmnContextPadEntry(
            id: 'replace',
            group: 'edit',
            label: 'Change Type',
            iconData: Icons.build_circle_outlined,
            onTap: (ctrl, _) {
              // Triggered from BpmnContextPad UI wrapper when context available.
              ctrl.interaction.onRequestDirectEdit?.call(el);
            },
          ),
        );
      }
    }

    entries.add(
      BpmnContextPadEntry(
        id: 'delete',
        group: 'edit',
        label: 'Delete',
        iconData: Icons.delete_outline,
        isDestructive: true,
        onTap: (ctrl, _) => ctrl.modeling.removeElements(<DiagramElement>[el]),
      ),
    );

    return entries;
  }
}
