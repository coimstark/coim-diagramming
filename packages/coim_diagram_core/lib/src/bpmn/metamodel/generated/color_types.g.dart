// GENERATED CODE - DO NOT MODIFY BY HAND.
// Package: BPMN in Color (color)
// ignore_for_file: unused_import

import '../moddle/descriptor.dart';
import '../moddle/moddle.dart';
import '../moddle/moddle_element.dart';
import 'bioc_types.g.dart';
import 'bpmn_types.g.dart';
import 'bpmndi_types.g.dart';
import 'camunda_types.g.dart';
import 'dc_types.g.dart';
import 'di_types.g.dart';
import 'zeebe_types.g.dart';

extension ColorColoredLabelOnBpmndiBpmnLabel on BpmndiBpmnLabel {
  String? get colorColor => get('color:color') as String?;
  set colorColor(String? value) => set('color:color', value);
}

extension ColorColoredShapeOnBpmndiBpmnShape on BpmndiBpmnShape {
  String? get colorBackgroundColor => get('color:background-color') as String?;
  set colorBackgroundColor(String? value) => set('color:background-color', value);
  String? get colorBorderColor => get('color:border-color') as String?;
  set colorBorderColor(String? value) => set('color:border-color', value);
}

extension ColorColoredEdgeOnBpmndiBpmnEdge on BpmndiBpmnEdge {
  String? get colorBorderColor => get('color:border-color') as String?;
  set colorBorderColor(String? value) => set('color:border-color', value);
}

