import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_flutter_collab/coim_flutter_collab.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'presence bar, touch-aware painter, comments, and conflict banner render cleanly',
    (tester) async {
      final hub = InMemoryCollabHub();
      final txA = hub.registerClient('c_a');
      final txB = hub.registerClient('c_b');
      await txA.connect();
      await txB.connect();

      final sceneModel = DiagramScene();
      final shape = sceneModel.elementFactory.createShape(
        id: 'Node_1',
        type: 'box',
        x: 100,
        y: 100,
        width: 120,
        height: 80,
      );
      sceneModel.canvas.addShape(shape);

      final viewport = DiagramViewportController(
        canvas: sceneModel.canvas,
        eventBus: sceneModel.eventBus,
      );
      final sceneCtrl = DiagramSceneController(sceneModel);
      final session = CollabSessionController(
        documentId: 'doc_w',
        domain: 'generic',
        clientId: 'c_a',
        userId: 'alice',
        displayName: 'Alice',
        role: CollabRole.owner,
        transport: txA,
      );
      final bridge = CoimCollabCanvasBridge(
        session: session,
        viewport: viewport,
        selection: sceneModel.selection,
        scene: sceneCtrl,
      );

      hub.deliverToClient(
        'c_a',
        PresenceUpdateMessage(
          documentId: 'doc_w',
          presence: CollabPresenceState(
            clientId: 'c_b',
            userId: 'bob',
            displayName: 'Bob',
            colorHex: '#10B981',
            role: CollabRole.editor,
            deviceKind: CollabDeviceKind.touch,
            selectedElementIds: const <String>['Node_1'],
            updatedAtUtc: DateTime.now().toUtc(),
          ),
        ),
        allowFaults: false,
      );
      hub.deliverToClient(
        'c_a',
        CommentBroadcastMessage(
          documentId: 'doc_w',
          thread: CollabCommentThread(
            threadId: 'thr_1',
            documentId: 'doc_w',
            elementId: 'Node_1',
            comments: <CollabComment>[
              CollabComment(
                commentId: 'c1',
                authorUserId: 'bob',
                authorName: 'Bob',
                body: 'Looks crisp on tablet!',
                createdAtUtc: DateTime.now().toUtc(),
              ),
            ],
          ),
        ),
        allowFaults: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: <Widget>[
                CoimCollabParticipantBar(bridge: bridge),
                CoimCollabConflictBanner(bridge: bridge),
                Expanded(
                  child: DiagramViewerCanvasWidget(
                    diagramScene: sceneModel,
                    viewportController: viewport,
                    sceneController: sceneCtrl,
                    foregroundPainter: CoimCollabPresencePainter(
                      bridge: bridge,
                      viewport: viewport,
                      scene: sceneCtrl,
                    ),
                    overlayBuilder: (ctx, vp, sc) => CoimCollabCommentBadges(
                      bridge: bridge,
                      viewport: vp,
                      scene: sc,
                    ),
                  ),
                ),
                SizedBox(
                  height: 150,
                  child: CoimCollabCommentsPanel(bridge: bridge),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bob'), findsOneWidget);
      expect(find.textContaining('Looks crisp on tablet!'), findsOneWidget);
      expect(find.text('1'), findsOneWidget); // comment badge

      bridge.dispose();
      session.dispose();
      viewport.dispose();
      sceneCtrl.dispose();
      sceneModel.dispose();
      hub.dispose();
    },
  );
}
