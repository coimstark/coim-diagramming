import 'dart:convert';

import 'package:coim_diagram_flutter/bpmn_editor.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final class _PublicCustomTemplateProvider extends ElementTemplateProvider {
  const _PublicCustomTemplateProvider();

  @override
  List<ElementTemplate> getTemplates() {
    return ElementTemplateLoader.parseJson(
      jsonEncode(<String, Object?>{
        'id': 'com.thirdparty.notifier',
        'name': 'Third-Party Notifier',
        'version': 1,
        'appliesTo': <String>['bpmn:ServiceTask'],
        'properties': <Map<String, Object?>>[
          <String, Object?>{
            'id': 'channel',
            'label': 'Notification Channel',
            'type': 'String',
            'value': '#alerts',
            'binding': <String, Object?>{
              'type': 'zeebe:input',
              'name': 'channel',
            },
          },
        ],
      }),
    ).templates;
  }
}

final class _PublicCollectionPropsProvider extends BpmnPropertiesProvider {
  const _PublicCollectionPropsProvider();

  @override
  int get priority => 50;

  @override
  List<BpmnPropertyGroup> getGroups(
    CoimBpmnController controller,
    DiagramElement element,
  ) {
    final bo = getBusinessObject(element);
    if (bo == null || !bo.instanceOf('bpmn:Task')) {
      return const <BpmnPropertyGroup>[];
    }
    final tagsRaw = bo.extensionAttrs['custom:tags'] as String? ?? '';
    final tags = tagsRaw.isEmpty ? <String>[] : tagsRaw.split(',');

    return <BpmnPropertyGroup>[
      BpmnPropertyGroup(
        id: 'thirdparty.tags',
        label: 'Custom Tags',
        fields: <BpmnPropertyField>[
          BpmnPropertyField(
            id: 'thirdparty.tags.collection',
            label: 'Tags',
            kind: BpmnPropertyFieldKind.collection,
            addItemLabel: 'Add Tag',
            onAddItem: () {
              final next = <String>[...tags, 'tag_${tags.length + 1}'];
              controller.updateProperties(element, <String, Object?>{
                'custom:tags': next.join(','),
              });
            },
            collectionItems: <BpmnPropertyCollectionItem>[
              for (var i = 0; i < tags.length; i++)
                BpmnPropertyCollectionItem(
                  id: 'tag_$i',
                  title: tags[i],
                  onDelete: () {
                    final next = List<String>.of(tags)..removeAt(i);
                    controller.updateProperties(element, <String, Object?>{
                      'custom:tags': next.isEmpty ? null : next.join(','),
                    });
                  },
                  fields: <BpmnPropertyField>[
                    BpmnPropertyField(
                      id: 'tag_$i.val',
                      label: 'Tag Value',
                      kind: BpmnPropertyFieldKind.text,
                      value: tags[i],
                      onChanged: (nextVal) {
                        final next = List<String>.of(tags);
                        next[i] = '${nextVal ?? ''}'.trim();
                        controller.updateProperties(element, <String, Object?>{
                          'custom:tags': next.join(','),
                        });
                      },
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    ];
  }
}

void main() {
  test('Camunda 7 provider handles Process, Implementation, Forms, Listeners, CallActivity, IO, Async, and XML round-trip', () {
    final ctrl = CoimBpmnController(profile: BpmnModdleProfile.camunda7)
      ..createDiagram();

    // 1. Process properties
    final procRoot = ctrl.modeler.canvas.rootElement!;
    final procGroups = ctrl.getPropertyGroups(procRoot);
    final camProc = procGroups.firstWhere((g) => g.id == 'camunda.process');
    camProc.fields
        .firstWhere((f) => f.id == 'camunda:versionTag')
        .onChanged('v1.4');
    camProc.fields
        .firstWhere((f) => f.id == 'camunda:historyTimeToLive')
        .onChanged('P30D');
    expect(getBusinessObject(procRoot)?.get('camunda:versionTag'), 'v1.4');
    expect(
      getBusinessObject(procRoot)?.get('camunda:historyTimeToLive'),
      'P30D',
    );

    // 2. ServiceTask implementation switching: class -> external -> connector
    final svc = ctrl.createShape(
      type: 'bpmn:ServiceTask',
      position: const Offset(300, 120),
      name: 'Process Order',
    );
    var svcGroups = ctrl.getPropertyGroups(svc);
    svcGroups
        .firstWhere((g) => g.id == 'camunda.implementation')
        .fields
        .firstWhere((f) => f.id == 'camunda.impl.type')
        .onChanged('external');
    svcGroups = ctrl.getPropertyGroups(svc);
    svcGroups
        .firstWhere((g) => g.id == 'camunda.implementation')
        .fields
        .firstWhere((f) => f.id == 'camunda:topic')
        .onChanged('orders-topic');
    expect(getBusinessObject(svc)?.get('camunda:topic'), 'orders-topic');

    // Switch to Connector + add Connector Input
    svcGroups
        .firstWhere((g) => g.id == 'camunda.implementation')
        .fields
        .firstWhere((f) => f.id == 'camunda.impl.type')
        .onChanged('connector');
    svcGroups = ctrl.getPropertyGroups(svc);
    final implFields = svcGroups
        .firstWhere((g) => g.id == 'camunda.implementation')
        .fields;
    implFields
        .firstWhere((f) => f.id == 'conn.connectorId')
        .onChanged('http-connector');
    implFields.firstWhere((f) => f.id == 'conn.io.inputs.list').onAddItem!();

    // Add Execution Listener + Field Injection + Async + Retry
    svcGroups = ctrl.getPropertyGroups(svc);
    svcGroups
        .firstWhere((g) => g.id == 'camunda.executionListeners')
        .fields
        .first
        .onAddItem!();
    final asyncGroup = svcGroups.firstWhere((g) => g.id == 'camunda.async');
    asyncGroup.fields
        .firstWhere((f) => f.id == 'camunda:asyncBefore')
        .onChanged(true);
    svcGroups = ctrl.getPropertyGroups(svc);
    svcGroups
        .firstWhere((g) => g.id == 'camunda.async')
        .fields
        .firstWhere((f) => f.id == 'camunda.job.retry')
        .onChanged('R3/PT5M');

    // Undo async retry restores cleanly in single step
    ctrl.undo();
    expect(
      ctrl
          .getPropertyGroups(svc)
          .firstWhere((g) => g.id == 'camunda.async')
          .fields
          .firstWhere((f) => f.id == 'camunda.job.retry')
          .value,
      '',
    );
    ctrl.redo();

    // 3. UserTask Generated Form (camunda:FormData -> FormField + Constraint + Value)
    final ut = ctrl.createShape(
      type: 'bpmn:UserTask',
      position: const Offset(480, 120),
      name: 'Approve',
    );
    var utGroups = ctrl.getPropertyGroups(ut);
    utGroups
        .firstWhere((g) => g.id == 'camunda.forms')
        .fields
        .firstWhere((f) => f.id == 'camunda.form.type')
        .onChanged('generated');
    utGroups = ctrl.getPropertyGroups(ut);
    utGroups
        .firstWhere((g) => g.id == 'camunda.forms')
        .fields
        .firstWhere((f) => f.id == 'camunda.formData.fields')
        .onAddItem!();
    utGroups = ctrl.getPropertyGroups(ut);
    final ffItem = utGroups
        .firstWhere((g) => g.id == 'camunda.forms')
        .fields
        .firstWhere((f) => f.id == 'camunda.formData.fields')
        .collectionItems
        .single;
    ffItem.fields.firstWhere((f) => f.id == 'ff_0.constraints').onAddItem!();

    // Task Listener & Extension Properties
    utGroups
        .firstWhere((g) => g.id == 'camunda.taskListeners')
        .fields
        .first
        .onAddItem!();
    utGroups
        .firstWhere((g) => g.id == 'camunda.extensionProperties')
        .fields
        .first
        .onAddItem!();

    // 4. CallActivity In/Out + PropagateAll
    final call = ctrl.createShape(
      type: 'bpmn:CallActivity',
      position: const Offset(640, 120),
    );
    final callGroups = ctrl.getPropertyGroups(call);
    callGroups
        .firstWhere((g) => g.id == 'camunda.inMappings')
        .fields
        .firstWhere((f) => f.id == 'camunda.in.propagateAll')
        .onChanged(true);
    callGroups
        .firstWhere((g) => g.id == 'camunda.outMappings')
        .fields
        .firstWhere((f) => f.id == 'camunda.out.list')
        .onAddItem!();

    // Round-trip via XML
    final xml = ctrl.saveXmlSync(format: true).xml;
    expect(xml, contains('camunda:versionTag="v1.4"'));
    expect(
      xml,
      contains('<camunda:connectorId>http-connector</camunda:connectorId>'),
    );
    expect(xml, contains('R3/PT5M'));
    expect(xml, contains('<camunda:formData>'));
    expect(xml, contains('<camunda:constraint'));
    expect(xml, contains('camunda:taskListener'));
    expect(xml, contains('variables="all"'));

    final reloaded = CoimBpmnController(profile: BpmnModdleProfile.camunda7)
      ..importXmlSync(xml);
    final reloadedSvc = reloaded.modeler.elementRegistry.get(svc.id)!;
    final reloadedSvcGroups = reloaded.getPropertyGroups(reloadedSvc);
    expect(
      reloadedSvcGroups
          .firstWhere((g) => g.id == 'camunda.implementation')
          .fields
          .firstWhere((f) => f.id == 'conn.connectorId')
          .value,
      'http-connector',
    );
    ctrl.dispose();
    reloaded.dispose();
  });

  test('Zeebe provider handles Process, UserTask, BusinessRule, Script, CallActivity, AdHoc, MultiInstance, IoMapping, Listeners, Subscription & round-trip', () {
    final ctrl = CoimBpmnController(profile: BpmnModdleProfile.zeebe)
      ..createDiagram();

    // Process version tag & priority
    final root = ctrl.modeler.canvas.rootElement!;
    final procFields = ctrl
        .getPropertyGroups(root)
        .firstWhere((g) => g.id == 'zeebe.process')
        .fields;
    procFields
        .firstWhere((f) => f.id == 'zeebe:VersionTag.value')
        .onChanged('2.0.0');
    procFields
        .firstWhere((f) => f.id == 'zeebe:JobPriorityDefinition.priority')
        .onChanged('80');

    // UserTask: Camunda user task + assignment + schedule + priority + form + headers + task listener
    final ut = ctrl.createShape(
      type: 'bpmn:UserTask',
      position: const Offset(280, 120),
      name: 'Review Invoice',
    );
    var utGroups = ctrl.getPropertyGroups(ut);
    utGroups
        .firstWhere((g) => g.id == 'zeebe.userTaskImpl')
        .fields
        .firstWhere((f) => f.id == 'zeebe.userTask.impl')
        .onChanged('zeebeUserTask');
    utGroups = ctrl.getPropertyGroups(ut);
    utGroups
        .firstWhere((g) => g.id == 'zeebe.assignment')
        .fields
        .firstWhere((f) => f.id == 'zeebe:AssignmentDefinition.assignee')
        .onChanged('= manager');
    utGroups
        .firstWhere((g) => g.id == 'zeebe.schedule')
        .fields
        .firstWhere((f) => f.id == 'zeebe:TaskSchedule.dueDate')
        .onChanged('= now() + duration("P3D")');
    utGroups
        .firstWhere((g) => g.id == 'zeebe.priority')
        .fields
        .firstWhere((f) => f.id == 'zeebe:PriorityDefinition.priority')
        .onChanged('90');
    utGroups
        .firstWhere((g) => g.id == 'zeebe.form')
        .fields
        .firstWhere((f) => f.id == 'zeebe.form.type')
        .onChanged('camundaForm');
    utGroups = ctrl.getPropertyGroups(ut);
    utGroups
        .firstWhere((g) => g.id == 'zeebe.form')
        .fields
        .firstWhere((f) => f.id == 'zeebe:FormDefinition.formId')
        .onChanged('invoice_form');
    utGroups
        .firstWhere((g) => g.id == 'zeebe.taskListeners')
        .fields
        .first
        .onAddItem!();

    // Execution listener + nested headers on UserTask
    utGroups
        .firstWhere((g) => g.id == 'zeebe.executionListeners')
        .fields
        .first
        .onAddItem!();
    utGroups = ctrl.getPropertyGroups(ut);
    final elItem = utGroups
        .firstWhere((g) => g.id == 'zeebe.executionListeners')
        .fields
        .first
        .collectionItems
        .single;
    elItem.fields.firstWhere((f) => f.id == 'zeebe_el_0.headers').onChanged(
      <String, String>{'x-trace': 'true'},
    );

    // IoMapping + Zeebe Multi-Instance + Extension Properties
    utGroups
        .firstWhere((g) => g.id == 'zeebe.inputs')
        .fields
        .first
        .onAddItem!();
    utGroups
        .firstWhere((g) => g.id == 'multiInstance')
        .fields
        .firstWhere((f) => f.id == 'mi.mode')
        .onChanged('parallel');
    utGroups = ctrl.getPropertyGroups(ut);
    utGroups
        .firstWhere((g) => g.id == 'zeebe.multiInstance')
        .fields
        .firstWhere((f) => f.id == 'zeebe:LoopCharacteristics.inputCollection')
        .onChanged('= items');
    utGroups
        .firstWhere((g) => g.id == 'zeebe.extensionProperties')
        .fields
        .first
        .onAddItem!();

    // BusinessRuleTask DMN + ScriptTask FEEL + AdHocSubProcess + Message Catch Subscription
    final brt = ctrl.createShape(
      type: 'bpmn:BusinessRuleTask',
      position: const Offset(440, 120),
    );
    ctrl
        .getPropertyGroups(brt)
        .firstWhere((g) => g.id == 'zeebe.businessRuleImpl')
        .fields
        .firstWhere((f) => f.id == 'zeebe:CalledDecision.decisionId')
        .onChanged('discount_dmn');

    final msgEv = ctrl.createShape(
      type: 'bpmn:IntermediateCatchEvent',
      eventDefinitionType: 'bpmn:MessageEventDefinition',
      position: const Offset(560, 120),
    );
    ctrl
        .getPropertyGroups(msgEv)
        .firstWhere((g) => g.id == 'zeebe.subscription')
        .fields
        .firstWhere((f) => f.id == 'zeebe:Subscription.correlationKey')
        .onChanged('= invoiceId');

    // Standard BPMN AdHocSubProcess + Compensation Throw Event
    final adHoc = ctrl.createShape(
      type: 'bpmn:AdHocSubProcess',
      isExpanded: true,
      position: const Offset(400, 320),
    );
    final adHocGroups = ctrl.getPropertyGroups(adHoc);
    adHocGroups
        .firstWhere((g) => g.id == 'adHocCompletion')
        .fields
        .firstWhere((f) => f.id == 'adHoc.completionCondition')
        .onChanged('= allDone');

    final compThrow = ctrl.createShape(
      type: 'bpmn:IntermediateThrowEvent',
      eventDefinitionType: 'bpmn:CompensateEventDefinition',
      position: const Offset(680, 120),
    );
    final compGroups = ctrl.getPropertyGroups(compThrow);
    final compEvGroup = compGroups.firstWhere((g) => g.id == 'eventDefinition');
    compEvGroup.fields
        .firstWhere((f) => f.id == 'compensation.waitForCompletion')
        .onChanged(false);

    // Verify XML serialization & lossless reload
    final xml = ctrl.saveXmlSync(format: true).xml;
    expect(xml, contains('zeebe:versionTag value="2.0.0"'));
    expect(xml, contains('<zeebe:userTask'));
    expect(xml, contains('formId="invoice_form"'));
    expect(xml, contains('zeebe:taskListener'));
    expect(xml, contains('zeebe:executionListener'));
    expect(xml, contains('inputCollection="= items"'));
    expect(xml, contains('decisionId="discount_dmn"'));
    expect(xml, contains('correlationKey="= invoiceId"'));
    expect(xml, contains('zeebe:properties'));

    final reloaded = CoimBpmnController(profile: BpmnModdleProfile.zeebe)
      ..importXmlSync(xml);
    final reloadedUt = reloaded.modeler.elementRegistry.get(ut.id)!;
    final reloadedGroups = reloaded.getPropertyGroups(reloadedUt);
    expect(
      reloadedGroups
          .firstWhere((g) => g.id == 'zeebe.assignment')
          .fields
          .firstWhere((f) => f.id == 'zeebe:AssignmentDefinition.assignee')
          .value,
      '= manager',
    );
    expect(
      reloadedGroups
          .firstWhere((g) => g.id == 'zeebe.multiInstance')
          .fields
          .firstWhere(
            (f) => f.id == 'zeebe:LoopCharacteristics.inputCollection',
          )
          .value,
      '= items',
    );

    // Undo restores waitForCompletion, shape.create(compThrow), and adHoc completionCondition
    ctrl.undo();
    expect(
      getEventDefinition(getBusinessObject(compThrow)!)
          ?.get('waitForCompletion'),
      isNot(false),
    );
    ctrl.undo(); // removes compThrow
    ctrl.undo(); // reverts adHoc completionCondition
    expect(
      (getBusinessObject(adHoc)?.get('completionCondition') as ModdleElement?),
      isNull,
    );

    ctrl.dispose();
    reloaded.dispose();
  });

  testWidgets(
    'Native Element Templates Picker + Properties UI + Consumer Extensibility end-to-end',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final ctrl = CoimBpmnController(profile: BpmnModdleProfile.zeebe)
        ..createDiagram();
      addTearDown(ctrl.dispose);

      ctrl.registerElementTemplatesJson(
        jsonEncode(<Map<String, Object?>>[
          <String, Object?>{
            r'$schema': 'https://unpkg.com/@camunda/zeebe-element-templates-json-schema/resources/schema.json',
            'id': 'com.example.http',
            'name': 'HTTP Connector',
            'version': 1,
            'description': 'Invoke an HTTP endpoint.',
            'category': <String, Object?>{
              'id': 'connectors',
              'name': 'Connectors',
            },
            'appliesTo': <String>['bpmn:Task'],
            'elementType': <String, Object?>{'value': 'bpmn:ServiceTask'},
            'groups': <Map<String, Object?>>[
              <String, Object?>{'id': 'auth', 'label': 'Authentication'},
              <String, Object?>{'id': 'endpoint', 'label': 'HTTP Endpoint'},
            ],
            'properties': <Map<String, Object?>>[
              <String, Object?>{
                'id': 'jobTypeHidden',
                'label': 'Hidden Job Type',
                'type': 'Hidden',
                'value': 'io.camunda:http-json:1',
                'binding': <String, Object?>{
                  'type': 'zeebe:taskDefinition:type',
                },
              },
              <String, Object?>{
                'id': 'url',
                'label': 'Request URL',
                'type': 'String',
                'feel': 'optional',
                'group': 'endpoint',
                'value': 'https://api.example.com',
                'constraints': <String, Object?>{'notEmpty': true},
                'binding': <String, Object?>{
                  'type': 'zeebe:input',
                  'name': 'url',
                },
              },
              <String, Object?>{
                'id': 'authMode',
                'label': 'Auth Mode',
                'type': 'Dropdown',
                'group': 'auth',
                'value': 'none',
                'choices': <Map<String, Object?>>[
                  <String, Object?>{'name': 'No Auth', 'value': 'none'},
                  <String, Object?>{'name': 'API Key', 'value': 'apiKey'},
                ],
                'binding': <String, Object?>{
                  'type': 'zeebe:input',
                  'name': 'authMode',
                },
              },
              <String, Object?>{
                'id': 'apiKeyHeader',
                'label': 'API Key Value',
                'type': 'String',
                'group': 'auth',
                'value': 'secret-key',
                'condition': <String, Object?>{
                  'property': 'authMode',
                  'equals': 'apiKey',
                },
                'binding': <String, Object?>{
                  'type': 'zeebe:input',
                  'name': 'apiKey',
                },
              },
            ],
          },
          <String, Object?>{
            r'$schema': 'https://unpkg.com/@camunda/zeebe-element-templates-json-schema/resources/schema.json',
            'id': 'com.example.http',
            'name': 'HTTP Connector',
            'version': 2,
            'description': 'Invoke an HTTP endpoint (v2).',
            'appliesTo': <String>['bpmn:Task'],
            'elementType': <String, Object?>{'value': 'bpmn:ServiceTask'},
            'groups': <Map<String, Object?>>[
              <String, Object?>{'id': 'endpoint', 'label': 'HTTP Endpoint'},
            ],
            'properties': <Map<String, Object?>>[
              <String, Object?>{
                'id': 'url',
                'label': 'Request URL',
                'type': 'String',
                'feel': 'optional',
                'group': 'endpoint',
                'value': 'https://api.example.com',
                'binding': <String, Object?>{
                  'type': 'zeebe:input',
                  'name': 'url',
                },
              },
              <String, Object?>{
                'id': 'timeout',
                'label': 'Timeout',
                'type': 'String',
                'group': 'endpoint',
                'value': '20s',
                'binding': <String, Object?>{
                  'type': 'zeebe:property',
                  'name': 'timeout',
                },
              },
            ],
          },
        ]),
      );

      // Register public third-party extensions via public API only!
      ctrl.registerElementTemplateProvider(
        const _PublicCustomTemplateProvider(),
      );
      ctrl.registerPropertiesProvider(const _PublicCollectionPropsProvider());

      // Simulate an already-applied v1 element to test upgrade + UI + unlink + remove,
      // and first test applying v2 via BpmnElementTemplatePicker!
      final task = ctrl.createTask(
        name: 'Call Service',
        position: const Offset(300, 120),
      );
      ctrl.modeler.selection.select(task);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 420,
              height: 850,
              child: BpmnPropertiesPanel(controller: ctrl),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Scroll to Custom Tags provider (priority 50) & verify collection mutation
      final panelScroll = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('Custom Tags'),
        300,
        scrollable: panelScroll,
      );
      await tester.pumpAndSettle();
      expect(find.text('Custom Tags'), findsOneWidget);
      await tester.tap(find.text('Add Tag'));
      await tester.pumpAndSettle();
      expect(find.text('tag_1'), findsOneWidget);

      // Scroll back up to Template chooser & tap Select template
      await tester.scrollUntilVisible(
        find.text('Select template'),
        -300,
        scrollable: panelScroll,
      );
      await tester.pumpAndSettle();
      expect(find.text('Select template'), findsOneWidget);
      await tester.tap(find.text('Select template'));
      await tester.pumpAndSettle();

      expect(find.text('HTTP Connector'), findsOneWidget);
      await tester.tap(find.text('HTTP Connector'));
      await tester.pumpAndSettle();

      // Picker applied v2 (latest) and morphed Task -> ServiceTask
      final appliedShape = ctrl.primarySelection! as DiagramShape;
      expect(getBusinessObject(appliedShape)?.moddleType, 'bpmn:ServiceTask');
      expect(
        ElementTemplateRegistry.readAppliedTemplateVersion(appliedShape),
        2,
      );
      expect(find.text('Timeout'), findsOneWidget);
      expect(find.text('Third-Party Notifier'), findsNothing); // chooser closed

      // Now test conditional visibility + constraints + upgrade using v1
      final v1 = ctrl.elementTemplates.getById('com.example.http', version: 1)!;
      ctrl.applyElementTemplate(appliedShape, v1);
      await tester.pumpAndSettle();

      // Hidden jobType should NOT be displayed in UI, yet IS written into XML!
      expect(find.text('Hidden Job Type'), findsNothing);
      expect(ctrl.saveXmlSync().xml, contains('io.camunda:http-json:1'));

      // Conditional field API Key Value hidden initially (authMode == 'none')
      expect(find.text('API Key Value'), findsNothing);

      // Toggle Auth Mode dropdown to API Key -> conditional field appears!
      await tester.tap(find.text('No Auth'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('API Key').last);
      await tester.pumpAndSettle();
      expect(find.text('API Key Value'), findsOneWidget);

      // Clear URL and unfocus to verify constraint error message renders
      final urlField = find.widgetWithText(
        TextField,
        'https://api.example.com',
      );
      await tester.enterText(urlField, '');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(find.text('Must not be empty.'), findsOneWidget);

      // Set custom URL then tap Upgrade to v2 -> user URL preserved!
      await tester.enterText(
        find.byWidgetPredicate(
          (w) => w is TextField && w.decoration?.labelText == 'Request URL',
        ),
        'https://custom.api.dev/v2',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text('Upgrade to v2'), findsOneWidget);
      await tester.tap(find.text('Upgrade to v2'));
      await tester.pumpAndSettle();
      expect(
        ElementTemplateRegistry.readAppliedTemplateVersion(
          ctrl.primarySelection!,
        ),
        2,
      );
      expect(
        ctrl.modeler.templateApplicator.readPropertyValue(
          ctrl.primarySelection!,
          ctrl.elementTemplates
              .getById('com.example.http', version: 2)!
              .properties
              .first,
        ),
        'https://custom.api.dev/v2',
      );

      // Unlink preserves values while removing template attribution; undo restores
      await tester.tap(find.text('Unlink'));
      await tester.pumpAndSettle();
      expect(
        ElementTemplateRegistry.readAppliedTemplateId(ctrl.primarySelection!),
        isNull,
      );
      ctrl.undo();
      await tester.pumpAndSettle();
      expect(
        ElementTemplateRegistry.readAppliedTemplateId(ctrl.primarySelection!),
        'com.example.http',
      );

      // Remove clears both attribution and template bindings; undo restores
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(
        ElementTemplateRegistry.readAppliedTemplateId(ctrl.primarySelection!),
        isNull,
      );
      ctrl.undo();
      await tester.pumpAndSettle();
      expect(
        ElementTemplateRegistry.readAppliedTemplateId(ctrl.primarySelection!),
        'com.example.http',
      );
    },
  );
}
