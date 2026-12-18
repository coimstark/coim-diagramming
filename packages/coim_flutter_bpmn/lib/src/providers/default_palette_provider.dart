import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart'
    show getBusinessObject;
import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../controller/bpmn_extension_contracts.dart';
import '../controller/coim_bpmn_controller.dart';

/// Standard searchable BPMN 2.0.2 element palette provider
/// (`bpmn-js/lib/features/palette/PaletteProvider.js`).
class DefaultBpmnPaletteProvider extends BpmnPaletteProvider {
  const DefaultBpmnPaletteProvider();

  @override
  int get priority => 1000;

  @override
  List<BpmnPaletteEntry> getEntries(CoimBpmnController controller) {
    BpmnPaletteEntry shapeEntry({
      required String id,
      required String group,
      required String label,
      required String type,
      List<String> keywords = const <String>[],
      bool? isExpanded,
      String? eventDefinitionType,
    }) {
      return BpmnPaletteEntry(
        id: id,
        group: group,
        label: label,
        iconType: type,
        keywords: <String>[...keywords, type, label.toLowerCase()],
        createFactory: (_) => controller.modeler.elementFactory.createBpmnShape(
          type: type,
          isExpanded: isExpanded,
          eventDefinitionType: eventDefinitionType,
        ),
        onSelect: (ctrl) {
          ctrl.interaction.startCreate(
            (_) => ctrl.modeler.elementFactory.createBpmnShape(
              type: type,
              isExpanded: isExpanded,
              eventDefinitionType: eventDefinitionType,
            ),
            previewShape: ctrl.modeler.elementFactory.createBpmnShape(
              type: type,
              isExpanded: isExpanded,
              eventDefinitionType: eventDefinitionType,
            ),
          );
        },
      );
    }

    return <BpmnPaletteEntry>[
      BpmnPaletteEntry(
        id: 'select-tool',
        group: 'Tools',
        label: 'Select',
        iconType: 'tool:select',
        iconData: Icons.near_me_outlined,
        shortcut: 'Esc',
        keywords: const <String>['pointer', 'cursor', 'select'],
        onSelect: (ctrl) => ctrl.interaction.setTool(DiagramToolMode.select),
      ),
      BpmnPaletteEntry(
        id: 'hand-tool',
        group: 'Tools',
        label: 'Hand / Pan',
        iconType: 'tool:hand',
        iconData: Icons.pan_tool_outlined,
        shortcut: 'H',
        keywords: const <String>['pan', 'move canvas', 'hand'],
        onSelect: (ctrl) => ctrl.interaction.setTool(DiagramToolMode.hand),
      ),
      BpmnPaletteEntry(
        id: 'lasso-tool',
        group: 'Tools',
        label: 'Lasso Select',
        iconType: 'tool:lasso',
        iconData: Icons.select_all,
        shortcut: 'L',
        keywords: const <String>['marquee', 'multi select', 'lasso'],
        onSelect: (ctrl) => ctrl.interaction.setTool(DiagramToolMode.lasso),
      ),
      BpmnPaletteEntry(
        id: 'space-tool',
        group: 'Tools',
        label: 'Space Tool',
        iconType: 'tool:space',
        iconData: Icons.swap_horiz,
        shortcut: 'S',
        keywords: const <String>['space', 'gap', 'expand'],
        onSelect: (ctrl) => ctrl.interaction.setTool(DiagramToolMode.space),
      ),
      BpmnPaletteEntry(
        id: 'global-connect-tool',
        group: 'Tools',
        label: 'Connect',
        iconType: 'tool:connect',
        iconData: Icons.trending_flat,
        shortcut: 'C',
        keywords: const <String>['flow', 'sequence', 'connect', 'arrow'],
        onSelect: (ctrl) => ctrl.interaction.setTool(DiagramToolMode.connect),
      ),
      shapeEntry(
        id: 'create.start-event',
        group: 'Events',
        label: 'Start Event',
        type: 'bpmn:StartEvent',
        keywords: const <String>['begin', 'trigger', 'start'],
      ),
      shapeEntry(
        id: 'create.intermediate-catch-event',
        group: 'Events',
        label: 'Intermediate Catch Event',
        type: 'bpmn:IntermediateCatchEvent',
        keywords: const <String>['wait', 'catch', 'timer', 'message'],
      ),
      shapeEntry(
        id: 'create.intermediate-throw-event',
        group: 'Events',
        label: 'Intermediate Throw Event',
        type: 'bpmn:IntermediateThrowEvent',
        keywords: const <String>['throw', 'emit', 'signal'],
      ),
      shapeEntry(
        id: 'create.end-event',
        group: 'Events',
        label: 'End Event',
        type: 'bpmn:EndEvent',
        keywords: const <String>['finish', 'stop', 'end'],
      ),
      shapeEntry(
        id: 'create.task',
        group: 'Activities',
        label: 'Task',
        type: 'bpmn:Task',
        keywords: const <String>['activity', 'step', 'work'],
      ),
      shapeEntry(
        id: 'create.user-task',
        group: 'Activities',
        label: 'User Task',
        type: 'bpmn:UserTask',
        keywords: const <String>['human', 'form', 'approval', 'review'],
      ),
      shapeEntry(
        id: 'create.service-task',
        group: 'Activities',
        label: 'Service Task',
        type: 'bpmn:ServiceTask',
        keywords: const <String>['api', 'worker', 'automation', 'zeebe'],
      ),
      shapeEntry(
        id: 'create.send-task',
        group: 'Activities',
        label: 'Send Task',
        type: 'bpmn:SendTask',
        keywords: const <String>['email', 'notify', 'send'],
      ),
      shapeEntry(
        id: 'create.receive-task',
        group: 'Activities',
        label: 'Receive Task',
        type: 'bpmn:ReceiveTask',
        keywords: const <String>['wait', 'receive', 'webhook'],
      ),
      shapeEntry(
        id: 'create.script-task',
        group: 'Activities',
        label: 'Script Task',
        type: 'bpmn:ScriptTask',
        keywords: const <String>['code', 'script', 'feel'],
      ),
      shapeEntry(
        id: 'create.business-rule-task',
        group: 'Activities',
        label: 'Business Rule Task',
        type: 'bpmn:BusinessRuleTask',
        keywords: const <String>['dmn', 'decision', 'rule'],
      ),
      shapeEntry(
        id: 'create.manual-task',
        group: 'Activities',
        label: 'Manual Task',
        type: 'bpmn:ManualTask',
        keywords: const <String>['manual', 'offline'],
      ),
      shapeEntry(
        id: 'create.call-activity',
        group: 'Activities',
        label: 'Call Activity',
        type: 'bpmn:CallActivity',
        keywords: const <String>['invoke', 'sub', 'process'],
      ),
      shapeEntry(
        id: 'create.subprocess-expanded',
        group: 'Activities',
        label: 'Sub-Process',
        type: 'bpmn:SubProcess',
        isExpanded: true,
        keywords: const <String>['subprocess', 'container', 'group'],
      ),
      shapeEntry(
        id: 'create.exclusive-gateway',
        group: 'Gateways',
        label: 'Exclusive Gateway (XOR)',
        type: 'bpmn:ExclusiveGateway',
        keywords: const <String>['xor', 'branch', 'decision', 'if'],
      ),
      shapeEntry(
        id: 'create.parallel-gateway',
        group: 'Gateways',
        label: 'Parallel Gateway (AND)',
        type: 'bpmn:ParallelGateway',
        keywords: const <String>['and', 'fork', 'join', 'parallel'],
      ),
      shapeEntry(
        id: 'create.inclusive-gateway',
        group: 'Gateways',
        label: 'Inclusive Gateway (OR)',
        type: 'bpmn:InclusiveGateway',
        keywords: const <String>['or', 'inclusive'],
      ),
      shapeEntry(
        id: 'create.event-based-gateway',
        group: 'Gateways',
        label: 'Event-Based Gateway',
        type: 'bpmn:EventBasedGateway',
        keywords: const <String>['event', 'race', 'gateway'],
      ),
      shapeEntry(
        id: 'create.complex-gateway',
        group: 'Gateways',
        label: 'Complex Gateway',
        type: 'bpmn:ComplexGateway',
        keywords: const <String>['complex'],
      ),
      shapeEntry(
        id: 'create.participant',
        group: 'Containers & Artifacts',
        label: 'Pool / Participant',
        type: 'bpmn:Participant',
        keywords: const <String>['pool', 'swimlane', 'participant'],
      ),
      shapeEntry(
        id: 'create.data-object',
        group: 'Containers & Artifacts',
        label: 'Data Object',
        type: 'bpmn:DataObjectReference',
        keywords: const <String>['data', 'document', 'payload'],
      ),
      shapeEntry(
        id: 'create.data-store',
        group: 'Containers & Artifacts',
        label: 'Data Store',
        type: 'bpmn:DataStoreReference',
        keywords: const <String>['database', 'store'],
      ),
      shapeEntry(
        id: 'create.group',
        group: 'Containers & Artifacts',
        label: 'Group',
        type: 'bpmn:Group',
        keywords: const <String>['group', 'box', 'frame'],
      ),
      shapeEntry(
        id: 'create.text-annotation',
        group: 'Containers & Artifacts',
        label: 'Text Annotation',
        type: 'bpmn:TextAnnotation',
        keywords: const <String>['note', 'comment', 'annotation'],
      ),
      if (_isChoreographyRoot(controller)) ...<BpmnPaletteEntry>[
        shapeEntry(
          id: 'create.choreography-task',
          group: 'Choreography',
          label: 'Choreography Task',
          type: 'bpmn:ChoreographyTask',
          keywords: const <String>[
            'choreography',
            'task',
            'participant',
            'band',
          ],
        ),
        shapeEntry(
          id: 'create.sub-choreography-collapsed',
          group: 'Choreography',
          label: 'Sub-Choreography (Collapsed)',
          type: 'bpmn:SubChoreography',
          isExpanded: false,
          keywords: const <String>[
            'subchoreography',
            'collapsed',
            'choreography',
          ],
        ),
        shapeEntry(
          id: 'create.sub-choreography-expanded',
          group: 'Choreography',
          label: 'Sub-Choreography (Expanded)',
          type: 'bpmn:SubChoreography',
          isExpanded: true,
          keywords: const <String>[
            'subchoreography',
            'expanded',
            'choreography',
          ],
        ),
        shapeEntry(
          id: 'create.call-choreography',
          group: 'Choreography',
          label: 'Call Choreography',
          type: 'bpmn:CallChoreography',
          keywords: const <String>['call', 'choreography'],
        ),
      ],
      if (_isConversationRoot(controller)) ...<BpmnPaletteEntry>[
        shapeEntry(
          id: 'create.conversation',
          group: 'Conversation',
          label: 'Conversation',
          type: 'bpmn:Conversation',
          keywords: const <String>['conversation', 'hexagon', 'communication'],
        ),
        shapeEntry(
          id: 'create.sub-conversation',
          group: 'Conversation',
          label: 'Sub-Conversation',
          type: 'bpmn:SubConversation',
          keywords: const <String>['subconversation', 'conversation'],
        ),
        shapeEntry(
          id: 'create.call-conversation',
          group: 'Conversation',
          label: 'Call Conversation',
          type: 'bpmn:CallConversation',
          keywords: const <String>['call', 'conversation'],
        ),
      ],
    ];
  }

  static bool _isChoreographyRoot(CoimBpmnController controller) {
    final rootBo = getBusinessObject(controller.modeler.canvas.rootElement);
    return rootBo != null &&
        (rootBo.instanceOf('bpmn:Choreography') ||
            rootBo.instanceOf('bpmn:SubChoreography'));
  }

  static bool _isConversationRoot(CoimBpmnController controller) {
    final rootBo = getBusinessObject(controller.modeler.canvas.rootElement);
    if (rootBo == null) return false;
    return (rootBo.instanceOf('bpmn:Collaboration') &&
            !rootBo.instanceOf('bpmn:Choreography')) ||
        rootBo.instanceOf('bpmn:GlobalConversation');
  }
}
