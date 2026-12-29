// GENERATED CODE - DO NOT MODIFY BY HAND.
// Package: DI (di)
// ignore_for_file: unused_import

import '../moddle/descriptor.dart';
import '../moddle/moddle.dart';
import '../moddle/moddle_element.dart';
import 'bioc_types.g.dart';
import 'bpmn_types.g.dart';
import 'bpmndi_types.g.dart';
import 'camunda_types.g.dart';
import 'color_types.g.dart';
import 'dc_types.g.dart';
import 'zeebe_types.g.dart';

abstract interface class DiDiagramElement implements ModdleElement {
  String? get id;
  set id(String? value);
  DiExtension? get extensionValue;
  set extensionValue(DiExtension? value);
  DiDiagram? get owningDiagram;
  set owningDiagram(DiDiagram? value);
  DiDiagramElement? get owningElement;
  set owningElement(DiDiagramElement? value);
  ModdleElement? get modelElement;
  set modelElement(ModdleElement? value);
  DiStyle? get style;
  set style(DiStyle? value);
  List<DiDiagramElement> get ownedElement;
  set ownedElement(List<DiDiagramElement> value);
}

abstract interface class DiNode implements DiDiagramElement {
}

abstract interface class DiEdge implements DiDiagramElement {
  DiDiagramElement? get source;
  set source(DiDiagramElement? value);
  DiDiagramElement? get target;
  set target(DiDiagramElement? value);
  List<DcPoint> get waypoint;
  set waypoint(List<DcPoint> value);
}

abstract interface class DiDiagram implements ModdleElement {
  String? get id;
  set id(String? value);
  DiDiagramElement? get rootElement;
  set rootElement(DiDiagramElement? value);
  String? get name;
  set name(String? value);
  String? get documentation;
  set documentation(String? value);
  double? get resolution;
  set resolution(double? value);
  List<DiStyle> get ownedStyle;
  set ownedStyle(List<DiStyle> value);
}

abstract interface class DiShape implements DiNode {
  DcBounds? get bounds;
  set bounds(DcBounds? value);
}

abstract interface class DiPlane implements DiNode {
  List<DiDiagramElement> get planeElement;
  set planeElement(List<DiDiagramElement> value);
}

abstract interface class DiLabeledEdge implements DiEdge {
  List<DiLabel> get ownedLabel;
  set ownedLabel(List<DiLabel> value);
}

abstract interface class DiLabeledShape implements DiShape {
  List<DiLabel> get ownedLabel;
  set ownedLabel(List<DiLabel> value);
}

abstract interface class DiLabel implements DiNode {
  DcBounds? get bounds;
  set bounds(DcBounds? value);
}

abstract interface class DiStyle implements ModdleElement {
  String? get id;
  set id(String? value);
}

class DiExtension extends ModdleElement {
  DiExtension({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  List<ModdleElement> get values => (get('values') as List<Object?>).cast<ModdleElement>();
  set values(List<ModdleElement> value) => set('values', List<Object?>.of(value));
}

