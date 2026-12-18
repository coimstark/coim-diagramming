import 'package:diagram_core/diagram_core.dart';

/// Active interactive tool in [DiagramInteractionController].
enum DiagramToolMode {
  select,
  hand,
  lasso,
  connect,
  space,
  create,
}

/// Callback constructing a new [DiagramShape] centered/placed at [position].
typedef DiagramShapeCreateFactory = DiagramShape Function(
  DiagramPoint position,
);
