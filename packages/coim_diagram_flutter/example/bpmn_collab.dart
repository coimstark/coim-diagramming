import 'package:coim_diagram_flutter/bpmn_collab.dart';
import 'package:coim_diagram_flutter/bpmn_editor.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Connects a BPMN editor to a running `coim_collab_server`.
void main() => runApp(const MaterialApp(home: SharedEditor()));

class SharedEditor extends StatefulWidget {
  const SharedEditor({super.key});

  @override
  State<SharedEditor> createState() => _SharedEditorState();
}

class _SharedEditorState extends State<SharedEditor> {
  final _controller = CoimBpmnController()..createDiagram();
  late final BpmnCollabAdapter _adapter;
  late final WebSocketCollabTransport _transport;
  late final CollabSessionController _session;
  late final CoimCollabCanvasBridge _bridge;

  @override
  void initState() {
    super.initState();
    _adapter = BpmnCollabAdapter(
      modeler: _controller.modeler,
      documentId: 'order-process',
      clientId: 'alice-laptop',
      userId: 'alice',
    );
    _transport = WebSocketCollabTransport(
      uri: Uri.parse('ws://127.0.0.1:8080/collab'),
      authToken: const String.fromEnvironment('COLLAB_TOKEN'),
    );
    _session = CollabSessionController(
      documentId: 'order-process',
      domain: 'bpmn',
      clientId: 'alice-laptop',
      userId: 'alice',
      displayName: 'Alice',
      colorHex: '#2563EB',
      transport: _transport,
      adapter: _adapter,
    );
    _bridge = CoimCollabCanvasBridge(
      session: _session,
      viewport: _controller.viewport,
      selection: _controller.modeler.selection,
      scene: _controller.scene,
    );
    _session.connect();
  }

  @override
  void dispose() {
    _bridge.dispose();
    _session.dispose();
    _adapter.dispose();
    _transport.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: <Widget>[
        CoimCollabParticipantBar(bridge: _bridge),
        Expanded(child: CoimBpmnEditor(controller: _controller)),
      ],
    ),
  );
}
