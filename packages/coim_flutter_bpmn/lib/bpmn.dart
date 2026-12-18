/// Public Coim BPMN full SDK entrypoint (`package:coim_flutter_bpmn/bpmn.dart`).
///
/// Re-exports `package:coim_flutter_bpmnviewer/bpmnviewer.dart` plus the full
/// headless & Flutter BPMN 2.0.2 modeling, FEEL editing, Element Templates,
/// Camunda 7 / Zeebe properties, linting, diffing, auto-layout, and token
/// simulation SDK.
library;

export 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
export 'package:coim_diagram_core/coim_diagram_core.dart';
export 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
export 'package:coim_feel/coim_feel.dart';
export 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';

export 'src/controller/bpmn_extension_contracts.dart';
export 'src/controller/coim_bpmn_controller.dart';
export 'src/providers/camunda7_properties_provider.dart';
export 'src/providers/default_context_pad_provider.dart';
export 'src/providers/default_palette_provider.dart';
export 'src/providers/default_properties_provider.dart';
export 'src/providers/element_template_properties_provider.dart';
export 'src/providers/zeebe_properties_provider.dart';
export 'src/widgets/bpmn_context_pad.dart';
export 'src/widgets/bpmn_element_template_picker.dart';
export 'src/widgets/bpmn_feel_editor.dart';
export 'src/widgets/bpmn_lint_panel.dart';
export 'src/widgets/bpmn_palette.dart';
export 'src/widgets/bpmn_properties_panel.dart';
export 'src/widgets/bpmn_replace_menu.dart';
export 'src/widgets/bpmn_simulation_controls.dart';
export 'src/widgets/coim_bpmn_editor.dart';
