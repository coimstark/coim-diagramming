import 'package:coim_diagram_flutter/bpmn_editor.dart';
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _CustomBannerPropertiesProvider extends BpmnPropertiesProvider {
  const _CustomBannerPropertiesProvider();

  @override
  int get priority => 50;

  @override
  List<BpmnPropertyGroup> getGroups(
    CoimBpmnController controller,
    DiagramElement element,
  ) {
    return <BpmnPropertyGroup>[
      BpmnPropertyGroup(
        id: 'custom.org',
        label: 'Organization Metadata',
        fields: <BpmnPropertyField>[
          BpmnPropertyField(
            id: 'custom.owner',
            label: 'Owner Team',
            kind: BpmnPropertyFieldKind.text,
            value:
                getBusinessObject(element)?.get('custom:owner') ?? 'Platform',
            onChanged: (next) => controller.updateProperties(
              element,
              <String, Object?>{'custom:owner': next},
            ),
          ),
        ],
      ),
    ];
  }
}

class _AnyLocaleMaterialDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const _AnyLocaleMaterialDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<MaterialLocalizations> load(Locale locale) =>
      DefaultMaterialLocalizations.delegate.load(const Locale('en'));

  @override
  bool shouldReload(covariant _AnyLocaleMaterialDelegate old) => false;
}

class _AnyLocaleWidgetsDelegate
    extends LocalizationsDelegate<WidgetsLocalizations> {
  const _AnyLocaleWidgetsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<WidgetsLocalizations> load(Locale locale) =>
      DefaultWidgetsLocalizations.delegate.load(const Locale('en'));

  @override
  bool shouldReload(covariant _AnyLocaleWidgetsDelegate old) => false;
}

class _AnyLocaleCupertinoDelegate
    extends LocalizationsDelegate<CupertinoLocalizations> {
  const _AnyLocaleCupertinoDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<CupertinoLocalizations> load(Locale locale) =>
      DefaultCupertinoLocalizations.delegate.load(const Locale('en'));

  @override
  bool shouldReload(covariant _AnyLocaleCupertinoDelegate old) => false;
}

class _CustomPaletteProvider extends BpmnPaletteProvider {
  const _CustomPaletteProvider();

  @override
  List<BpmnPaletteEntry> getEntries(CoimBpmnController controller) {
    return <BpmnPaletteEntry>[
      BpmnPaletteEntry(
        id: 'custom.approval',
        group: 'Custom',
        label: 'Approval Step',
        iconType: 'bpmn:UserTask',
        keywords: const <String>['approval', 'custom'],
        onSelect: (ctrl) => ctrl.createTask(
          name: 'Custom Approval',
          type: 'bpmn:UserTask',
          position: const Offset(300, 120),
        ),
      ),
    ];
  }
}

const String _sampleZeebeXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
  xmlns:zeebe="http://camunda.org/schema/zeebe/1.0"
  xmlns:custom="http://example.com/custom"
  id="Defs_Z" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="Proc_Z" isExecutable="true">
    <bpmn:startEvent id="Start_1" name="Start"><bpmn:outgoing>Flow_1</bpmn:outgoing></bpmn:startEvent>
    <bpmn:serviceTask id="Svc_1" name="Call API" custom:tier="gold">
      <bpmn:extensionElements>
        <zeebe:taskDefinition type="fetch-data" retries="5" />
      </bpmn:extensionElements>
      <bpmn:incoming>Flow_1</bpmn:incoming>
      <bpmn:outgoing>Flow_2</bpmn:outgoing>
    </bpmn:serviceTask>
    <bpmn:endEvent id="End_1" name="End"><bpmn:incoming>Flow_2</bpmn:incoming></bpmn:endEvent>
    <bpmn:sequenceFlow id="Flow_1" sourceRef="Start_1" targetRef="Svc_1" />
    <bpmn:sequenceFlow id="Flow_2" sourceRef="Svc_1" targetRef="End_1" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="D1">
    <bpmndi:BPMNPlane id="P1" bpmnElement="Proc_Z">
      <bpmndi:BPMNShape id="Start_1_di" bpmnElement="Start_1"><dc:Bounds x="100" y="100" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Svc_1_di" bpmnElement="Svc_1"><dc:Bounds x="200" y="78" width="100" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="End_1_di" bpmnElement="End_1"><dc:Bounds x="360" y="100" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="Flow_1_di" bpmnElement="Flow_1"><di:waypoint x="136" y="118" /><di:waypoint x="200" y="118" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="Flow_2_di" bpmnElement="Flow_2"><di:waypoint x="300" y="118" /><di:waypoint x="360" y="118" /></bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';

void main() {
  testWidgets(
    'BpmnViewer imports XML, renders minimap, marks status & supports search',
    (tester) async {
      final ctrl = CoimBpmnViewerController();
      String? tappedId;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CoimBpmnViewer.xml(
              _sampleZeebeXml,
              controller: ctrl,
              onElementTap: (el) => tappedId = el.id,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DiagramMinimap), findsOneWidget);

      ctrl.markElement('Svc_1', status: BpmnElementStatus.active);
      expect(ctrl.statusOf('Svc_1'), BpmnElementStatus.active);

      // Toggle search overlay and locate Svc_1
      await tester.tap(find.byIcon(Icons.search));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Call API');
      await tester.pump();
      expect(find.text('bpmn:ServiceTask • Svc_1'), findsOneWidget);

      await tester.tap(find.text('bpmn:ServiceTask • Svc_1'));
      await tester.pumpAndSettle();
      expect(ctrl.primarySelection?.id, 'Svc_1');

      // Also verify tap callback fires directly via controller tap hook
      ctrl.interaction.onElementTap?.call(
        ctrl.viewer.elementRegistry.get('End_1')!,
        Offset.zero,
        DiagramPoint.zero,
      );
      expect(tappedId, 'End_1');

      ctrl.dispose();
    },
  );

  testWidgets(
    'BpmnModeler renders cleanly across Smartphone, Tablet, and Desktop breakpoints',
    (tester) async {
      for (final size in const <Size>[
        Size(390, 844), // Smartphone
        Size(820, 1180), // Tablet
        Size(1440, 900), // Desktop
      ]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final ctrl = CoimBpmnController(profile: BpmnModdleProfile.zeebe);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CoimBpmnEditor(
                controller: ctrl,
                initialXml: _sampleZeebeXml,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        if (size.width < 680) {
          expect(find.text('Elements'), findsOneWidget);
          expect(find.text('Properties'), findsOneWidget);
        } else {
          expect(find.byType(BpmnPalette), findsOneWidget);
          expect(find.byType(BpmnPropertiesPanel), findsOneWidget);
          expect(find.byType(DiagramMinimap), findsOneWidget);
        }

        expect(tester.takeException(), isNull);
        ctrl.dispose();
      }
    },
  );

  testWidgets(
    'Modeler workflow: create, append, replace, properties edit, undo/redo, lint, simulate, export & extensibility',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ctrl = CoimBpmnController(
        profile: BpmnModdleProfile.zeebe,
        propertiesProviders: <BpmnPropertiesProvider>[
          const DefaultBpmnPropertiesProvider(),
          const ZeebePropertiesProvider(),
          const CustomExtensionPropertiesProvider(),
          const _CustomBannerPropertiesProvider(),
        ],
        paletteProviders: <BpmnPaletteProvider>[
          const DefaultBpmnPaletteProvider(),
          const _CustomPaletteProvider(),
        ],
      );

      final changes = <BpmnDocumentChangeEvent>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CoimBpmnEditor(
              controller: ctrl,
              initialXml: _sampleZeebeXml,
              onChanged: changes.add,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify custom palette entry appears (searchable via BpmnPalette search field)
      await tester.enterText(
        find.descendant(
          of: find.byType(BpmnPalette),
          matching: find.byType(TextField),
        ),
        'Approval Step',
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(BpmnPalette),
          matching: find.descendant(
            of: find.byType(ListTile),
            matching: find.text('Approval Step'),
          ),
        ),
        findsOneWidget,
      );

      // Programmatic create + append + replace + undo/redo
      final created = ctrl.createTask(
        name: 'Audit Step',
        position: const Offset(480, 220),
      );
      final appended = ctrl.appendShape(
        created,
        type: 'bpmn:EndEvent',
        name: 'Audit Done',
      );
      expect(appended.incoming, hasLength(1));
      expect(changes, isNotEmpty);

      // Select Svc_1 -> Properties panel shows Zeebe + CustomExtension + Custom provider
      final svc1 = ctrl.modeler.elementRegistry.get('Svc_1')!;
      ctrl.modeler.selection.select(svc1);
      await tester.pumpAndSettle();
      expect(find.text('Zeebe Task Definition'), findsOneWidget);
      expect(find.text('fetch-data'), findsOneWidget);
      final panelScroll = find
          .descendant(
            of: find.byType(BpmnPropertiesPanel),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Organization Metadata'),
        250,
        scrollable: panelScroll,
      );
      await tester.pumpAndSettle();
      expect(find.text('Extension Attributes'), findsOneWidget);
      expect(find.text('Organization Metadata'), findsOneWidget);

      // Rename label via controller and undo/redo
      ctrl.updateLabel(svc1, 'Call Remote API');
      expect(getLabel(svc1), 'Call Remote API');
      ctrl.undo();
      expect(getLabel(svc1), 'Call API');
      ctrl.redo();
      expect(getLabel(svc1), 'Call Remote API');

      // Run Lint and switch to Lint tab
      await tester.tap(find.byTooltip('Validate BPMN'));
      await tester.pumpAndSettle();
      expect(find.byType(BpmnLintPanel), findsOneWidget);

      // Run Token Simulation
      await tester.tap(find.byTooltip('Token Simulation'));
      await tester.pumpAndSettle();
      expect(find.byType(BpmnSimulationControls), findsOneWidget);
      await tester.tap(find.text('Trigger Start'));
      await tester.pumpAndSettle();
      expect(
        ctrl.tokenSimulator.snapshot.completedElementIds,
        contains('Svc_1'),
      );

      // Auto-layout & SVG + XML preservation
      await ctrl.runAutoLayout();
      final svg = ctrl.exportSvg();
      expect(svg, contains('<svg'));
      final savedXml = ctrl.saveXmlSync().xml;
      expect(savedXml, contains('custom:tier="gold"'));
      expect(savedXml, contains('zeebe:taskDefinition'));

      ctrl.dispose();
    },
  );

  testWidgets('BpmnLocalizations renders German and Indonesian UI copy', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final deCtrl = CoimBpmnController();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          BpmnLocalizations.delegate,
          _AnyLocaleMaterialDelegate(),
          _AnyLocaleWidgetsDelegate(),
          _AnyLocaleCupertinoDelegate(),
        ],
        supportedLocales: BpmnLocalizations.supportedLocales,
        home: Scaffold(
          body: CoimBpmnEditor(controller: deCtrl, initialXml: _sampleZeebeXml),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Eigenschaften'), findsOneWidget);
    expect(find.text('Validieren'), findsOneWidget);
    expect(find.text('BPMN-Elemente suchen...'), findsOneWidget);
    deCtrl.dispose();

    final idCtrl = CoimBpmnController();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          BpmnLocalizations.delegate,
          _AnyLocaleMaterialDelegate(),
          _AnyLocaleWidgetsDelegate(),
          _AnyLocaleCupertinoDelegate(),
        ],
        supportedLocales: BpmnLocalizations.supportedLocales,
        home: Scaffold(
          body: CoimBpmnEditor(controller: idCtrl, initialXml: _sampleZeebeXml),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Properti'), findsOneWidget);
    expect(find.text('Validasi'), findsAtLeastNWidgets(1));
    expect(find.text('Cari elemen BPMN...'), findsOneWidget);
    idCtrl.dispose();
  });

  testWidgets(
    'Properties panel handles registerModdlePackage, multi-select colors, ID validation, keyValueList, sequence flow & event defs',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ctrl = CoimBpmnController(profile: BpmnModdleProfile.zeebe);
      ctrl.registerModdlePackage(
        const ModdlePackageDescriptor(
          name: 'AcmeExtension',
          prefix: 'acme',
          uri: 'http://acme.example/schema/1.0',
          types: <ModdleTypeDescriptor>[
            ModdleTypeDescriptor(
              name: 'TaskMeta',
              extendsTypes: <String>['bpmn:Task'],
              properties: <ModdlePropertyDescriptor>[
                ModdlePropertyDescriptor(
                  name: 'costCenter',
                  type: 'String',
                  isAttr: true,
                ),
              ],
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CoimBpmnEditor(controller: ctrl, initialXml: _sampleZeebeXml),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final svc1 = ctrl.modeler.elementRegistry.get('Svc_1')! as DiagramShape;
      final task2 = ctrl.createTask(
        name: 'Secondary',
        position: const Offset(480, 220),
      );

      // 1. Custom ModdlePackageDescriptor field + keyValueList + ID validation on Svc_1
      ctrl.modeler.selection.select(svc1);
      await tester.pumpAndSettle();

      final propsList = find.descendant(
        of: find.byType(BpmnPropertiesPanel),
        matching: find.byType(Scrollable),
      );

      // Invalid & duplicate ID validation
      final idField = find.widgetWithText(TextField, 'ID');
      await tester.enterText(idField, '123 bad id');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.textContaining('XML NCName'), findsOneWidget);
      expect(svc1.id, 'Svc_1');

      await tester.enterText(idField, 'Start_1');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.textContaining('already exists'), findsOneWidget);
      expect(svc1.id, 'Svc_1');

      // Scroll to custom descriptor-backed field ('costCenter') & edit
      final costFieldFinder = find.widgetWithText(TextField, 'costCenter');
      await tester.scrollUntilVisible(
        costFieldFinder,
        200,
        scrollable: propsList.first,
      );
      await tester.enterText(costFieldFinder, 'CC-42');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(getBusinessObject(svc1)?.get('acme:costCenter'), 'CC-42');
      ctrl.undo();
      expect(getBusinessObject(svc1)?.get('acme:costCenter'), isNull);

      // Expand Extension Attributes & use keyValueList -> add & remove entry
      final extAttrsHeader = find.text('Extension Attributes');
      await tester.scrollUntilVisible(
        extAttrsHeader,
        200,
        scrollable: propsList.first,
      );
      await tester.tap(extAttrsHeader);
      await tester.pumpAndSettle();
      final extAttrsTile = find.ancestor(
        of: find.text('Preserved Attributes'),
        matching: find.byType(ExpansionTile),
      );
      final addKeyFinder = find.descendant(
        of: extAttrsTile,
        matching: find.widgetWithText(TextField, 'Key'),
      );
      await tester.scrollUntilVisible(
        addKeyFinder,
        200,
        scrollable: propsList.first,
      );
      await tester.enterText(addKeyFinder, 'custom:owner');
      await tester.enterText(
        find.descendant(
          of: extAttrsTile,
          matching: find.widgetWithText(TextField, 'Value'),
        ),
        'ops',
      );
      await tester.tap(
        find.descendant(of: extAttrsTile, matching: find.text('Add')),
      );
      await tester.pumpAndSettle();
      expect(getBusinessObject(svc1)?.extensionAttrs['custom:owner'], 'ops');
      await tester.tap(find.byTooltip('Remove custom:owner'));
      await tester.pumpAndSettle();
      expect(
        getBusinessObject(svc1)?.extensionAttrs.containsKey('custom:owner'),
        isFalse,
      );

      // 2. SequenceFlow properties ('Default Flow', 'Condition Expression') on Flow_2 (source = Svc_1 Activity)
      final flow2 = ctrl.modeler.elementRegistry.get('Flow_2')!;
      ctrl.modeler.selection.select(flow2);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Condition'),
        200,
        scrollable: propsList.first,
      );
      await tester.tap(find.text('Condition'));
      await tester.pumpAndSettle();
      expect(find.text('Default Flow'), findsOneWidget);
      expect(find.text('Condition Expression'), findsOneWidget);

      // 3. Attach non-interrupting Timer BoundaryEvent -> inspect Event Definition fields
      final timerBoundary = ctrl.attachBoundaryEvent(
        svc1,
        eventDefinitionType: 'bpmn:TimerEventDefinition',
        cancelActivity: false,
      );
      expect(getBusinessObject(timerBoundary)?.get('cancelActivity'), isFalse);
      await tester.pumpAndSettle();
      expect(find.text('Timer Type'), findsOneWidget);
      final timerValFinder = find.widgetWithText(TextField, 'Timer Value');
      await tester.enterText(timerValFinder, 'PT15M');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      final timerDef = getEventDefinition(timerBoundary);
      final dur = timerDef?.get('timeDuration') as ModdleElement?;
      expect(dur?.get('body'), 'PT15M');

      // 4. Multi-selection bulk color swatch + undo
      ctrl.modeler.selection.select(<DiagramElement>[svc1, task2]);
      await tester.pumpAndSettle();
      expect(find.text('2 elements selected'), findsOneWidget);
      await tester.tap(find.byTooltip('Blue').first);
      await tester.pumpAndSettle();
      expect(getDi(svc1)?.get('bioc:fill'), '#dbeafe');
      expect(getDi(task2)?.get('bioc:fill'), '#dbeafe');
      ctrl.undo();
      expect(getDi(svc1)?.get('bioc:fill'), isNull);
      expect(getDi(task2)?.get('bioc:fill'), isNull);

      ctrl.dispose();
    },
  );

  testWidgets(
    'BpmnLintPanel displays severity badges and applies undoable quick fixes',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const noStartXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  id="Defs_NoStart" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="Proc_NoStart" isExecutable="true">
    <bpmn:task id="Task_Lonely" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="D1">
    <bpmndi:BPMNPlane id="P1" bpmnElement="Proc_NoStart">
      <bpmndi:BPMNShape id="Task_Lonely_di" bpmnElement="Task_Lonely">
        <dc:Bounds x="200" y="100" width="100" height="80" />
      </bpmndi:BPMNShape>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';

      final ctrl = CoimBpmnController();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CoimBpmnEditor(controller: ctrl, initialXml: noStartXml),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Validate BPMN'));
      await tester.pumpAndSettle();

      expect(find.byType(BpmnLintPanel), findsOneWidget);
      expect(find.text('ERROR'), findsAtLeastNWidgets(1));
      final initialCount = ctrl.lastLintResult!.issues.length;
      expect(initialCount, greaterThan(0));

      final fixChip = find.text('Fix: Add default label');
      expect(fixChip, findsOneWidget);
      await tester.tap(fixChip);
      await tester.pumpAndSettle();

      expect(ctrl.lastLintResult!.issues.length, lessThan(initialCount));
      expect(
        ctrl.lastLintResult!.issues.where((i) => i.ruleId == 'label-required'),
        isEmpty,
      );
      expect(ctrl.canUndo, isTrue);
      ctrl.undo();
      ctrl.lint();
      await tester.pumpAndSettle();
      expect(ctrl.lastLintResult!.issues.length, initialCount);

      ctrl.dispose();
    },
  );

  testWidgets(
    'BpmnSimulationControls supports pause, step, resume, canvas tap, multi-start & deadlock + active tool banner + duplicateSelected',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const simXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
  id="Defs_Sim" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="Proc_Sim" isExecutable="true">
    <bpmn:startEvent id="Start_A" name="Start A"><bpmn:outgoing>F_A1</bpmn:outgoing></bpmn:startEvent>
    <bpmn:startEvent id="Start_B" name="Start B"><bpmn:outgoing>F_B1</bpmn:outgoing></bpmn:startEvent>
    <bpmn:exclusiveGateway id="Gw_Xor" name="Branch">
      <bpmn:incoming>F_A1</bpmn:incoming>
      <bpmn:outgoing>F_Top</bpmn:outgoing>
      <bpmn:outgoing>F_Bot</bpmn:outgoing>
    </bpmn:exclusiveGateway>
    <bpmn:task id="Task_Top" name="Top"><bpmn:incoming>F_Top</bpmn:incoming><bpmn:outgoing>F_EndT</bpmn:outgoing></bpmn:task>
    <bpmn:task id="Task_Bot" name="Bot"><bpmn:incoming>F_Bot</bpmn:incoming><bpmn:outgoing>F_EndB</bpmn:outgoing></bpmn:task>
    <bpmn:parallelGateway id="Gw_DeadJoin" name="DeadJoin">
      <bpmn:incoming>F_B1</bpmn:incoming>
      <bpmn:incoming>F_EndT</bpmn:incoming>
      <bpmn:outgoing>F_DeadEnd</bpmn:outgoing>
    </bpmn:parallelGateway>
    <bpmn:endEvent id="End_A"><bpmn:incoming>F_DeadEnd</bpmn:incoming></bpmn:endEvent>
    <bpmn:endEvent id="End_B"><bpmn:incoming>F_EndB</bpmn:incoming></bpmn:endEvent>
    <bpmn:sequenceFlow id="F_A1" sourceRef="Start_A" targetRef="Gw_Xor" />
    <bpmn:sequenceFlow id="F_B1" sourceRef="Start_B" targetRef="Gw_DeadJoin" />
    <bpmn:sequenceFlow id="F_Top" sourceRef="Gw_Xor" targetRef="Task_Top" />
    <bpmn:sequenceFlow id="F_Bot" sourceRef="Gw_Xor" targetRef="Task_Bot" />
    <bpmn:sequenceFlow id="F_EndT" sourceRef="Task_Top" targetRef="Gw_DeadJoin" />
    <bpmn:sequenceFlow id="F_EndB" sourceRef="Task_Bot" targetRef="End_B" />
    <bpmn:sequenceFlow id="F_DeadEnd" sourceRef="Gw_DeadJoin" targetRef="End_A" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="D1">
    <bpmndi:BPMNPlane id="P1" bpmnElement="Proc_Sim">
      <bpmndi:BPMNShape id="Start_A_di" bpmnElement="Start_A"><dc:Bounds x="80" y="100" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Start_B_di" bpmnElement="Start_B"><dc:Bounds x="80" y="240" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Gw_Xor_di" bpmnElement="Gw_Xor"><dc:Bounds x="180" y="93" width="50" height="50" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Task_Top_di" bpmnElement="Task_Top"><dc:Bounds x="300" y="78" width="100" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Task_Bot_di" bpmnElement="Task_Bot"><dc:Bounds x="300" y="180" width="100" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Gw_DeadJoin_di" bpmnElement="Gw_DeadJoin"><dc:Bounds x="460" y="233" width="50" height="50" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="End_A_di" bpmnElement="End_A"><dc:Bounds x="560" y="240" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="End_B_di" bpmnElement="End_B"><dc:Bounds x="560" y="202" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="F_A1_di" bpmnElement="F_A1"><di:waypoint x="116" y="118" /><di:waypoint x="180" y="118" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="F_B1_di" bpmnElement="F_B1"><di:waypoint x="116" y="258" /><di:waypoint x="460" y="258" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="F_Top_di" bpmnElement="F_Top"><di:waypoint x="230" y="118" /><di:waypoint x="300" y="118" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="F_Bot_di" bpmnElement="F_Bot"><di:waypoint x="205" y="143" /><di:waypoint x="205" y="220" /><di:waypoint x="300" y="220" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="F_EndT_di" bpmnElement="F_EndT"><di:waypoint x="400" y="118" /><di:waypoint x="485" y="118" /><di:waypoint x="485" y="233" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="F_EndB_di" bpmnElement="F_EndB"><di:waypoint x="400" y="220" /><di:waypoint x="560" y="220" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="F_DeadEnd_di" bpmnElement="F_DeadEnd"><di:waypoint x="510" y="258" /><di:waypoint x="560" y="258" /></bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';

      final ctrl = CoimBpmnController();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CoimBpmnEditor(controller: ctrl, initialXml: simXml),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Active tool banner & cancel button
      ctrl.interaction.setTool(DiagramToolMode.connect);
      await tester.pumpAndSettle();
      expect(find.text('Cancel'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(ctrl.interaction.activeTool, DiagramToolMode.select);

      // duplicateSelected & undo
      final topTask = ctrl.modeler.elementRegistry.get('Task_Top')!;
      ctrl.modeler.selection.select(topTask);
      final dupes = ctrl.duplicateSelected();
      expect(dupes, isNotEmpty);
      ctrl.undo();

      // Enter simulation -> multi-start dropdown renders enabled 'Trigger Start ▾'
      ctrl.toggleSimulation();
      await tester.pumpAndSettle();
      expect(find.text('Trigger Start ▾'), findsOneWidget);

      // Cycle ExclusiveGateway branch choice via handleSimulationTap -> F_Bot (index 1 after index 0)
      final xorGw = ctrl.modeler.elementRegistry.get('Gw_Xor')!;
      expect(ctrl.handleSimulationTap(xorGw), isTrue); // F_Top
      expect(ctrl.handleSimulationTap(xorGw), isTrue); // F_Bot

      // Pause, trigger Start_A via canvas tap (label unwrap), step once, then resume
      ctrl.pauseSimulation();
      await tester.pumpAndSettle();
      final startALabel = ctrl.modeler.elementRegistry.get('Start_A_label')!;
      expect(ctrl.handleSimulationTap(startALabel), isTrue);
      expect(ctrl.tokenSimulator.snapshot.completedElementIds, isEmpty);
      ctrl.stepSimulation();
      await tester.pumpAndSettle();
      ctrl.resumeSimulation();
      await tester.pumpAndSettle();
      expect(
        ctrl.tokenSimulator.snapshot.completedElementIds,
        contains('Task_Bot'),
      );

      // Reset and trigger Start_B only -> waits indefinitely at Gw_DeadJoin -> Deadlock chip
      ctrl.resetSimulation();
      ctrl.toggleSimulation();
      ctrl.triggerSimulationStart(ctrl.modeler.elementRegistry.get('Start_B')!);
      await tester.pumpAndSettle();
      expect(ctrl.tokenSimulator.snapshot.isDeadlocked, isTrue);
      expect(find.text('Deadlock'), findsOneWidget);
      expect(find.text('1 active'), findsOneWidget);

      // Concurrent second instance updates active instance count cleanly + history replay works
      ctrl.triggerSimulationStart(ctrl.modeler.elementRegistry.get('Start_A')!);
      await tester.pumpAndSettle();
      expect(ctrl.tokenSimulator.snapshot.activeInstanceCount, 2);
      expect(find.byIcon(Icons.history), findsOneWidget);
      await tester.tap(find.byIcon(Icons.history));
      await tester.pumpAndSettle();
      expect(find.text('Simulation History & Replay'), findsOneWidget);
      await tester.tap(find.text('Replay').first);
      await tester.pumpAndSettle();
      expect(ctrl.tokenSimulator.snapshot.activeInstanceCount, 0);

      // Inclusive gateway flow toggle on canvas tap
      const incXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
  id="D_IncW" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="P_IncW" isExecutable="true">
    <bpmn:startEvent id="SI"><bpmn:outgoing>F0</bpmn:outgoing></bpmn:startEvent>
    <bpmn:inclusiveGateway id="Inc_1"><bpmn:incoming>F0</bpmn:incoming><bpmn:outgoing>FA</bpmn:outgoing><bpmn:outgoing>FB</bpmn:outgoing></bpmn:inclusiveGateway>
    <bpmn:endEvent id="EA"><bpmn:incoming>FA</bpmn:incoming></bpmn:endEvent>
    <bpmn:endEvent id="EB"><bpmn:incoming>FB</bpmn:incoming></bpmn:endEvent>
    <bpmn:sequenceFlow id="F0" sourceRef="SI" targetRef="Inc_1" />
    <bpmn:sequenceFlow id="FA" sourceRef="Inc_1" targetRef="EA" />
    <bpmn:sequenceFlow id="FB" sourceRef="Inc_1" targetRef="EB" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="D1">
    <bpmndi:BPMNPlane id="P1" bpmnElement="P_IncW">
      <bpmndi:BPMNShape id="SI_di" bpmnElement="SI"><dc:Bounds x="80" y="100" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Inc_1_di" bpmnElement="Inc_1"><dc:Bounds x="180" y="93" width="50" height="50" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="EA_di" bpmnElement="EA"><dc:Bounds x="300" y="60" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="EB_di" bpmnElement="EB"><dc:Bounds x="300" y="140" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="F0_di" bpmnElement="F0"><di:waypoint x="116" y="118" /><di:waypoint x="180" y="118" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="FA_di" bpmnElement="FA"><di:waypoint x="230" y="108" /><di:waypoint x="300" y="78" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="FB_di" bpmnElement="FB"><di:waypoint x="230" y="128" /><di:waypoint x="300" y="158" /></bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';
      ctrl.importXmlSync(incXml);
      ctrl.toggleSimulation();
      expect(
        ctrl.handleSimulationTap(ctrl.modeler.elementRegistry.get('FB')!),
        isTrue,
      );
      ctrl.triggerSimulationStart(ctrl.modeler.elementRegistry.get('SI')!);
      expect(ctrl.tokenSimulator.snapshot.completedElementIds, contains('EA'));
      expect(
        ctrl.tokenSimulator.snapshot.completedElementIds,
        isNot(contains('EB')),
      );

      ctrl.dispose();
    },
  );
}
