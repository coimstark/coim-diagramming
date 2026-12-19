import 'package:coim_bpmn_collab/coim_bpmn_collab.dart';
import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';
import 'package:coim_erd_collab/coim_erd_collab.dart';
import 'package:coim_flutter_bpmn/bpmn.dart';
import 'package:coim_flutter_collab/coim_flutter_collab.dart';
import 'package:coim_flutter_erd/erd.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'sample_diagrams.dart';
import 'sample_sql_schemas.dart';

/// Live dual-client collaborative BPMN demo backed by an embedded loopback
/// [CollabServer] plus an optional live read-only monitoring viewer.
class CollabBpmnStudioPage extends StatefulWidget {
  const CollabBpmnStudioPage({
    super.key,
    required this.darkMode,
    this.monitorOnly = false,
  });

  final bool darkMode;
  final bool monitorOnly;

  @override
  State<CollabBpmnStudioPage> createState() => _CollabBpmnStudioPageState();
}

class _CollabBpmnStudioPageState extends State<CollabBpmnStudioPage> {
  CollabServer? _server;
  late CoimBpmnController _ctrlA;
  late CoimBpmnController _ctrlB;
  late CoimBpmnViewerController _monitorCtrl;
  BpmnCollabAdapter? _adapterA;
  BpmnCollabAdapter? _adapterB;
  WebSocketCollabTransport? _txA;
  WebSocketCollabTransport? _txB;
  WebSocketCollabTransport? _txM;
  CollabSessionController? _sessA;
  CollabSessionController? _sessB;
  CollabSessionController? _sessM;
  CollabReadOnlyBridge? _monitorBridge;
  CoimCollabCanvasBridge? _bridgeA;
  CoimCollabCanvasBridge? _bridgeB;
  CoimCollabCanvasBridge? _bridgeM;
  bool _ready = false;
  int _activeMobileTab = 0;
  bool _showComments = false;
  String? _error;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void didUpdateWidget(covariant CollabBpmnStudioPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.darkMode != widget.darkMode && _ready) {
      final theme = widget.darkMode ? BpmnThemeData.dark() : BpmnThemeData.light();
      _ctrlA.updateTheme(theme);
      _ctrlB.updateTheme(theme);
      _monitorCtrl.updateTheme(theme);
    }
  }

  Future<void> _bootstrap() async {
    try {
      final theme = widget.darkMode ? BpmnThemeData.dark() : BpmnThemeData.light();
      final xml = sampleBpmnDocuments.first.xml;
      _ctrlA = CoimBpmnController(theme: theme)..importXmlSync(xml);
      _ctrlB = CoimBpmnController(theme: theme)..importXmlSync(xml);
      _monitorCtrl = CoimBpmnViewerController(theme: theme)..importXmlSync(xml);

      final server = CollabServer(
        authProvider: StaticTokenAuthProvider(
          tokens: const <String, CollabAuthPrincipal>{
            'tok-alice': CollabAuthPrincipal(
              userId: 'alice',
              displayName: 'Alice',
              defaultRole: CollabRole.owner,
            ),
            'tok-bob': CollabAuthPrincipal(
              userId: 'bob',
              displayName: 'Bob',
              defaultRole: CollabRole.editor,
            ),
            'tok-monitor': CollabAuthPrincipal(
              userId: 'monitor',
              displayName: 'Ops Monitor',
              defaultRole: CollabRole.viewer,
            ),
          },
        ),
        validators: const <String, CollabServerDomainValidator>{
          'bpmn': BpmnCollabServerValidator(),
        },
      );
      await server.start(port: 0);
      if (_disposed || !mounted) {
        await server.stop();
        return;
      }
      _server = server;

      _adapterA = BpmnCollabAdapter(
        modeler: _ctrlA.modeler,
        documentId: 'studio_bpmn',
        clientId: 'client_alice',
        userId: 'alice',
      );
      _adapterB = BpmnCollabAdapter(
        modeler: _ctrlB.modeler,
        documentId: 'studio_bpmn',
        clientId: 'client_bob',
        userId: 'bob',
      );

      _txA = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-alice');
      _txB = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-bob');
      _txM = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-monitor');

      _sessA = CollabSessionController(
        documentId: 'studio_bpmn',
        domain: 'bpmn',
        clientId: 'client_alice',
        userId: 'alice',
        displayName: 'Alice',
        colorHex: '#2563EB',
        transport: _txA!,
        adapter: _adapterA,
      );
      _sessB = CollabSessionController(
        documentId: 'studio_bpmn',
        domain: 'bpmn',
        clientId: 'client_bob',
        userId: 'bob',
        displayName: 'Bob',
        colorHex: '#10B981',
        transport: _txB!,
        adapter: _adapterB,
      );
      _sessM = CollabSessionController(
        documentId: 'studio_bpmn',
        domain: 'bpmn',
        clientId: 'client_monitor',
        userId: 'monitor',
        displayName: 'Ops Monitor',
        colorHex: '#F59E0B',
        role: CollabRole.viewer,
        transport: _txM!,
      );
      _monitorBridge = CollabReadOnlyBridge(
        session: _sessM!,
        onSnapshot: (snap) {
          if (mounted) _monitorCtrl.importXmlSync(snap.serializedDocument);
        },
      );

      await _sessA!.connect();
      await _sessB!.connect();
      await _sessM!.connect();
      if (_disposed || !mounted) {
        await server.stop();
        return;
      }

      _bridgeA = CoimCollabCanvasBridge(
        session: _sessA!,
        viewport: _ctrlA.viewport,
        selection: _ctrlA.modeler.selection,
        scene: _ctrlA.scene,
      );
      _bridgeB = CoimCollabCanvasBridge(
        session: _sessB!,
        viewport: _ctrlB.viewport,
        selection: _ctrlB.modeler.selection,
        scene: _ctrlB.scene,
      );
      _bridgeM = CoimCollabCanvasBridge(
        session: _sessM!,
        viewport: _monitorCtrl.viewport,
        selection: _monitorCtrl.selection,
        scene: _monitorCtrl.scene,
      );

      if (mounted) setState(() => _ready = true);
    } catch (err) {
      if (mounted) setState(() => _error = '$err');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _bridgeA?.dispose();
    _bridgeB?.dispose();
    _bridgeM?.dispose();
    _monitorBridge?.dispose();
    _sessA?.dispose();
    _sessB?.dispose();
    _sessM?.dispose();
    _adapterA?.dispose();
    _adapterB?.dispose();
    _txA?.dispose();
    _txB?.dispose();
    _txM?.dispose();
    _ctrlA.dispose();
    _ctrlB.dispose();
    _monitorCtrl.dispose();
    _server?.stop();
    super.dispose();
  }

  void _simulateEditorEdit() {
    final el = _ctrlA.modeler.elementRegistry.getAll().firstWhere(
          (e) => e.type == 'bpmn:UserTask' || e.type == 'bpmn:Task',
          orElse: () => _ctrlA.modeler.elementRegistry.get('StartEvent_1')!,
        );
    final seq = (_sessA?.revision ?? 0) + 1;
    _ctrlA.modeler.modeling.updateProperties(
      el,
      <String, Object?>{'name': 'Live Update #$seq'},
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(child: Text('Collaboration failed to start: $_error'));
    }
    if (!_ready) {
      return const Center(child: CircularProgressIndicator.adaptive());
    }

    if (widget.monitorOnly) {
      return Column(
        children: <Widget>[
          CoimCollabParticipantBar(
            bridge: _bridgeM!,
            onToggleComments: () => setState(() => _showComments = !_showComments),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: <Widget>[
                const Expanded(
                  child: Text(
                    'Read-only CoimBpmnViewer subscribed to authoritative live updates (zero editing UI).',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
                FilledButton.tonalIcon(
                  icon: const Icon(Icons.bolt, size: 16),
                  label: const Text('Push Remote Edit'),
                  onPressed: _simulateEditorEdit,
                ),
              ],
            ),
          ),
          Expanded(
            child: Row(
              children: <Widget>[
                Expanded(
                  child: CoimBpmnViewer.controller(
                    controller: _monitorCtrl,
                    foregroundPainter: CoimCollabPresencePainter(
                      bridge: _bridgeM!,
                      viewport: _monitorCtrl.viewport,
                      scene: _monitorCtrl.scene,
                    ),
                    overlayBuilder: (_, vp, sc) => CoimCollabCommentBadges(
                      bridge: _bridgeM!,
                      viewport: vp,
                      scene: sc,
                    ),
                  ),
                ),
                if (_showComments)
                  SizedBox(
                    width: 280,
                    child: CoimCollabCommentsPanel(bridge: _bridgeM!),
                  ),
              ],
            ),
          ),
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 960;
        final paneA = _buildBpmnPane('Alice (Owner)', _ctrlA, _bridgeA!);
        final paneB = _buildBpmnPane('Bob (Editor)', _ctrlB, _bridgeB!);
        if (wide) {
          return Row(
            children: <Widget>[
              Expanded(child: paneA),
              const VerticalDivider(width: 1),
              Expanded(child: paneB),
            ],
          );
        }
        return Column(
          children: <Widget>[
            SegmentedButton<int>(
              segments: const <ButtonSegment<int>>[
                ButtonSegment(value: 0, label: Text('Alice (Owner)')),
                ButtonSegment(value: 1, label: Text('Bob (Editor)')),
              ],
              selected: <int>{_activeMobileTab},
              onSelectionChanged: (s) => setState(() => _activeMobileTab = s.first),
            ),
            Expanded(child: _activeMobileTab == 0 ? paneA : paneB),
          ],
        );
      },
    );
  }

  Widget _buildBpmnPane(
    String label,
    CoimBpmnController ctrl,
    CoimCollabCanvasBridge bridge,
  ) {
    return Column(
      children: <Widget>[
        CoimCollabParticipantBar(
          bridge: bridge,
          onToggleOffline: () => bridge.session.setOffline(!bridge.session.isOffline),
          onToggleComments: () => setState(() => _showComments = !_showComments),
        ),
        CoimCollabConflictBanner(bridge: bridge),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(label, style: Theme.of(context).textTheme.labelMedium),
          ),
        ),
        Expanded(
          child: Row(
            children: <Widget>[
              Expanded(
                child: CoimBpmnEditor(
                  controller: ctrl,
                  showPropertiesPanel: false,
                  canvasForegroundPainter: CoimCollabPresencePainter(
                    bridge: bridge,
                    viewport: ctrl.viewport,
                    scene: ctrl.scene,
                  ),
                  canvasOverlayBuilder: (_, vp, sc) => CoimCollabCommentBadges(
                    bridge: bridge,
                    viewport: vp,
                    scene: sc,
                  ),
                ),
              ),
              if (_showComments)
                SizedBox(
                  width: 240,
                  child: CoimCollabCommentsPanel(bridge: bridge),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Live dual-client collaborative ERD demo over an embedded loopback [CollabServer].
class CollabErdStudioPage extends StatefulWidget {
  const CollabErdStudioPage({super.key, required this.darkMode});

  final bool darkMode;

  @override
  State<CollabErdStudioPage> createState() => _CollabErdStudioPageState();
}

class _CollabErdStudioPageState extends State<CollabErdStudioPage> {
  CollabServer? _server;
  late CoimErdController _ctrlA;
  late CoimErdController _ctrlB;
  ErdCollabAdapter? _adapterA;
  ErdCollabAdapter? _adapterB;
  WebSocketCollabTransport? _txA;
  WebSocketCollabTransport? _txB;
  CollabSessionController? _sessA;
  CollabSessionController? _sessB;
  CoimCollabCanvasBridge? _bridgeA;
  CoimCollabCanvasBridge? _bridgeB;
  bool _ready = false;
  bool _disposed = false;
  String? _error;
  int _mobileTab = 0;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void didUpdateWidget(covariant CollabErdStudioPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.darkMode != widget.darkMode && _ready) {
      final theme = widget.darkMode ? ErdThemeData.dark() : ErdThemeData.light();
      _ctrlA.updateTheme(theme);
      _ctrlB.updateTheme(theme);
    }
  }

  Future<void> _bootstrap() async {
    try {
      final theme = widget.darkMode ? ErdThemeData.dark() : ErdThemeData.light();
      final sample = sampleSqlSchemas.first;
      _ctrlA = CoimErdController(theme: theme)
        ..importSql(sample.sql, dialect: sample.dialect, documentName: sample.title);
      _ctrlB = CoimErdController(theme: theme)
        ..importSql(sample.sql, dialect: sample.dialect, documentName: sample.title);

      final server = CollabServer(
        authProvider: StaticTokenAuthProvider(
          tokens: const <String, CollabAuthPrincipal>{
            'tok-a': CollabAuthPrincipal(
              userId: 'alice',
              displayName: 'Alice',
              defaultRole: CollabRole.owner,
            ),
            'tok-b': CollabAuthPrincipal(
              userId: 'bob',
              displayName: 'Bob',
              defaultRole: CollabRole.editor,
            ),
          },
        ),
        validators: const <String, CollabServerDomainValidator>{
          'erd': ErdCollabServerValidator(),
        },
      );
      await server.start(port: 0);
      if (_disposed || !mounted) {
        await server.stop();
        return;
      }
      _server = server;

      _adapterA = ErdCollabAdapter(
        modeler: _ctrlA.modeler,
        documentId: 'studio_erd',
        clientId: 'erd_alice',
        userId: 'alice',
      );
      _adapterB = ErdCollabAdapter(
        modeler: _ctrlB.modeler,
        documentId: 'studio_erd',
        clientId: 'erd_bob',
        userId: 'bob',
      );
      _txA = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-a');
      _txB = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-b');
      _sessA = CollabSessionController(
        documentId: 'studio_erd',
        domain: 'erd',
        clientId: 'erd_alice',
        userId: 'alice',
        displayName: 'Alice',
        colorHex: '#2563EB',
        transport: _txA!,
        adapter: _adapterA,
      );
      _sessB = CollabSessionController(
        documentId: 'studio_erd',
        domain: 'erd',
        clientId: 'erd_bob',
        userId: 'bob',
        displayName: 'Bob',
        colorHex: '#8B5CF6',
        transport: _txB!,
        adapter: _adapterB,
      );
      await _sessA!.connect();
      await _sessB!.connect();
      if (_disposed || !mounted) {
        await server.stop();
        return;
      }

      _bridgeA = CoimCollabCanvasBridge(
        session: _sessA!,
        viewport: _ctrlA.viewport,
        selection: _ctrlA.selection,
        scene: _ctrlA.scene,
      );
      _bridgeB = CoimCollabCanvasBridge(
        session: _sessB!,
        viewport: _ctrlB.viewport,
        selection: _ctrlB.selection,
        scene: _ctrlB.scene,
      );
      if (mounted) setState(() => _ready = true);
    } catch (err) {
      if (mounted) setState(() => _error = '$err');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _bridgeA?.dispose();
    _bridgeB?.dispose();
    _sessA?.dispose();
    _sessB?.dispose();
    _adapterA?.dispose();
    _adapterB?.dispose();
    _txA?.dispose();
    _txB?.dispose();
    _ctrlA.dispose();
    _ctrlB.dispose();
    _server?.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(child: Text('ERD Collaboration failed to start: $_error'));
    }
    if (!_ready) {
      return const Center(child: CircularProgressIndicator.adaptive());
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 960;
        final paneA = _buildErdPane('Alice (Owner)', _ctrlA, _bridgeA!);
        final paneB = _buildErdPane('Bob (Editor)', _ctrlB, _bridgeB!);
        if (wide) {
          return Row(
            children: <Widget>[
              Expanded(child: paneA),
              const VerticalDivider(width: 1),
              Expanded(child: paneB),
            ],
          );
        }
        return Column(
          children: <Widget>[
            SegmentedButton<int>(
              segments: const <ButtonSegment<int>>[
                ButtonSegment(value: 0, label: Text('Alice')),
                ButtonSegment(value: 1, label: Text('Bob')),
              ],
              selected: <int>{_mobileTab},
              onSelectionChanged: (s) => setState(() => _mobileTab = s.first),
            ),
            Expanded(child: _mobileTab == 0 ? paneA : paneB),
          ],
        );
      },
    );
  }

  Widget _buildErdPane(
    String label,
    CoimErdController ctrl,
    CoimCollabCanvasBridge bridge,
  ) {
    return Column(
      children: <Widget>[
        CoimCollabParticipantBar(
          bridge: bridge,
          onToggleOffline: () => bridge.session.setOffline(!bridge.session.isOffline),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(label, style: Theme.of(context).textTheme.labelMedium),
          ),
        ),
        Expanded(
          child: CoimErdEditor(
            controller: ctrl,
            showInspector: false,
            showMinimap: false,
            canvasForegroundPainter: CoimCollabPresencePainter(
              bridge: bridge,
              viewport: ctrl.viewport,
              scene: ctrl.scene,
            ),
          ),
        ),
      ],
    );
  }
}
