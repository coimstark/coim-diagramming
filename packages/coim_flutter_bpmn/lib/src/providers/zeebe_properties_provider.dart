import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

import '../controller/bpmn_extension_contracts.dart';
import '../controller/coim_bpmn_controller.dart';
import '../widgets/bpmn_feel_editor.dart';
import 'property_moddle_helpers.dart';

/// Complete Camunda 8 / Zeebe (`zeebe:*`) properties provider covering Process
/// VersionTag & JobPriority, UserTask (Zeebe vs JobWorker, Assignment, Schedule,
/// Priority, Form), BusinessRule (DMN vs JobWorker), Script (FEEL vs JobWorker),
/// TaskDefinition, TaskHeaders, CalledElement, AdHoc, Multi-Instance, IoMapping,
/// Subscription CorrelationKey, EventCondition, Execution & Task Listeners, and
/// Extension Properties.
class ZeebePropertiesProvider extends BpmnPropertiesProvider {
  const ZeebePropertiesProvider();

  @override
  int get priority => 800;

  @override
  List<BpmnPropertyGroup> getGroups(
    CoimBpmnController controller,
    DiagramElement element,
  ) {
    final bo = getBusinessObject(element);
    if (bo == null) return const <BpmnPropertyGroup>[];
    final procRef = bo.instanceOf('bpmn:Participant')
        ? bo.get('processRef') as ModdleElement?
        : null;

    if (controller.profile != BpmnModdleProfile.zeebe &&
        !PropertyModdleHelper.hasPrefixExtension(bo, 'zeebe:') &&
        (procRef == null ||
            !PropertyModdleHelper.hasPrefixExtension(procRef, 'zeebe:'))) {
      return const <BpmnPropertyGroup>[];
    }

    if (controller.modeler.moddle.getPackage('zeebe') == null) {
      controller.modeler.moddle.registerPackage(zeebePackageDescriptor);
    }

    final h = PropertyModdleHelper(
      controller: controller,
      element: element,
      bo: bo,
    );
    final groups = <BpmnPropertyGroup>[];

    // 1. Process / Participant -> processRef
    final processBo = bo.instanceOf('bpmn:Process') ? bo : procRef;
    if (processBo != null) {
      groups.add(_buildProcessGroup(h, processBo));
    }

    // 2. BusinessRuleTask (DMN vs JobWorker)
    if (bo.instanceOf('bpmn:BusinessRuleTask')) {
      groups.addAll(_buildBusinessRuleGroups(h));
    }

    // 3. ScriptTask (FEEL expression vs JobWorker)
    if (bo.instanceOf('bpmn:ScriptTask')) {
      groups.addAll(_buildScriptGroups(h));
    }

    // 4. UserTask (Camunda user task vs JobWorker + Form + Assignment + Schedule + Priority)
    if (bo.instanceOf('bpmn:UserTask')) {
      groups.addAll(_buildUserTaskGroups(h));
    }

    // 5. AdHocSubProcess
    if (bo.instanceOf('bpmn:AdHocSubProcess')) {
      groups.addAll(_buildAdHocGroups(h));
    }

    // 6. TaskDefinition + TaskHeaders (ServiceTask / SendTask / Message Throw-End)
    final isTaskDefTarget =
        bo.instanceOf('bpmn:ServiceTask') ||
        bo.instanceOf('bpmn:SendTask') ||
        ((bo.instanceOf('bpmn:ThrowEvent') || bo.instanceOf('bpmn:EndEvent')) &&
            getEventDefinition(bo, 'bpmn:MessageEventDefinition') != null);
    if (isTaskDefTarget) {
      groups.addAll(
        _buildTaskDefinitionGroups(
          h,
          bo,
          includeHeaders: !bo.instanceOf('bpmn:Event'),
        ),
      );
    }

    // 7. CallActivity (CalledElement)
    if (bo.instanceOf('bpmn:CallActivity')) {
      groups.add(_buildCalledElementGroup(h));
    }

    // 8. MultiInstanceLoopCharacteristics (zeebe:LoopCharacteristics)
    final loop = bo.get('loopCharacteristics') as ModdleElement?;
    if (loop != null &&
        loop.instanceOf('bpmn:MultiInstanceLoopCharacteristics')) {
      groups.add(_buildMultiInstanceGroup(h, loop));
    }

    // 9. Message Subscription CorrelationKey
    final msgDef = getEventDefinition(bo, 'bpmn:MessageEventDefinition');
    final isMessageCatch =
        bo.instanceOf('bpmn:ReceiveTask') ||
        (msgDef != null &&
            (bo.instanceOf('bpmn:CatchEvent') ||
                bo.instanceOf('bpmn:StartEvent')));
    if (isMessageCatch) {
      groups.add(_buildMessageSubscriptionGroup(h, msgDef));
    }

    // 10. ConditionalEventDefinition Filter
    final condDef = getEventDefinition(bo, 'bpmn:ConditionalEventDefinition');
    if (condDef != null) {
      final cf = h.findExt('zeebe:ConditionalFilter', onBo: condDef);
      groups.add(
        BpmnPropertyGroup(
          id: 'zeebe.eventCondition',
          label: 'Zeebe Event Condition',
          fields: <BpmnPropertyField>[
            BpmnPropertyField(
              id: 'zeebe:ConditionalFilter.variableEvents',
              label: 'Variable Events',
              kind: BpmnPropertyFieldKind.text,
              helperText: 'Comma-separated (e.g. create, update)',
              value: cf?.get('variableEvents') as String? ?? '',
              readOnly: h.readOnly,
              onChanged: (next) => h.upsertExtAttr(
                'zeebe:ConditionalFilter',
                'variableEvents',
                next as String? ?? '',
                onBo: condDef,
              ),
            ),
          ],
        ),
      );
    }

    // 11. IoMapping (Inputs / Outputs)
    if (bo.instanceOf('bpmn:Activity') || bo.instanceOf('bpmn:Event')) {
      groups.addAll(_buildIoMappingGroups(h));
    }

    // 12. Execution Listeners
    final elOwner = bo.instanceOf('bpmn:Participant') ? processBo : bo;
    if (elOwner != null &&
        (elOwner.instanceOf('bpmn:Process') ||
            elOwner.instanceOf('bpmn:Activity') ||
            elOwner.instanceOf('bpmn:Event') ||
            elOwner.instanceOf('bpmn:Gateway'))) {
      groups.add(_buildExecutionListenersGroup(h, elOwner));
    }

    // 13. Task Listeners (Camunda User Task)
    if (bo.instanceOf('bpmn:UserTask') && h.findExt('zeebe:UserTask') != null) {
      groups.add(_buildTaskListenersGroup(h));
    }

    // 14. Extension Properties (zeebe:Properties.properties)
    final propsOwner = processBo ?? bo;
    groups.add(_buildExtensionPropertiesGroup(h, propsOwner));

    return groups;
  }

  BpmnPropertyGroup _buildProcessGroup(
    PropertyModdleHelper h,
    ModdleElement processBo,
  ) {
    final vt = h.findExt('zeebe:VersionTag', onBo: processBo);
    final jp = h.findExt('zeebe:JobPriorityDefinition', onBo: processBo);
    return BpmnPropertyGroup(
      id: 'zeebe.process',
      label: 'Zeebe Process',
      initiallyExpanded: !identical(processBo, h.bo) ? false : true,
      fields: <BpmnPropertyField>[
        BpmnPropertyField(
          id: 'zeebe:VersionTag.value',
          label: 'Version Tag',
          kind: BpmnPropertyFieldKind.text,
          value: vt?.get('value') as String? ?? '',
          readOnly: h.readOnly,
          onChanged: (next) => h.upsertExtAttr(
            'zeebe:VersionTag',
            'value',
            next as String? ?? '',
            onBo: processBo,
          ),
        ),
        BpmnPropertyField(
          id: 'zeebe:JobPriorityDefinition.priority',
          label: 'Job Priority',
          kind: BpmnPropertyFieldKind.feel,
          feelMode: BpmnFeelMode.optional,
          value: jp?.get('priority') as String? ?? '',
          readOnly: h.readOnly,
          onChanged: (next) => h.upsertExtAttr(
            'zeebe:JobPriorityDefinition',
            'priority',
            next as String? ?? '',
            onBo: processBo,
          ),
        ),
      ],
    );
  }

  List<BpmnPropertyGroup> _buildBusinessRuleGroups(PropertyModdleHelper h) {
    final cd = h.findExt('zeebe:CalledDecision');
    final td = h.findExt('zeebe:TaskDefinition');
    final mode = td != null && cd == null ? 'jobWorker' : 'dmn';
    final bindingType = cd?.get('bindingType') as String? ?? 'latest';

    return <BpmnPropertyGroup>[
      BpmnPropertyGroup(
        id: 'zeebe.businessRuleImpl',
        label: 'Zeebe Implementation',
        fields: <BpmnPropertyField>[
          BpmnPropertyField(
            id: 'zeebe.brt.impl',
            label: 'Implementation',
            kind: BpmnPropertyFieldKind.dropdown,
            value: mode,
            readOnly: h.readOnly,
            options: const <BpmnPropertyOption>[
              BpmnPropertyOption(value: 'dmn', label: 'DMN decision'),
              BpmnPropertyOption(value: 'jobWorker', label: 'Job worker'),
            ],
            onChanged: (next) {
              h.tx(() {
                if (next == 'jobWorker') {
                  h.removeExtsOfType('zeebe:CalledDecision');
                  h.ensureExt('zeebe:TaskDefinition');
                } else {
                  h.removeExtsOfType('zeebe:TaskDefinition');
                  h.removeExtsOfType('zeebe:TaskHeaders');
                  h.ensureExt('zeebe:CalledDecision');
                }
              });
            },
          ),
          if (mode == 'dmn') ...<BpmnPropertyField>[
            BpmnPropertyField(
              id: 'zeebe:CalledDecision.decisionId',
              label: 'Decision ID',
              kind: BpmnPropertyFieldKind.feel,
              feelMode: BpmnFeelMode.optional,
              value: cd?.get('decisionId') as String? ?? '',
              readOnly: h.readOnly,
              onChanged: (next) => h.upsertExtAttr(
                'zeebe:CalledDecision',
                'decisionId',
                next as String? ?? '',
              ),
            ),
            BpmnPropertyField(
              id: 'zeebe:CalledDecision.resultVariable',
              label: 'Result Variable',
              kind: BpmnPropertyFieldKind.text,
              value: cd?.get('resultVariable') as String? ?? '',
              readOnly: h.readOnly,
              onChanged: (next) => h.upsertExtAttr(
                'zeebe:CalledDecision',
                'resultVariable',
                next as String? ?? '',
              ),
            ),
            _bindingTypeDropdown(
              h,
              id: 'zeebe:CalledDecision.bindingType',
              value: bindingType,
              onChanged: (next) =>
                  h.upsertExtAttr('zeebe:CalledDecision', 'bindingType', next),
            ),
            if (bindingType == 'versionTag')
              BpmnPropertyField(
                id: 'zeebe:CalledDecision.versionTag',
                label: 'Version Tag',
                kind: BpmnPropertyFieldKind.text,
                value: cd?.get('versionTag') as String? ?? '',
                readOnly: h.readOnly,
                onChanged: (next) => h.upsertExtAttr(
                  'zeebe:CalledDecision',
                  'versionTag',
                  next as String? ?? '',
                ),
              ),
          ],
        ],
      ),
      if (mode == 'jobWorker')
        ..._buildTaskDefinitionGroups(h, h.bo, includeHeaders: true),
    ];
  }

  List<BpmnPropertyGroup> _buildScriptGroups(PropertyModdleHelper h) {
    final td = h.findExt('zeebe:TaskDefinition');
    final zs = h.findExt('zeebe:Script');
    final mode = td != null && zs == null ? 'jobWorker' : 'feel';
    return <BpmnPropertyGroup>[
      BpmnPropertyGroup(
        id: 'zeebe.script',
        label: 'Zeebe Script',
        fields: <BpmnPropertyField>[
          BpmnPropertyField(
            id: 'zeebe.script.impl',
            label: 'Implementation',
            kind: BpmnPropertyFieldKind.dropdown,
            value: mode,
            readOnly: h.readOnly,
            options: const <BpmnPropertyOption>[
              BpmnPropertyOption(value: 'feel', label: 'FEEL expression'),
              BpmnPropertyOption(value: 'jobWorker', label: 'Job worker'),
            ],
            onChanged: (next) {
              h.tx(() {
                if (next == 'jobWorker') {
                  h.removeExtsOfType('zeebe:Script');
                  h.ensureExt('zeebe:TaskDefinition');
                } else {
                  h.removeExtsOfType('zeebe:TaskDefinition');
                  h.removeExtsOfType('zeebe:TaskHeaders');
                  h.ensureExt('zeebe:Script');
                }
              });
            },
          ),
          if (mode == 'feel') ...<BpmnPropertyField>[
            BpmnPropertyField(
              id: 'zeebe:Script.expression',
              label: 'FEEL Expression',
              kind: BpmnPropertyFieldKind.feel,
              feelMode: BpmnFeelMode.always,
              value: zs?.get('expression') as String? ?? '',
              readOnly: h.readOnly,
              onChanged: (next) => h.upsertExtAttr(
                'zeebe:Script',
                'expression',
                next as String? ?? '',
              ),
            ),
            BpmnPropertyField(
              id: 'zeebe:Script.resultVariable',
              label: 'Result Variable',
              kind: BpmnPropertyFieldKind.text,
              value: zs?.get('resultVariable') as String? ?? '',
              readOnly: h.readOnly,
              onChanged: (next) => h.upsertExtAttr(
                'zeebe:Script',
                'resultVariable',
                next as String? ?? '',
              ),
            ),
          ],
        ],
      ),
      if (mode == 'jobWorker')
        ..._buildTaskDefinitionGroups(h, h.bo, includeHeaders: true),
    ];
  }

  List<BpmnPropertyGroup> _buildUserTaskGroups(PropertyModdleHelper h) {
    final isZeebeUserTask = h.findExt('zeebe:UserTask') != null;
    final ad = h.findExt('zeebe:AssignmentDefinition');
    final ts = h.findExt('zeebe:TaskSchedule');
    final prio = h.findExt('zeebe:PriorityDefinition');
    final fd = h.findExt('zeebe:FormDefinition');
    final td = h.findExt('zeebe:TaskDefinition');

    final formId = fd?.get('formId') as String? ?? '';
    final formKey = fd?.get('formKey') as String? ?? '';
    final extRef = fd?.get('externalReference') as String? ?? '';
    final formType =
        (extRef.isNotEmpty || (fd?.hasProperty('externalReference') ?? false))
        ? 'external'
        : ((formKey.isNotEmpty || (fd?.hasProperty('formKey') ?? false))
              ? 'custom'
              : ((formId.isNotEmpty || (fd?.hasProperty('formId') ?? false))
                    ? 'camundaForm'
                    : 'none'));
    final formBinding = fd?.get('bindingType') as String? ?? 'latest';

    return <BpmnPropertyGroup>[
      BpmnPropertyGroup(
        id: 'zeebe.userTaskImpl',
        label: 'Zeebe User Task',
        fields: <BpmnPropertyField>[
          BpmnPropertyField(
            id: 'zeebe.userTask.impl',
            label: 'Implementation',
            kind: BpmnPropertyFieldKind.dropdown,
            value: isZeebeUserTask ? 'zeebeUserTask' : 'jobWorker',
            readOnly: h.readOnly,
            options: const <BpmnPropertyOption>[
              BpmnPropertyOption(
                value: 'zeebeUserTask',
                label: 'Camunda user task',
              ),
              BpmnPropertyOption(value: 'jobWorker', label: 'Job worker'),
            ],
            onChanged: (next) {
              h.tx(() {
                if (next == 'zeebeUserTask') {
                  h.removeExtsOfType('zeebe:TaskDefinition');
                  h.ensureExt('zeebe:UserTask');
                } else {
                  h.removeExtsOfType('zeebe:UserTask');
                  h.removeExtsOfType('zeebe:TaskListeners');
                  h.removeExtsOfType('zeebe:PriorityDefinition');
                }
              });
            },
          ),
          if (!isZeebeUserTask && td != null)
            BpmnPropertyField(
              id: 'zeebe:TaskDefinition.retries',
              label: 'Job Retries',
              kind: BpmnPropertyFieldKind.feel,
              feelMode: BpmnFeelMode.optional,
              value: td.get('retries') as String? ?? '',
              readOnly: h.readOnly,
              onChanged: (next) => h.upsertExtAttr(
                'zeebe:TaskDefinition',
                'retries',
                next as String? ?? '',
              ),
            ),
        ],
      ),
      BpmnPropertyGroup(
        id: 'zeebe.assignment',
        label: 'Zeebe Assignment',
        fields: <BpmnPropertyField>[
          BpmnPropertyField(
            id: 'zeebe:AssignmentDefinition.assignee',
            label: 'Assignee',
            kind: BpmnPropertyFieldKind.feel,
            feelMode: BpmnFeelMode.optional,
            value: ad?.get('assignee') as String? ?? '',
            readOnly: h.readOnly,
            onChanged: (next) => h.upsertExtAttr(
              'zeebe:AssignmentDefinition',
              'assignee',
              next as String? ?? '',
            ),
          ),
          BpmnPropertyField(
            id: 'zeebe:AssignmentDefinition.candidateGroups',
            label: 'Candidate Groups',
            kind: BpmnPropertyFieldKind.feel,
            feelMode: BpmnFeelMode.optional,
            value: ad?.get('candidateGroups') as String? ?? '',
            readOnly: h.readOnly,
            onChanged: (next) => h.upsertExtAttr(
              'zeebe:AssignmentDefinition',
              'candidateGroups',
              next as String? ?? '',
            ),
          ),
          BpmnPropertyField(
            id: 'zeebe:AssignmentDefinition.candidateUsers',
            label: 'Candidate Users',
            kind: BpmnPropertyFieldKind.feel,
            feelMode: BpmnFeelMode.optional,
            value: ad?.get('candidateUsers') as String? ?? '',
            readOnly: h.readOnly,
            onChanged: (next) => h.upsertExtAttr(
              'zeebe:AssignmentDefinition',
              'candidateUsers',
              next as String? ?? '',
            ),
          ),
        ],
      ),
      BpmnPropertyGroup(
        id: 'zeebe.schedule',
        label: 'Zeebe Task Schedule',
        initiallyExpanded: ts != null,
        fields: <BpmnPropertyField>[
          BpmnPropertyField(
            id: 'zeebe:TaskSchedule.dueDate',
            label: 'Due Date',
            kind: BpmnPropertyFieldKind.feel,
            feelMode: BpmnFeelMode.optional,
            value: ts?.get('dueDate') as String? ?? '',
            readOnly: h.readOnly,
            onChanged: (next) => h.upsertExtAttr(
              'zeebe:TaskSchedule',
              'dueDate',
              next as String? ?? '',
            ),
          ),
          BpmnPropertyField(
            id: 'zeebe:TaskSchedule.followUpDate',
            label: 'Follow Up Date',
            kind: BpmnPropertyFieldKind.feel,
            feelMode: BpmnFeelMode.optional,
            value: ts?.get('followUpDate') as String? ?? '',
            readOnly: h.readOnly,
            onChanged: (next) => h.upsertExtAttr(
              'zeebe:TaskSchedule',
              'followUpDate',
              next as String? ?? '',
            ),
          ),
        ],
      ),
      if (isZeebeUserTask)
        BpmnPropertyGroup(
          id: 'zeebe.priority',
          label: 'Zeebe Priority',
          initiallyExpanded: prio != null,
          fields: <BpmnPropertyField>[
            BpmnPropertyField(
              id: 'zeebe:PriorityDefinition.priority',
              label: 'Priority (0-100)',
              kind: BpmnPropertyFieldKind.feel,
              feelMode: BpmnFeelMode.optional,
              value: prio?.get('priority') as String? ?? '50',
              readOnly: h.readOnly,
              onChanged: (next) => h.upsertExtAttr(
                'zeebe:PriorityDefinition',
                'priority',
                next as String? ?? '',
              ),
            ),
          ],
        ),
      BpmnPropertyGroup(
        id: 'zeebe.form',
        label: 'Zeebe Form',
        initiallyExpanded: formType != 'none',
        fields: <BpmnPropertyField>[
          BpmnPropertyField(
            id: 'zeebe.form.type',
            label: 'Form Type',
            kind: BpmnPropertyFieldKind.dropdown,
            value: formType,
            readOnly: h.readOnly,
            options: const <BpmnPropertyOption>[
              BpmnPropertyOption(value: 'none', label: '<none>'),
              BpmnPropertyOption(value: 'camundaForm', label: 'Camunda Form'),
              BpmnPropertyOption(
                value: 'external',
                label: 'External Reference',
              ),
              BpmnPropertyOption(value: 'custom', label: 'Custom Form Key'),
            ],
            onChanged: (next) {
              h.tx(() {
                if (next == 'none') {
                  h.removeExtsOfType('zeebe:FormDefinition');
                } else {
                  final formDef = h.ensureExt('zeebe:FormDefinition');
                  h.modeling.updateModdleProperties(
                    h.element,
                    formDef,
                    <String, Object?>{
                      'formId': next == 'camundaForm' ? '' : null,
                      'externalReference': next == 'external' ? '' : null,
                      'formKey': next == 'custom' ? '' : null,
                      'bindingType': next == 'camundaForm' ? 'latest' : null,
                      'versionTag': null,
                    },
                  );
                }
              });
            },
          ),
          if (formType == 'camundaForm') ...<BpmnPropertyField>[
            BpmnPropertyField(
              id: 'zeebe:FormDefinition.formId',
              label: 'Form ID',
              kind: BpmnPropertyFieldKind.text,
              value: formId,
              readOnly: h.readOnly,
              onChanged: (next) => h.upsertExtAttr(
                'zeebe:FormDefinition',
                'formId',
                next as String? ?? '',
              ),
            ),
            _bindingTypeDropdown(
              h,
              id: 'zeebe:FormDefinition.bindingType',
              value: formBinding,
              onChanged: (next) =>
                  h.upsertExtAttr('zeebe:FormDefinition', 'bindingType', next),
            ),
            if (formBinding == 'versionTag')
              BpmnPropertyField(
                id: 'zeebe:FormDefinition.versionTag',
                label: 'Version Tag',
                kind: BpmnPropertyFieldKind.text,
                value: fd?.get('versionTag') as String? ?? '',
                readOnly: h.readOnly,
                onChanged: (next) => h.upsertExtAttr(
                  'zeebe:FormDefinition',
                  'versionTag',
                  next as String? ?? '',
                ),
              ),
          ],
          if (formType == 'external')
            BpmnPropertyField(
              id: 'zeebe:FormDefinition.externalReference',
              label: 'External Reference',
              kind: BpmnPropertyFieldKind.text,
              value: extRef,
              readOnly: h.readOnly,
              onChanged: (next) => h.upsertExtAttr(
                'zeebe:FormDefinition',
                'externalReference',
                next as String? ?? '',
              ),
            ),
          if (formType == 'custom')
            BpmnPropertyField(
              id: 'zeebe:FormDefinition.formKey',
              label: 'Form Key',
              kind: BpmnPropertyFieldKind.text,
              value: formKey,
              readOnly: h.readOnly,
              onChanged: (next) => h.upsertExtAttr(
                'zeebe:FormDefinition',
                'formKey',
                next as String? ?? '',
              ),
            ),
        ],
      ),
      BpmnPropertyGroup(
        id: 'zeebe.userTaskHeaders',
        label: 'Zeebe Task Headers',
        initiallyExpanded: h.findExt('zeebe:TaskHeaders') != null,
        fields: <BpmnPropertyField>[
          BpmnPropertyField(
            id: 'zeebe:TaskHeaders',
            label: 'Headers',
            kind: BpmnPropertyFieldKind.keyValueList,
            value: PropertyModdleHelper.readHeaderMap(
              h.findExt('zeebe:TaskHeaders'),
            ),
            readOnly: h.readOnly,
            onChanged: (next) {
              if (next is Map<String, String>) {
                h.writeZeebeHeaders(
                  h.bo,
                  'values',
                  next,
                  isExtensionList: true,
                );
              }
            },
          ),
        ],
      ),
    ];
  }

  List<BpmnPropertyGroup> _buildTaskDefinitionGroups(
    PropertyModdleHelper h,
    ModdleElement owner, {
    required bool includeHeaders,
  }) {
    final td = h.findExt('zeebe:TaskDefinition', onBo: owner);
    final jp = h.findExt('zeebe:JobPriorityDefinition', onBo: owner);
    final headersEl = h.findExt('zeebe:TaskHeaders', onBo: owner);
    return <BpmnPropertyGroup>[
      BpmnPropertyGroup(
        id: 'zeebe.taskDefinition',
        label: 'Zeebe Task Definition',
        fields: <BpmnPropertyField>[
          BpmnPropertyField(
            id: 'zeebe:TaskDefinition.type',
            label: 'Job Type',
            kind: BpmnPropertyFieldKind.feel,
            feelMode: BpmnFeelMode.optional,
            value: td?.get('type') as String? ?? '',
            readOnly: h.readOnly,
            onChanged: (next) => h.upsertExtAttr(
              'zeebe:TaskDefinition',
              'type',
              next as String? ?? '',
              onBo: owner,
            ),
          ),
          BpmnPropertyField(
            id: 'zeebe:TaskDefinition.retries',
            label: 'Retries',
            kind: BpmnPropertyFieldKind.feel,
            feelMode: BpmnFeelMode.optional,
            value: td?.get('retries') as String? ?? '3',
            readOnly: h.readOnly,
            onChanged: (next) => h.upsertExtAttr(
              'zeebe:TaskDefinition',
              'retries',
              next as String? ?? '',
              onBo: owner,
            ),
          ),
          if (!owner.instanceOf('bpmn:Event'))
            BpmnPropertyField(
              id: 'zeebe:TaskDefinition.jobPriority',
              label: 'Job Priority',
              kind: BpmnPropertyFieldKind.feel,
              feelMode: BpmnFeelMode.optional,
              value: jp?.get('priority') as String? ?? '',
              readOnly: h.readOnly,
              onChanged: (next) => h.upsertExtAttr(
                'zeebe:JobPriorityDefinition',
                'priority',
                next as String? ?? '',
                onBo: owner,
              ),
            ),
          if (includeHeaders)
            BpmnPropertyField(
              id: 'zeebe:TaskHeaders',
              label: 'Task Headers',
              kind: BpmnPropertyFieldKind.keyValueList,
              value: PropertyModdleHelper.readHeaderMap(headersEl),
              readOnly: h.readOnly,
              onChanged: (next) {
                if (next is Map<String, String>) {
                  h.writeZeebeHeaders(
                    owner,
                    'values',
                    next,
                    isExtensionList: true,
                  );
                }
              },
            ),
        ],
      ),
    ];
  }

  BpmnPropertyGroup _buildCalledElementGroup(PropertyModdleHelper h) {
    final ce = h.findExt('zeebe:CalledElement');
    final bindingType = ce?.get('bindingType') as String? ?? 'latest';
    return BpmnPropertyGroup(
      id: 'zeebe.calledElement',
      label: 'Zeebe Called Element',
      fields: <BpmnPropertyField>[
        BpmnPropertyField(
          id: 'zeebe:CalledElement.processId',
          label: 'Process ID',
          kind: BpmnPropertyFieldKind.feel,
          feelMode: BpmnFeelMode.optional,
          value: ce?.get('processId') as String? ?? '',
          readOnly: h.readOnly,
          onChanged: (next) => h.upsertExtAttr(
            'zeebe:CalledElement',
            'processId',
            next as String? ?? '',
          ),
        ),
        _bindingTypeDropdown(
          h,
          id: 'zeebe:CalledElement.bindingType',
          value: bindingType,
          onChanged: (next) =>
              h.upsertExtAttr('zeebe:CalledElement', 'bindingType', next),
        ),
        if (bindingType == 'versionTag')
          BpmnPropertyField(
            id: 'zeebe:CalledElement.versionTag',
            label: 'Version Tag',
            kind: BpmnPropertyFieldKind.text,
            value: ce?.get('versionTag') as String? ?? '',
            readOnly: h.readOnly,
            onChanged: (next) => h.upsertExtAttr(
              'zeebe:CalledElement',
              'versionTag',
              next as String? ?? '',
            ),
          ),
        BpmnPropertyField(
          id: 'zeebe:CalledElement.businessId',
          label: 'Business ID',
          kind: BpmnPropertyFieldKind.feel,
          feelMode: BpmnFeelMode.optional,
          value: ce?.get('businessId') as String? ?? '',
          readOnly: h.readOnly,
          onChanged: (next) => h.upsertExtAttr(
            'zeebe:CalledElement',
            'businessId',
            next as String? ?? '',
          ),
        ),
        BpmnPropertyField(
          id: 'zeebe:CalledElement.propagateAllChildVariables',
          label: 'Propagate All Child Variables',
          kind: BpmnPropertyFieldKind.checkbox,
          value: ce?.get('propagateAllChildVariables') == true,
          readOnly: h.readOnly,
          onChanged: (next) => h.upsertExtAttr(
            'zeebe:CalledElement',
            'propagateAllChildVariables',
            next == true,
          ),
        ),
        BpmnPropertyField(
          id: 'zeebe:CalledElement.propagateAllParentVariables',
          label: 'Propagate All Parent Variables',
          kind: BpmnPropertyFieldKind.checkbox,
          value: ce?.get('propagateAllParentVariables') != false,
          readOnly: h.readOnly,
          onChanged: (next) => h.upsertExtAttr(
            'zeebe:CalledElement',
            'propagateAllParentVariables',
            next == true,
          ),
        ),
      ],
    );
  }

  List<BpmnPropertyGroup> _buildAdHocGroups(PropertyModdleHelper h) {
    final td = h.findExt('zeebe:TaskDefinition');
    final adHoc = h.findExt('zeebe:AdHoc');
    final impl = td != null ? 'jobWorker' : 'bpmn';
    return <BpmnPropertyGroup>[
      BpmnPropertyGroup(
        id: 'zeebe.adHoc',
        label: 'Zeebe Ad-Hoc Sub-Process',
        fields: <BpmnPropertyField>[
          BpmnPropertyField(
            id: 'zeebe.adHoc.impl',
            label: 'Implementation',
            kind: BpmnPropertyFieldKind.dropdown,
            value: impl,
            readOnly: h.readOnly,
            options: const <BpmnPropertyOption>[
              BpmnPropertyOption(value: 'bpmn', label: 'BPMN'),
              BpmnPropertyOption(value: 'jobWorker', label: 'Job worker'),
            ],
            onChanged: (next) {
              h.tx(() {
                if (next == 'jobWorker') {
                  h.ensureExt('zeebe:TaskDefinition');
                } else {
                  h.removeExtsOfType('zeebe:TaskDefinition');
                  h.removeExtsOfType('zeebe:TaskHeaders');
                }
              });
            },
          ),
          BpmnPropertyField(
            id: 'zeebe:AdHoc.activeElementsCollection',
            label: 'Active Elements Collection',
            kind: BpmnPropertyFieldKind.feel,
            feelMode: BpmnFeelMode.always,
            value: adHoc?.get('activeElementsCollection') as String? ?? '',
            readOnly: h.readOnly,
            onChanged: (next) => h.upsertExtAttr(
              'zeebe:AdHoc',
              'activeElementsCollection',
              next as String? ?? '',
            ),
          ),
          BpmnPropertyField(
            id: 'zeebe:AdHoc.outputCollection',
            label: 'Output Collection',
            kind: BpmnPropertyFieldKind.text,
            value: adHoc?.get('outputCollection') as String? ?? '',
            readOnly: h.readOnly,
            onChanged: (next) => h.upsertExtAttr(
              'zeebe:AdHoc',
              'outputCollection',
              next as String? ?? '',
            ),
          ),
          BpmnPropertyField(
            id: 'zeebe:AdHoc.outputElement',
            label: 'Output Element',
            kind: BpmnPropertyFieldKind.feel,
            feelMode: BpmnFeelMode.always,
            value: adHoc?.get('outputElement') as String? ?? '',
            readOnly: h.readOnly,
            onChanged: (next) => h.upsertExtAttr(
              'zeebe:AdHoc',
              'outputElement',
              next as String? ?? '',
            ),
          ),
        ],
      ),
      if (impl == 'jobWorker')
        ..._buildTaskDefinitionGroups(h, h.bo, includeHeaders: true),
    ];
  }

  BpmnPropertyGroup _buildMultiInstanceGroup(
    PropertyModdleHelper h,
    ModdleElement loop,
  ) {
    final zl = h.findExt('zeebe:LoopCharacteristics', onBo: loop);
    return BpmnPropertyGroup(
      id: 'zeebe.multiInstance',
      label: 'Zeebe Multi-Instance',
      fields: <BpmnPropertyField>[
        BpmnPropertyField(
          id: 'zeebe:LoopCharacteristics.inputCollection',
          label: 'Input Collection',
          kind: BpmnPropertyFieldKind.feel,
          feelMode: BpmnFeelMode.always,
          value: zl?.get('inputCollection') as String? ?? '',
          readOnly: h.readOnly,
          onChanged: (next) => h.upsertExtAttr(
            'zeebe:LoopCharacteristics',
            'inputCollection',
            next as String? ?? '',
            onBo: loop,
          ),
        ),
        BpmnPropertyField(
          id: 'zeebe:LoopCharacteristics.inputElement',
          label: 'Input Element',
          kind: BpmnPropertyFieldKind.text,
          value: zl?.get('inputElement') as String? ?? '',
          readOnly: h.readOnly,
          onChanged: (next) => h.upsertExtAttr(
            'zeebe:LoopCharacteristics',
            'inputElement',
            next as String? ?? '',
            onBo: loop,
          ),
        ),
        BpmnPropertyField(
          id: 'zeebe:LoopCharacteristics.outputCollection',
          label: 'Output Collection',
          kind: BpmnPropertyFieldKind.text,
          value: zl?.get('outputCollection') as String? ?? '',
          readOnly: h.readOnly,
          onChanged: (next) => h.upsertExtAttr(
            'zeebe:LoopCharacteristics',
            'outputCollection',
            next as String? ?? '',
            onBo: loop,
          ),
        ),
        BpmnPropertyField(
          id: 'zeebe:LoopCharacteristics.outputElement',
          label: 'Output Element',
          kind: BpmnPropertyFieldKind.feel,
          feelMode: BpmnFeelMode.always,
          value: zl?.get('outputElement') as String? ?? '',
          readOnly: h.readOnly,
          onChanged: (next) => h.upsertExtAttr(
            'zeebe:LoopCharacteristics',
            'outputElement',
            next as String? ?? '',
            onBo: loop,
          ),
        ),
      ],
    );
  }

  BpmnPropertyGroup _buildMessageSubscriptionGroup(
    PropertyModdleHelper h,
    ModdleElement? msgDef,
  ) {
    final msgRef =
        (h.bo.get('messageRef') ?? msgDef?.get('messageRef')) as ModdleElement?;
    final targetBo = msgRef ?? h.bo;
    final sub =
        h.findExt('zeebe:Subscription', onBo: targetBo) ??
        h.findExt('zeebe:Subscription');
    return BpmnPropertyGroup(
      id: 'zeebe.subscription',
      label: 'Zeebe Message Subscription',
      fields: <BpmnPropertyField>[
        BpmnPropertyField(
          id: 'zeebe:Subscription.correlationKey',
          label: 'Correlation Key',
          kind: BpmnPropertyFieldKind.feel,
          feelMode: BpmnFeelMode.always,
          value: sub?.get('correlationKey') as String? ?? '',
          readOnly: h.readOnly,
          onChanged: (next) {
            h.tx(() {
              var owner = msgRef ?? h.bo;
              if (owner == h.bo &&
                  msgDef != null &&
                  msgDef.get('messageRef') == null) {
                // Ensure a bpmn:Message exists if attached to MessageEventDefinition.
                final defs = h.controller.definitions;
                final createdMsg = h.factory.create<ModdleElement>(
                  'bpmn:Message',
                  <String, Object?>{'name': 'Message_${h.bo.get('id') ?? '1'}'},
                );
                if (defs != null) {
                  createdMsg.moddleParent = defs;
                  h.modeling.updateModdleProperties(
                    h.element,
                    defs,
                    <String, Object?>{
                      'rootElements': <Object?>[
                        ...defs.rootElements,
                        createdMsg,
                      ],
                    },
                  );
                }
                h.modeling.updateModdleProperties(
                  h.element,
                  msgDef,
                  <String, Object?>{'messageRef': createdMsg},
                );
                owner = createdMsg;
              }
              h.upsertExtAttr(
                'zeebe:Subscription',
                'correlationKey',
                next as String? ?? '',
                onBo: owner,
              );
            });
          },
        ),
      ],
    );
  }

  List<BpmnPropertyGroup> _buildIoMappingGroups(PropertyModdleHelper h) {
    final io = h.findExt('zeebe:IoMapping');
    final inputs = (io?.get('inputParameters') as List<Object?>? ?? const [])
        .whereType<ModdleElement>()
        .toList();
    final outputs = (io?.get('outputParameters') as List<Object?>? ?? const [])
        .whereType<ModdleElement>()
        .toList();

    return <BpmnPropertyGroup>[
      BpmnPropertyGroup(
        id: 'zeebe.inputs',
        label: 'Zeebe Inputs',
        initiallyExpanded: inputs.isNotEmpty,
        fields: <BpmnPropertyField>[
          BpmnPropertyField(
            id: 'zeebe.inputs.list',
            label: 'Input Mappings',
            kind: BpmnPropertyFieldKind.collection,
            addItemLabel: 'Add Input',
            readOnly: h.readOnly,
            onAddItem: () {
              h.tx(() {
                final container = h.ensureExt('zeebe:IoMapping');
                final inp = h.factory.create<ModdleElement>(
                  'zeebe:Input',
                  <String, Object?>{
                    'source': '= ',
                    'target': 'localVar_${inputs.length + 1}',
                  },
                );
                h.addToList(container, 'inputParameters', inp);
              });
            },
            collectionItems: <BpmnPropertyCollectionItem>[
              for (var i = 0; i < inputs.length; i++)
                BpmnPropertyCollectionItem(
                  id: 'zeebe_in_$i',
                  title: inputs[i].get('target') as String? ?? 'Input ${i + 1}',
                  subtitle: inputs[i].get('source') as String?,
                  onDelete: () =>
                      h.removeFromList(io!, 'inputParameters', inputs[i]),
                  fields: <BpmnPropertyField>[
                    h.textAttr(
                      'target',
                      'Local Variable Name',
                      targetBo: inputs[i],
                      idPrefix: 'z_in_$i',
                    ),
                    h.textAttr(
                      'source',
                      'Variable Assignment Value',
                      targetBo: inputs[i],
                      feel: true,
                      feelMode: BpmnFeelMode.always,
                      idPrefix: 'z_in_$i',
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
      BpmnPropertyGroup(
        id: 'zeebe.outputs',
        label: 'Zeebe Outputs',
        initiallyExpanded: outputs.isNotEmpty,
        fields: <BpmnPropertyField>[
          BpmnPropertyField(
            id: 'zeebe.outputs.list',
            label: 'Output Mappings',
            kind: BpmnPropertyFieldKind.collection,
            addItemLabel: 'Add Output',
            readOnly: h.readOnly,
            onAddItem: () {
              h.tx(() {
                final container = h.ensureExt('zeebe:IoMapping');
                final out = h.factory.create<ModdleElement>(
                  'zeebe:Output',
                  <String, Object?>{
                    'source': '= ',
                    'target': 'processVar_${outputs.length + 1}',
                  },
                );
                h.addToList(container, 'outputParameters', out);
              });
            },
            collectionItems: <BpmnPropertyCollectionItem>[
              for (var i = 0; i < outputs.length; i++)
                BpmnPropertyCollectionItem(
                  id: 'zeebe_out_$i',
                  title:
                      outputs[i].get('target') as String? ?? 'Output ${i + 1}',
                  subtitle: outputs[i].get('source') as String?,
                  onDelete: () =>
                      h.removeFromList(io!, 'outputParameters', outputs[i]),
                  fields: <BpmnPropertyField>[
                    h.textAttr(
                      'source',
                      'Process Variable Assignment Value',
                      targetBo: outputs[i],
                      feel: true,
                      feelMode: BpmnFeelMode.always,
                      idPrefix: 'z_out_$i',
                    ),
                    h.textAttr(
                      'target',
                      'Process Variable Name',
                      targetBo: outputs[i],
                      idPrefix: 'z_out_$i',
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    ];
  }

  BpmnPropertyGroup _buildExecutionListenersGroup(
    PropertyModdleHelper h,
    ModdleElement owner,
  ) {
    final container = h.findExt('zeebe:ExecutionListeners', onBo: owner);
    final listeners =
        (container?.get('listeners') as List<Object?>? ?? const [])
            .whereType<ModdleElement>()
            .toList();
    return BpmnPropertyGroup(
      id: 'zeebe.executionListeners',
      label: 'Zeebe Execution Listeners',
      initiallyExpanded: listeners.isNotEmpty,
      fields: <BpmnPropertyField>[
        BpmnPropertyField(
          id: 'zeebe.execListeners.list',
          label: 'Execution Listeners',
          kind: BpmnPropertyFieldKind.collection,
          addItemLabel: 'Add Listener',
          readOnly: h.readOnly,
          onAddItem: () {
            h.tx(() {
              final c = h.ensureExt('zeebe:ExecutionListeners', onBo: owner);
              final l = h.factory.create<ModdleElement>(
                'zeebe:ExecutionListener',
                <String, Object?>{'eventType': 'start', 'type': ''},
              );
              h.addToList(c, 'listeners', l);
            });
          },
          collectionItems: <BpmnPropertyCollectionItem>[
            for (var i = 0; i < listeners.length; i++)
              BpmnPropertyCollectionItem(
                id: 'zeebe_el_$i',
                title:
                    listeners[i].get('eventType') as String? ??
                    'Listener ${i + 1}',
                subtitle: listeners[i].get('type') as String?,
                onDelete: () =>
                    h.removeFromList(container!, 'listeners', listeners[i]),
                fields: <BpmnPropertyField>[
                  BpmnPropertyField(
                    id: 'zeebe_el_$i.eventType',
                    label: 'Event Type',
                    kind: BpmnPropertyFieldKind.dropdown,
                    value: listeners[i].get('eventType') as String? ?? 'start',
                    readOnly: h.readOnly,
                    options: const <BpmnPropertyOption>[
                      BpmnPropertyOption(value: 'start', label: 'start'),
                      BpmnPropertyOption(value: 'end', label: 'end'),
                    ],
                    onChanged: (next) => h.modeling.updateModdleProperties(
                      h.element,
                      listeners[i],
                      <String, Object?>{'eventType': next},
                    ),
                  ),
                  h.textAttr(
                    'type',
                    'Listener Type',
                    targetBo: listeners[i],
                    feel: true,
                    idPrefix: 'z_el_$i',
                  ),
                  h.textAttr(
                    'retries',
                    'Retries',
                    targetBo: listeners[i],
                    feel: true,
                    idPrefix: 'z_el_$i',
                  ),
                  BpmnPropertyField(
                    id: 'zeebe_el_$i.headers',
                    label: 'Headers',
                    kind: BpmnPropertyFieldKind.keyValueList,
                    value: PropertyModdleHelper.readHeaderMap(
                      listeners[i].get('headers') as ModdleElement?,
                    ),
                    readOnly: h.readOnly,
                    onChanged: (next) {
                      if (next is Map<String, String>) {
                        h.writeZeebeHeaders(listeners[i], 'headers', next);
                      }
                    },
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }

  BpmnPropertyGroup _buildTaskListenersGroup(PropertyModdleHelper h) {
    final container = h.findExt('zeebe:TaskListeners');
    final listeners =
        (container?.get('listeners') as List<Object?>? ?? const [])
            .whereType<ModdleElement>()
            .toList();
    return BpmnPropertyGroup(
      id: 'zeebe.taskListeners',
      label: 'Zeebe Task Listeners',
      initiallyExpanded: listeners.isNotEmpty,
      fields: <BpmnPropertyField>[
        BpmnPropertyField(
          id: 'zeebe.taskListeners.list',
          label: 'Task Listeners',
          kind: BpmnPropertyFieldKind.collection,
          addItemLabel: 'Add Listener',
          readOnly: h.readOnly,
          onAddItem: () {
            h.tx(() {
              final c = h.ensureExt('zeebe:TaskListeners');
              final l = h.factory.create<ModdleElement>(
                'zeebe:TaskListener',
                <String, Object?>{'eventType': 'creating', 'type': ''},
              );
              h.addToList(c, 'listeners', l);
            });
          },
          collectionItems: <BpmnPropertyCollectionItem>[
            for (var i = 0; i < listeners.length; i++)
              BpmnPropertyCollectionItem(
                id: 'zeebe_tl_$i',
                title:
                    listeners[i].get('eventType') as String? ??
                    'Task Listener ${i + 1}',
                subtitle: listeners[i].get('type') as String?,
                onDelete: () =>
                    h.removeFromList(container!, 'listeners', listeners[i]),
                fields: <BpmnPropertyField>[
                  BpmnPropertyField(
                    id: 'zeebe_tl_$i.eventType',
                    label: 'Event Type',
                    kind: BpmnPropertyFieldKind.dropdown,
                    value:
                        listeners[i].get('eventType') as String? ?? 'creating',
                    readOnly: h.readOnly,
                    options: const <BpmnPropertyOption>[
                      BpmnPropertyOption(value: 'creating', label: 'creating'),
                      BpmnPropertyOption(
                        value: 'assigning',
                        label: 'assigning',
                      ),
                      BpmnPropertyOption(value: 'updating', label: 'updating'),
                      BpmnPropertyOption(
                        value: 'completing',
                        label: 'completing',
                      ),
                      BpmnPropertyOption(
                        value: 'canceling',
                        label: 'canceling',
                      ),
                    ],
                    onChanged: (next) => h.modeling.updateModdleProperties(
                      h.element,
                      listeners[i],
                      <String, Object?>{'eventType': next},
                    ),
                  ),
                  h.textAttr(
                    'type',
                    'Listener Type',
                    targetBo: listeners[i],
                    feel: true,
                    idPrefix: 'z_tl_$i',
                  ),
                  h.textAttr(
                    'retries',
                    'Retries',
                    targetBo: listeners[i],
                    feel: true,
                    idPrefix: 'z_tl_$i',
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }

  BpmnPropertyGroup _buildExtensionPropertiesGroup(
    PropertyModdleHelper h,
    ModdleElement owner,
  ) {
    final container = h.findExt('zeebe:Properties', onBo: owner);
    final items = (container?.get('properties') as List<Object?>? ?? const [])
        .whereType<ModdleElement>()
        .toList();
    return BpmnPropertyGroup(
      id: 'zeebe.extensionProperties',
      label: 'Zeebe Extension Properties',
      initiallyExpanded: items.isNotEmpty,
      fields: <BpmnPropertyField>[
        BpmnPropertyField(
          id: 'zeebe.extProps.list',
          label: 'Properties',
          kind: BpmnPropertyFieldKind.collection,
          addItemLabel: 'Add Property',
          readOnly: h.readOnly,
          onAddItem: () {
            h.tx(() {
              final c = h.ensureExt('zeebe:Properties', onBo: owner);
              final p = h.factory.create<ModdleElement>(
                'zeebe:Property',
                <String, Object?>{
                  'name': 'prop_${items.length + 1}',
                  'value': '',
                },
              );
              h.addToList(c, 'properties', p);
            });
          },
          collectionItems: <BpmnPropertyCollectionItem>[
            for (var i = 0; i < items.length; i++)
              BpmnPropertyCollectionItem(
                id: 'zeebe_prop_$i',
                title: items[i].get('name') as String? ?? 'Property ${i + 1}',
                subtitle: items[i].get('value') as String?,
                onDelete: () =>
                    h.removeFromList(container!, 'properties', items[i]),
                fields: <BpmnPropertyField>[
                  h.textAttr(
                    'name',
                    'Name',
                    targetBo: items[i],
                    idPrefix: 'z_prop_$i',
                  ),
                  h.textAttr(
                    'value',
                    'Value',
                    targetBo: items[i],
                    idPrefix: 'z_prop_$i',
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }

  BpmnPropertyField _bindingTypeDropdown(
    PropertyModdleHelper h, {
    required String id,
    required String value,
    required void Function(String? next) onChanged,
  }) {
    return BpmnPropertyField(
      id: id,
      label: 'Binding Type',
      kind: BpmnPropertyFieldKind.dropdown,
      value: value,
      readOnly: h.readOnly,
      options: const <BpmnPropertyOption>[
        BpmnPropertyOption(value: 'latest', label: 'latest'),
        BpmnPropertyOption(value: 'deployment', label: 'deployment'),
        BpmnPropertyOption(value: 'versionTag', label: 'versionTag'),
      ],
      onChanged: (next) => onChanged(next as String?),
    );
  }
}
