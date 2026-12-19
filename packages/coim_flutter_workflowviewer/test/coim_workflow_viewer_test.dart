import 'dart:convert';
import 'dart:io';

import 'package:coim_flutter_workflowviewer/workflowviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _MapAssetBundle extends CachingAssetBundle {
  _MapAssetBundle(this.assets);
  final Map<String, String> assets;
  @override
  Future<ByteData> load(String key) async {
    final s = assets[key];
    if (s == null) throw FlutterError('Asset not found: $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(s)));
  }
}

void main() {
  testWidgets('CoimWorkflowViewer applies execution states with durationMs, outputPreview, and clearExecutionState', (tester) async {
    final doc = WorkflowDocument(
      id: 'wf_1',
      nodes: [WorkflowNode(id: 'n1', definitionId: 'trigger.webhook', title: 'Webhook')],
    );
    final ctrl = CoimWorkflowViewerController()..importDocument(doc);
    addTearDown(ctrl.dispose);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CoimWorkflowViewer(controller: ctrl))));
    await tester.pumpAndSettle();
    ctrl.applyExecutionState({
      'n1': const WorkflowExecutionState(
        status: WorkflowExecutionStatus.succeeded,
        durationMs: 42,
        outputPreview: '{"ok":true}',
      ),
    });
    await tester.pumpAndSettle();
    expect(find.text('succeeded (42ms)'), findsOneWidget);
    expect(find.text('{"ok":true}'), findsOneWidget);

    ctrl.clearExecutionState();
    await tester.pumpAndSettle();
    expect(find.text('succeeded (42ms)'), findsNothing);
    expect(find.text('{"ok":true}'), findsNothing);
  });

  test('WorkflowThemeData implements value equality and barrel re-exports scene types', () {
    expect(WorkflowThemeData.light(), equals(WorkflowThemeData.light()));
    expect(WorkflowThemeData.light().hashCode, equals(WorkflowThemeData.light().hashCode));
    expect(WorkflowThemeData.light(), isNot(equals(WorkflowThemeData.dark())));

    // Confirm coim_diagram_scene types are re-exported directly from workflowviewer.dart.
    final pt = const DiagramPoint(1, 2);
    expect(pt.x, 1);
  });

  testWidgets('CoimWorkflowViewer supports .json, .asset, .memory, .file, didUpdateWidget, zoom/minimap, and ID-deduped selection', (tester) async {
    final docA = WorkflowDocument(
      id: 'wf_a',
      nodes: [WorkflowNode(id: 'n1', definitionId: 'trigger.webhook', title: 'Alpha')],
    );
    final docB = WorkflowDocument(
      id: 'wf_b',
      nodes: [WorkflowNode(id: 'n2', definitionId: 'action.http', title: 'Beta')],
    );
    final jsonA = const WorkflowJsonCodec().encode(docA);
    final jsonB = const WorkflowJsonCodec().encode(docB);

    final ctrl = CoimWorkflowViewerController();
    addTearDown(ctrl.dispose);

    final selectionEvents = <List<String>>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimWorkflowViewer.json(
            jsonA,
            controller: ctrl,
            showZoomControls: true,
            showMinimap: true,
            onSelectionChanged: (sel) => selectionEvents.add(sel.map((e) => e.id).toList()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(ctrl.hasDocument, isTrue);
    expect(ctrl.document?.id, 'wf_a');
    expect(find.byTooltip('Zoom in'), findsOneWidget);
    expect(find.byTooltip('Zoom out'), findsOneWidget);

    // ID-deduped onSelectionChanged: re-selecting the same ID should not fire twice.
    ctrl.selectElement('n1');
    ctrl.selectElement('n1');
    expect(selectionEvents, [['n1']]);

    // didUpdateWidget reloads source & updates theme.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimWorkflowViewer.json(
            jsonB,
            controller: ctrl,
            theme: WorkflowThemeData.dark(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(ctrl.document?.id, 'wf_b');
    expect(ctrl.theme, WorkflowThemeData.dark());

    // Asset loader with custom AssetBundle.
    final bundle = _MapAssetBundle({'wf.json': jsonA});
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimWorkflowViewer.asset('wf.json', assetBundle: bundle),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No workflow loaded.'), findsNothing);

    // Memory loader.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimWorkflowViewer.memory(Uint8List.fromList(utf8.encode(jsonB))),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Failed to load workflow:'), findsNothing);

    // File loader (use non-animating loadingBuilder so FakeAsync never spins on real dart:io).
    final tmp = await tester.runAsync(() => Directory.systemTemp.createTemp('wf_viewer_test_'));
    addTearDown(() async {
      if (tmp != null && tmp.existsSync()) {
        await tester.runAsync(() => tmp.delete(recursive: true));
      }
    });
    final file = File('${tmp!.path}/wf.json');
    await tester.runAsync(() => file.writeAsString(jsonA));
    final fileCtrl = CoimWorkflowViewerController();
    addTearDown(fileCtrl.dispose);
    await tester.pumpWidget(
      MaterialApp(
        key: const ValueKey('file-app'),
        home: Scaffold(
          body: CoimWorkflowViewer.file(
            file,
            controller: fileCtrl,
            loadingBuilder: (_) => const Text('LOADING_FILE'),
          ),
        ),
      ),
    );
    await tester.runAsync(() async {
      await fileCtrl.importFile(file);
    });
    await tester.pump();
    expect(fileCtrl.document?.id, 'wf_a');

    // Error builder + onError on invalid JSON.
    Object? capturedError;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimWorkflowViewer.json(
            '{bad json',
            errorBuilder: (_, e) => Text('ERR:$e'),
            onError: (e, _) => capturedError = e,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(capturedError, isNotNull);
    expect(find.textContaining('ERR:'), findsOneWidget);

    // Double dispose is safely guarded.
    final d = CoimWorkflowViewerController();
    d.dispose();
    d.dispose();
  });

  testWidgets('CoimWorkflowViewerController badges, focusElement, and emptyBuilder', (tester) async {
    final ctrl = CoimWorkflowViewerController();
    addTearDown(ctrl.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimWorkflowViewer.controller(
            controller: ctrl,
            emptyBuilder: (_) => const Text('Empty WF'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Empty WF'), findsOneWidget);

    ctrl.importDocument(
      WorkflowDocument(
        id: 'wf_badge',
        nodes: [WorkflowNode(id: 'n1', definitionId: 'trigger.webhook', title: 'Start')],
      ),
    );
    await tester.pumpAndSettle();
    expect(ctrl.focusElement('n1'), isTrue);
    final bid = ctrl.setBadge('n1', child: const Text('PIN'));
    await tester.pumpAndSettle();
    expect(find.text('PIN'), findsOneWidget);
    expect(ctrl.removeBadge(bid), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('PIN'), findsNothing);
    ctrl.setBadge('n1', child: const Text('TEMP'));
    await tester.pumpAndSettle();
    ctrl.clearAllBadges();
    await tester.pumpAndSettle();
    expect(find.text('TEMP'), findsNothing);
  });
}
