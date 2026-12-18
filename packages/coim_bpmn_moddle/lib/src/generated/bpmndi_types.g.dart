// GENERATED CODE - DO NOT MODIFY BY HAND.
// Package: BPMNDI (bpmndi)
// ignore_for_file: unused_import

import '../moddle/descriptor.dart';
import '../moddle/moddle.dart';
import '../moddle/moddle_element.dart';
import 'bioc_types.g.dart';
import 'bpmn_types.g.dart';
import 'camunda_types.g.dart';
import 'color_types.g.dart';
import 'dc_types.g.dart';
import 'di_types.g.dart';
import 'zeebe_types.g.dart';

enum BpmndiParticipantBandKind {
  topInitiating('top_initiating'),
  middleInitiating('middle_initiating'),
  bottomInitiating('bottom_initiating'),
  topNonInitiating('top_non_initiating'),
  middleNonInitiating('middle_non_initiating'),
  bottomNonInitiating('bottom_non_initiating');

  const BpmndiParticipantBandKind(this.xmlValue);
  final String xmlValue;

  static BpmndiParticipantBandKind? fromXml(String? value) {
    if (value == null) return null;
    for (final v in values) {
      if (v.xmlValue == value) return v;
    }
    return null;
  }
}

enum BpmndiMessageVisibleKind {
  initiating('initiating'),
  nonInitiating('non_initiating');

  const BpmndiMessageVisibleKind(this.xmlValue);
  final String xmlValue;

  static BpmndiMessageVisibleKind? fromXml(String? value) {
    if (value == null) return null;
    for (final v in values) {
      if (v.xmlValue == value) return v;
    }
    return null;
  }
}

class BpmndiBpmnDiagram extends ModdleElement implements DiDiagram {
  BpmndiBpmnDiagram({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  BpmndiBpmnPlane? get plane => get('plane') as BpmndiBpmnPlane?;
  set plane(BpmndiBpmnPlane? value) => set('plane', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  String? get documentation => get('documentation') as String?;
  @override
  set documentation(String? value) => set('documentation', value);
  @override
  double? get resolution => (get('resolution') as num?)?.toDouble();
  @override
  set resolution(double? value) => set('resolution', value);
  @override
  List<DiStyle> get ownedStyle => (get('ownedStyle') as List<Object?>).cast<DiStyle>();
  @override
  set ownedStyle(List<DiStyle> value) => set('ownedStyle', List<Object?>.of(value));
  List<BpmndiBpmnLabelStyle> get labelStyle => (get('labelStyle') as List<Object?>).cast<BpmndiBpmnLabelStyle>();
  set labelStyle(List<BpmndiBpmnLabelStyle> value) => set('labelStyle', List<Object?>.of(value));
  @override
  DiDiagramElement? get rootElement => get('rootElement') as DiDiagramElement?;
  @override
  set rootElement(DiDiagramElement? value) => set('rootElement', value);
}

class BpmndiBpmnPlane extends ModdleElement implements DiPlane {
  BpmndiBpmnPlane({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  DiExtension? get extensionValue => get('extension') as DiExtension?;
  @override
  set extensionValue(DiExtension? value) => set('extension', value);
  @override
  DiDiagram? get owningDiagram => get('owningDiagram') as DiDiagram?;
  @override
  set owningDiagram(DiDiagram? value) => set('owningDiagram', value);
  @override
  DiDiagramElement? get owningElement => get('owningElement') as DiDiagramElement?;
  @override
  set owningElement(DiDiagramElement? value) => set('owningElement', value);
  BpmnBaseElement? get bpmnElement => get('bpmnElement') as BpmnBaseElement?;
  set bpmnElement(BpmnBaseElement? value) => set('bpmnElement', value);
  @override
  DiStyle? get style => get('style') as DiStyle?;
  @override
  set style(DiStyle? value) => set('style', value);
  @override
  List<DiDiagramElement> get ownedElement => (get('ownedElement') as List<Object?>).cast<DiDiagramElement>();
  @override
  set ownedElement(List<DiDiagramElement> value) => set('ownedElement', List<Object?>.of(value));
  @override
  List<DiDiagramElement> get planeElement => (get('planeElement') as List<Object?>).cast<DiDiagramElement>();
  @override
  set planeElement(List<DiDiagramElement> value) => set('planeElement', List<Object?>.of(value));
  @override
  ModdleElement? get modelElement => get('modelElement') as ModdleElement?;
  @override
  set modelElement(ModdleElement? value) => set('modelElement', value);
}

class BpmndiBpmnShape extends ModdleElement implements DiLabeledShape {
  BpmndiBpmnShape({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  DiExtension? get extensionValue => get('extension') as DiExtension?;
  @override
  set extensionValue(DiExtension? value) => set('extension', value);
  @override
  DiDiagram? get owningDiagram => get('owningDiagram') as DiDiagram?;
  @override
  set owningDiagram(DiDiagram? value) => set('owningDiagram', value);
  @override
  DiDiagramElement? get owningElement => get('owningElement') as DiDiagramElement?;
  @override
  set owningElement(DiDiagramElement? value) => set('owningElement', value);
  BpmnBaseElement? get bpmnElement => get('bpmnElement') as BpmnBaseElement?;
  set bpmnElement(BpmnBaseElement? value) => set('bpmnElement', value);
  @override
  DiStyle? get style => get('style') as DiStyle?;
  @override
  set style(DiStyle? value) => set('style', value);
  @override
  List<DiDiagramElement> get ownedElement => (get('ownedElement') as List<Object?>).cast<DiDiagramElement>();
  @override
  set ownedElement(List<DiDiagramElement> value) => set('ownedElement', List<Object?>.of(value));
  @override
  DcBounds? get bounds => get('bounds') as DcBounds?;
  @override
  set bounds(DcBounds? value) => set('bounds', value);
  @override
  List<DiLabel> get ownedLabel => (get('ownedLabel') as List<Object?>).cast<DiLabel>();
  @override
  set ownedLabel(List<DiLabel> value) => set('ownedLabel', List<Object?>.of(value));
  bool? get isHorizontal => get('isHorizontal') as bool?;
  set isHorizontal(bool? value) => set('isHorizontal', value);
  bool? get isExpanded => get('isExpanded') as bool?;
  set isExpanded(bool? value) => set('isExpanded', value);
  bool? get isMarkerVisible => get('isMarkerVisible') as bool?;
  set isMarkerVisible(bool? value) => set('isMarkerVisible', value);
  BpmndiBpmnLabel? get label => get('label') as BpmndiBpmnLabel?;
  set label(BpmndiBpmnLabel? value) => set('label', value);
  bool? get isMessageVisible => get('isMessageVisible') as bool?;
  set isMessageVisible(bool? value) => set('isMessageVisible', value);
  BpmndiParticipantBandKind? get participantBandKind => BpmndiParticipantBandKind.fromXml(get('participantBandKind') as String?);
  set participantBandKind(BpmndiParticipantBandKind? value) => set('participantBandKind', value?.xmlValue);
  BpmndiBpmnShape? get choreographyActivityShape => get('choreographyActivityShape') as BpmndiBpmnShape?;
  set choreographyActivityShape(BpmndiBpmnShape? value) => set('choreographyActivityShape', value);
  @override
  ModdleElement? get modelElement => get('modelElement') as ModdleElement?;
  @override
  set modelElement(ModdleElement? value) => set('modelElement', value);
}

class BpmndiBpmnEdge extends ModdleElement implements DiLabeledEdge {
  BpmndiBpmnEdge({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  DiExtension? get extensionValue => get('extension') as DiExtension?;
  @override
  set extensionValue(DiExtension? value) => set('extension', value);
  @override
  DiDiagram? get owningDiagram => get('owningDiagram') as DiDiagram?;
  @override
  set owningDiagram(DiDiagram? value) => set('owningDiagram', value);
  @override
  DiDiagramElement? get owningElement => get('owningElement') as DiDiagramElement?;
  @override
  set owningElement(DiDiagramElement? value) => set('owningElement', value);
  BpmnBaseElement? get bpmnElement => get('bpmnElement') as BpmnBaseElement?;
  set bpmnElement(BpmnBaseElement? value) => set('bpmnElement', value);
  @override
  DiStyle? get style => get('style') as DiStyle?;
  @override
  set style(DiStyle? value) => set('style', value);
  @override
  List<DiDiagramElement> get ownedElement => (get('ownedElement') as List<Object?>).cast<DiDiagramElement>();
  @override
  set ownedElement(List<DiDiagramElement> value) => set('ownedElement', List<Object?>.of(value));
  DiDiagramElement? get sourceElement => get('sourceElement') as DiDiagramElement?;
  set sourceElement(DiDiagramElement? value) => set('sourceElement', value);
  DiDiagramElement? get targetElement => get('targetElement') as DiDiagramElement?;
  set targetElement(DiDiagramElement? value) => set('targetElement', value);
  @override
  List<DcPoint> get waypoint => (get('waypoint') as List<Object?>).cast<DcPoint>();
  @override
  set waypoint(List<DcPoint> value) => set('waypoint', List<Object?>.of(value));
  @override
  List<DiLabel> get ownedLabel => (get('ownedLabel') as List<Object?>).cast<DiLabel>();
  @override
  set ownedLabel(List<DiLabel> value) => set('ownedLabel', List<Object?>.of(value));
  BpmndiBpmnLabel? get label => get('label') as BpmndiBpmnLabel?;
  set label(BpmndiBpmnLabel? value) => set('label', value);
  BpmndiMessageVisibleKind? get messageVisibleKind => BpmndiMessageVisibleKind.fromXml(get('messageVisibleKind') as String?);
  set messageVisibleKind(BpmndiMessageVisibleKind? value) => set('messageVisibleKind', value?.xmlValue);
  @override
  ModdleElement? get modelElement => get('modelElement') as ModdleElement?;
  @override
  set modelElement(ModdleElement? value) => set('modelElement', value);
  @override
  DiDiagramElement? get source => get('source') as DiDiagramElement?;
  @override
  set source(DiDiagramElement? value) => set('source', value);
  @override
  DiDiagramElement? get target => get('target') as DiDiagramElement?;
  @override
  set target(DiDiagramElement? value) => set('target', value);
}

class BpmndiBpmnLabel extends ModdleElement implements DiLabel {
  BpmndiBpmnLabel({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  DiExtension? get extensionValue => get('extension') as DiExtension?;
  @override
  set extensionValue(DiExtension? value) => set('extension', value);
  @override
  DiDiagram? get owningDiagram => get('owningDiagram') as DiDiagram?;
  @override
  set owningDiagram(DiDiagram? value) => set('owningDiagram', value);
  @override
  DiDiagramElement? get owningElement => get('owningElement') as DiDiagramElement?;
  @override
  set owningElement(DiDiagramElement? value) => set('owningElement', value);
  @override
  ModdleElement? get modelElement => get('modelElement') as ModdleElement?;
  @override
  set modelElement(ModdleElement? value) => set('modelElement', value);
  BpmndiBpmnLabelStyle? get labelStyle => get('labelStyle') as BpmndiBpmnLabelStyle?;
  set labelStyle(BpmndiBpmnLabelStyle? value) => set('labelStyle', value);
  @override
  List<DiDiagramElement> get ownedElement => (get('ownedElement') as List<Object?>).cast<DiDiagramElement>();
  @override
  set ownedElement(List<DiDiagramElement> value) => set('ownedElement', List<Object?>.of(value));
  @override
  DcBounds? get bounds => get('bounds') as DcBounds?;
  @override
  set bounds(DcBounds? value) => set('bounds', value);
  @override
  DiStyle? get style => get('style') as DiStyle?;
  @override
  set style(DiStyle? value) => set('style', value);
}

class BpmndiBpmnLabelStyle extends ModdleElement implements DiStyle {
  BpmndiBpmnLabelStyle({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  DcFont? get font => get('font') as DcFont?;
  set font(DcFont? value) => set('font', value);
}

