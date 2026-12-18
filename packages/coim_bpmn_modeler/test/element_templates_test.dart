import 'dart:convert';

import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:test/test.dart';

final class _CustomSampleProvider extends ElementTemplateProvider {
  const _CustomSampleProvider();

  @override
  List<ElementTemplate> getTemplates() {
    return ElementTemplateLoader.parseJson(
      jsonEncode(<String, Object?>{
        'id': 'com.example.customProvider',
        'name': 'Custom Provider Task',
        'version': 1,
        'appliesTo': <String>['bpmn:ServiceTask'],
        'properties': <Map<String, Object?>>[
          <String, Object?>{
            'id': 'topic',
            'label': 'Topic',
            'type': 'String',
            'value': 'custom-topic',
            'binding': <String, Object?>{
              'type': 'zeebe:taskDefinition',
              'property': 'type',
            },
          },
        ],
      }),
    ).templates;
  }
}

void main() {
  group('ElementTemplateLoader & Schema Validation', () {
    test('parses single JSON object and array with dialect detection', () {
      final zeebeSingle = jsonEncode(<String, Object?>{
        r'$schema': 'https://unpkg.com/@camunda/zeebe-element-templates-json-schema/resources/schema.json',
        'id': 'tpl.zeebe.rest',
        'name': 'REST Connector',
        'version': 2,
        'appliesTo': <String>['bpmn:Task'],
        'elementType': <String, Object?>{'value': 'bpmn:ServiceTask'},
        'icon': <String, Object?>{'contents': 'data:image/svg+xml;utf8,<svg/>'},
        'category': <String, Object?>{'id': 'connectors', 'name': 'Connectors'},
        'properties': <Map<String, Object?>>[
          <String, Object?>{
            'id': 'method',
            'label': 'Method',
            'type': 'Dropdown',
            'value': 'GET',
            'choices': <Map<String, Object?>>[
              <String, Object?>{'name': 'GET', 'value': 'GET'},
              <String, Object?>{'name': 'POST', 'value': 'POST'},
            ],
            'binding': <String, Object?>{
              'type': 'zeebe:input',
              'name': 'method',
            },
          },
        ],
      });

      final singleRes = ElementTemplateLoader.parseJson(zeebeSingle);
      expect(singleRes.hasErrors, isFalse);
      expect(singleRes.templates, hasLength(1));
      final t = singleRes.templates.single;
      expect(t.dialect, ElementTemplateDialect.zeebe);
      expect(t.version, 2);
      expect(t.elementType?.value, 'bpmn:ServiceTask');
      expect(t.category?.name, 'Connectors');

      final c7Array = jsonEncode(<Map<String, Object?>>[
        <String, Object?>{
          r'$schema': 'https://unpkg.com/@camunda/element-templates-json-schema/resources/schema.json',
          'id': 'tpl.c7.mail',
          'name': 'Mail Task',
          'appliesTo': <String>['bpmn:ServiceTask'],
          'properties': <Map<String, Object?>>[
            <String, Object?>{
              'id': 'topic',
              'type': 'Hidden',
              'value': 'send-mail',
              'binding': <String, Object?>{
                'type': 'property',
                'name': 'camunda:topic',
              },
            },
          ],
        },
        <String, Object?>{
          'id': 'tpl.zeebe.inferred',
          'name': 'Zeebe Inferred',
          'appliesTo': <String>['bpmn:UserTask'],
          'properties': <Map<String, Object?>>[
            <String, Object?>{
              'id': 'assignee',
              'type': 'String',
              'feel': 'optional',
              'binding': <String, Object?>{
                'type': 'zeebe:assignmentDefinition',
                'property': 'assignee',
              },
            },
          ],
        },
      ]);

      final arrRes = ElementTemplateLoader.parseJson(c7Array);
      expect(arrRes.hasErrors, isFalse);
      expect(arrRes.templates[0].dialect, ElementTemplateDialect.camunda7);
      expect(arrRes.templates[1].dialect, ElementTemplateDialect.zeebe);
    });

    test(
      'rejects invalid templates and emits structured errors and warnings',
      () {
        final invalidJson = ElementTemplateLoader.parseJson('{broken');
        expect(invalidJson.hasErrors, isTrue);
        expect(invalidJson.templates, isEmpty);

        final mixedAndBroken = jsonEncode(<Map<String, Object?>>[
          <String, Object?>{
            'id': '',
            'name': '',
            'version': 'bad-int',
            'appliesTo': <String>[],
            'elementType': <String, Object?>{'value': 'TaskWithoutPrefix'},
            'groups': <Map<String, Object?>>[
              <String, Object?>{'id': 'g1', 'label': 'Group 1'},
            ],
            'properties': <Map<String, Object?>>[
              <String, Object?>{
                'id': 'dd',
                'type': 'Dropdown',
                'group': 'missingGroup',
                'choices': <Object?>[],
                'condition': <String, Object?>{
                  'property': 'nonExistent',
                  'equals': 'x',
                },
                'constraints': <String, Object?>{'pattern': r'[unclosed('},
                'binding': <String, Object?>{
                  'type': 'camunda:property',
                  'name': 'a',
                },
              },
              <String, Object?>{
                'id': 'z',
                'type': 'String',
                'binding': <String, Object?>{
                  'type': 'zeebe:taskDefinition:type',
                },
              },
            ],
          },
        ]);

        final res = ElementTemplateLoader.parseJson(mixedAndBroken);
        expect(res.hasErrors, isTrue);
        expect(res.templates, isEmpty);
        final messages = res.issues.map((i) => i.message).join('\n');
        expect(messages, contains('"id"'));
        expect(messages, contains('"name"'));
        expect(messages, contains('integer'));
        expect(messages, contains('"appliesTo"'));
        expect(messages, contains('qualified BPMN type'));
        expect(messages, contains('"choices"'));
        expect(messages, contains('pattern RegExp'));
        expect(messages, contains('cannot mix camunda:* and zeebe:*'));
        expect(res.issues.where((i) => i.severity == 'warning'), isNotEmpty);
      },
    );
  });

  group('ElementTemplateRegistry, Versioning & Providers', () {
    test('tracks versions, upgrades, appliesTo inheritance, deprecation, and custom providers', () {
      final modeler = HeadlessBpmnModeler()..createDiagram();
      final registry = modeler.elementTemplates;

      registry.registerJson(
        jsonEncode(<Map<String, Object?>>[
          <String, Object?>{
            'id': 'com.acme.worker',
            'name': 'Acme Worker',
            'version': 1,
            'appliesTo': <String>['bpmn:Task'],
            'category': <String, Object?>{'id': 'acme', 'name': 'Acme'},
            'properties': <Map<String, Object?>>[
              <String, Object?>{
                'id': 'type',
                'type': 'String',
                'value': 'acme-v1',
                'binding': <String, Object?>{
                  'type': 'zeebe:taskDefinition:type',
                },
              },
            ],
          },
          <String, Object?>{
            'id': 'com.acme.worker',
            'name': 'Acme Worker',
            'version': 2,
            'appliesTo': <String>['bpmn:Task'],
            'category': <String, Object?>{'id': 'acme', 'name': 'Acme'},
            'properties': <Map<String, Object?>>[
              <String, Object?>{
                'id': 'type',
                'type': 'String',
                'value': 'acme-v2',
                'binding': <String, Object?>{
                  'type': 'zeebe:taskDefinition:type',
                },
              },
            ],
          },
          <String, Object?>{
            'id': 'com.acme.old',
            'name': 'Old Deprecated Worker',
            'version': 1,
            'deprecated': <String, Object?>{
              'message': 'Use Acme Worker instead',
            },
            'appliesTo': <String>['bpmn:Task'],
            'properties': <Map<String, Object?>>[
              <String, Object?>{
                'id': 'type',
                'type': 'Hidden',
                'value': 'old',
                'binding': <String, Object?>{
                  'type': 'zeebe:taskDefinition:type',
                },
              },
            ],
          },
        ]),
      );

      registry.registerProvider(const _CustomSampleProvider());

      expect(
        registry.getVersions('com.acme.worker').map((e) => e.version),
        <int?>[2, 1],
      );
      expect(registry.getLatest('com.acme.worker')?.version, 2);
      expect(registry.getById('com.acme.worker', version: 1)?.version, 1);

      final task = modeler.modeling.createTask(
        type: 'bpmn:ServiceTask',
        position: const DiagramPoint(320, 120),
      );

      final applicableDefault = registry.findApplicable(task);
      expect(
        applicableDefault.map((t) => t.id),
        containsAll(<String>['com.acme.worker', 'com.example.customProvider']),
      );
      expect(
        applicableDefault.map((t) => t.id),
        isNot(contains('com.acme.old')),
      );

      final applicableWithDeprecated = registry.findApplicable(
        task,
        includeDeprecated: true,
      );
      expect(
        applicableWithDeprecated.map((t) => t.id),
        contains('com.acme.old'),
      );

      // Apply v1 and verify upgrade availability.
      final v1 = registry.getById('com.acme.worker', version: 1)!;
      modeler.templateApplicator.applyTemplate(task, v1);
      expect(registry.resolveForElement(task)?.version, 1);
      expect(registry.getUpgradeFor(task)?.version, 2);
    });
  });

  group('Camunda 7 Bindings & XML Round-Trip', () {
    test('applies, morphs, persists all C7 bindings through XML round-trip, and undoes cleanly', () {
      final modeler = HeadlessBpmnModeler(profile: BpmnModdleProfile.camunda7)
        ..createDiagram();
      final res = modeler.elementTemplates.registerJson(
        jsonEncode(<String, Object?>{
          r'$schema': 'https://unpkg.com/@camunda/element-templates-json-schema/resources/schema.json',
          'id': 'com.c7.full',
          'name': 'Full C7 Connector',
          'version': 3,
          'appliesTo': <String>['bpmn:Task'],
          'elementType': <String, Object?>{'value': 'bpmn:ServiceTask'},
          'properties': <Map<String, Object?>>[
            <String, Object?>{
              'id': 'implType',
              'type': 'Hidden',
              'value': 'external',
              'binding': <String, Object?>{
                'type': 'property',
                'name': 'camunda:type',
              },
            },
            <String, Object?>{
              'id': 'topic',
              'label': 'Topic',
              'type': 'String',
              'value': 'c7-topic',
              'binding': <String, Object?>{
                'type': 'property',
                'name': 'camunda:topic',
              },
            },
            <String, Object?>{
              'id': 'optionalEmpty',
              'label': 'Optional',
              'type': 'String',
              'optional': true,
              'value': '',
              'binding': <String, Object?>{
                'type': 'camunda:property',
                'name': 'optionalProp',
              },
            },
            <String, Object?>{
              'id': 'extProp',
              'label': 'Extension Property',
              'type': 'String',
              'value': 'alpha',
              'binding': <String, Object?>{
                'type': 'camunda:property',
                'name': 'env',
              },
            },
            <String, Object?>{
              'id': 'inPlain',
              'label': 'Plain Input',
              'type': 'String',
              'value': 'hello',
              'binding': <String, Object?>{
                'type': 'camunda:inputParameter',
                'name': 'payload',
              },
            },
            <String, Object?>{
              'id': 'inScript',
              'label': 'Script Input',
              'type': 'Text',
              'value': 'execution.getVariable("x")',
              'binding': <String, Object?>{
                'type': 'camunda:inputParameter',
                'name': 'computed',
                'scriptFormat': 'javascript',
              },
            },
            <String, Object?>{
              'id': 'outBySource',
              'label': 'Out Var Name',
              'type': 'String',
              'value': 'statusVar',
              'binding': <String, Object?>{
                'type': 'camunda:outputParameter',
                'source': r'${responseStatus}',
              },
            },
            <String, Object?>{
              'id': 'outByName',
              'label': 'Out Script Value',
              'type': 'String',
              'value': 'response.body',
              'binding': <String, Object?>{
                'type': 'camunda:outputParameter',
                'name': 'parsedBody',
                'scriptFormat': 'javascript',
              },
            },
            <String, Object?>{
              'id': 'listenerClass',
              'label': 'Start Listener',
              'type': 'String',
              'value': 'com.acme.StartListener',
              'binding': <String, Object?>{
                'type': 'camunda:executionListener',
                'event': 'start',
                'implementationType': 'class',
              },
            },
            <String, Object?>{
              'id': 'listenerScript',
              'label': 'End Listener',
              'type': 'Text',
              'value': 'print("done")',
              'binding': <String, Object?>{
                'type': 'camunda:executionListener',
                'event': 'end',
                'implementationType': 'script',
                'scriptFormat': 'javascript',
              },
            },
            <String, Object?>{
              'id': 'fieldStr',
              'label': 'Field String',
              'type': 'String',
              'value': 'val1',
              'binding': <String, Object?>{
                'type': 'camunda:field',
                'name': 'f1',
              },
            },
            <String, Object?>{
              'id': 'fieldExpr',
              'label': 'Field Expr',
              'type': 'String',
              'value': r'${exprVal}',
              'binding': <String, Object?>{
                'type': 'camunda:field',
                'name': 'f2',
                'expression': 'true',
              },
            },
            <String, Object?>{
              'id': 'errExpr',
              'label': 'Error Expression',
              'type': 'String',
              'value': r'${status == 500}',
              'binding': <String, Object?>{
                'type': 'camunda:errorEventDefinition',
                'errorRef': 'Error_Http500',
              },
            },
          ],
        }),
      );
      expect(res.hasErrors, isFalse);

      final tpl = res.templates.single;
      final task = modeler.modeling.createTask(
        name: 'Plain Task',
        position: const DiagramPoint(300, 120),
      );
      final originalId = task.id;

      final applied = modeler.templateApplicator.applyTemplate(task, tpl);
      final appliedId = applied.id;
      expect(getBusinessObject(applied)?.moddleType, 'bpmn:ServiceTask');
      expect(getBusinessObject(applied)?.get('name'), 'Plain Task');

      // Single-step undo morphs cleanly back to bpmn:Task.
      modeler.undo();
      final revertedShape =
          modeler.elementRegistry.get(originalId)! as DiagramShape;
      expect(getBusinessObject(revertedShape)?.moddleType, 'bpmn:Task');
      expect(
        ElementTemplateRegistry.readAppliedTemplateId(revertedShape),
        isNull,
      );

      // Redo restores applied template + ServiceTask.
      modeler.redo();
      final reapplied = modeler.elementRegistry.get(appliedId)! as DiagramShape;
      expect(getBusinessObject(reapplied)?.moddleType, 'bpmn:ServiceTask');

      // Save XML and round-trip into a fresh modeler.
      final xml = modeler.saveXmlSync(format: true).xml;
      expect(xml, contains('camunda:modelerTemplate="com.c7.full"'));
      expect(xml, contains('camunda:modelerTemplateVersion="3"'));
      expect(xml, isNot(contains('optionalProp')));

      final reloaded = HeadlessBpmnModeler(profile: BpmnModdleProfile.camunda7);
      reloaded.elementTemplates.register(tpl);
      reloaded.importXmlSync(xml);
      final reloadedEl = reloaded.elementRegistry.get(appliedId)!;

      final values = reloaded.templateApplicator.readAllValues(reloadedEl, tpl);
      expect(values['implType'], 'external');
      expect(values['topic'], 'c7-topic');
      expect(values['extProp'], 'alpha');
      expect(values['inPlain'], 'hello');
      expect(values['inScript'], 'execution.getVariable("x")');
      expect(values['outBySource'], 'statusVar');
      expect(values['outByName'], 'response.body');
      expect(values['listenerClass'], 'com.acme.StartListener');
      expect(values['listenerScript'], 'print("done")');
      expect(values['fieldStr'], 'val1');
      expect(values['fieldExpr'], r'${exprVal}');
      expect(values['errExpr'], r'${status == 500}');

      // CallActivity camunda:in / camunda:in:businessKey / camunda:out bindings.
      final callTplRes = modeler.elementTemplates.registerJson(
        jsonEncode(<String, Object?>{
          'id': 'com.c7.call',
          'name': 'Call Sub',
          'version': 1,
          'appliesTo': <String>['bpmn:CallActivity'],
          'properties': <Map<String, Object?>>[
            <String, Object?>{
              'id': 'bk',
              'type': 'String',
              'value': r'${execution.businessKey}',
              'binding': <String, Object?>{'type': 'camunda:in:businessKey'},
            },
            <String, Object?>{
              'id': 'inVar',
              'type': 'String',
              'value': 'orderId',
              'binding': <String, Object?>{
                'type': 'camunda:in',
                'target': 'childOrderId',
              },
            },
            <String, Object?>{
              'id': 'inExpr',
              'type': 'String',
              'value': r'${a + b}',
              'binding': <String, Object?>{
                'type': 'camunda:in',
                'target': 'sum',
                'expression': 'true',
              },
            },
            <String, Object?>{
              'id': 'outVar',
              'type': 'String',
              'value': 'parentResult',
              'binding': <String, Object?>{
                'type': 'camunda:out',
                'source': 'childResult',
              },
            },
          ],
        }),
      );
      final callAct = modeler.modeling.createShape(
        modeler.elementFactory.createBpmnShape(type: 'bpmn:CallActivity'),
        const DiagramPoint(480, 120),
        modeler.canvas.rootElement,
      );
      modeler.templateApplicator.applyTemplate(
        callAct,
        callTplRes.templates.single,
      );
      final callXml = modeler.saveXmlSync(format: true).xml;
      final callReload = HeadlessBpmnModeler(
        profile: BpmnModdleProfile.camunda7,
      )..importXmlSync(callXml);
      final callEl = callReload.elementRegistry.get(callAct.id)!;
      final callVals = callReload.templateApplicator.readAllValues(
        callEl,
        callTplRes.templates.single,
      );
      expect(callVals['bk'], r'${execution.businessKey}');
      expect(callVals['inVar'], 'orderId');
      expect(callVals['inExpr'], r'${a + b}');
      expect(callVals['outVar'], 'parentResult');
    });
  });

  group('Zeebe Bindings & XML Round-Trip', () {
    test('persists all Zeebe bindings and icon across XML round-trip', () {
      // Also prove auto-registration of Zeebe descriptors from standard profile!
      final modeler = HeadlessBpmnModeler(profile: BpmnModdleProfile.standard)
        ..createDiagram();

      final tplsRes = modeler.elementTemplates.registerJson(
        jsonEncode(<Map<String, Object?>>[
          <String, Object?>{
            r'$schema': 'https://unpkg.com/@camunda/zeebe-element-templates-json-schema/resources/schema.json',
            'id': 'io.zeebe.service',
            'name': 'Zeebe REST Service',
            'version': 5,
            'appliesTo': <String>['bpmn:ServiceTask'],
            'icon': <String, Object?>{
              'contents': 'data:image/svg+xml;utf8,<svg/>',
            },
            'properties': <Map<String, Object?>>[
              <String, Object?>{
                'id': 'jobType',
                'type': 'Hidden',
                'value': 'io.camunda:http-json:1',
                'binding': <String, Object?>{
                  'type': 'zeebe:taskDefinition:type',
                },
              },
              <String, Object?>{
                'id': 'retries',
                'type': 'String',
                'value': '4',
                'binding': <String, Object?>{
                  'type': 'zeebe:taskDefinition',
                  'property': 'retries',
                },
              },
              <String, Object?>{
                'id': 'url',
                'type': 'String',
                'value': 'https://api.example.com',
                'binding': <String, Object?>{
                  'type': 'zeebe:input',
                  'name': 'url',
                },
              },
              <String, Object?>{
                'id': 'res',
                'type': 'String',
                'value': 'httpResponse',
                'binding': <String, Object?>{
                  'type': 'zeebe:output',
                  'source': '= body',
                },
              },
              <String, Object?>{
                'id': 'methodHeader',
                'type': 'Hidden',
                'value': 'POST',
                'binding': <String, Object?>{
                  'type': 'zeebe:taskHeader',
                  'key': 'method',
                },
              },
              <String, Object?>{
                'id': 'zprop',
                'type': 'String',
                'value': '10s',
                'binding': <String, Object?>{
                  'type': 'zeebe:property',
                  'name': 'connectionTimeout',
                },
              },
            ],
          },
          <String, Object?>{
            'id': 'io.zeebe.usertask',
            'name': 'Zeebe Approval',
            'version': 1,
            'appliesTo': <String>['bpmn:UserTask'],
            'properties': <Map<String, Object?>>[
              <String, Object?>{
                'id': 'utMarker',
                'type': 'Hidden',
                'value': 'true',
                'binding': <String, Object?>{'type': 'zeebe:userTask'},
              },
              <String, Object?>{
                'id': 'assignee',
                'type': 'String',
                'value': '= initiator',
                'binding': <String, Object?>{
                  'type': 'zeebe:assignmentDefinition',
                  'property': 'assignee',
                },
              },
              <String, Object?>{
                'id': 'dueDate',
                'type': 'String',
                'value': '= now() + duration("P2D")',
                'binding': <String, Object?>{
                  'type': 'zeebe:taskSchedule',
                  'property': 'dueDate',
                },
              },
              <String, Object?>{
                'id': 'prio',
                'type': 'String',
                'value': '80',
                'binding': <String, Object?>{
                  'type': 'zeebe:priorityDefinition',
                  'property': 'priority',
                },
              },
              <String, Object?>{
                'id': 'formId',
                'type': 'String',
                'value': 'approval_form',
                'binding': <String, Object?>{
                  'type': 'zeebe:formDefinition',
                  'property': 'formId',
                },
              },
            ],
          },
          <String, Object?>{
            'id': 'io.zeebe.msgCatch',
            'name': 'Zeebe Message Catch',
            'version': 1,
            'appliesTo': <String>['bpmn:IntermediateCatchEvent'],
            'properties': <Map<String, Object?>>[
              <String, Object?>{
                'id': 'msgName',
                'type': 'String',
                'value': 'PaymentReceived',
                'binding': <String, Object?>{
                  'type': 'bpmn:Message#property',
                  'property': 'name',
                },
              },
              <String, Object?>{
                'id': 'corrKey',
                'type': 'String',
                'value': '= order.id',
                'binding': <String, Object?>{
                  'type': 'bpmn:Message#zeebe:subscription#property',
                  'property': 'correlationKey',
                },
              },
            ],
          },
        ]),
      );
      expect(tplsRes.hasErrors, isFalse);

      final svc = modeler.modeling.createTask(
        type: 'bpmn:ServiceTask',
        position: const DiagramPoint(300, 120),
      );
      final ut = modeler.modeling.createTask(
        type: 'bpmn:UserTask',
        position: const DiagramPoint(460, 120),
      );
      final msgEv = modeler.modeling.createEvent(
        type: 'bpmn:IntermediateCatchEvent',
        eventDefinitionType: 'bpmn:MessageEventDefinition',
        position: const DiagramPoint(600, 120),
      );

      modeler.templateApplicator.applyTemplate(svc, tplsRes.templates[0]);
      modeler.templateApplicator.applyTemplate(ut, tplsRes.templates[1]);
      modeler.templateApplicator.applyTemplate(msgEv, tplsRes.templates[2]);

      final xml = modeler.saveXmlSync(format: true).xml;
      expect(xml, contains('zeebe:modelerTemplate="io.zeebe.service"'));
      expect(xml, contains('zeebe:modelerTemplateVersion="5"'));
      expect(xml, contains('zeebe:modelerTemplateIcon='));
      expect(xml, contains('<zeebe:properties>'));
      expect(xml, contains('connectionTimeout'));
      expect(xml, contains('<zeebe:userTask'));
      expect(xml, contains('correlationKey="= order.id"'));

      final reloaded = HeadlessBpmnModeler(profile: BpmnModdleProfile.zeebe)
        ..importXmlSync(xml);

      final sVals = reloaded.templateApplicator.readAllValues(
        reloaded.elementRegistry.get(svc.id),
        tplsRes.templates[0],
      );
      expect(sVals['jobType'], 'io.camunda:http-json:1');
      expect(sVals['retries'], '4');
      expect(sVals['url'], 'https://api.example.com');
      expect(sVals['res'], 'httpResponse');
      expect(sVals['methodHeader'], 'POST');
      expect(sVals['zprop'], '10s');

      final uVals = reloaded.templateApplicator.readAllValues(
        reloaded.elementRegistry.get(ut.id),
        tplsRes.templates[1],
      );
      expect(uVals['utMarker'], isTrue);
      expect(uVals['assignee'], '= initiator');
      expect(uVals['dueDate'], '= now() + duration("P2D")');
      expect(uVals['prio'], '80');
      expect(uVals['formId'], 'approval_form');

      final mVals = reloaded.templateApplicator.readAllValues(
        reloaded.elementRegistry.get(msgEv.id),
        tplsRes.templates[2],
      );
      expect(mVals['msgName'], 'PaymentReceived');
      expect(mVals['corrKey'], '= order.id');
    });
  });

  group('Conditions, Constraints, Upgrade, Unlink & Remove', () {
    test('evaluates compound conditions, clears inactive bindings, upgrades v1->v2, unlinks, and removes', () {
      final modeler = HeadlessBpmnModeler(profile: BpmnModdleProfile.zeebe)
        ..createDiagram();

      final res = modeler.elementTemplates.registerJson(
        jsonEncode(<Map<String, Object?>>[
          <String, Object?>{
            'id': 'com.cond.test',
            'name': 'Conditional Template',
            'version': 1,
            'appliesTo': <String>['bpmn:ServiceTask'],
            'properties': <Map<String, Object?>>[
              <String, Object?>{
                'id': 'authType',
                'label': 'Auth Type',
                'type': 'Dropdown',
                'value': 'none',
                'choices': <Map<String, Object?>>[
                  <String, Object?>{'name': 'None', 'value': 'none'},
                  <String, Object?>{'name': 'Bearer', 'value': 'bearer'},
                  <String, Object?>{'name': 'Basic', 'value': 'basic'},
                ],
                'binding': <String, Object?>{
                  'type': 'zeebe:input',
                  'name': 'auth.type',
                },
              },
              <String, Object?>{
                'id': 'token',
                'label': 'Token',
                'type': 'String',
                'value': 'default-tok',
                'constraints': <String, Object?>{
                  'notEmpty': true,
                  'minLength': 4,
                  'maxLength': 40,
                  'pattern': <String, Object?>{
                    'value': r'^[A-Za-z0-9\-]+$',
                    'message': 'Alphanumeric and dashes only.',
                  },
                },
                'condition': <String, Object?>{
                  'property': 'authType',
                  'equals': 'bearer',
                },
                'binding': <String, Object?>{
                  'type': 'zeebe:input',
                  'name': 'auth.token',
                },
              },
              <String, Object?>{
                'id': 'auditFlag',
                'label': 'Audit',
                'type': 'String',
                'value': 'enabled',
                'condition': <String, Object?>{
                  'allMatch': <Map<String, Object?>>[
                    <String, Object?>{
                      'property': 'authType',
                      'oneOf': <String>['bearer', 'basic'],
                    },
                    <String, Object?>{'property': 'token', 'isActive': true},
                  ],
                },
                'binding': <String, Object?>{
                  'type': 'zeebe:property',
                  'name': 'audit',
                },
              },
            ],
          },
          <String, Object?>{
            'id': 'com.cond.test',
            'name': 'Conditional Template',
            'version': 2,
            'appliesTo': <String>['bpmn:ServiceTask'],
            'properties': <Map<String, Object?>>[
              <String, Object?>{
                'id': 'authType',
                'label': 'Auth Type',
                'type': 'Dropdown',
                'value': 'none',
                'choices': <Map<String, Object?>>[
                  <String, Object?>{'name': 'None', 'value': 'none'},
                  <String, Object?>{'name': 'Bearer', 'value': 'bearer'},
                  <String, Object?>{'name': 'Basic', 'value': 'basic'},
                ],
                'binding': <String, Object?>{
                  'type': 'zeebe:input',
                  'name': 'auth.type',
                },
              },
              <String, Object?>{
                'id': 'token',
                'label': 'Token',
                'type': 'String',
                'value': 'default-tok',
                'condition': <String, Object?>{
                  'property': 'authType',
                  'equals': 'bearer',
                },
                'binding': <String, Object?>{
                  'type': 'zeebe:input',
                  'name': 'auth.token',
                },
              },
              <String, Object?>{
                'id': 'newHiddenV2',
                'type': 'Hidden',
                'value': 'v2-job',
                'binding': <String, Object?>{
                  'type': 'zeebe:taskDefinition:type',
                },
              },
            ],
          },
        ]),
      );
      expect(res.hasErrors, isFalse);

      final v1 = modeler.elementTemplates.getById('com.cond.test', version: 1)!;
      final v2 = modeler.elementTemplates.getById('com.cond.test', version: 2)!;

      final task = modeler.modeling.createTask(
        type: 'bpmn:ServiceTask',
        name: 'Secure Call',
        position: const DiagramPoint(300, 120),
      );
      modeler.templateApplicator.applyTemplate(task, v1);

      // Initially authType == 'none' => token & auditFlag not written.
      final tokProp = v1.properties[1];
      final auditProp = v1.properties[2];
      expect(
        modeler.templateApplicator.readPropertyValue(task, tokProp),
        isNull,
      );
      expect(
        modeler.templateApplicator.readPropertyValue(task, auditProp),
        isNull,
      );

      // Switch authType -> 'bearer' => token default & auditFlag initialized!
      modeler.templateApplicator.updateProperty(
        task,
        v1,
        v1.properties[0],
        'bearer',
      );
      expect(
        modeler.templateApplicator.readPropertyValue(task, tokProp),
        'default-tok',
      );
      expect(
        modeler.templateApplicator.readPropertyValue(task, auditProp),
        'enabled',
      );

      // Validate constraints (valid vs invalid values).
      modeler.templateApplicator.updateProperty(task, v1, tokProp, 'bad!');
      var errs = modeler.templateApplicator.validateElement(task, v1);
      expect(errs['token'], 'Alphanumeric and dashes only.');

      modeler.templateApplicator.updateProperty(
        task,
        v1,
        tokProp,
        'my-custom-token',
      );
      errs = modeler.templateApplicator.validateElement(task, v1);
      expect(errs, isEmpty);

      // Switching back to 'none' clears token & auditFlag cleanly, and undo restores!
      modeler.templateApplicator.updateProperty(
        task,
        v1,
        v1.properties[0],
        'none',
      );
      expect(
        modeler.templateApplicator.readPropertyValue(task, tokProp),
        isNull,
      );
      expect(
        modeler.templateApplicator.readPropertyValue(task, auditProp),
        isNull,
      );
      modeler.undo();
      expect(
        modeler.templateApplicator.readPropertyValue(task, tokProp),
        'my-custom-token',
      );

      // Upgrade v1 -> v2 preserves user values and applies new hidden v2 defaults.
      modeler.templateApplicator.upgradeTemplate(task, v2);
      expect(ElementTemplateRegistry.readAppliedTemplateVersion(task), 2);
      expect(
        modeler.templateApplicator.readPropertyValue(task, v2.properties[1]),
        'my-custom-token',
      );
      expect(
        modeler.templateApplicator.readPropertyValue(task, v2.properties[2]),
        'v2-job',
      );

      // Single undo reverts upgrade cleanly.
      modeler.undo();
      expect(ElementTemplateRegistry.readAppliedTemplateVersion(task), 1);

      // Re-upgrade, then Unlink preserves values while removing template link.
      modeler.redo();
      modeler.templateApplicator.unlinkTemplate(task);
      expect(ElementTemplateRegistry.readAppliedTemplateId(task), isNull);
      expect(
        modeler.templateApplicator.readPropertyValue(task, v2.properties[1]),
        'my-custom-token',
      );
      modeler.undo();
      expect(
        ElementTemplateRegistry.readAppliedTemplateId(task),
        'com.cond.test',
      );

      // Remove clears template bindings while preserving core name/id!
      modeler.templateApplicator.removeTemplate(task);
      expect(ElementTemplateRegistry.readAppliedTemplateId(task), isNull);
      expect(
        modeler.templateApplicator.readPropertyValue(task, v2.properties[1]),
        isNull,
      );
      expect(getBusinessObject(task)?.get('name'), 'Secure Call');
      modeler.undo();
      expect(
        ElementTemplateRegistry.readAppliedTemplateId(task),
        'com.cond.test',
      );
      expect(
        modeler.templateApplicator.readPropertyValue(task, v2.properties[1]),
        'my-custom-token',
      );
    });
  });
}
