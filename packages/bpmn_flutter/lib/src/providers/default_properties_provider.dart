import 'package:bpmn_moddle/bpmn_moddle.dart';
import 'package:bpmn_modeler/bpmn_modeler.dart';
import 'package:diagram_core/diagram_core.dart';

import '../controller/bpmn_extension_contracts.dart';
import '../controller/bpmn_modeler_controller.dart';
import '../widgets/bpmn_feel_editor.dart';

export 'camunda7_properties_provider.dart';
export 'zeebe_properties_provider.dart';

final RegExp _xmlNcNameRe = RegExp(r'^[A-Za-z_][A-Za-z0-9_.\-]*$');

/// Core BPMN 2.0.2 properties provider (General, Appearance, Documentation,
/// Condition/Default Flow, Event Definitions, Loop & Multi-Instance, Bulk Colors).
class DefaultBpmnPropertiesProvider extends BpmnPropertiesProvider {
  const DefaultBpmnPropertiesProvider();

  @override
  int get priority => 1000;

  @override
  List<BpmnPropertyGroup> getMultiSelectionGroups(
    BpmnModelerController controller,
    List<DiagramElement> elements,
  ) {
    if (elements.length < 2) return const <BpmnPropertyGroup>[];
    final first = elements.first;
    return <BpmnPropertyGroup>[
      BpmnPropertyGroup(
        id: 'multi.appearance',
        label: 'Appearance (${elements.length} selected)',
        fields: <BpmnPropertyField>[
          BpmnPropertyField(
            id: 'multi.fill',
            label: 'Fill Color',
            kind: BpmnPropertyFieldKind.color,
            value: getFillColor(first) ?? '',
            readOnly: controller.readOnly,
            onChanged: (next) {
              final hex = (next as String? ?? '').trim();
              controller.setColor(
                elements,
                fill: hex.isEmpty ? null : hex,
                hasFill: true,
              );
            },
          ),
          BpmnPropertyField(
            id: 'multi.stroke',
            label: 'Stroke Color',
            kind: BpmnPropertyFieldKind.color,
            value: getStrokeColor(first) ?? '',
            readOnly: controller.readOnly,
            onChanged: (next) {
              final hex = (next as String? ?? '').trim();
              controller.setColor(
                elements,
                stroke: hex.isEmpty ? null : hex,
                hasStroke: true,
              );
            },
          ),
        ],
      ),
    ];
  }

  @override
  List<BpmnPropertyGroup> getGroups(
    BpmnModelerController controller,
    DiagramElement element,
  ) {
    final bo = getBusinessObject(element);
    if (bo == null) return const <BpmnPropertyGroup>[];

    final groups = <BpmnPropertyGroup>[];

    // 1. General
    final generalFields = <BpmnPropertyField>[
      BpmnPropertyField(
        id: 'id',
        label: 'ID',
        kind: BpmnPropertyFieldKind.text,
        value: bo.get('id') as String? ?? '',
        readOnly: controller.readOnly,
        validator: (val) {
          final s = (val as String? ?? '').trim();
          if (s.isEmpty) return 'ID cannot be empty';
          if (!_xmlNcNameRe.hasMatch(s)) {
            return 'ID must match XML NCName (letter/_ followed by letters, digits, _, -, .)';
          }
          if (s != bo.get('id') &&
              controller.modeler.elementRegistry.get(s) != null) {
            return 'ID "$s" already exists in diagram';
          }
          return null;
        },
        onChanged: (next) {
          final s = (next as String? ?? '').trim();
          if (s.isEmpty ||
              !_xmlNcNameRe.hasMatch(s) ||
              s == bo.get('id') ||
              controller.modeler.elementRegistry.get(s) != null) {
            return;
          }
          controller.updateProperties(element, <String, Object?>{'id': s});
        },
      ),
      if (bo.instanceOf('bpmn:TextAnnotation'))
        BpmnPropertyField(
          id: 'text',
          label: 'Text',
          kind: BpmnPropertyFieldKind.multiline,
          value: bo.get('text') as String? ?? '',
          readOnly: controller.readOnly,
          onChanged: (next) {
            controller.updateLabel(element, next as String? ?? '');
          },
        )
      else if (bo.instanceOf('bpmn:Group'))
        BpmnPropertyField(
          id: 'categoryValue',
          label: 'Category Name',
          kind: BpmnPropertyFieldKind.text,
          value: getLabel(element),
          readOnly: controller.readOnly,
          onChanged: (next) {
            controller.updateLabel(element, next as String? ?? '');
          },
        )
      else
        BpmnPropertyField(
          id: 'name',
          label: 'Name',
          kind: BpmnPropertyFieldKind.multiline,
          value: bo.get('name') as String? ?? '',
          readOnly: controller.readOnly,
          onChanged: (next) {
            controller.updateLabel(element, next as String? ?? '');
          },
        ),
    ];

    if (bo.instanceOf('bpmn:Process')) {
      generalFields.add(
        BpmnPropertyField(
          id: 'isExecutable',
          label: 'Executable',
          kind: BpmnPropertyFieldKind.checkbox,
          value: bo.get('isExecutable') == true,
          readOnly: controller.readOnly,
          onChanged: (next) => controller.updateProperties(
            element,
            <String, Object?>{'isExecutable': next == true},
          ),
        ),
      );
    }

    if (bo.instanceOf('bpmn:Participant')) {
      final procRef = bo.get('processRef') as ModdleElement?;
      if (procRef != null) {
        generalFields.addAll(<BpmnPropertyField>[
          BpmnPropertyField(
            id: 'participant.processId',
            label: 'Process ID',
            kind: BpmnPropertyFieldKind.text,
            value: procRef.get('id') as String? ?? '',
            readOnly: controller.readOnly,
            validator: (val) {
              final s = (val as String? ?? '').trim();
              if (s.isEmpty) return 'Process ID cannot be empty';
              if (!_xmlNcNameRe.hasMatch(s)) return 'Invalid XML ID';
              return null;
            },
            onChanged: (next) {
              final s = (next as String? ?? '').trim();
              if (s.isNotEmpty && _xmlNcNameRe.hasMatch(s)) {
                controller.modeling.updateModdleProperties(
                  element,
                  procRef,
                  <String, Object?>{'id': s},
                );
              }
            },
          ),
          BpmnPropertyField(
            id: 'participant.processName',
            label: 'Process Name',
            kind: BpmnPropertyFieldKind.text,
            value: procRef.get('name') as String? ?? '',
            readOnly: controller.readOnly,
            onChanged: (next) {
              final v = (next as String? ?? '').trim();
              controller.modeling.updateModdleProperties(
                element,
                procRef,
                <String, Object?>{'name': v.isEmpty ? null : v},
              );
            },
          ),
          BpmnPropertyField(
            id: 'participant.isExecutable',
            label: 'Process Executable',
            kind: BpmnPropertyFieldKind.checkbox,
            value: procRef.get('isExecutable') == true,
            readOnly: controller.readOnly,
            onChanged: (next) => controller.modeling.updateModdleProperties(
              element,
              procRef,
              <String, Object?>{'isExecutable': next == true},
            ),
          ),
        ]);
      }
      generalFields.add(
        BpmnPropertyField(
          id: 'participant.multiInstance',
          label: 'Multi-Instance Pool',
          kind: BpmnPropertyFieldKind.checkbox,
          value: bo.get('participantMultiplicity') != null,
          readOnly: controller.readOnly,
          onChanged: (next) {
            if (next == true) {
              final mult = controller.modeler.bpmnFactory.create<ModdleElement>(
                'bpmn:ParticipantMultiplicity',
                <String, Object?>{'minimum': 1, 'maximum': 2},
              )..moddleParent = bo;
              controller.updateProperties(
                element,
                <String, Object?>{'participantMultiplicity': mult},
              );
            } else {
              controller.updateProperties(
                element,
                <String, Object?>{'participantMultiplicity': null},
              );
            }
          },
        ),
      );
    }

    if (bo.instanceOf('bpmn:BoundaryEvent')) {
      generalFields.add(
        BpmnPropertyField(
          id: 'cancelActivity',
          label: 'Interrupting (cancelActivity)',
          kind: BpmnPropertyFieldKind.checkbox,
          value: bo.get('cancelActivity') != false,
          readOnly: controller.readOnly,
          onChanged: (next) => controller.updateProperties(
            element,
            <String, Object?>{'cancelActivity': next == true},
          ),
        ),
      );
    }

    if (bo.instanceOf('bpmn:StartEvent') && isEventSubProcess(element.parent)) {
      generalFields.add(
        BpmnPropertyField(
          id: 'isInterrupting',
          label: 'Interrupting Event Sub-Process Start',
          kind: BpmnPropertyFieldKind.checkbox,
          value: bo.get('isInterrupting') != false,
          readOnly: controller.readOnly,
          onChanged: (next) => controller.updateProperties(
            element,
            <String, Object?>{'isInterrupting': next == true},
          ),
        ),
      );
    }

    if (bo.instanceOf('bpmn:DataObjectReference')) {
      final dataObj = bo.get('dataObjectRef') as ModdleElement?;
      final isColl = bo.get('isCollection') == true ||
          (dataObj != null && dataObj.get('isCollection') == true);
      generalFields.add(
        BpmnPropertyField(
          id: 'dataObject.isCollection',
          label: 'Collection',
          kind: BpmnPropertyFieldKind.checkbox,
          value: isColl,
          readOnly: controller.readOnly,
          onChanged: (next) {
            final flag = next == true;
            if (dataObj != null) {
              controller.modeling.updateModdleProperties(
                element,
                dataObj,
                <String, Object?>{'isCollection': flag},
              );
            } else {
              final created = controller.modeler.bpmnFactory.create<ModdleElement>(
                'bpmn:DataObject',
                <String, Object?>{'isCollection': flag},
              );
              controller.updateProperties(
                element,
                <String, Object?>{'dataObjectRef': created},
              );
            }
          },
        ),
      );
    }

    if (bo.instanceOf('bpmn:CallActivity')) {
      generalFields.add(
        BpmnPropertyField(
          id: 'calledElement',
          label: 'Called Element',
          kind: BpmnPropertyFieldKind.text,
          value: bo.get('calledElement') as String? ?? '',
          readOnly: controller.readOnly,
          onChanged: (next) {
            final v = (next as String? ?? '').trim();
            controller.updateProperties(
              element,
              <String, Object?>{'calledElement': v.isEmpty ? null : v},
            );
          },
        ),
      );
    }

    if (bo.instanceOf('bpmn:ScriptTask')) {
      generalFields.addAll(<BpmnPropertyField>[
        BpmnPropertyField(
          id: 'scriptFormat',
          label: 'Script Format',
          kind: BpmnPropertyFieldKind.text,
          helperText: 'e.g. javascript, groovy, feel',
          value: bo.get('scriptFormat') as String? ?? '',
          readOnly: controller.readOnly,
          onChanged: (next) {
            final v = (next as String? ?? '').trim();
            controller.updateProperties(
              element,
              <String, Object?>{'scriptFormat': v.isEmpty ? null : v},
            );
          },
        ),
        BpmnPropertyField(
          id: 'script',
          label: 'Script',
          kind: BpmnPropertyFieldKind.multiline,
          value: bo.get('script') as String? ?? '',
          readOnly: controller.readOnly,
          onChanged: (next) {
            final v = (next as String? ?? '').trimRight();
            controller.updateProperties(
              element,
              <String, Object?>{'script': v.isEmpty ? null : v},
            );
          },
        ),
      ]);
    }

    groups.add(
      BpmnPropertyGroup(
        id: 'general',
        label: 'General',
        fields: generalFields,
      ),
    );

    // 2. Appearance (Colors)
    if (!element.isRoot) {
      groups.add(
        BpmnPropertyGroup(
          id: 'appearance',
          label: 'Appearance',
          initiallyExpanded:
              getFillColor(element) != null || getStrokeColor(element) != null,
          fields: <BpmnPropertyField>[
            BpmnPropertyField(
              id: 'appearance.fill',
              label: 'Fill Color',
              kind: BpmnPropertyFieldKind.color,
              value: getFillColor(element) ?? '',
              readOnly: controller.readOnly,
              onChanged: (next) {
                final hex = (next as String? ?? '').trim();
                controller.setColor(
                  <DiagramElement>[element],
                  fill: hex.isEmpty ? null : hex,
                  hasFill: true,
                );
              },
            ),
            BpmnPropertyField(
              id: 'appearance.stroke',
              label: 'Stroke Color',
              kind: BpmnPropertyFieldKind.color,
              value: getStrokeColor(element) ?? '',
              readOnly: controller.readOnly,
              onChanged: (next) {
                final hex = (next as String? ?? '').trim();
                controller.setColor(
                  <DiagramElement>[element],
                  stroke: hex.isEmpty ? null : hex,
                  hasStroke: true,
                );
              },
            ),
          ],
        ),
      );
    }

    // 3. Documentation
    final docs = bo.get('documentation') as List<Object?>? ?? const [];
    final docText = docs.whereType<ModdleElement>().isNotEmpty
        ? (docs.whereType<ModdleElement>().first.get('text') as String? ?? '')
        : '';
    groups.add(
      BpmnPropertyGroup(
        id: 'documentation',
        label: 'Documentation',
        initiallyExpanded: docText.isNotEmpty,
        fields: <BpmnPropertyField>[
          BpmnPropertyField(
            id: 'documentation.text',
            label: 'Element Documentation',
            kind: BpmnPropertyFieldKind.multiline,
            value: docText,
            readOnly: controller.readOnly,
            onChanged: (next) {
              final text = (next as String? ?? '').trimRight();
              if (text.isEmpty) {
                controller.updateProperties(
                  element,
                  <String, Object?>{'documentation': <ModdleElement>[]},
                );
              } else {
                final doc = controller.modeler.bpmnFactory.create<ModdleElement>(
                  'bpmn:Documentation',
                  <String, Object?>{'text': text},
                )..moddleParent = bo;
                controller.updateProperties(
                  element,
                  <String, Object?>{'documentation': <ModdleElement>[doc]},
                );
              }
            },
          ),
        ],
      ),
    );

    // 4. SequenceFlow Condition & Default Flow
    if (bo.instanceOf('bpmn:SequenceFlow') && element is DiagramConnection) {
      final srcEl = element.source;
      final srcBo = getBusinessObject(srcEl);
      final supportsDefault = srcBo != null &&
          (srcBo.instanceOf('bpmn:Gateway') ||
              srcBo.instanceOf('bpmn:Activity'));
      final isDefault =
          supportsDefault && identical(srcBo.get('default'), bo);
      final expr = bo.get('conditionExpression') as ModdleElement?;
      final exprBody = expr?.get('body') as String? ?? '';

      if (supportsDefault || expr != null) {
        groups.add(
          BpmnPropertyGroup(
            id: 'condition',
            label: 'Condition',
            initiallyExpanded: isDefault || exprBody.isNotEmpty,
            fields: <BpmnPropertyField>[
              if (supportsDefault && srcEl != null)
                BpmnPropertyField(
                  id: 'sequenceFlow.isDefault',
                  label: 'Default Flow',
                  kind: BpmnPropertyFieldKind.checkbox,
                  value: isDefault,
                  readOnly: controller.readOnly,
                  onChanged: (next) {
                    if (next == true) {
                      controller.updateProperties(
                        srcEl,
                        <String, Object?>{'default': bo},
                      );
                    } else if (identical(srcBo.get('default'), bo)) {
                      controller.updateProperties(
                        srcEl,
                        <String, Object?>{'default': null},
                      );
                    }
                  },
                ),
              if (!isDefault)
                BpmnPropertyField(
                  id: 'conditionExpression.body',
                  label: 'Condition Expression',
                  kind: BpmnPropertyFieldKind.feel,
                  feelMode: BpmnFeelMode.optional,
                  helperText: 'e.g. = approved = true and amount >= 100',
                  value: exprBody,
                  readOnly: controller.readOnly,
                  onChanged: (next) {
                    final body = (next as String? ?? '').trim();
                    if (body.isEmpty) {
                      controller.updateProperties(
                        element,
                        <String, Object?>{'conditionExpression': null},
                      );
                    } else {
                      final formal = controller.modeler.bpmnFactory
                          .create<ModdleElement>(
                        'bpmn:FormalExpression',
                        <String, Object?>{'body': body},
                      )..moddleParent = bo;
                      controller.updateProperties(
                        element,
                        <String, Object?>{'conditionExpression': formal},
                      );
                    }
                  },
                ),
            ],
          ),
        );
      }
    }

    // 5. Event Definitions (Timer / Link / Message / Signal / Error / Escalation / Conditional)
    final def = getEventDefinition(bo);
    if (def != null) {
      final eventFields = _buildEventDefinitionFields(
        controller: controller,
        element: element,
        def: def,
      );
      if (eventFields.isNotEmpty) {
        groups.add(
          BpmnPropertyGroup(
            id: 'eventDefinition',
            label: 'Event Definition',
            fields: eventFields,
          ),
        );
      }
    }

    // 6. Loop & Multi-Instance & Compensation on Activities
    if (bo.instanceOf('bpmn:Activity')) {
      final loop = bo.get('loopCharacteristics') as ModdleElement?;
      final isMi =
          loop != null && loop.instanceOf('bpmn:MultiInstanceLoopCharacteristics');
      final isStdLoop =
          loop != null && loop.instanceOf('bpmn:StandardLoopCharacteristics');
      final isSeq = isMi && loop.get('isSequential') == true;
      final isComp = bo.get('isForCompensation') == true;

      final currentMode = isMi
          ? (isSeq ? 'sequential' : 'parallel')
          : (isStdLoop ? 'loop' : 'none');

      final miFields = <BpmnPropertyField>[
        BpmnPropertyField(
          id: 'mi.mode',
          label: 'Execution Mode',
          kind: BpmnPropertyFieldKind.dropdown,
          value: currentMode,
          readOnly: controller.readOnly,
          options: const <BpmnPropertyOption>[
            BpmnPropertyOption(value: 'none', label: 'Single Execution'),
            BpmnPropertyOption(
              value: 'parallel',
              label: 'Parallel Multi-Instance',
            ),
            BpmnPropertyOption(
              value: 'sequential',
              label: 'Sequential Multi-Instance',
            ),
            BpmnPropertyOption(value: 'loop', label: 'Standard Loop'),
          ],
          onChanged: (next) {
            final mode = next as String? ?? 'none';
            if (mode == 'none') {
              controller.updateProperties(
                element,
                <String, Object?>{'loopCharacteristics': null},
              );
            } else if (mode == 'loop') {
              final std = controller.modeler.bpmnFactory.create<ModdleElement>(
                'bpmn:StandardLoopCharacteristics',
                <String, Object?>{'testBefore': false},
              )..moddleParent = bo;
              controller.updateProperties(
                element,
                <String, Object?>{'loopCharacteristics': std},
              );
            } else {
              final mi = controller.modeler.bpmnFactory.create<ModdleElement>(
                'bpmn:MultiInstanceLoopCharacteristics',
                <String, Object?>{'isSequential': mode == 'sequential'},
              )..moddleParent = bo;
              controller.updateProperties(
                element,
                <String, Object?>{'loopCharacteristics': mi},
              );
            }
          },
        ),
        if (isMi) ...<BpmnPropertyField>[
          BpmnPropertyField(
            id: 'mi.cardinality',
            label: 'Loop Cardinality',
            kind: BpmnPropertyFieldKind.text,
            helperText: 'Expression or integer (e.g. 3)',
            value:
                (loop.get('loopCardinality') as ModdleElement?)?.get('body')
                        as String? ??
                    '',
            readOnly: controller.readOnly,
            onChanged: (next) {
              final body = (next as String? ?? '').trim();
              final expr = body.isEmpty
                  ? null
                  : (controller.modeler.bpmnFactory.create<ModdleElement>(
                      'bpmn:FormalExpression',
                      <String, Object?>{'body': body},
                    )..moddleParent = loop);
              controller.modeling.updateModdleProperties(
                element,
                loop,
                <String, Object?>{'loopCardinality': expr},
              );
            },
          ),
          BpmnPropertyField(
            id: 'mi.completionCondition',
            label: 'Completion Condition',
            kind: BpmnPropertyFieldKind.feel,
            feelMode: BpmnFeelMode.optional,
            value:
                (loop.get('completionCondition') as ModdleElement?)?.get('body')
                        as String? ??
                    '',
            readOnly: controller.readOnly,
            onChanged: (next) {
              final body = (next as String? ?? '').trim();
              final expr = body.isEmpty
                  ? null
                  : (controller.modeler.bpmnFactory.create<ModdleElement>(
                      'bpmn:FormalExpression',
                      <String, Object?>{'body': body},
                    )..moddleParent = loop);
              controller.modeling.updateModdleProperties(
                element,
                loop,
                <String, Object?>{'completionCondition': expr},
              );
            },
          ),
        ],
        if (isStdLoop) ...<BpmnPropertyField>[
          BpmnPropertyField(
            id: 'loop.testBefore',
            label: 'Test Condition Before Execution',
            kind: BpmnPropertyFieldKind.checkbox,
            value: loop.get('testBefore') == true,
            readOnly: controller.readOnly,
            onChanged: (next) => controller.modeling.updateModdleProperties(
              element,
              loop,
              <String, Object?>{'testBefore': next == true},
            ),
          ),
          BpmnPropertyField(
            id: 'loop.condition',
            label: 'Loop Condition',
            kind: BpmnPropertyFieldKind.text,
            value:
                (loop.get('loopCondition') as ModdleElement?)?.get('body')
                        as String? ??
                    '',
            readOnly: controller.readOnly,
            onChanged: (next) {
              final body = (next as String? ?? '').trim();
              final expr = body.isEmpty
                  ? null
                  : (controller.modeler.bpmnFactory.create<ModdleElement>(
                      'bpmn:FormalExpression',
                      <String, Object?>{'body': body},
                    )..moddleParent = loop);
              controller.modeling.updateModdleProperties(
                element,
                loop,
                <String, Object?>{'loopCondition': expr},
              );
            },
          ),
        ],
        BpmnPropertyField(
          id: 'activity.isForCompensation',
          label: 'For Compensation',
          kind: BpmnPropertyFieldKind.checkbox,
          value: isComp,
          readOnly: controller.readOnly,
          onChanged: (next) => controller.updateProperties(
            element,
            <String, Object?>{'isForCompensation': next == true},
          ),
        ),
      ];

      groups.add(
        BpmnPropertyGroup(
          id: 'multiInstance',
          label: 'Loop & Multi-Instance',
          initiallyExpanded: isMi || isStdLoop || isComp,
          fields: miFields,
        ),
      );
    }

    // 7. Ad-Hoc Sub-Process Completion Properties
    if (bo.instanceOf('bpmn:AdHocSubProcess')) {
      final compCond = bo.get('completionCondition') as ModdleElement?;
      final cancelRemaining = bo.get('cancelRemainingInstances') != false;
      final ordering = bo.get('ordering') as String? ?? 'Parallel';
      groups.add(
        BpmnPropertyGroup(
          id: 'adHocCompletion',
          label: 'Ad-Hoc Completion',
          fields: <BpmnPropertyField>[
            BpmnPropertyField(
              id: 'adHoc.completionCondition',
              label: 'Completion Condition',
              kind: BpmnPropertyFieldKind.feel,
              feelMode: BpmnFeelMode.optional,
              value: compCond?.get('body') as String? ?? '',
              readOnly: controller.readOnly,
              onChanged: (next) {
                final body = (next as String? ?? '').trim();
                final expr = body.isEmpty
                    ? null
                    : (controller.modeler.bpmnFactory.create<ModdleElement>(
                        'bpmn:FormalExpression',
                        <String, Object?>{'body': body},
                      )..moddleParent = bo);
                controller.updateProperties(
                  element,
                  <String, Object?>{'completionCondition': expr},
                );
              },
            ),
            BpmnPropertyField(
              id: 'adHoc.cancelRemainingInstances',
              label: 'Cancel Remaining Instances',
              kind: BpmnPropertyFieldKind.checkbox,
              value: cancelRemaining,
              readOnly: controller.readOnly,
              onChanged: (next) => controller.updateProperties(
                element,
                <String, Object?>{'cancelRemainingInstances': next == true},
              ),
            ),
            BpmnPropertyField(
              id: 'adHoc.ordering',
              label: 'Ordering',
              kind: BpmnPropertyFieldKind.dropdown,
              value: ordering,
              readOnly: controller.readOnly,
              options: const <BpmnPropertyOption>[
                BpmnPropertyOption(value: 'Parallel', label: 'Parallel'),
                BpmnPropertyOption(value: 'Sequential', label: 'Sequential'),
              ],
              onChanged: (next) => controller.updateProperties(
                element,
                <String, Object?>{'ordering': next},
              ),
            ),
          ],
        ),
      );
    }

    if (element is DiagramShape && isChoreographyActivity(bo)) {
      groups.add(_buildChoreographyGroup(controller, element, bo));
    }

    if (isConversationNode(bo)) {
      groups.add(_buildConversationGroup(element, bo));
    }

    return groups;
  }

  BpmnPropertyGroup _buildChoreographyGroup(
    BpmnModelerController controller,
    DiagramShape shape,
    ModdleElement bo,
  ) {
    final loopType = (bo.get('loopType') as String?) ?? 'None';
    final rawParticipants = bo.get('participantRef') as List<Object?>? ?? const [];
    final participants = rawParticipants.whereType<ModdleElement>().toList();
    final initiating = bo.get('initiatingParticipantRef') as ModdleElement?;
    final bandSpecs = resolveChoreographyBands(shape);
    final allBands = <ChoreographyBandSpec>[
      ...bandSpecs.topBands,
      ...bandSpecs.bottomBands,
    ];

    ChoreographyBandSpec? bandForParticipant(ModdleElement p) {
      final pid = p.get('id');
      for (final b in allBands) {
        if (b.participant != null &&
            (identical(b.participant, p) ||
                (pid != null && b.participant!.get('id') == pid))) {
          return b;
        }
      }
      return null;
    }

    String participantId(ModdleElement p, int index) =>
        (p.get('id') as String?) ?? 'participant_$index';

    final participantOptions = <BpmnPropertyOption>[
      for (var i = 0; i < participants.length; i++)
        BpmnPropertyOption(
          value: participantId(participants[i], i),
          label: ((participants[i].get('name') as String?)?.trim().isNotEmpty == true)
              ? participants[i].get('name') as String
              : participantId(participants[i], i),
        ),
    ];

    final initId = initiating != null
        ? (initiating.get('id') as String?)
        : (participants.isNotEmpty ? participants.first.get('id') as String? : null);

    final collectionItems = <BpmnPropertyCollectionItem>[
      for (var i = 0; i < participants.length; i++)
        () {
          final p = participants[i];
          final pid = participantId(p, i);
          final pname = (p.get('name') as String?) ?? '';
          final isInit = initiating != null &&
              (identical(p, initiating) ||
                  (pid.isNotEmpty && pid == initiating.get('id')));
          final band = bandForParticipant(p);
          final isMsgVisible = band?.isMessageVisible ?? false;
          final isMi = p.get('participantMultiplicity') != null;
          final statusParts = <String>[
            isInit ? 'Initiating' : 'Non-initiating',
            if (isMsgVisible) 'Envelope',
            if (isMi) 'Multi-instance',
          ];

          return BpmnPropertyCollectionItem(
            id: pid,
            title: pname.trim().isNotEmpty ? pname : pid,
            subtitle: statusParts.join(' · '),
            onDelete: participants.length > 2
                ? () => controller.modeling.removeChoreographyParticipant(shape, p)
                : null,
            fields: <BpmnPropertyField>[
              BpmnPropertyField(
                id: 'chor.participant.$pid.name',
                label: 'Participant Name',
                kind: BpmnPropertyFieldKind.text,
                value: pname,
                onChanged: (next) {
                  controller.modeling.updateModdleProperties(
                    shape,
                    p,
                    <String, Object?>{'name': next?.toString() ?? ''},
                  );
                },
              ),
              BpmnPropertyField(
                id: 'chor.participant.$pid.initiating',
                label: 'Initiating Participant',
                kind: BpmnPropertyFieldKind.checkbox,
                value: isInit,
                onChanged: (next) {
                  if (next == true) {
                    controller.modeling.setChoreographyInitiatingParticipant(
                      shape,
                      p,
                    );
                  }
                },
              ),
              BpmnPropertyField(
                id: 'chor.participant.$pid.messageVisible',
                label: 'Show Message Envelope',
                kind: BpmnPropertyFieldKind.checkbox,
                value: isMsgVisible,
                onChanged: (next) {
                  controller.modeling.setChoreographyParticipantMessageVisible(
                    shape,
                    p,
                    next == true,
                  );
                },
              ),
              BpmnPropertyField(
                id: 'chor.participant.$pid.multiInstance',
                label: 'Multi-Instance Participant',
                kind: BpmnPropertyFieldKind.checkbox,
                value: isMi,
                onChanged: (next) {
                  controller.modeling.setChoreographyParticipantMultiInstance(
                    shape,
                    p,
                    next == true,
                  );
                },
              ),
            ],
          );
        }(),
    ];

    return BpmnPropertyGroup(
      id: 'choreography',
      label: 'Choreography',
      fields: <BpmnPropertyField>[
        BpmnPropertyField(
          id: 'chor.loopType',
          label: 'Loop Type',
          kind: BpmnPropertyFieldKind.dropdown,
          value: loopType,
          options: const <BpmnPropertyOption>[
            BpmnPropertyOption(value: 'None', label: 'None'),
            BpmnPropertyOption(value: 'Standard', label: 'Standard'),
            BpmnPropertyOption(
              value: 'MultiInstanceSequential',
              label: 'Multi-Instance Sequential',
            ),
            BpmnPropertyOption(
              value: 'MultiInstanceParallel',
              label: 'Multi-Instance Parallel',
            ),
          ],
          onChanged: (next) {
            final value = next?.toString() ?? 'None';
            controller.modeling.setChoreographyLoopType(shape, value);
          },
        ),
        if (participantOptions.isNotEmpty)
          BpmnPropertyField(
            id: 'chor.initiatingParticipant',
            label: 'Initiating Participant',
            kind: BpmnPropertyFieldKind.dropdown,
            value: initId ?? participantOptions.first.value,
            options: participantOptions,
            onChanged: (next) {
              final targetId = next?.toString();
              if (targetId == null) return;
              for (var i = 0; i < participants.length; i++) {
                if (participantId(participants[i], i) == targetId) {
                  controller.modeling.setChoreographyInitiatingParticipant(
                    shape,
                    participants[i],
                  );
                  break;
                }
              }
            },
          ),
        BpmnPropertyField(
          id: 'chor.participants',
          label: 'Participants',
          kind: BpmnPropertyFieldKind.collection,
          collectionItems: collectionItems,
          addItemLabel: 'Add Participant',
          emptyCollectionText: 'No participants attached.',
          onAddItem: () {
            controller.modeling.addChoreographyParticipant(
              shape,
              name: 'Participant ${participants.length + 1}',
            );
          },
        ),
      ],
    );
  }

  BpmnPropertyGroup _buildConversationGroup(
    DiagramElement element,
    ModdleElement bo,
  ) {
    final linkedNames = <String>[];
    final links = <DiagramConnection>[
      ...element.incoming,
      ...element.outgoing,
    ];
    for (final conn in links) {
      final connBo = getBusinessObject(conn);
      if (connBo == null || !connBo.instanceOf('bpmn:ConversationLink')) {
        continue;
      }
      final other = identical(conn.source, element) ? conn.target : conn.source;
      final otherBo = getBusinessObject(other);
      if (otherBo != null && otherBo.instanceOf('bpmn:Participant')) {
        final label = (otherBo.get('name') as String?)?.trim();
        final id = (otherBo.get('id') as String?) ?? 'Participant';
        final text = (label != null && label.isNotEmpty) ? label : id;
        if (!linkedNames.contains(text)) {
          linkedNames.add(text);
        }
      }
    }

    final calledCollab = bo.get('calledCollaborationRef') as ModdleElement?;
    return BpmnPropertyGroup(
      id: 'conversation',
      label: 'Conversation',
      fields: <BpmnPropertyField>[
        BpmnPropertyField(
          id: 'conv.linkedParticipants',
          label: 'Linked Participants',
          kind: BpmnPropertyFieldKind.text,
          readOnly: true,
          value: linkedNames.isEmpty ? '(None)' : linkedNames.join(', '),
          helperText: 'Participants connected via Conversation Links.',
        ),
        if (bo.instanceOf('bpmn:CallConversation'))
          BpmnPropertyField(
            id: 'conv.calledCollaborationRef',
            label: 'Called Collaboration ID',
            kind: BpmnPropertyFieldKind.text,
            readOnly: true,
            value: (calledCollab?.get('id') as String?) ?? '',
            helperText: 'Referenced Collaboration / GlobalConversation.',
          ),
      ],
    );
  }

  List<BpmnPropertyField> _buildEventDefinitionFields({
    required BpmnModelerController controller,
    required DiagramElement element,
    required ModdleElement def,
  }) {
    final eventFields = <BpmnPropertyField>[];

    void upsertGlobalRef({
      required String refProp,
      required String rootType,
      required String attrName,
      required String value,
    }) {
      controller.modeler.commandStack.runTransaction(() {
        final existing = def.get(refProp) as ModdleElement?;
        final trimmed = value.trim();
        if (existing != null) {
          controller.modeling.updateModdleProperties(
            element,
            existing,
            <String, Object?>{attrName: trimmed.isEmpty ? null : trimmed},
          );
          return;
        }
        if (trimmed.isEmpty) return;
        final defs = controller.definitions;
        final created = controller.modeler.bpmnFactory.create<ModdleElement>(
          rootType,
          <String, Object?>{attrName: trimmed},
        );
        if (defs != null) {
          created.moddleParent = defs;
          controller.modeling.updateModdleProperties(
            element,
            defs,
            <String, Object?>{
              'rootElements': <Object?>[...defs.rootElements, created],
            },
          );
        }
        controller.modeling.updateModdleProperties(
          element,
          def,
          <String, Object?>{refProp: created},
        );
      });
    }

    if (def.instanceOf('bpmn:TimerEventDefinition')) {
      var currentKind = 'timeDuration';
      var currentBody = '';
      for (final k in const <String>['timeDuration', 'timeCycle', 'timeDate']) {
        final e = def.get(k) as ModdleElement?;
        if (e != null) {
          currentKind = k;
          currentBody = e.get('body') as String? ?? '';
          break;
        }
      }
      eventFields.addAll(<BpmnPropertyField>[
        BpmnPropertyField(
          id: 'timer.type',
          label: 'Timer Type',
          kind: BpmnPropertyFieldKind.dropdown,
          value: currentKind,
          readOnly: controller.readOnly,
          options: const <BpmnPropertyOption>[
            BpmnPropertyOption(
              value: 'timeDuration',
              label: 'Duration (ISO 8601)',
            ),
            BpmnPropertyOption(value: 'timeCycle', label: 'Cycle'),
            BpmnPropertyOption(value: 'timeDate', label: 'Date'),
          ],
          onChanged: (next) {
            final nextKind = next as String? ?? 'timeDuration';
            final formal = controller.modeler.bpmnFactory.create<ModdleElement>(
              'bpmn:FormalExpression',
              <String, Object?>{'body': currentBody},
            )..moddleParent = def;
            controller.modeling.updateModdleProperties(
              element,
              def,
              <String, Object?>{
                'timeDuration': nextKind == 'timeDuration' ? formal : null,
                'timeCycle': nextKind == 'timeCycle' ? formal : null,
                'timeDate': nextKind == 'timeDate' ? formal : null,
              },
            );
          },
        ),
        BpmnPropertyField(
          id: 'timer.value',
          label: 'Timer Value',
          kind: BpmnPropertyFieldKind.text,
          helperText: 'e.g. PT15M',
          value: currentBody,
          readOnly: controller.readOnly,
          onChanged: (next) {
            final body = (next as String? ?? '').trim();
            final formal = body.isEmpty
                ? null
                : (controller.modeler.bpmnFactory.create<ModdleElement>(
                    'bpmn:FormalExpression',
                    <String, Object?>{'body': body},
                  )..moddleParent = def);
            controller.modeling.updateModdleProperties(
              element,
              def,
              <String, Object?>{currentKind: formal},
            );
          },
        ),
      ]);
    } else if (def.instanceOf('bpmn:LinkEventDefinition')) {
      eventFields.add(
        BpmnPropertyField(
          id: 'link.name',
          label: 'Link Name',
          kind: BpmnPropertyFieldKind.text,
          value: def.get('name') as String? ?? '',
          readOnly: controller.readOnly,
          onChanged: (next) => controller.modeling.updateModdleProperties(
            element,
            def,
            <String, Object?>{'name': next},
          ),
        ),
      );
    } else if (def.instanceOf('bpmn:MessageEventDefinition')) {
      final msgRef = def.get('messageRef') as ModdleElement?;
      eventFields.add(
        BpmnPropertyField(
          id: 'message.name',
          label: 'Global Message Name',
          kind: BpmnPropertyFieldKind.text,
          value: msgRef?.get('name') as String? ?? '',
          readOnly: controller.readOnly,
          onChanged: (next) => upsertGlobalRef(
            refProp: 'messageRef',
            rootType: 'bpmn:Message',
            attrName: 'name',
            value: next as String? ?? '',
          ),
        ),
      );
    } else if (def.instanceOf('bpmn:SignalEventDefinition')) {
      final sigRef = def.get('signalRef') as ModdleElement?;
      eventFields.add(
        BpmnPropertyField(
          id: 'signal.name',
          label: 'Global Signal Name',
          kind: BpmnPropertyFieldKind.text,
          value: sigRef?.get('name') as String? ?? '',
          readOnly: controller.readOnly,
          onChanged: (next) => upsertGlobalRef(
            refProp: 'signalRef',
            rootType: 'bpmn:Signal',
            attrName: 'name',
            value: next as String? ?? '',
          ),
        ),
      );
    } else if (def.instanceOf('bpmn:ErrorEventDefinition')) {
      final errRef = def.get('errorRef') as ModdleElement?;
      eventFields.addAll(<BpmnPropertyField>[
        BpmnPropertyField(
          id: 'error.name',
          label: 'Error Name',
          kind: BpmnPropertyFieldKind.text,
          value: errRef?.get('name') as String? ?? '',
          readOnly: controller.readOnly,
          onChanged: (next) => upsertGlobalRef(
            refProp: 'errorRef',
            rootType: 'bpmn:Error',
            attrName: 'name',
            value: next as String? ?? '',
          ),
        ),
        BpmnPropertyField(
          id: 'error.code',
          label: 'Error Code',
          kind: BpmnPropertyFieldKind.text,
          value: errRef?.get('errorCode') as String? ?? '',
          readOnly: controller.readOnly,
          onChanged: (next) => upsertGlobalRef(
            refProp: 'errorRef',
            rootType: 'bpmn:Error',
            attrName: 'errorCode',
            value: next as String? ?? '',
          ),
        ),
      ]);
    } else if (def.instanceOf('bpmn:EscalationEventDefinition')) {
      final escRef = def.get('escalationRef') as ModdleElement?;
      eventFields.addAll(<BpmnPropertyField>[
        BpmnPropertyField(
          id: 'escalation.name',
          label: 'Escalation Name',
          kind: BpmnPropertyFieldKind.text,
          value: escRef?.get('name') as String? ?? '',
          readOnly: controller.readOnly,
          onChanged: (next) => upsertGlobalRef(
            refProp: 'escalationRef',
            rootType: 'bpmn:Escalation',
            attrName: 'name',
            value: next as String? ?? '',
          ),
        ),
        BpmnPropertyField(
          id: 'escalation.code',
          label: 'Escalation Code',
          kind: BpmnPropertyFieldKind.text,
          value: escRef?.get('escalationCode') as String? ?? '',
          readOnly: controller.readOnly,
          onChanged: (next) => upsertGlobalRef(
            refProp: 'escalationRef',
            rootType: 'bpmn:Escalation',
            attrName: 'escalationCode',
            value: next as String? ?? '',
          ),
        ),
      ]);
    } else if (def.instanceOf('bpmn:ConditionalEventDefinition')) {
      final cond = def.get('condition') as ModdleElement?;
      eventFields.add(
        BpmnPropertyField(
          id: 'conditional.condition',
          label: 'Condition Expression',
          kind: BpmnPropertyFieldKind.text,
          value: cond?.get('body') as String? ?? '',
          readOnly: controller.readOnly,
          onChanged: (next) {
            final body = (next as String? ?? '').trim();
            final expr = body.isEmpty
                ? null
                : (controller.modeler.bpmnFactory.create<ModdleElement>(
                    'bpmn:FormalExpression',
                    <String, Object?>{'body': body},
                  )..moddleParent = def);
            controller.modeling.updateModdleProperties(
              element,
              def,
              <String, Object?>{'condition': expr},
            );
          },
        ),
      );
    } else if (def.instanceOf('bpmn:CompensateEventDefinition')) {
      final bo = getBusinessObject(element);
      final activityRef = def.get('activityRef') as ModdleElement?;
      final candidates = _findCompensatableActivities(bo);
      eventFields.addAll(<BpmnPropertyField>[
        BpmnPropertyField(
          id: 'compensation.waitForCompletion',
          label: 'Wait for Completion',
          kind: BpmnPropertyFieldKind.checkbox,
          value: def.get('waitForCompletion') != false,
          readOnly: controller.readOnly,
          onChanged: (next) => controller.modeling.updateModdleProperties(
            element,
            def,
            <String, Object?>{'waitForCompletion': next == true},
          ),
        ),
        if (bo != null && !bo.instanceOf('bpmn:BoundaryEvent'))
          BpmnPropertyField(
            id: 'compensation.activityRef',
            label: 'Activity Reference',
            kind: BpmnPropertyFieldKind.dropdown,
            value: activityRef?.get('id') as String? ?? '',
            readOnly: controller.readOnly,
            options: <BpmnPropertyOption>[
              const BpmnPropertyOption(value: '', label: '<none>'),
              for (final act in candidates)
                BpmnPropertyOption(
                  value: act.get('id') as String? ?? '',
                  label: () {
                    final nm = act.get('name') as String? ?? '';
                    final id = act.get('id') as String? ?? '';
                    return nm.isNotEmpty ? '$nm (id=$id)' : '(id=$id)';
                  }(),
                ),
            ],
            onChanged: (next) {
              final targetId = next as String? ?? '';
              final refBo = targetId.isEmpty
                  ? null
                  : getBusinessObject(controller.modeler.elementRegistry.get(targetId));
              controller.modeling.updateModdleProperties(
                element,
                def,
                <String, Object?>{'activityRef': refBo},
              );
            },
          ),
      ]);
    }

    return eventFields;
  }

  static List<ModdleElement> _findCompensatableActivities(ModdleElement? bo) {
    if (bo == null) return const <ModdleElement>[];
    final out = <ModdleElement>[];
    void collectFromScope(ModdleElement? scope) {
      if (scope == null) return;
      final flowElements = (scope.get('flowElements') as List<Object?>? ?? const [])
          .whereType<ModdleElement>()
          .toList();
      final boundaries =
          flowElements.where((f) => f.instanceOf('bpmn:BoundaryEvent')).toList();
      for (final f in flowElements) {
        if (!f.instanceOf('bpmn:Activity')) continue;
        final fid = f.get('id');
        final hasCompBoundary = boundaries.any((b) {
          final att = b.get('attachedToRef') as ModdleElement?;
          return att?.get('id') == fid &&
              getEventDefinition(b, 'bpmn:CompensateEventDefinition') != null;
        });
        final isSub = f.instanceOf('bpmn:SubProcess') &&
            f.get('triggeredByEvent') != true &&
            f.get('isForCompensation') != true;
        if (f.instanceOf('bpmn:CallActivity') || isSub || hasCompBoundary) {
          out.add(f);
        }
      }
    }

    final parent = bo.moddleParent;
    collectFromScope(parent);
    if (parent != null &&
        parent.instanceOf('bpmn:SubProcess') &&
        parent.get('triggeredByEvent') == true) {
      collectFromScope(parent.moddleParent);
    }
    return out;
  }
}

/// Surfaces unknown vendor extension attributes AND custom descriptor-backed
/// properties registered via `controller.registerModdlePackage(...)`.
class CustomExtensionPropertiesProvider extends BpmnPropertiesProvider {
  const CustomExtensionPropertiesProvider();

  static const Set<String> _builtInPrefixes = <String>{
    'bpmn',
    'bpmndi',
    'dc',
    'di',
    'bioc',
    'color',
    'camunda',
    'zeebe',
    'modeler',
    'xsi',
    'xmlns',
  };

  @override
  int get priority => 100;

  @override
  List<BpmnPropertyGroup> getGroups(
    BpmnModelerController controller,
    DiagramElement element,
  ) {
    final bo = getBusinessObject(element);
    if (bo == null) return const <BpmnPropertyGroup>[];

    final groups = <BpmnPropertyGroup>[];

    // 1. Custom ModdlePackageDescriptor-backed scalar attributes
    final descriptorGroups = <String, List<BpmnPropertyField>>{};
    for (final prop in bo.moddleDescriptor.properties) {
      final prefix = prop.ns.prefix;
      if (_builtInPrefixes.contains(prefix)) continue;
      if (prop.isMany || prop.isReference) continue;

      final propKey = prop.ns.name;
      final kind = switch (prop.type) {
        'Boolean' => BpmnPropertyFieldKind.checkbox,
        'Integer' || 'Real' => BpmnPropertyFieldKind.number,
        _ => BpmnPropertyFieldKind.text,
      };
      descriptorGroups.putIfAbsent(prefix, () => <BpmnPropertyField>[]).add(
            BpmnPropertyField(
              id: 'custom.$propKey',
              label: prop.name,
              kind: kind,
              value: kind == BpmnPropertyFieldKind.checkbox
                  ? (bo.get(propKey) == true)
                  : '${bo.get(propKey) ?? ''}',
              readOnly: controller.readOnly,
              onChanged: (next) {
                Object? coerced = next;
                if (kind == BpmnPropertyFieldKind.number) {
                  final raw = '${next ?? ''}'.trim();
                  coerced = raw.isEmpty
                      ? null
                      : (prop.type == 'Integer'
                          ? int.tryParse(raw)
                          : double.tryParse(raw));
                } else if (kind == BpmnPropertyFieldKind.text) {
                  final raw = (next as String? ?? '').trim();
                  coerced = raw.isEmpty ? null : raw;
                }
                controller.updateProperties(
                  element,
                  <String, Object?>{propKey: coerced},
                );
              },
            ),
          );
    }

    for (final entry in descriptorGroups.entries) {
      groups.add(
        BpmnPropertyGroup(
          id: 'custom.pkg.${entry.key}',
          label: 'Extension (${entry.key})',
          fields: entry.value,
        ),
      );
    }

    // 2. Unknown extension attributes preserved verbatim
    final customEntries = bo.extensionAttrs.entries
        .where((e) => !e.key.startsWith('xmlns') && e.key != 'xsi:type')
        .toList();
    if (customEntries.isNotEmpty) {
      final previousKeys = <String>{for (final e in customEntries) e.key};
      groups.add(
        BpmnPropertyGroup(
          id: 'extensionAttrs',
          label: 'Extension Attributes',
          initiallyExpanded: false,
          fields: <BpmnPropertyField>[
            BpmnPropertyField(
              id: 'extensionAttrs.map',
              label: 'Preserved Attributes',
              kind: BpmnPropertyFieldKind.keyValueList,
              readOnly: controller.readOnly,
              value: <String, String>{
                for (final e in customEntries) e.key: '${e.value ?? ''}',
              },
              onChanged: (next) {
                if (next is! Map<String, String>) return;
                final patch = <String, Object?>{
                  for (final e in next.entries) e.key: e.value,
                };
                for (final oldKey in previousKeys) {
                  if (!next.containsKey(oldKey)) {
                    patch[oldKey] = null;
                  }
                }
                controller.updateProperties(element, patch);
              },
            ),
          ],
        ),
      );
    }

    return groups;
  }
}
