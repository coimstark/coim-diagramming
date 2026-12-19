import 'dart:convert';

import 'package:coim_diagram_flutter/coim_diagram_flutter.dart'
    show DiagramToolMode;
import 'package:coim_flutter_cmmn/cmmn.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final class _FakeAssetBundle extends CachingAssetBundle {
  _FakeAssetBundle(this.files);
  final Map<String, String> files;

  @override
  Future<ByteData> load(String key) async {
    final content = files[key];
    if (content == null) throw FlutterError('Missing asset: $key');
    final bytes = utf8.encode(content);
    return ByteData.view(Uint8List.fromList(bytes).buffer);
  }
}

void main() {
  testWidgets('CoimCmmnEditor.blank creates safe case without StateError on toolbar clicks', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final changes = <CmmnDefinitions?>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimCmmnEditor.blank(
            initialName: 'Starter',
            onChanged: changes.add,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Stage'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Human Task'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Milestone'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Listener'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Case File'));
    await tester.pumpAndSettle();

    expect(changes, isNotEmpty);
    expect(changes.last!.primaryCase.casePlanModel.planItems.length, 4);
    expect(changes.last!.primaryCase.casePlanModel.caseFileItems.length, 1);
  });

  testWidgets('CoimCmmnEditor supports nested stage chip, connect toggle, roles, sentries, and phone validation sheet', (tester) async {
    final ctrl = CoimCmmnController(); // intentionally empty to verify auto-blank initialization
    addTearDown(ctrl.dispose);

    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: CoimCmmnEditor(controller: ctrl))),
    );
    await tester.pumpAndSettle();
    expect(ctrl.hasDocument, isTrue);
    expect(find.text('Case Inspector'), findsOneWidget);

    final stg = ctrl.modeling.createStage(name: 'Triage');
    ctrl.selectElement(stg.id);
    await tester.pumpAndSettle();

    // Active nesting chip shown when a stage is selected.
    expect(find.text('Inside: Triage'), findsOneWidget);
    await tester.tap(find.text('Human Task'));
    await tester.pumpAndSettle();
    final createdTask = ctrl.definitions!.primaryCase.casePlanModel.planItems
        .firstWhere((p) => p.kind == CmmnPlanItemKind.task);
    expect(createdTask.parentStageId, stg.id);

    // Dismissing the nesting chip creates subsequent items at root.
    await tester.tap(find.byTooltip('Add at root'));
    await tester.pumpAndSettle();
    expect(find.text('Inside: Triage'), findsNothing);
    await tester.tap(find.text('Milestone'));
    await tester.pumpAndSettle();
    final createdMs = ctrl.definitions!.primaryCase.casePlanModel.planItems
        .firstWhere((p) => p.kind == CmmnPlanItemKind.milestone);
    expect(createdMs.parentStageId, isNull);

    // Connect (Sentry) toolbar toggle flips tool mode.
    await tester.tap(find.text('Connect (Sentry)'));
    await tester.pumpAndSettle();
    expect(ctrl.interaction.activeTool, DiagramToolMode.connect);
    await tester.tap(find.text('Connect (Sentry)'));
    await tester.pumpAndSettle();
    expect(ctrl.interaction.activeTool, DiagramToolMode.select);

    // Add entry criterion via Inspector on the selected stage.
    await tester.ensureVisible(find.text('Add Entry'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Entry'));
    await tester.pumpAndSettle();
    expect(ctrl.definitions!.primaryCase.casePlanModel.criteria.length, 1);

    // Add a role via Inspector.
    await tester.ensureVisible(find.widgetWithText(TextField, 'New role name'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'New role name'), 'Analyst');
    await tester.ensureVisible(find.byTooltip('Add role'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add role'));
    await tester.pumpAndSettle();
    expect(ctrl.definitions!.primaryCase.roles.single.name, 'Analyst');

    // Phone layout exposes both Inspector and Validation tabs in bottom sheet.
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Inspector'), findsOneWidget);
    expect(find.byTooltip('Validation'), findsOneWidget);
    await tester.tap(find.byTooltip('Validation'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Validation ('), findsOneWidget);

    // Close bottom sheet and verify .asset constructor + didUpdateWidget.
    Navigator.of(tester.element(find.text('Inspector').first)).pop();
    await tester.pumpAndSettle();
    final jsonStr = ctrl.exportJson();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimCmmnEditor.asset(
            'cases/edit.cmmn.json',
            assetBundle: _FakeAssetBundle(<String, String>{
              'cases/edit.cmmn.json': jsonStr,
            }),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Case Inspector'), findsNothing); // still phone width
    expect(find.byTooltip('Inspector'), findsOneWidget);
  });
}
