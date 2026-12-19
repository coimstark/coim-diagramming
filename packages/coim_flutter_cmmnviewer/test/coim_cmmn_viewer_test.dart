import 'dart:convert';

import 'package:coim_flutter_cmmnviewer/cmmnviewer.dart';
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

CmmnDefinitions _sampleDefs({String name = 'Claim', bool collapsed = false}) =>
    CmmnDefinitions(
      id: 'Defs_1',
      name: name,
      cases: <CmmnCase>[
        CmmnCase(
          id: 'Case_1',
          name: name,
          casePlanModel: CmmnCasePlanModel(
            id: 'CPM_1',
            name: '$name Plan',
            bounds: CmmnBounds(x: 20, y: 20, width: 520, height: 280),
            planItems: <CmmnPlanItem>[
              CmmnPlanItem(
                id: 'S1',
                name: 'Stage 1',
                kind: CmmnPlanItemKind.stage,
                collapsed: collapsed,
                bounds: CmmnBounds(x: 50, y: 70, width: 260, height: 150),
              ),
              CmmnPlanItem(
                id: 'T1',
                name: 'Verify Docs',
                kind: CmmnPlanItemKind.task,
                taskKind: CmmnTaskKind.human,
                parentStageId: 'S1',
                bounds: CmmnBounds(x: 70, y: 110, width: 150, height: 80),
              ),
            ],
          ),
        ),
      ],
    );

void main() {
  test('CmmnThemeData implements value equality and hashCode', () {
    expect(CmmnThemeData.light(), equals(CmmnThemeData.light()));
    expect(CmmnThemeData.light().hashCode, CmmnThemeData.light().hashCode);
    expect(CmmnThemeData.light(), isNot(equals(CmmnThemeData.dark())));
  });

  testWidgets('CoimCmmnViewer renders document, dedupes onSelectionChanged, and handles didUpdateWidget', (tester) async {
    final defs1 = _sampleDefs(name: 'Claim');
    final defs2 = _sampleDefs(name: 'Appeal', collapsed: true);
    final ctrl = CoimCmmnViewerController()..importDefinitions(defs1);
    // Double dispose is safe.
    addTearDown(() {
      ctrl.dispose();
      ctrl.dispose();
    });

    final selectionEvents = <List<String>>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimCmmnViewer.controller(
            controller: ctrl,
            showMinimap: true,
            onSelectionChanged: (sel) =>
                selectionEvents.add(sel.map((e) => e.id).toList()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Unrelated controller notifications must NOT emit onSelectionChanged.
    ctrl.applyCaseLifecycleState(<String, CmmnLifecycleState>{'T1': CmmnLifecycleState.active});
    ctrl.updateTheme(CmmnThemeData.dark());
    await tester.pumpAndSettle();
    expect(find.text('active'), findsOneWidget);
    expect(selectionEvents, isEmpty);

    // Real selection changes DO emit exactly once per change.
    ctrl.selectElement('T1');
    await tester.pumpAndSettle();
    expect(selectionEvents, <List<String>>[<String>['T1']]);

    ctrl.selectElement('T1'); // same selection ID -> no duplicate callback
    await tester.pumpAndSettle();
    expect(selectionEvents.length, 1);

    ctrl.clearSelection();
    await tester.pumpAndSettle();
    expect(selectionEvents, <List<String>>[<String>['T1'], <String>[]]);

    // Badge helpers and scene re-exports work.
    final DiagramElement? el = ctrl.viewer.elementRegistry.get('S1');
    expect(el, isA<DiagramShape>());
    ctrl.setBadge('S1', 'info');
    ctrl.removeBadge('S1');
    ctrl.clearAllBadges();

    // didUpdateWidget swaps source document cleanly via .json and .asset.
    final jsonStr = const CmmnJsonCodec().encode(defs2);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CoimCmmnViewer.json(jsonStr)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Zoom in'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimCmmnViewer.asset(
            'cases/sample.cmmn.json',
            assetBundle: _FakeAssetBundle(<String, String>{
              'cases/sample.cmmn.json': jsonStr,
            }),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Fit view'), findsOneWidget);
  });
}
