// GENERATED CODE - DO NOT MODIFY BY HAND.
// Package: DC (dc)
// ignore_for_file: unused_import

import '../moddle/descriptor.dart';
import '../moddle/moddle.dart';
import '../moddle/moddle_element.dart';
import 'bioc_types.g.dart';
import 'bpmn_types.g.dart';
import 'bpmndi_types.g.dart';
import 'camunda_types.g.dart';
import 'color_types.g.dart';
import 'di_types.g.dart';
import 'zeebe_types.g.dart';

class DcBoolean extends ModdleElement {
  DcBoolean({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

}

class DcInteger extends ModdleElement {
  DcInteger({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

}

class DcReal extends ModdleElement {
  DcReal({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

}

class DcString extends ModdleElement {
  DcString({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

}

class DcFont extends ModdleElement {
  DcFont({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  double? get size => (get('size') as num?)?.toDouble();
  set size(double? value) => set('size', value);
  bool? get isBold => get('isBold') as bool?;
  set isBold(bool? value) => set('isBold', value);
  bool? get isItalic => get('isItalic') as bool?;
  set isItalic(bool? value) => set('isItalic', value);
  bool? get isUnderline => get('isUnderline') as bool?;
  set isUnderline(bool? value) => set('isUnderline', value);
  bool? get isStrikeThrough => get('isStrikeThrough') as bool?;
  set isStrikeThrough(bool? value) => set('isStrikeThrough', value);
}

class DcPoint extends ModdleElement {
  DcPoint({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  double? get x => (get('x') as num?)?.toDouble();
  set x(double? value) => set('x', value);
  double? get y => (get('y') as num?)?.toDouble();
  set y(double? value) => set('y', value);
}

class DcBounds extends ModdleElement {
  DcBounds({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  double? get x => (get('x') as num?)?.toDouble();
  set x(double? value) => set('x', value);
  double? get y => (get('y') as num?)?.toDouble();
  set y(double? value) => set('y', value);
  double? get width => (get('width') as num?)?.toDouble();
  set width(double? value) => set('width', value);
  double? get height => (get('height') as num?)?.toDouble();
  set height(double? value) => set('height', value);
}

