import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

import '../controller/bpmn_extension_contracts.dart';
import '../controller/coim_bpmn_controller.dart';
import 'property_moddle_helpers.dart';

/// Complete Camunda 7 (`camunda:*`) properties provider covering Process,
/// Implementation (Class/Expression/Delegate/External/Connector/DMN), Forms,
/// CallActivity In/Out, Script, Condition, Async/Retry, Multi-Instance,
/// Inputs/Outputs, Listeners, Field Injections, Errors, and Extension Properties.
class Camunda7PropertiesProvider extends BpmnPropertiesProvider {
  const Camunda7PropertiesProvider();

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

    if (controller.profile != BpmnModdleProfile.camunda7 &&
        !PropertyModdleHelper.hasPrefixExtension(bo, 'camunda:') &&
        (procRef == null ||
            !PropertyModdleHelper.hasPrefixExtension(procRef, 'camunda:'))) {
      return const <BpmnPropertyGroup>[];
    }

    if (controller.modeler.moddle.getPackage('camunda') == null) {
      controller.modeler.moddle.registerPackage(camundaPackageDescriptor);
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

    // 2. Start Initiator
    if (bo.instanceOf('bpmn:StartEvent')) {
      groups.add(
        BpmnPropertyGroup(
          id: 'camunda.initiator',
          label: 'Camunda Start Initiator',
          initiallyExpanded:
              (bo.get('camunda:initiator') as String? ?? '').isNotEmpty,
          fields: <BpmnPropertyField>[
            h.textAttr('camunda:initiator', 'Initiator'),
          ],
        ),
      );
    }

    // 3. Implementation (ServiceTask / SendTask / BusinessRuleTask / MessageEventDefinition)
    final implBo = _getServiceTaskLikeBo(bo);
    if (implBo != null && !bo.instanceOf('bpmn:ScriptTask')) {
      groups.add(_buildImplementationGroup(h, bo, implBo));
    }

    // 4. Errors (External ServiceTask)
    if (bo.instanceOf('bpmn:ServiceTask') &&
        _implType(implBo ?? bo) == 'external') {
      groups.add(_buildErrorsGroup(h));
    }

    // 5. User Assignment
    if (bo.instanceOf('bpmn:UserTask')) {
      groups.add(
        BpmnPropertyGroup(
          id: 'camunda.assignment',
          label: 'Camunda User Assignment',
          fields: <BpmnPropertyField>[
            h.textAttr('camunda:assignee', 'Assignee'),
            h.textAttr('camunda:candidateUsers', 'Candidate Users'),
            h.textAttr('camunda:candidateGroups', 'Candidate Groups'),
            h.textAttr(
              'camunda:dueDate',
              'Due Date',
              helperText: 'ISO 8601 or EL',
            ),
            h.textAttr('camunda:followUpDate', 'Follow Up Date'),
            h.textAttr('camunda:priority', 'Priority'),
          ],
        ),
      );
    }

    // 6. Forms (UserTask & StartEvent)
    if (bo.instanceOf('bpmn:UserTask') || bo.instanceOf('bpmn:StartEvent')) {
      groups.add(_buildFormsGroup(h));
    }

    // 7. ScriptTask extensions
    if (bo.instanceOf('bpmn:ScriptTask')) {
      final resource = bo.get('camunda:resource') as String? ?? '';
      groups.add(
        BpmnPropertyGroup(
          id: 'camunda.scriptTask',
          label: 'Camunda Script',
          fields: <BpmnPropertyField>[
            BpmnPropertyField(
              id: 'camunda.scriptType',
              label: 'Script Type',
              kind: BpmnPropertyFieldKind.dropdown,
              value: resource.isNotEmpty || bo.hasProperty('camunda:resource')
                  ? 'resource'
                  : 'inline',
              readOnly: h.readOnly,
              options: const <BpmnPropertyOption>[
                BpmnPropertyOption(value: 'inline', label: 'Inline Script'),
                BpmnPropertyOption(
                  value: 'resource',
                  label: 'External Resource',
                ),
              ],
              onChanged: (next) {
                h.tx(() {
                  if (next == 'resource') {
                    h.modeling.updateProperties(element, <String, Object?>{
                      'script': null,
                      'camunda:resource': resource.isEmpty ? '' : resource,
                    });
                  } else {
                    h.modeling.updateProperties(
                      element,
                      const <String, Object?>{'camunda:resource': null},
                    );
                  }
                });
              },
            ),
            if (bo.hasProperty('camunda:resource'))
              h.textAttr('camunda:resource', 'Resource'),
            h.textAttr('camunda:resultVariable', 'Result Variable'),
          ],
        ),
      );
    }

    // 8. SequenceFlow / ConditionalEvent Condition extensions
    if (bo.instanceOf('bpmn:SequenceFlow') ||
        getEventDefinition(bo, 'bpmn:ConditionalEventDefinition') != null) {
      final condGroup = _buildConditionGroup(h);
      if (condGroup != null) groups.add(condGroup);
    }

    // 9. CallActivity & In/Out Mappings
    if (bo.instanceOf('bpmn:CallActivity')) {
      groups.addAll(_buildCallActivityGroups(h));
    }

    // 10. Multi-Instance Camunda Extensions
    final loop = bo.get('loopCharacteristics') as ModdleElement?;
    if (loop != null &&
        loop.instanceOf('bpmn:MultiInstanceLoopCharacteristics')) {
      groups.add(
        BpmnPropertyGroup(
          id: 'camunda.multiInstance',
          label: 'Camunda Multi-Instance',
          initiallyExpanded: false,
          fields: <BpmnPropertyField>[
            h.textAttr(
              'camunda:collection',
              'Collection',
              targetBo: loop,
              idPrefix: 'mi',
            ),
            h.textAttr(
              'camunda:elementVariable',
              'Element Variable',
              targetBo: loop,
              idPrefix: 'mi',
            ),
            h.boolAttr(
              'camunda:asyncBefore',
              'Asynchronous Before',
              targetBo: loop,
              idPrefix: 'mi',
            ),
            h.boolAttr(
              'camunda:asyncAfter',
              'Asynchronous After',
              targetBo: loop,
              idPrefix: 'mi',
            ),
            h.boolAttr(
              'camunda:exclusive',
              'Exclusive',
              targetBo: loop,
              defaultValue: true,
              idPrefix: 'mi',
            ),
            _retryCycleField(h, loop, idPrefix: 'camunda.mi.retry'),
          ],
        ),
      );
    }

    // 11. Async Continuations & Job Execution (FlowNodes)
    if (bo.instanceOf('bpmn:FlowNode')) {
      final asyncBefore = bo.get('camunda:asyncBefore') == true;
      final asyncAfter = bo.get('camunda:asyncAfter') == true;
      final retry = h.findExt('camunda:FailedJobRetryTimeCycle');
      groups.add(
        BpmnPropertyGroup(
          id: 'camunda.async',
          label: 'Camunda Asynchronous & Job Execution',
          initiallyExpanded: asyncBefore || asyncAfter || retry != null,
          fields: <BpmnPropertyField>[
            h.boolAttr('camunda:asyncBefore', 'Asynchronous Before'),
            h.boolAttr('camunda:asyncAfter', 'Asynchronous After'),
            h.boolAttr('camunda:exclusive', 'Exclusive', defaultValue: true),
            if (asyncBefore || asyncAfter)
              _retryCycleField(h, bo, idPrefix: 'camunda.job.retry'),
            h.textAttr('camunda:jobPriority', 'Job Priority'),
          ],
        ),
      );
    }

    // 12. Input / Output Parameters
    if (bo.instanceOf('bpmn:Activity') || bo.instanceOf('bpmn:ThrowEvent')) {
      groups.addAll(
        _buildInputOutputGroups(h, owner: bo, idPrefix: 'camunda.io'),
      );
    }

    // 13. Execution Listeners
    if (bo.instanceOf('bpmn:FlowNode') ||
        bo.instanceOf('bpmn:SequenceFlow') ||
        processBo != null) {
      final listenerOwner = bo.instanceOf('bpmn:Participant') ? processBo! : bo;
      groups.add(_buildExecutionListenersGroup(h, listenerOwner));
    }

    // 14. Task Listeners
    if (bo.instanceOf('bpmn:UserTask')) {
      groups.add(_buildTaskListenersGroup(h));
    }

    // 15. Direct Field Injections (Class / DelegateExpression)
    if (implBo != null &&
        (_implType(implBo) == 'class' ||
            _implType(implBo) == 'delegateExpression')) {
      groups.add(
        BpmnPropertyGroup(
          id: 'camunda.fields',
          label: 'Camunda Field Injections',
          initiallyExpanded: h
              .findExts('camunda:Field', onBo: implBo)
              .isNotEmpty,
          fields: <BpmnPropertyField>[
            _buildFieldsCollection(
              h,
              owner: implBo,
              id: 'camunda.fields.list',
              label: 'Fields',
              isExtList: true,
            ),
          ],
        ),
      );
    }

    // 16. Error / Escalation Variable Mapping
    final errDef = getEventDefinition(bo, 'bpmn:ErrorEventDefinition');
    final escDef = getEventDefinition(bo, 'bpmn:EscalationEventDefinition');
    if (errDef != null || escDef != null) {
      final varFields = <BpmnPropertyField>[];
      if (errDef != null) {
        varFields.addAll(<BpmnPropertyField>[
          h.textAttr(
            'camunda:errorCodeVariable',
            'Error Code Variable',
            targetBo: errDef,
          ),
          h.textAttr(
            'camunda:errorMessageVariable',
            'Error Message Variable',
            targetBo: errDef,
          ),
        ]);
        final errRef = errDef.get('errorRef') as ModdleElement?;
        if (errRef != null) {
          varFields.add(
            h.textAttr(
              'camunda:errorMessage',
              'Error Message',
              targetBo: errRef,
            ),
          );
        }
      }
      if (escDef != null) {
        varFields.add(
          h.textAttr(
            'camunda:escalationCodeVariable',
            'Escalation Code Variable',
            targetBo: escDef,
          ),
        );
      }
      groups.add(
        BpmnPropertyGroup(
          id: 'camunda.eventVars',
          label: 'Camunda Error / Escalation Variables',
          initiallyExpanded: false,
          fields: varFields,
        ),
      );
    }

    // 17. Extension Properties (camunda:Properties)
    final propsTarget = processBo ?? bo;
    final existingProps = h.findExt('camunda:Properties', onBo: propsTarget);
    groups.add(
      _buildExtensionPropertiesGroup(h, propsTarget, existingProps != null),
    );

    return groups;
  }

  BpmnPropertyGroup _buildProcessGroup(
    PropertyModdleHelper h,
    ModdleElement processBo,
  ) {
    final isParticipant = !identical(processBo, h.bo);
    return BpmnPropertyGroup(
      id: 'camunda.process',
      label: 'Camunda Process',
      initiallyExpanded: !isParticipant,
      fields: <BpmnPropertyField>[
        h.textAttr('camunda:versionTag', 'Version Tag', targetBo: processBo),
        h.textAttr(
          'camunda:historyTimeToLive',
          'History Time to Live',
          targetBo: processBo,
          helperText: 'e.g. P30D or 180',
        ),
        h.boolAttr(
          'camunda:isStartableInTasklist',
          'Startable in Tasklist',
          targetBo: processBo,
          defaultValue: true,
        ),
        h.textAttr(
          'camunda:candidateStarterGroups',
          'Candidate Starter Groups',
          targetBo: processBo,
        ),
        h.textAttr(
          'camunda:candidateStarterUsers',
          'Candidate Starter Users',
          targetBo: processBo,
        ),
        h.textAttr(
          'camunda:taskPriority',
          'Task Priority',
          targetBo: processBo,
        ),
        h.textAttr('camunda:jobPriority', 'Job Priority', targetBo: processBo),
      ],
    );
  }

  static ModdleElement? _getServiceTaskLikeBo(ModdleElement bo) {
    if (bo.instanceOf('bpmn:ServiceTask') ||
        bo.instanceOf('bpmn:BusinessRuleTask') ||
        bo.instanceOf('bpmn:SendTask')) {
      return bo;
    }
    final msgDef = getEventDefinition(bo, 'bpmn:MessageEventDefinition');
    if (msgDef != null &&
        (bo.instanceOf('bpmn:ThrowEvent') || bo.instanceOf('bpmn:EndEvent'))) {
      return msgDef;
    }
    return null;
  }

  static String _implType(ModdleElement bo) {
    if (bo.hasProperty('camunda:class')) return 'class';
    if (bo.hasProperty('camunda:expression')) return 'expression';
    if (bo.hasProperty('camunda:delegateExpression')) {
      return 'delegateExpression';
    }
    if (bo.instanceOf('bpmn:BusinessRuleTask') &&
        (bo.hasProperty('camunda:decisionRef') ||
            (bo.get('camunda:decisionRef') as String? ?? '').isNotEmpty)) {
      return 'dmn';
    }
    if (bo.get('camunda:type') == 'external' ||
        bo.hasProperty('camunda:topic')) {
      return 'external';
    }
    final ext = bo.get('extensionElements') as ModdleElement?;
    final values = ext?.get('values') as List<Object?>? ?? const [];
    if (values.whereType<ModdleElement>().any(
      (v) => v.instanceOf('camunda:Connector'),
    )) {
      return 'connector';
    }
    return '';
  }

  BpmnPropertyGroup _buildImplementationGroup(
    PropertyModdleHelper h,
    ModdleElement shapeBo,
    ModdleElement implBo,
  ) {
    final current = _implType(implBo);
    final connector = h.findExt('camunda:Connector', onBo: implBo);
    final options = <BpmnPropertyOption>[
      const BpmnPropertyOption(value: '', label: '<none>'),
      if (implBo.instanceOf('bpmn:BusinessRuleTask'))
        const BpmnPropertyOption(value: 'dmn', label: 'DMN'),
      const BpmnPropertyOption(value: 'external', label: 'External'),
      const BpmnPropertyOption(value: 'class', label: 'Java class'),
      const BpmnPropertyOption(value: 'expression', label: 'Expression'),
      const BpmnPropertyOption(
        value: 'delegateExpression',
        label: 'Delegate expression',
      ),
      if (!implBo.instanceOf('bpmn:MessageEventDefinition'))
        const BpmnPropertyOption(value: 'connector', label: 'Connector'),
    ];

    final fields = <BpmnPropertyField>[
      BpmnPropertyField(
        id: 'camunda.impl.type',
        label: 'Implementation Type',
        kind: BpmnPropertyFieldKind.dropdown,
        value: current,
        readOnly: h.readOnly,
        options: options,
        onChanged: (next) {
          final mode = next as String? ?? '';
          h.tx(() {
            h.removeExtsOfType('camunda:Connector', onBo: implBo);
            final patch = <String, Object?>{
              'camunda:class': null,
              'camunda:expression': null,
              'camunda:delegateExpression': null,
              'camunda:resultVariable': null,
              'camunda:type': null,
              'camunda:topic': null,
              if (implBo.instanceOf(
                'bpmn:BusinessRuleTask',
              )) ...<String, Object?>{
                'camunda:decisionRef': null,
                'camunda:decisionRefBinding': 'latest',
                'camunda:decisionRefVersion': null,
                'camunda:decisionRefTenantId': null,
                'camunda:mapDecisionResult': 'resultList',
              },
            };
            switch (mode) {
              case 'class':
                patch['camunda:class'] = '';
              case 'expression':
                patch['camunda:expression'] = '';
              case 'delegateExpression':
                patch['camunda:delegateExpression'] = '';
              case 'external':
                patch['camunda:type'] = 'external';
                patch['camunda:topic'] = '';
              case 'dmn':
                patch['camunda:decisionRef'] = '';
              case 'connector':
                final conn = h.factory.create<ModdleElement>(
                  'camunda:Connector',
                );
                h.addExt(conn, onBo: implBo);
            }
            h.modeling.updateModdleProperties(h.element, implBo, patch);
          });
        },
      ),
    ];

    switch (current) {
      case 'class':
        fields.add(h.textAttr('camunda:class', 'Java Class', targetBo: implBo));
      case 'expression':
        fields.addAll(<BpmnPropertyField>[
          h.textAttr('camunda:expression', 'Expression', targetBo: implBo),
          h.textAttr(
            'camunda:resultVariable',
            'Result Variable',
            targetBo: implBo,
          ),
        ]);
      case 'delegateExpression':
        fields.add(
          h.textAttr(
            'camunda:delegateExpression',
            'Delegate Expression',
            targetBo: implBo,
          ),
        );
      case 'external':
        fields.addAll(<BpmnPropertyField>[
          h.textAttr('camunda:topic', 'Topic', targetBo: implBo),
          h.textAttr('camunda:taskPriority', 'Task Priority', targetBo: implBo),
        ]);
      case 'dmn':
        fields.addAll(<BpmnPropertyField>[
          h.textAttr('camunda:decisionRef', 'Decision Ref', targetBo: implBo),
          BpmnPropertyField(
            id: 'camunda:decisionRefBinding',
            label: 'Binding',
            kind: BpmnPropertyFieldKind.dropdown,
            value:
                implBo.get('camunda:decisionRefBinding') as String? ?? 'latest',
            readOnly: h.readOnly,
            options: const <BpmnPropertyOption>[
              BpmnPropertyOption(value: 'latest', label: 'latest'),
              BpmnPropertyOption(value: 'deployment', label: 'deployment'),
              BpmnPropertyOption(value: 'version', label: 'version'),
              BpmnPropertyOption(value: 'versionTag', label: 'versionTag'),
            ],
            onChanged: (next) => h.modeling.updateModdleProperties(
              h.element,
              implBo,
              <String, Object?>{'camunda:decisionRefBinding': next},
            ),
          ),
          if (implBo.get('camunda:decisionRefBinding') == 'version')
            h.textAttr(
              'camunda:decisionRefVersion',
              'Version',
              targetBo: implBo,
            ),
          h.textAttr(
            'camunda:decisionRefTenantId',
            'Tenant ID',
            targetBo: implBo,
          ),
          h.textAttr(
            'camunda:resultVariable',
            'Result Variable',
            targetBo: implBo,
          ),
          BpmnPropertyField(
            id: 'camunda:mapDecisionResult',
            label: 'Map Decision Result',
            kind: BpmnPropertyFieldKind.dropdown,
            value:
                implBo.get('camunda:mapDecisionResult') as String? ??
                'resultList',
            readOnly: h.readOnly,
            options: const <BpmnPropertyOption>[
              BpmnPropertyOption(value: 'resultList', label: 'resultList'),
              BpmnPropertyOption(value: 'singleResult', label: 'singleResult'),
              BpmnPropertyOption(value: 'singleEntry', label: 'singleEntry'),
              BpmnPropertyOption(
                value: 'collectEntries',
                label: 'collectEntries',
              ),
            ],
            onChanged: (next) => h.modeling.updateModdleProperties(
              h.element,
              implBo,
              <String, Object?>{'camunda:mapDecisionResult': next},
            ),
          ),
        ]);
      case 'connector':
        if (connector != null) {
          fields.add(
            h.textAttr(
              'connectorId',
              'Connector ID',
              targetBo: connector,
              idPrefix: 'conn',
            ),
          );
          final ioOwner = connector;
          final ioGroups = _buildInputOutputGroups(
            h,
            owner: ioOwner,
            idPrefix: 'conn.io',
            useDirectInputOutputProp: true,
          );
          for (final g in ioGroups) {
            fields.addAll(g.fields);
          }
        }
    }

    return BpmnPropertyGroup(
      id: 'camunda.implementation',
      label: 'Camunda Implementation',
      fields: fields,
    );
  }

  BpmnPropertyGroup _buildErrorsGroup(PropertyModdleHelper h) {
    final errors = h.findExts('camunda:ErrorEventDefinition');
    return BpmnPropertyGroup(
      id: 'camunda.errors',
      label: 'Camunda Errors',
      initiallyExpanded: errors.isNotEmpty,
      fields: <BpmnPropertyField>[
        BpmnPropertyField(
          id: 'camunda.errors.list',
          label: 'Error Event Definitions',
          kind: BpmnPropertyFieldKind.collection,
          addItemLabel: 'Add Error',
          readOnly: h.readOnly,
          onAddItem: () {
            h.tx(() {
              final defs = h.controller.definitions;
              final err = h.factory.create<ModdleElement>(
                'bpmn:Error',
                <String, Object?>{'name': 'NewError', 'errorCode': 'ERR_CODE'},
              );
              if (defs != null) {
                err.moddleParent = defs;
                h.modeling.updateModdleProperties(
                  h.element,
                  defs,
                  <String, Object?>{
                    'rootElements': <Object?>[...defs.rootElements, err],
                  },
                );
              }
              final def = h.factory.create<ModdleElement>(
                'camunda:ErrorEventDefinition',
                <String, Object?>{'errorRef': err, 'expression': ''},
              );
              h.addExt(def);
            });
          },
          collectionItems: <BpmnPropertyCollectionItem>[
            for (var i = 0; i < errors.length; i++)
              () {
                final eDef = errors[i];
                final errRef = eDef.get('errorRef') as ModdleElement?;
                return BpmnPropertyCollectionItem(
                  id: 'cam_err_$i',
                  title: errRef?.get('name') as String? ?? 'Error ${i + 1}',
                  subtitle: eDef.get('expression') as String?,
                  onDelete: () => h.tx(() => h.removeExt(eDef)),
                  fields: <BpmnPropertyField>[
                    if (errRef != null) ...<BpmnPropertyField>[
                      h.textAttr(
                        'name',
                        'Error Name',
                        targetBo: errRef,
                        idPrefix: 'err_$i',
                      ),
                      h.textAttr(
                        'errorCode',
                        'Error Code',
                        targetBo: errRef,
                        idPrefix: 'err_$i',
                      ),
                    ],
                    h.textAttr(
                      'expression',
                      'Expression',
                      targetBo: eDef,
                      idPrefix: 'err_$i',
                    ),
                  ],
                );
              }(),
          ],
        ),
      ],
    );
  }

  BpmnPropertyGroup _buildFormsGroup(PropertyModdleHelper h) {
    final formData = h.findExt('camunda:FormData');
    final formRef = h.bo.get('camunda:formRef') as String? ?? '';
    final formKey = h.bo.get('camunda:formKey') as String? ?? '';
    final currentType = formData != null
        ? 'generated'
        : (formRef.isNotEmpty || h.bo.hasProperty('camunda:formRef')
              ? 'camundaForms'
              : (formKey.isNotEmpty || h.bo.hasProperty('camunda:formKey')
                    ? 'embedded'
                    : 'none'));

    final fields = <BpmnPropertyField>[
      BpmnPropertyField(
        id: 'camunda.form.type',
        label: 'Form Type',
        kind: BpmnPropertyFieldKind.dropdown,
        value: currentType,
        readOnly: h.readOnly,
        options: const <BpmnPropertyOption>[
          BpmnPropertyOption(value: 'none', label: '<none>'),
          BpmnPropertyOption(value: 'camundaForms', label: 'Camunda Forms'),
          BpmnPropertyOption(
            value: 'embedded',
            label: 'Embedded or External Task Forms',
          ),
          BpmnPropertyOption(value: 'generated', label: 'Generated Task Forms'),
        ],
        onChanged: (next) {
          h.tx(() {
            h.removeExtsOfType('camunda:FormData');
            final patch = <String, Object?>{
              'camunda:formKey': null,
              'camunda:formRef': null,
              'camunda:formRefBinding': null,
              'camunda:formRefVersion': null,
            };
            if (next == 'camundaForms') {
              patch['camunda:formRef'] = '';
              patch['camunda:formRefBinding'] = 'latest';
            } else if (next == 'embedded') {
              patch['camunda:formKey'] = '';
            } else if (next == 'generated') {
              h.ensureExt('camunda:FormData');
            }
            h.modeling.updateProperties(h.element, patch);
          });
        },
      ),
    ];

    if (currentType == 'camundaForms') {
      fields.addAll(<BpmnPropertyField>[
        h.textAttr('camunda:formRef', 'Form Ref'),
        BpmnPropertyField(
          id: 'camunda:formRefBinding',
          label: 'Binding',
          kind: BpmnPropertyFieldKind.dropdown,
          value: h.bo.get('camunda:formRefBinding') as String? ?? 'latest',
          readOnly: h.readOnly,
          options: const <BpmnPropertyOption>[
            BpmnPropertyOption(value: 'latest', label: 'latest'),
            BpmnPropertyOption(value: 'deployment', label: 'deployment'),
            BpmnPropertyOption(value: 'version', label: 'version'),
          ],
          onChanged: (next) => h.modeling.updateProperties(
            h.element,
            <String, Object?>{'camunda:formRefBinding': next},
          ),
        ),
        if (h.bo.get('camunda:formRefBinding') == 'version')
          h.textAttr('camunda:formRefVersion', 'Version'),
      ]);
    } else if (currentType == 'embedded') {
      fields.add(h.textAttr('camunda:formKey', 'Form Key'));
    } else if (currentType == 'generated' && formData != null) {
      final formFields = (formData.get('fields') as List<Object?>? ?? const [])
          .whereType<ModdleElement>()
          .toList();
      fields.addAll(<BpmnPropertyField>[
        h.textAttr(
          'businessKey',
          'Business Key',
          targetBo: formData,
          idPrefix: 'formData',
        ),
        BpmnPropertyField(
          id: 'camunda.formData.fields',
          label: 'Form Fields',
          kind: BpmnPropertyFieldKind.collection,
          addItemLabel: 'Add Field',
          readOnly: h.readOnly,
          onAddItem: () {
            final ff = h.factory.create<ModdleElement>(
              'camunda:FormField',
              <String, Object?>{
                'id': 'FormField_${formFields.length + 1}',
                'type': 'string',
              },
            );
            h.addToList(formData, 'fields', ff);
          },
          collectionItems: <BpmnPropertyCollectionItem>[
            for (var i = 0; i < formFields.length; i++)
              _buildFormFieldItem(h, formData, formFields[i], i),
          ],
        ),
      ]);
    }

    return BpmnPropertyGroup(
      id: 'camunda.forms',
      label: 'Camunda Forms',
      initiallyExpanded: currentType != 'none',
      fields: fields,
    );
  }

  BpmnPropertyCollectionItem _buildFormFieldItem(
    PropertyModdleHelper h,
    ModdleElement formData,
    ModdleElement ff,
    int index,
  ) {
    final validation = ff.get('validation') as ModdleElement?;
    final constraints =
        (validation?.get('constraints') as List<Object?>? ?? const [])
            .whereType<ModdleElement>()
            .toList();
    final values = (ff.get('values') as List<Object?>? ?? const [])
        .whereType<ModdleElement>()
        .toList();
    final fProps = ff.get('properties') as ModdleElement?;
    final propList = (fProps?.get('values') as List<Object?>? ?? const [])
        .whereType<ModdleElement>()
        .toList();

    return BpmnPropertyCollectionItem(
      id: 'ff_$index',
      title: ff.get('id') as String? ?? 'Field ${index + 1}',
      subtitle: '${ff.get('label') ?? ''} (${ff.get('type') ?? 'string'})',
      onDelete: () => h.removeFromList(formData, 'fields', ff),
      fields: <BpmnPropertyField>[
        h.textAttr('id', 'ID', targetBo: ff, idPrefix: 'ff_$index'),
        h.textAttr('label', 'Label', targetBo: ff, idPrefix: 'ff_$index'),
        BpmnPropertyField(
          id: 'ff_$index.type',
          label: 'Type',
          kind: BpmnPropertyFieldKind.dropdown,
          value: ff.get('type') as String? ?? 'string',
          readOnly: h.readOnly,
          options: const <BpmnPropertyOption>[
            BpmnPropertyOption(value: 'string', label: 'string'),
            BpmnPropertyOption(value: 'long', label: 'long'),
            BpmnPropertyOption(value: 'boolean', label: 'boolean'),
            BpmnPropertyOption(value: 'date', label: 'date'),
            BpmnPropertyOption(value: 'enum', label: 'enum'),
            BpmnPropertyOption(value: 'custom', label: 'custom'),
          ],
          onChanged: (next) => h.modeling.updateModdleProperties(
            h.element,
            ff,
            <String, Object?>{'type': next},
          ),
        ),
        h.textAttr(
          'defaultValue',
          'Default Value',
          targetBo: ff,
          idPrefix: 'ff_$index',
        ),
        BpmnPropertyField(
          id: 'ff_$index.constraints',
          label: 'Constraints',
          kind: BpmnPropertyFieldKind.collection,
          addItemLabel: 'Add Constraint',
          readOnly: h.readOnly,
          onAddItem: () {
            h.tx(() {
              final val = h.ensureChild(ff, 'validation', 'camunda:Validation');
              final c = h.factory.create<ModdleElement>(
                'camunda:Constraint',
                <String, Object?>{'name': 'required', 'config': ''},
              );
              h.addToList(val, 'constraints', c);
            });
          },
          collectionItems: <BpmnPropertyCollectionItem>[
            for (var ci = 0; ci < constraints.length; ci++)
              BpmnPropertyCollectionItem(
                id: 'ff_${index}_c_$ci',
                title:
                    constraints[ci].get('name') as String? ??
                    'Constraint ${ci + 1}',
                onDelete: () => h.removeFromList(
                  validation!,
                  'constraints',
                  constraints[ci],
                ),
                fields: <BpmnPropertyField>[
                  h.textAttr(
                    'name',
                    'Name',
                    targetBo: constraints[ci],
                    idPrefix: 'ff_${index}_c_$ci',
                  ),
                  h.textAttr(
                    'config',
                    'Config',
                    targetBo: constraints[ci],
                    idPrefix: 'ff_${index}_c_$ci',
                  ),
                ],
              ),
          ],
        ),
        if (ff.get('type') == 'enum' || values.isNotEmpty)
          BpmnPropertyField(
            id: 'ff_$index.values',
            label: 'Enum Values',
            kind: BpmnPropertyFieldKind.collection,
            addItemLabel: 'Add Value',
            readOnly: h.readOnly,
            onAddItem: () {
              final v = h.factory.create<ModdleElement>(
                'camunda:Value',
                <String, Object?>{
                  'id': 'val_${values.length + 1}',
                  'name': 'Option ${values.length + 1}',
                },
              );
              h.addToList(ff, 'values', v);
            },
            collectionItems: <BpmnPropertyCollectionItem>[
              for (var vi = 0; vi < values.length; vi++)
                BpmnPropertyCollectionItem(
                  id: 'ff_${index}_v_$vi',
                  title: values[vi].get('name') as String? ?? 'Value ${vi + 1}',
                  onDelete: () => h.removeFromList(ff, 'values', values[vi]),
                  fields: <BpmnPropertyField>[
                    h.textAttr(
                      'id',
                      'ID',
                      targetBo: values[vi],
                      idPrefix: 'ff_${index}_v_$vi',
                    ),
                    h.textAttr(
                      'name',
                      'Name',
                      targetBo: values[vi],
                      idPrefix: 'ff_${index}_v_$vi',
                    ),
                  ],
                ),
            ],
          ),
        BpmnPropertyField(
          id: 'ff_$index.properties',
          label: 'Field Properties',
          kind: BpmnPropertyFieldKind.collection,
          addItemLabel: 'Add Property',
          readOnly: h.readOnly,
          onAddItem: () {
            h.tx(() {
              final propsEl = h.ensureChild(
                ff,
                'properties',
                'camunda:Properties',
              );
              final p = h.factory.create<ModdleElement>(
                'camunda:Property',
                <String, Object?>{
                  'id': 'prop_${propList.length + 1}',
                  'value': '',
                },
              );
              h.addToList(propsEl, 'values', p);
            });
          },
          collectionItems: <BpmnPropertyCollectionItem>[
            for (var pi = 0; pi < propList.length; pi++)
              BpmnPropertyCollectionItem(
                id: 'ff_${index}_p_$pi',
                title:
                    propList[pi].get('id') as String? ?? 'Property ${pi + 1}',
                onDelete: () =>
                    h.removeFromList(fProps!, 'values', propList[pi]),
                fields: <BpmnPropertyField>[
                  h.textAttr(
                    'id',
                    'ID',
                    targetBo: propList[pi],
                    idPrefix: 'ff_${index}_p_$pi',
                  ),
                  h.textAttr(
                    'value',
                    'Value',
                    targetBo: propList[pi],
                    idPrefix: 'ff_${index}_p_$pi',
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }

  BpmnPropertyGroup? _buildConditionGroup(PropertyModdleHelper h) {
    final condDef = getEventDefinition(h.bo, 'bpmn:ConditionalEventDefinition');
    if (condDef != null) {
      return BpmnPropertyGroup(
        id: 'camunda.condition',
        label: 'Camunda Condition',
        initiallyExpanded: true,
        fields: <BpmnPropertyField>[
          h.textAttr(
            'camunda:variableName',
            'Variable Name',
            targetBo: condDef,
          ),
          h.textAttr(
            'camunda:variableEvents',
            'Variable Events',
            targetBo: condDef,
            helperText: 'e.g. create, update',
          ),
        ],
      );
    }
    final expr = h.bo.get('conditionExpression') as ModdleElement?;
    if (expr == null) return null;
    return BpmnPropertyGroup(
      id: 'camunda.conditionScript',
      label: 'Camunda Condition Script',
      initiallyExpanded:
          (expr.get('language') as String? ?? '').isNotEmpty ||
          (expr.get('camunda:resource') as String? ?? '').isNotEmpty,
      fields: <BpmnPropertyField>[
        h.textAttr(
          'language',
          'Script Language / Format',
          targetBo: expr,
          idPrefix: 'cond',
        ),
        h.textAttr(
          'camunda:resource',
          'External Resource',
          targetBo: expr,
          idPrefix: 'cond',
        ),
      ],
    );
  }

  List<BpmnPropertyGroup> _buildCallActivityGroups(PropertyModdleHelper h) {
    final caseRef = h.bo.get('camunda:caseRef') as String? ?? '';
    final callType = caseRef.isNotEmpty || h.bo.hasProperty('camunda:caseRef')
        ? 'cmmn'
        : 'bpmn';
    final ins = h.findExts('camunda:In');
    final outs = h.findExts('camunda:Out');

    final callFields = <BpmnPropertyField>[
      BpmnPropertyField(
        id: 'camunda.callType',
        label: 'Call Activity Type',
        kind: BpmnPropertyFieldKind.dropdown,
        value: callType,
        readOnly: h.readOnly,
        options: const <BpmnPropertyOption>[
          BpmnPropertyOption(value: 'bpmn', label: 'BPMN'),
          BpmnPropertyOption(value: 'cmmn', label: 'CMMN'),
        ],
        onChanged: (next) {
          h.tx(() {
            if (next == 'cmmn') {
              h.modeling.updateProperties(h.element, const <String, Object?>{
                'calledElement': null,
                'camunda:caseRef': '',
                'camunda:caseBinding': 'latest',
              });
            } else {
              h.modeling.updateProperties(h.element, const <String, Object?>{
                'camunda:caseRef': null,
                'camunda:caseVersion': null,
                'camunda:caseTenantId': null,
              });
            }
          });
        },
      ),
    ];

    if (callType == 'bpmn') {
      callFields.addAll(<BpmnPropertyField>[
        BpmnPropertyField(
          id: 'camunda:calledElementBinding',
          label: 'Binding',
          kind: BpmnPropertyFieldKind.dropdown,
          value:
              h.bo.get('camunda:calledElementBinding') as String? ?? 'latest',
          readOnly: h.readOnly,
          options: const <BpmnPropertyOption>[
            BpmnPropertyOption(value: 'latest', label: 'latest'),
            BpmnPropertyOption(value: 'deployment', label: 'deployment'),
            BpmnPropertyOption(value: 'version', label: 'version'),
            BpmnPropertyOption(value: 'versionTag', label: 'versionTag'),
          ],
          onChanged: (next) => h.modeling.updateProperties(
            h.element,
            <String, Object?>{'camunda:calledElementBinding': next},
          ),
        ),
        if (h.bo.get('camunda:calledElementBinding') == 'version')
          h.textAttr('camunda:calledElementVersion', 'Version'),
        if (h.bo.get('camunda:calledElementBinding') == 'versionTag')
          h.textAttr('camunda:calledElementVersionTag', 'Version Tag'),
        h.textAttr('camunda:calledElementTenantId', 'Tenant ID'),
        h.textAttr(
          'camunda:variableMappingClass',
          'Delegate Variable Mapping Class',
        ),
        h.textAttr(
          'camunda:variableMappingDelegateExpression',
          'Delegate Expression',
        ),
      ]);
    } else {
      callFields.addAll(<BpmnPropertyField>[
        h.textAttr('camunda:caseRef', 'Case Ref'),
        h.textAttr('camunda:caseVersion', 'Case Version'),
        h.textAttr('camunda:caseTenantId', 'Case Tenant ID'),
      ]);
    }

    return <BpmnPropertyGroup>[
      BpmnPropertyGroup(
        id: 'camunda.callActivity',
        label: 'Camunda Call Activity',
        fields: callFields,
      ),
      BpmnPropertyGroup(
        id: 'camunda.inMappings',
        label: 'Camunda In Mappings',
        initiallyExpanded: ins.isNotEmpty,
        fields: <BpmnPropertyField>[
          BpmnPropertyField(
            id: 'camunda.in.propagateAll',
            label: 'Propagate All Variables',
            kind: BpmnPropertyFieldKind.checkbox,
            value: ins.any((i) => i.get('variables') == 'all'),
            readOnly: h.readOnly,
            onChanged: (next) {
              h.tx(() {
                final existingAll = ins
                    .where((i) => i.get('variables') == 'all')
                    .toList();
                if (next == true && existingAll.isEmpty) {
                  h.addExt(
                    h.factory.create<ModdleElement>(
                      'camunda:In',
                      <String, Object?>{'variables': 'all'},
                    ),
                  );
                } else if (next != true) {
                  for (final m in existingAll) {
                    h.removeExt(m);
                  }
                }
              });
            },
          ),
          BpmnPropertyField(
            id: 'camunda.in.list',
            label: 'In Mappings',
            kind: BpmnPropertyFieldKind.collection,
            addItemLabel: 'Add In',
            readOnly: h.readOnly,
            onAddItem: () {
              h.addExt(
                h.factory.create<ModdleElement>('camunda:In', <String, Object?>{
                  'source': 'sourceVar',
                  'target': 'targetVar',
                }),
              );
            },
            collectionItems: <BpmnPropertyCollectionItem>[
              for (var i = 0; i < ins.length; i++)
                BpmnPropertyCollectionItem(
                  id: 'cam_in_$i',
                  title: (ins[i].get('variables') == 'all')
                      ? 'All Variables'
                      : ((ins[i].get('businessKey') != null)
                            ? 'Business Key'
                            : '${ins[i].get('target') ?? 'In ${i + 1}'}'),
                  onDelete: () => h.tx(() => h.removeExt(ins[i])),
                  fields: <BpmnPropertyField>[
                    h.textAttr(
                      'source',
                      'Source',
                      targetBo: ins[i],
                      idPrefix: 'in_$i',
                    ),
                    h.textAttr(
                      'sourceExpression',
                      'Source Expression',
                      targetBo: ins[i],
                      idPrefix: 'in_$i',
                    ),
                    h.textAttr(
                      'target',
                      'Target',
                      targetBo: ins[i],
                      idPrefix: 'in_$i',
                    ),
                    h.textAttr(
                      'businessKey',
                      'Business Key',
                      targetBo: ins[i],
                      idPrefix: 'in_$i',
                    ),
                    h.boolAttr(
                      'local',
                      'Local',
                      targetBo: ins[i],
                      idPrefix: 'in_$i',
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
      BpmnPropertyGroup(
        id: 'camunda.outMappings',
        label: 'Camunda Out Mappings',
        initiallyExpanded: outs.isNotEmpty,
        fields: <BpmnPropertyField>[
          BpmnPropertyField(
            id: 'camunda.out.propagateAll',
            label: 'Propagate All Variables',
            kind: BpmnPropertyFieldKind.checkbox,
            value: outs.any((o) => o.get('variables') == 'all'),
            readOnly: h.readOnly,
            onChanged: (next) {
              h.tx(() {
                final existingAll = outs
                    .where((o) => o.get('variables') == 'all')
                    .toList();
                if (next == true && existingAll.isEmpty) {
                  h.addExt(
                    h.factory.create<ModdleElement>(
                      'camunda:Out',
                      <String, Object?>{'variables': 'all'},
                    ),
                  );
                } else if (next != true) {
                  for (final m in existingAll) {
                    h.removeExt(m);
                  }
                }
              });
            },
          ),
          BpmnPropertyField(
            id: 'camunda.out.list',
            label: 'Out Mappings',
            kind: BpmnPropertyFieldKind.collection,
            addItemLabel: 'Add Out',
            readOnly: h.readOnly,
            onAddItem: () {
              h.addExt(
                h.factory.create<ModdleElement>(
                  'camunda:Out',
                  <String, Object?>{
                    'source': 'sourceVar',
                    'target': 'targetVar',
                  },
                ),
              );
            },
            collectionItems: <BpmnPropertyCollectionItem>[
              for (var i = 0; i < outs.length; i++)
                BpmnPropertyCollectionItem(
                  id: 'cam_out_$i',
                  title: (outs[i].get('variables') == 'all')
                      ? 'All Variables'
                      : '${outs[i].get('target') ?? 'Out ${i + 1}'}',
                  onDelete: () => h.tx(() => h.removeExt(outs[i])),
                  fields: <BpmnPropertyField>[
                    h.textAttr(
                      'source',
                      'Source',
                      targetBo: outs[i],
                      idPrefix: 'out_$i',
                    ),
                    h.textAttr(
                      'sourceExpression',
                      'Source Expression',
                      targetBo: outs[i],
                      idPrefix: 'out_$i',
                    ),
                    h.textAttr(
                      'target',
                      'Target',
                      targetBo: outs[i],
                      idPrefix: 'out_$i',
                    ),
                    h.boolAttr(
                      'local',
                      'Local',
                      targetBo: outs[i],
                      idPrefix: 'out_$i',
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    ];
  }

  List<BpmnPropertyGroup> _buildInputOutputGroups(
    PropertyModdleHelper h, {
    required ModdleElement owner,
    required String idPrefix,
    bool useDirectInputOutputProp = false,
  }) {
    final io = useDirectInputOutputProp
        ? (owner.get('inputOutput') as ModdleElement?)
        : h.findExt('camunda:InputOutput', onBo: owner);
    final inputs = (io?.get('inputParameters') as List<Object?>? ?? const [])
        .whereType<ModdleElement>()
        .toList();
    final outputs = (io?.get('outputParameters') as List<Object?>? ?? const [])
        .whereType<ModdleElement>()
        .toList();

    ModdleElement ensureIo() {
      if (useDirectInputOutputProp) {
        return h.ensureChild(owner, 'inputOutput', 'camunda:InputOutput');
      }
      return h.ensureExt('camunda:InputOutput', onBo: owner);
    }

    return <BpmnPropertyGroup>[
      BpmnPropertyGroup(
        id: '$idPrefix.inputs',
        label: useDirectInputOutputProp ? 'Connector Inputs' : 'Camunda Inputs',
        initiallyExpanded: inputs.isNotEmpty,
        fields: <BpmnPropertyField>[
          _buildIoParameterCollection(
            h,
            id: '$idPrefix.inputs.list',
            label: 'Input Parameters',
            addLabel: 'Add Input',
            listProp: 'inputParameters',
            itemType: 'camunda:InputParameter',
            ensureIo: ensureIo,
            io: io,
            items: inputs,
          ),
        ],
      ),
      BpmnPropertyGroup(
        id: '$idPrefix.outputs',
        label: useDirectInputOutputProp
            ? 'Connector Outputs'
            : 'Camunda Outputs',
        initiallyExpanded: outputs.isNotEmpty,
        fields: <BpmnPropertyField>[
          _buildIoParameterCollection(
            h,
            id: '$idPrefix.outputs.list',
            label: 'Output Parameters',
            addLabel: 'Add Output',
            listProp: 'outputParameters',
            itemType: 'camunda:OutputParameter',
            ensureIo: ensureIo,
            io: io,
            items: outputs,
          ),
        ],
      ),
    ];
  }

  BpmnPropertyField _buildIoParameterCollection(
    PropertyModdleHelper h, {
    required String id,
    required String label,
    required String addLabel,
    required String listProp,
    required String itemType,
    required ModdleElement Function() ensureIo,
    required ModdleElement? io,
    required List<ModdleElement> items,
  }) {
    return BpmnPropertyField(
      id: id,
      label: label,
      kind: BpmnPropertyFieldKind.collection,
      addItemLabel: addLabel,
      readOnly: h.readOnly,
      onAddItem: () {
        h.tx(() {
          final ioContainer = ensureIo();
          final created = h.factory.create<ModdleElement>(
            itemType,
            <String, Object?>{'name': 'param_${items.length + 1}', 'value': ''},
          );
          h.addToList(ioContainer, listProp, created);
        });
      },
      collectionItems: <BpmnPropertyCollectionItem>[
        for (var i = 0; i < items.length; i++)
          _buildIoParamItem(h, id, listProp, io!, items[i], i),
      ],
    );
  }

  BpmnPropertyCollectionItem _buildIoParamItem(
    PropertyModdleHelper h,
    String idPrefix,
    String listProp,
    ModdleElement io,
    ModdleElement param,
    int index,
  ) {
    final def = param.get('definition') as ModdleElement?;
    final mode = def == null
        ? 'string'
        : (def.instanceOf('camunda:Script')
              ? 'script'
              : (def.instanceOf('camunda:List') ? 'list' : 'map'));

    final itemFields = <BpmnPropertyField>[
      h.textAttr(
        'name',
        'Local Variable / Parameter Name',
        targetBo: param,
        idPrefix: '${idPrefix}_$index',
      ),
      BpmnPropertyField(
        id: '${idPrefix}_$index.type',
        label: 'Assignment Type',
        kind: BpmnPropertyFieldKind.dropdown,
        value: mode,
        readOnly: h.readOnly,
        options: const <BpmnPropertyOption>[
          BpmnPropertyOption(value: 'string', label: 'String or expression'),
          BpmnPropertyOption(value: 'script', label: 'Script'),
          BpmnPropertyOption(value: 'list', label: 'List'),
          BpmnPropertyOption(value: 'map', label: 'Map'),
        ],
        onChanged: (next) {
          h.tx(() {
            if (next == 'string') {
              h.modeling.updateModdleProperties(
                h.element,
                param,
                const <String, Object?>{'definition': null, 'value': ''},
              );
            } else if (next == 'script') {
              final s = h.factory.create<ModdleElement>(
                'camunda:Script',
                <String, Object?>{'scriptFormat': 'javascript', 'value': ''},
              )..moddleParent = param;
              h.modeling.updateModdleProperties(
                h.element,
                param,
                <String, Object?>{'value': null, 'definition': s},
              );
            } else if (next == 'list') {
              final l = h.factory.create<ModdleElement>('camunda:List')
                ..moddleParent = param;
              h.modeling.updateModdleProperties(
                h.element,
                param,
                <String, Object?>{'value': null, 'definition': l},
              );
            } else if (next == 'map') {
              final m = h.factory.create<ModdleElement>('camunda:Map')
                ..moddleParent = param;
              h.modeling.updateModdleProperties(
                h.element,
                param,
                <String, Object?>{'value': null, 'definition': m},
              );
            }
          });
        },
      ),
    ];

    if (mode == 'string') {
      itemFields.add(
        h.textAttr(
          'value',
          'Value',
          targetBo: param,
          idPrefix: '${idPrefix}_$index',
        ),
      );
    } else if (mode == 'script' && def != null) {
      itemFields.addAll(<BpmnPropertyField>[
        h.textAttr(
          'scriptFormat',
          'Format',
          targetBo: def,
          idPrefix: '${idPrefix}_$index',
        ),
        h.textAttr(
          'value',
          'Script',
          targetBo: def,
          multiline: true,
          idPrefix: '${idPrefix}_$index',
        ),
      ]);
    } else if (mode == 'list' && def != null) {
      final listItems = (def.get('items') as List<Object?>? ?? const [])
          .whereType<ModdleElement>()
          .toList();
      itemFields.add(
        BpmnPropertyField(
          id: '${idPrefix}_$index.listItems',
          label: 'List Items',
          kind: BpmnPropertyFieldKind.collection,
          addItemLabel: 'Add Item',
          readOnly: h.readOnly,
          onAddItem: () {
            final v = h.factory.create<ModdleElement>(
              'camunda:Value',
              <String, Object?>{'value': ''},
            );
            h.addToList(def, 'items', v);
          },
          collectionItems: <BpmnPropertyCollectionItem>[
            for (var li = 0; li < listItems.length; li++)
              BpmnPropertyCollectionItem(
                id: '${idPrefix}_${index}_li_$li',
                title:
                    listItems[li].get('value') as String? ?? 'Item ${li + 1}',
                onDelete: () => h.removeFromList(def, 'items', listItems[li]),
                fields: <BpmnPropertyField>[
                  h.textAttr(
                    'value',
                    'Value',
                    targetBo: listItems[li],
                    idPrefix: '${idPrefix}_${index}_li_$li',
                  ),
                ],
              ),
          ],
        ),
      );
    } else if (mode == 'map' && def != null) {
      final entries = (def.get('entries') as List<Object?>? ?? const [])
          .whereType<ModdleElement>()
          .toList();
      final asMap = <String, String>{
        for (final e in entries)
          if ((e.get('key') as String?)?.isNotEmpty ?? false)
            e.get('key')! as String: e.get('value') as String? ?? '',
      };
      itemFields.add(
        BpmnPropertyField(
          id: '${idPrefix}_$index.mapEntries',
          label: 'Map Entries',
          kind: BpmnPropertyFieldKind.keyValueList,
          value: asMap,
          readOnly: h.readOnly,
          onChanged: (next) {
            if (next is! Map<String, String>) return;
            h.modeling.updateModdleProperties(h.element, def, <String, Object?>{
              'entries': <ModdleElement>[
                for (final e in next.entries)
                  h.factory.create<ModdleElement>(
                    'camunda:Entry',
                    <String, Object?>{'key': e.key, 'value': e.value},
                  )..moddleParent = def,
              ],
            });
          },
        ),
      );
    }

    return BpmnPropertyCollectionItem(
      id: '${idPrefix}_$index',
      title: param.get('name') as String? ?? 'Parameter ${index + 1}',
      subtitle: mode,
      onDelete: () => h.removeFromList(io, listProp, param),
      fields: itemFields,
    );
  }

  BpmnPropertyGroup _buildExecutionListenersGroup(
    PropertyModdleHelper h,
    ModdleElement owner,
  ) {
    final listeners = h.findExts('camunda:ExecutionListener', onBo: owner);
    final isFlow = owner.instanceOf('bpmn:SequenceFlow');
    final eventOptions = isFlow
        ? const <BpmnPropertyOption>[
            BpmnPropertyOption(value: 'take', label: 'take'),
          ]
        : const <BpmnPropertyOption>[
            BpmnPropertyOption(value: 'start', label: 'start'),
            BpmnPropertyOption(value: 'end', label: 'end'),
          ];
    return BpmnPropertyGroup(
      id: 'camunda.executionListeners',
      label: 'Camunda Execution Listeners',
      initiallyExpanded: listeners.isNotEmpty,
      fields: <BpmnPropertyField>[
        BpmnPropertyField(
          id: 'camunda.execListeners.list',
          label: 'Execution Listeners',
          kind: BpmnPropertyFieldKind.collection,
          addItemLabel: 'Add Listener',
          readOnly: h.readOnly,
          onAddItem: () {
            h.addExt(
              h.factory.create<ModdleElement>(
                'camunda:ExecutionListener',
                <String, Object?>{
                  'event': eventOptions.first.value,
                  'class': '',
                },
              ),
              onBo: owner,
            );
          },
          collectionItems: <BpmnPropertyCollectionItem>[
            for (var i = 0; i < listeners.length; i++)
              _buildListenerItem(
                h,
                owner: owner,
                listener: listeners[i],
                index: i,
                idPrefix: 'cam_el',
                eventOptions: eventOptions,
              ),
          ],
        ),
      ],
    );
  }

  BpmnPropertyGroup _buildTaskListenersGroup(PropertyModdleHelper h) {
    final listeners = h.findExts('camunda:TaskListener');
    const eventOptions = <BpmnPropertyOption>[
      BpmnPropertyOption(value: 'create', label: 'create'),
      BpmnPropertyOption(value: 'assignment', label: 'assignment'),
      BpmnPropertyOption(value: 'complete', label: 'complete'),
      BpmnPropertyOption(value: 'delete', label: 'delete'),
      BpmnPropertyOption(value: 'update', label: 'update'),
      BpmnPropertyOption(value: 'timeout', label: 'timeout'),
    ];
    return BpmnPropertyGroup(
      id: 'camunda.taskListeners',
      label: 'Camunda Task Listeners',
      initiallyExpanded: listeners.isNotEmpty,
      fields: <BpmnPropertyField>[
        BpmnPropertyField(
          id: 'camunda.taskListeners.list',
          label: 'Task Listeners',
          kind: BpmnPropertyFieldKind.collection,
          addItemLabel: 'Add Listener',
          readOnly: h.readOnly,
          onAddItem: () {
            h.addExt(
              h.factory.create<ModdleElement>(
                'camunda:TaskListener',
                <String, Object?>{'event': 'create', 'class': ''},
              ),
            );
          },
          collectionItems: <BpmnPropertyCollectionItem>[
            for (var i = 0; i < listeners.length; i++)
              _buildListenerItem(
                h,
                owner: h.bo,
                listener: listeners[i],
                index: i,
                idPrefix: 'cam_tl',
                eventOptions: eventOptions,
              ),
          ],
        ),
      ],
    );
  }

  BpmnPropertyCollectionItem _buildListenerItem(
    PropertyModdleHelper h, {
    required ModdleElement owner,
    required ModdleElement listener,
    required int index,
    required String idPrefix,
    required List<BpmnPropertyOption> eventOptions,
  }) {
    final implType = listener.get('script') != null
        ? 'script'
        : (listener.hasProperty('expression')
              ? 'expression'
              : (listener.hasProperty('delegateExpression')
                    ? 'delegateExpression'
                    : 'class'));
    final scriptEl = listener.get('script') as ModdleElement?;

    return BpmnPropertyCollectionItem(
      id: '${idPrefix}_$index',
      title: '${listener.get('event') ?? 'event'} ($implType)',
      subtitle:
          listener.get(implType) as String? ??
          scriptEl?.get('scriptFormat') as String?,
      onDelete: () => h.tx(() => h.removeExt(listener, onBo: owner)),
      fields: <BpmnPropertyField>[
        BpmnPropertyField(
          id: '${idPrefix}_$index.event',
          label: 'Event Type',
          kind: BpmnPropertyFieldKind.dropdown,
          value: listener.get('event') as String? ?? eventOptions.first.value,
          readOnly: h.readOnly,
          options: eventOptions,
          onChanged: (next) => h.modeling.updateModdleProperties(
            h.element,
            listener,
            <String, Object?>{'event': next},
          ),
        ),
        BpmnPropertyField(
          id: '${idPrefix}_$index.implType',
          label: 'Listener Type',
          kind: BpmnPropertyFieldKind.dropdown,
          value: implType,
          readOnly: h.readOnly,
          options: const <BpmnPropertyOption>[
            BpmnPropertyOption(value: 'class', label: 'Java class'),
            BpmnPropertyOption(value: 'expression', label: 'Expression'),
            BpmnPropertyOption(
              value: 'delegateExpression',
              label: 'Delegate expression',
            ),
            BpmnPropertyOption(value: 'script', label: 'Script'),
          ],
          onChanged: (next) {
            h.tx(() {
              final patch = <String, Object?>{
                'class': null,
                'expression': null,
                'delegateExpression': null,
                'script': null,
              };
              if (next == 'script') {
                patch['script'] = h.factory.create<ModdleElement>(
                  'camunda:Script',
                  <String, Object?>{'scriptFormat': 'javascript', 'value': ''},
                )..moddleParent = listener;
              } else if (next is String && next.isNotEmpty) {
                patch[next] = '';
              }
              h.modeling.updateModdleProperties(h.element, listener, patch);
            });
          },
        ),
        if (implType == 'script' && scriptEl != null) ...<BpmnPropertyField>[
          h.textAttr(
            'scriptFormat',
            'Script Format',
            targetBo: scriptEl,
            idPrefix: '${idPrefix}_$index',
          ),
          h.textAttr(
            'value',
            'Script',
            targetBo: scriptEl,
            multiline: true,
            idPrefix: '${idPrefix}_$index',
          ),
        ] else
          h.textAttr(
            implType,
            'Value',
            targetBo: listener,
            idPrefix: '${idPrefix}_$index',
          ),
        _buildFieldsCollection(
          h,
          owner: listener,
          id: '${idPrefix}_$index.fields',
          label: 'Field Injections',
          isExtList: false,
        ),
      ],
    );
  }

  BpmnPropertyField _buildFieldsCollection(
    PropertyModdleHelper h, {
    required ModdleElement owner,
    required String id,
    required String label,
    required bool isExtList,
  }) {
    final fields = isExtList
        ? h.findExts('camunda:Field', onBo: owner)
        : (owner.get('fields') as List<Object?>? ?? const [])
              .whereType<ModdleElement>()
              .toList();
    return BpmnPropertyField(
      id: id,
      label: label,
      kind: BpmnPropertyFieldKind.collection,
      addItemLabel: 'Add Field',
      readOnly: h.readOnly,
      onAddItem: () {
        final f = h.factory.create<ModdleElement>(
          'camunda:Field',
          <String, Object?>{'name': 'field_${fields.length + 1}', 'string': ''},
        );
        if (isExtList) {
          h.addExt(f, onBo: owner);
        } else {
          h.addToList(owner, 'fields', f);
        }
      },
      collectionItems: <BpmnPropertyCollectionItem>[
        for (var i = 0; i < fields.length; i++)
          () {
            final f = fields[i];
            final isExpr =
                f.hasProperty('expression') ||
                (f.get('expression') as String? ?? '').isNotEmpty;
            return BpmnPropertyCollectionItem(
              id: '${id}_$i',
              title: f.get('name') as String? ?? 'Field ${i + 1}',
              subtitle: isExpr ? 'expression' : 'string',
              onDelete: () => isExtList
                  ? h.tx(() => h.removeExt(f, onBo: owner))
                  : h.removeFromList(owner, 'fields', f),
              fields: <BpmnPropertyField>[
                h.textAttr('name', 'Name', targetBo: f, idPrefix: '${id}_$i'),
                BpmnPropertyField(
                  id: '${id}_$i.kind',
                  label: 'Type',
                  kind: BpmnPropertyFieldKind.dropdown,
                  value: isExpr ? 'expression' : 'string',
                  readOnly: h.readOnly,
                  options: const <BpmnPropertyOption>[
                    BpmnPropertyOption(value: 'string', label: 'String'),
                    BpmnPropertyOption(
                      value: 'expression',
                      label: 'Expression',
                    ),
                  ],
                  onChanged: (next) {
                    final cur =
                        (f.get('string') as String?) ??
                        (f.get('stringValue') as String?) ??
                        (f.get('expression') as String?) ??
                        '';
                    h.modeling.updateModdleProperties(
                      h.element,
                      f,
                      next == 'expression'
                          ? <String, Object?>{
                              'expression': cur,
                              'string': null,
                              'stringValue': null,
                            }
                          : <String, Object?>{
                              'string': cur,
                              'expression': null,
                              'stringValue': null,
                            },
                    );
                  },
                ),
                h.textAttr(
                  isExpr ? 'expression' : 'string',
                  'Value',
                  targetBo: f,
                  idPrefix: '${id}_$i',
                ),
              ],
            );
          }(),
      ],
    );
  }

  BpmnPropertyField _retryCycleField(
    PropertyModdleHelper h,
    ModdleElement owner, {
    required String idPrefix,
  }) {
    final retry = h.findExt('camunda:FailedJobRetryTimeCycle', onBo: owner);
    return BpmnPropertyField(
      id: idPrefix,
      label: 'Retry Time Cycle',
      kind: BpmnPropertyFieldKind.text,
      helperText: 'e.g. R3/PT10M',
      value: retry?.get('body') as String? ?? '',
      readOnly: h.readOnly,
      onChanged: (next) => h.upsertExtAttr(
        'camunda:FailedJobRetryTimeCycle',
        'body',
        next as String? ?? '',
        onBo: owner,
      ),
    );
  }

  BpmnPropertyGroup _buildExtensionPropertiesGroup(
    PropertyModdleHelper h,
    ModdleElement owner,
    bool initiallyExpanded,
  ) {
    final container = h.findExt('camunda:Properties', onBo: owner);
    final items = (container?.get('values') as List<Object?>? ?? const [])
        .whereType<ModdleElement>()
        .toList();
    return BpmnPropertyGroup(
      id: 'camunda.extensionProperties',
      label: 'Camunda Extension Properties',
      initiallyExpanded: initiallyExpanded,
      fields: <BpmnPropertyField>[
        BpmnPropertyField(
          id: 'camunda.extProps.list',
          label: 'Properties',
          kind: BpmnPropertyFieldKind.collection,
          addItemLabel: 'Add Property',
          readOnly: h.readOnly,
          onAddItem: () {
            h.tx(() {
              final c = h.ensureExt('camunda:Properties', onBo: owner);
              final p = h.factory.create<ModdleElement>(
                'camunda:Property',
                <String, Object?>{
                  'name': 'prop_${items.length + 1}',
                  'value': '',
                },
              );
              h.addToList(c, 'values', p);
            });
          },
          collectionItems: <BpmnPropertyCollectionItem>[
            for (var i = 0; i < items.length; i++)
              BpmnPropertyCollectionItem(
                id: 'cam_prop_$i',
                title: items[i].get('name') as String? ?? 'Property ${i + 1}',
                subtitle: items[i].get('value') as String?,
                onDelete: () =>
                    h.removeFromList(container!, 'values', items[i]),
                fields: <BpmnPropertyField>[
                  h.textAttr(
                    'name',
                    'Name',
                    targetBo: items[i],
                    idPrefix: 'cam_prop_$i',
                  ),
                  h.textAttr(
                    'value',
                    'Value',
                    targetBo: items[i],
                    idPrefix: 'cam_prop_$i',
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
