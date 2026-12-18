import 'package:diagram_core/diagram_core.dart';
import 'package:diagram_flutter/diagram_flutter.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Use Case 3: Generic Flutter diagram editing without any BPMN dependency.
void main() {
  runApp(const MaterialApp(home: GenericDiagramDemo()));
}

class GenericDiagramDemo extends StatefulWidget {
  const GenericDiagramDemo({super.key});

  @override
  State<GenericDiagramDemo> createState() => _GenericDiagramDemoState();
}

class _GenericDiagramDemoState extends State<GenericDiagramDemo> {
  late final Diagram _diagram;
  late final DiagramViewportController _viewport;
  late final DiagramSceneController _scene;
  late final DiagramInteractionController _interaction;

  @override
  void initState() {
    super.initState();
    _diagram = Diagram();
    final root = DiagramRoot(id: 'root');
    _diagram.canvas.setRootElement(root);

    final a = _diagram.modeling.createShape(
      DiagramShape(
        id: 'A',
        type: 'custom:box',
        width: 110,
        height: 56,
        metadata: <String, Object?>{'label': 'Source'},
      ),
      const DiagramPoint(140, 140),
      root,
    );
    final b = _diagram.modeling.createShape(
      DiagramShape(
        id: 'B',
        type: 'custom:box',
        width: 110,
        height: 56,
        metadata: <String, Object?>{'label': 'Sink'},
      ),
      const DiagramPoint(360, 140),
      root,
    );
    _diagram.modeling.connect(a, b);

    _viewport = DiagramViewportController(canvas: _diagram.canvas);
    _scene = DiagramSceneController(_diagram);
    _interaction = DiagramInteractionController(
      diagram: _diagram,
      scene: _scene,
      viewport: _viewport,
    );
  }

  @override
  void dispose() {
    _interaction.dispose();
    _scene.dispose();
    _viewport.dispose();
    _diagram.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Generic diagram_flutter Canvas')),
      body: DiagramCanvasWidget(
        diagram: _diagram,
        viewportController: _viewport,
        sceneController: _scene,
        interactionController: _interaction,
      ),
    );
  }
}
