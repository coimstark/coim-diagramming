// GENERATED CODE - DO NOT MODIFY BY HAND.
// Package: BPMN20 (bpmn)
// ignore_for_file: unused_import

import '../moddle/descriptor.dart';
import '../moddle/moddle.dart';
import '../moddle/moddle_element.dart';
import 'bioc_types.g.dart';
import 'bpmndi_types.g.dart';
import 'camunda_types.g.dart';
import 'color_types.g.dart';
import 'dc_types.g.dart';
import 'di_types.g.dart';
import 'zeebe_types.g.dart';

enum BpmnProcessType {
  none('None'),
  public('Public'),
  private('Private');

  const BpmnProcessType(this.xmlValue);
  final String xmlValue;

  static BpmnProcessType? fromXml(String? value) {
    if (value == null) return null;
    for (final v in values) {
      if (v.xmlValue == value) return v;
    }
    return null;
  }
}

enum BpmnGatewayDirection {
  unspecified('Unspecified'),
  converging('Converging'),
  diverging('Diverging'),
  mixed('Mixed');

  const BpmnGatewayDirection(this.xmlValue);
  final String xmlValue;

  static BpmnGatewayDirection? fromXml(String? value) {
    if (value == null) return null;
    for (final v in values) {
      if (v.xmlValue == value) return v;
    }
    return null;
  }
}

enum BpmnEventBasedGatewayType {
  parallel('Parallel'),
  exclusive('Exclusive');

  const BpmnEventBasedGatewayType(this.xmlValue);
  final String xmlValue;

  static BpmnEventBasedGatewayType? fromXml(String? value) {
    if (value == null) return null;
    for (final v in values) {
      if (v.xmlValue == value) return v;
    }
    return null;
  }
}

enum BpmnRelationshipDirection {
  none('None'),
  forward('Forward'),
  backward('Backward'),
  both('Both');

  const BpmnRelationshipDirection(this.xmlValue);
  final String xmlValue;

  static BpmnRelationshipDirection? fromXml(String? value) {
    if (value == null) return null;
    for (final v in values) {
      if (v.xmlValue == value) return v;
    }
    return null;
  }
}

enum BpmnItemKind {
  physical('Physical'),
  information('Information');

  const BpmnItemKind(this.xmlValue);
  final String xmlValue;

  static BpmnItemKind? fromXml(String? value) {
    if (value == null) return null;
    for (final v in values) {
      if (v.xmlValue == value) return v;
    }
    return null;
  }
}

enum BpmnChoreographyLoopType {
  none('None'),
  standard('Standard'),
  multiInstanceSequential('MultiInstanceSequential'),
  multiInstanceParallel('MultiInstanceParallel');

  const BpmnChoreographyLoopType(this.xmlValue);
  final String xmlValue;

  static BpmnChoreographyLoopType? fromXml(String? value) {
    if (value == null) return null;
    for (final v in values) {
      if (v.xmlValue == value) return v;
    }
    return null;
  }
}

enum BpmnAssociationDirection {
  none('None'),
  one('One'),
  both('Both');

  const BpmnAssociationDirection(this.xmlValue);
  final String xmlValue;

  static BpmnAssociationDirection? fromXml(String? value) {
    if (value == null) return null;
    for (final v in values) {
      if (v.xmlValue == value) return v;
    }
    return null;
  }
}

enum BpmnMultiInstanceBehavior {
  none('None'),
  one('One'),
  all('All'),
  complex('Complex');

  const BpmnMultiInstanceBehavior(this.xmlValue);
  final String xmlValue;

  static BpmnMultiInstanceBehavior? fromXml(String? value) {
    if (value == null) return null;
    for (final v in values) {
      if (v.xmlValue == value) return v;
    }
    return null;
  }
}

enum BpmnAdHocOrdering {
  parallel('Parallel'),
  sequential('Sequential');

  const BpmnAdHocOrdering(this.xmlValue);
  final String xmlValue;

  static BpmnAdHocOrdering? fromXml(String? value) {
    if (value == null) return null;
    for (final v in values) {
      if (v.xmlValue == value) return v;
    }
    return null;
  }
}

class BpmnInterface extends ModdleElement implements BpmnRootElement {
  BpmnInterface({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  List<BpmnOperation> get operations => (get('operations') as List<Object?>).cast<BpmnOperation>();
  set operations(List<BpmnOperation> value) => set('operations', List<Object?>.of(value));
  String? get implementationRef => get('implementationRef') as String?;
  set implementationRef(String? value) => set('implementationRef', value);
}

class BpmnOperation extends ModdleElement implements BpmnBaseElement {
  BpmnOperation({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  BpmnMessage? get inMessageRef => get('inMessageRef') as BpmnMessage?;
  set inMessageRef(BpmnMessage? value) => set('inMessageRef', value);
  BpmnMessage? get outMessageRef => get('outMessageRef') as BpmnMessage?;
  set outMessageRef(BpmnMessage? value) => set('outMessageRef', value);
  List<BpmnError> get errorRef => (get('errorRef') as List<Object?>).cast<BpmnError>();
  set errorRef(List<BpmnError> value) => set('errorRef', List<Object?>.of(value));
  String? get implementationRef => get('implementationRef') as String?;
  set implementationRef(String? value) => set('implementationRef', value);
}

class BpmnEndPoint extends ModdleElement implements BpmnRootElement {
  BpmnEndPoint({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
}

class BpmnAuditing extends ModdleElement implements BpmnBaseElement {
  BpmnAuditing({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
}

class BpmnGlobalTask extends ModdleElement implements BpmnCallableElement {
  BpmnGlobalTask({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnInputOutputSpecification? get ioSpecification => get('ioSpecification') as BpmnInputOutputSpecification?;
  @override
  set ioSpecification(BpmnInputOutputSpecification? value) => set('ioSpecification', value);
  @override
  List<BpmnInterface> get supportedInterfaceRef => (get('supportedInterfaceRef') as List<Object?>).cast<BpmnInterface>();
  @override
  set supportedInterfaceRef(List<BpmnInterface> value) => set('supportedInterfaceRef', List<Object?>.of(value));
  @override
  List<BpmnInputOutputBinding> get ioBinding => (get('ioBinding') as List<Object?>).cast<BpmnInputOutputBinding>();
  @override
  set ioBinding(List<BpmnInputOutputBinding> value) => set('ioBinding', List<Object?>.of(value));
  List<BpmnResourceRole> get resources => (get('resources') as List<Object?>).cast<BpmnResourceRole>();
  set resources(List<BpmnResourceRole> value) => set('resources', List<Object?>.of(value));
}

class BpmnMonitoring extends ModdleElement implements BpmnBaseElement {
  BpmnMonitoring({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
}

class BpmnPerformer extends ModdleElement implements BpmnResourceRole {
  BpmnPerformer({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  BpmnResource? get resourceRef => get('resourceRef') as BpmnResource?;
  @override
  set resourceRef(BpmnResource? value) => set('resourceRef', value);
  @override
  List<BpmnResourceParameterBinding> get resourceParameterBindings => (get('resourceParameterBindings') as List<Object?>).cast<BpmnResourceParameterBinding>();
  @override
  set resourceParameterBindings(List<BpmnResourceParameterBinding> value) => set('resourceParameterBindings', List<Object?>.of(value));
  @override
  BpmnResourceAssignmentExpression? get resourceAssignmentExpression => get('resourceAssignmentExpression') as BpmnResourceAssignmentExpression?;
  @override
  set resourceAssignmentExpression(BpmnResourceAssignmentExpression? value) => set('resourceAssignmentExpression', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
}

class BpmnProcess extends ModdleElement implements BpmnFlowElementsContainer, BpmnCallableElement {
  BpmnProcess({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnInputOutputSpecification? get ioSpecification => get('ioSpecification') as BpmnInputOutputSpecification?;
  @override
  set ioSpecification(BpmnInputOutputSpecification? value) => set('ioSpecification', value);
  @override
  List<BpmnInterface> get supportedInterfaceRef => (get('supportedInterfaceRef') as List<Object?>).cast<BpmnInterface>();
  @override
  set supportedInterfaceRef(List<BpmnInterface> value) => set('supportedInterfaceRef', List<Object?>.of(value));
  @override
  List<BpmnInputOutputBinding> get ioBinding => (get('ioBinding') as List<Object?>).cast<BpmnInputOutputBinding>();
  @override
  set ioBinding(List<BpmnInputOutputBinding> value) => set('ioBinding', List<Object?>.of(value));
  BpmnProcessType? get processType => BpmnProcessType.fromXml(get('processType') as String?);
  set processType(BpmnProcessType? value) => set('processType', value?.xmlValue);
  bool? get isClosed => get('isClosed') as bool?;
  set isClosed(bool? value) => set('isClosed', value);
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  set auditing(BpmnAuditing? value) => set('auditing', value);
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  List<BpmnProperty> get properties => (get('properties') as List<Object?>).cast<BpmnProperty>();
  set properties(List<BpmnProperty> value) => set('properties', List<Object?>.of(value));
  @override
  List<BpmnLaneSet> get laneSets => (get('laneSets') as List<Object?>).cast<BpmnLaneSet>();
  @override
  set laneSets(List<BpmnLaneSet> value) => set('laneSets', List<Object?>.of(value));
  @override
  List<BpmnFlowElement> get flowElements => (get('flowElements') as List<Object?>).cast<BpmnFlowElement>();
  @override
  set flowElements(List<BpmnFlowElement> value) => set('flowElements', List<Object?>.of(value));
  List<BpmnArtifact> get artifacts => (get('artifacts') as List<Object?>).cast<BpmnArtifact>();
  set artifacts(List<BpmnArtifact> value) => set('artifacts', List<Object?>.of(value));
  List<BpmnResourceRole> get resources => (get('resources') as List<Object?>).cast<BpmnResourceRole>();
  set resources(List<BpmnResourceRole> value) => set('resources', List<Object?>.of(value));
  List<BpmnCorrelationSubscription> get correlationSubscriptions => (get('correlationSubscriptions') as List<Object?>).cast<BpmnCorrelationSubscription>();
  set correlationSubscriptions(List<BpmnCorrelationSubscription> value) => set('correlationSubscriptions', List<Object?>.of(value));
  List<BpmnProcess> get supports => (get('supports') as List<Object?>).cast<BpmnProcess>();
  set supports(List<BpmnProcess> value) => set('supports', List<Object?>.of(value));
  BpmnCollaboration? get definitionalCollaborationRef => get('definitionalCollaborationRef') as BpmnCollaboration?;
  set definitionalCollaborationRef(BpmnCollaboration? value) => set('definitionalCollaborationRef', value);
  bool? get isExecutable => get('isExecutable') as bool?;
  set isExecutable(bool? value) => set('isExecutable', value);
}

class BpmnLaneSet extends ModdleElement implements BpmnBaseElement {
  BpmnLaneSet({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
}

class BpmnLane extends ModdleElement implements BpmnBaseElement {
  BpmnLane({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  BpmnBaseElement? get partitionElementRef => get('partitionElementRef') as BpmnBaseElement?;
  set partitionElementRef(BpmnBaseElement? value) => set('partitionElementRef', value);
  BpmnBaseElement? get partitionElement => get('partitionElement') as BpmnBaseElement?;
  set partitionElement(BpmnBaseElement? value) => set('partitionElement', value);
  List<BpmnFlowNode> get flowNodeRef => (get('flowNodeRef') as List<Object?>).cast<BpmnFlowNode>();
  set flowNodeRef(List<BpmnFlowNode> value) => set('flowNodeRef', List<Object?>.of(value));
  BpmnLaneSet? get childLaneSet => get('childLaneSet') as BpmnLaneSet?;
  set childLaneSet(BpmnLaneSet? value) => set('childLaneSet', value);
}

class BpmnGlobalManualTask extends ModdleElement implements BpmnGlobalTask {
  BpmnGlobalManualTask({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnInputOutputSpecification? get ioSpecification => get('ioSpecification') as BpmnInputOutputSpecification?;
  @override
  set ioSpecification(BpmnInputOutputSpecification? value) => set('ioSpecification', value);
  @override
  List<BpmnInterface> get supportedInterfaceRef => (get('supportedInterfaceRef') as List<Object?>).cast<BpmnInterface>();
  @override
  set supportedInterfaceRef(List<BpmnInterface> value) => set('supportedInterfaceRef', List<Object?>.of(value));
  @override
  List<BpmnInputOutputBinding> get ioBinding => (get('ioBinding') as List<Object?>).cast<BpmnInputOutputBinding>();
  @override
  set ioBinding(List<BpmnInputOutputBinding> value) => set('ioBinding', List<Object?>.of(value));
  @override
  List<BpmnResourceRole> get resources => (get('resources') as List<Object?>).cast<BpmnResourceRole>();
  @override
  set resources(List<BpmnResourceRole> value) => set('resources', List<Object?>.of(value));
}

class BpmnManualTask extends ModdleElement implements BpmnTask {
  BpmnManualTask({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get incoming => (get('incoming') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set incoming(List<BpmnSequenceFlow> value) => set('incoming', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get outgoing => (get('outgoing') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set outgoing(List<BpmnSequenceFlow> value) => set('outgoing', List<Object?>.of(value));
  @override
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  @override
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  @override
  bool? get isForCompensation => get('isForCompensation') as bool?;
  @override
  set isForCompensation(bool? value) => set('isForCompensation', value);
  @override
  BpmnSequenceFlow? get defaultValue => get('default') as BpmnSequenceFlow?;
  @override
  set defaultValue(BpmnSequenceFlow? value) => set('default', value);
  @override
  BpmnInputOutputSpecification? get ioSpecification => get('ioSpecification') as BpmnInputOutputSpecification?;
  @override
  set ioSpecification(BpmnInputOutputSpecification? value) => set('ioSpecification', value);
  @override
  List<BpmnBoundaryEvent> get boundaryEventRefs => (get('boundaryEventRefs') as List<Object?>).cast<BpmnBoundaryEvent>();
  @override
  set boundaryEventRefs(List<BpmnBoundaryEvent> value) => set('boundaryEventRefs', List<Object?>.of(value));
  @override
  List<BpmnProperty> get properties => (get('properties') as List<Object?>).cast<BpmnProperty>();
  @override
  set properties(List<BpmnProperty> value) => set('properties', List<Object?>.of(value));
  @override
  List<BpmnDataInputAssociation> get dataInputAssociations => (get('dataInputAssociations') as List<Object?>).cast<BpmnDataInputAssociation>();
  @override
  set dataInputAssociations(List<BpmnDataInputAssociation> value) => set('dataInputAssociations', List<Object?>.of(value));
  @override
  List<BpmnDataOutputAssociation> get dataOutputAssociations => (get('dataOutputAssociations') as List<Object?>).cast<BpmnDataOutputAssociation>();
  @override
  set dataOutputAssociations(List<BpmnDataOutputAssociation> value) => set('dataOutputAssociations', List<Object?>.of(value));
  @override
  int? get startQuantity => get('startQuantity') as int?;
  @override
  set startQuantity(int? value) => set('startQuantity', value);
  @override
  List<BpmnResourceRole> get resources => (get('resources') as List<Object?>).cast<BpmnResourceRole>();
  @override
  set resources(List<BpmnResourceRole> value) => set('resources', List<Object?>.of(value));
  @override
  int? get completionQuantity => get('completionQuantity') as int?;
  @override
  set completionQuantity(int? value) => set('completionQuantity', value);
  @override
  BpmnLoopCharacteristics? get loopCharacteristics => get('loopCharacteristics') as BpmnLoopCharacteristics?;
  @override
  set loopCharacteristics(BpmnLoopCharacteristics? value) => set('loopCharacteristics', value);
  @override
  List<BpmnConversationLink> get incomingConversationLinks => (get('incomingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set incomingConversationLinks(List<BpmnConversationLink> value) => set('incomingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get outgoingConversationLinks => (get('outgoingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set outgoingConversationLinks(List<BpmnConversationLink> value) => set('outgoingConversationLinks', List<Object?>.of(value));
}

class BpmnUserTask extends ModdleElement implements BpmnTask {
  BpmnUserTask({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get incoming => (get('incoming') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set incoming(List<BpmnSequenceFlow> value) => set('incoming', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get outgoing => (get('outgoing') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set outgoing(List<BpmnSequenceFlow> value) => set('outgoing', List<Object?>.of(value));
  @override
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  @override
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  @override
  bool? get isForCompensation => get('isForCompensation') as bool?;
  @override
  set isForCompensation(bool? value) => set('isForCompensation', value);
  @override
  BpmnSequenceFlow? get defaultValue => get('default') as BpmnSequenceFlow?;
  @override
  set defaultValue(BpmnSequenceFlow? value) => set('default', value);
  @override
  BpmnInputOutputSpecification? get ioSpecification => get('ioSpecification') as BpmnInputOutputSpecification?;
  @override
  set ioSpecification(BpmnInputOutputSpecification? value) => set('ioSpecification', value);
  @override
  List<BpmnBoundaryEvent> get boundaryEventRefs => (get('boundaryEventRefs') as List<Object?>).cast<BpmnBoundaryEvent>();
  @override
  set boundaryEventRefs(List<BpmnBoundaryEvent> value) => set('boundaryEventRefs', List<Object?>.of(value));
  @override
  List<BpmnProperty> get properties => (get('properties') as List<Object?>).cast<BpmnProperty>();
  @override
  set properties(List<BpmnProperty> value) => set('properties', List<Object?>.of(value));
  @override
  List<BpmnDataInputAssociation> get dataInputAssociations => (get('dataInputAssociations') as List<Object?>).cast<BpmnDataInputAssociation>();
  @override
  set dataInputAssociations(List<BpmnDataInputAssociation> value) => set('dataInputAssociations', List<Object?>.of(value));
  @override
  List<BpmnDataOutputAssociation> get dataOutputAssociations => (get('dataOutputAssociations') as List<Object?>).cast<BpmnDataOutputAssociation>();
  @override
  set dataOutputAssociations(List<BpmnDataOutputAssociation> value) => set('dataOutputAssociations', List<Object?>.of(value));
  @override
  int? get startQuantity => get('startQuantity') as int?;
  @override
  set startQuantity(int? value) => set('startQuantity', value);
  @override
  List<BpmnResourceRole> get resources => (get('resources') as List<Object?>).cast<BpmnResourceRole>();
  @override
  set resources(List<BpmnResourceRole> value) => set('resources', List<Object?>.of(value));
  @override
  int? get completionQuantity => get('completionQuantity') as int?;
  @override
  set completionQuantity(int? value) => set('completionQuantity', value);
  @override
  BpmnLoopCharacteristics? get loopCharacteristics => get('loopCharacteristics') as BpmnLoopCharacteristics?;
  @override
  set loopCharacteristics(BpmnLoopCharacteristics? value) => set('loopCharacteristics', value);
  @override
  List<BpmnConversationLink> get incomingConversationLinks => (get('incomingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set incomingConversationLinks(List<BpmnConversationLink> value) => set('incomingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get outgoingConversationLinks => (get('outgoingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set outgoingConversationLinks(List<BpmnConversationLink> value) => set('outgoingConversationLinks', List<Object?>.of(value));
  List<BpmnRendering> get renderings => (get('renderings') as List<Object?>).cast<BpmnRendering>();
  set renderings(List<BpmnRendering> value) => set('renderings', List<Object?>.of(value));
  String? get implementation => get('implementation') as String?;
  set implementation(String? value) => set('implementation', value);
}

class BpmnRendering extends ModdleElement implements BpmnBaseElement {
  BpmnRendering({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
}

class BpmnHumanPerformer extends ModdleElement implements BpmnPerformer {
  BpmnHumanPerformer({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  BpmnResource? get resourceRef => get('resourceRef') as BpmnResource?;
  @override
  set resourceRef(BpmnResource? value) => set('resourceRef', value);
  @override
  List<BpmnResourceParameterBinding> get resourceParameterBindings => (get('resourceParameterBindings') as List<Object?>).cast<BpmnResourceParameterBinding>();
  @override
  set resourceParameterBindings(List<BpmnResourceParameterBinding> value) => set('resourceParameterBindings', List<Object?>.of(value));
  @override
  BpmnResourceAssignmentExpression? get resourceAssignmentExpression => get('resourceAssignmentExpression') as BpmnResourceAssignmentExpression?;
  @override
  set resourceAssignmentExpression(BpmnResourceAssignmentExpression? value) => set('resourceAssignmentExpression', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
}

class BpmnPotentialOwner extends ModdleElement implements BpmnHumanPerformer {
  BpmnPotentialOwner({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  BpmnResource? get resourceRef => get('resourceRef') as BpmnResource?;
  @override
  set resourceRef(BpmnResource? value) => set('resourceRef', value);
  @override
  List<BpmnResourceParameterBinding> get resourceParameterBindings => (get('resourceParameterBindings') as List<Object?>).cast<BpmnResourceParameterBinding>();
  @override
  set resourceParameterBindings(List<BpmnResourceParameterBinding> value) => set('resourceParameterBindings', List<Object?>.of(value));
  @override
  BpmnResourceAssignmentExpression? get resourceAssignmentExpression => get('resourceAssignmentExpression') as BpmnResourceAssignmentExpression?;
  @override
  set resourceAssignmentExpression(BpmnResourceAssignmentExpression? value) => set('resourceAssignmentExpression', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
}

class BpmnGlobalUserTask extends ModdleElement implements BpmnGlobalTask {
  BpmnGlobalUserTask({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnInputOutputSpecification? get ioSpecification => get('ioSpecification') as BpmnInputOutputSpecification?;
  @override
  set ioSpecification(BpmnInputOutputSpecification? value) => set('ioSpecification', value);
  @override
  List<BpmnInterface> get supportedInterfaceRef => (get('supportedInterfaceRef') as List<Object?>).cast<BpmnInterface>();
  @override
  set supportedInterfaceRef(List<BpmnInterface> value) => set('supportedInterfaceRef', List<Object?>.of(value));
  @override
  List<BpmnInputOutputBinding> get ioBinding => (get('ioBinding') as List<Object?>).cast<BpmnInputOutputBinding>();
  @override
  set ioBinding(List<BpmnInputOutputBinding> value) => set('ioBinding', List<Object?>.of(value));
  @override
  List<BpmnResourceRole> get resources => (get('resources') as List<Object?>).cast<BpmnResourceRole>();
  @override
  set resources(List<BpmnResourceRole> value) => set('resources', List<Object?>.of(value));
  String? get implementation => get('implementation') as String?;
  set implementation(String? value) => set('implementation', value);
  List<BpmnRendering> get renderings => (get('renderings') as List<Object?>).cast<BpmnRendering>();
  set renderings(List<BpmnRendering> value) => set('renderings', List<Object?>.of(value));
}

abstract interface class BpmnGateway implements BpmnFlowNode {
  BpmnGatewayDirection? get gatewayDirection;
  set gatewayDirection(BpmnGatewayDirection? value);
}

class BpmnEventBasedGateway extends ModdleElement implements BpmnGateway {
  BpmnEventBasedGateway({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get incoming => (get('incoming') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set incoming(List<BpmnSequenceFlow> value) => set('incoming', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get outgoing => (get('outgoing') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set outgoing(List<BpmnSequenceFlow> value) => set('outgoing', List<Object?>.of(value));
  @override
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  @override
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  @override
  BpmnGatewayDirection? get gatewayDirection => BpmnGatewayDirection.fromXml(get('gatewayDirection') as String?);
  @override
  set gatewayDirection(BpmnGatewayDirection? value) => set('gatewayDirection', value?.xmlValue);
  bool? get instantiate => get('instantiate') as bool?;
  set instantiate(bool? value) => set('instantiate', value);
  BpmnEventBasedGatewayType? get eventGatewayType => BpmnEventBasedGatewayType.fromXml(get('eventGatewayType') as String?);
  set eventGatewayType(BpmnEventBasedGatewayType? value) => set('eventGatewayType', value?.xmlValue);
}

class BpmnComplexGateway extends ModdleElement implements BpmnGateway {
  BpmnComplexGateway({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get incoming => (get('incoming') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set incoming(List<BpmnSequenceFlow> value) => set('incoming', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get outgoing => (get('outgoing') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set outgoing(List<BpmnSequenceFlow> value) => set('outgoing', List<Object?>.of(value));
  @override
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  @override
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  @override
  BpmnGatewayDirection? get gatewayDirection => BpmnGatewayDirection.fromXml(get('gatewayDirection') as String?);
  @override
  set gatewayDirection(BpmnGatewayDirection? value) => set('gatewayDirection', value?.xmlValue);
  BpmnExpression? get activationCondition => get('activationCondition') as BpmnExpression?;
  set activationCondition(BpmnExpression? value) => set('activationCondition', value);
  BpmnSequenceFlow? get defaultValue => get('default') as BpmnSequenceFlow?;
  set defaultValue(BpmnSequenceFlow? value) => set('default', value);
}

class BpmnExclusiveGateway extends ModdleElement implements BpmnGateway {
  BpmnExclusiveGateway({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get incoming => (get('incoming') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set incoming(List<BpmnSequenceFlow> value) => set('incoming', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get outgoing => (get('outgoing') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set outgoing(List<BpmnSequenceFlow> value) => set('outgoing', List<Object?>.of(value));
  @override
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  @override
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  @override
  BpmnGatewayDirection? get gatewayDirection => BpmnGatewayDirection.fromXml(get('gatewayDirection') as String?);
  @override
  set gatewayDirection(BpmnGatewayDirection? value) => set('gatewayDirection', value?.xmlValue);
  BpmnSequenceFlow? get defaultValue => get('default') as BpmnSequenceFlow?;
  set defaultValue(BpmnSequenceFlow? value) => set('default', value);
}

class BpmnInclusiveGateway extends ModdleElement implements BpmnGateway {
  BpmnInclusiveGateway({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get incoming => (get('incoming') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set incoming(List<BpmnSequenceFlow> value) => set('incoming', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get outgoing => (get('outgoing') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set outgoing(List<BpmnSequenceFlow> value) => set('outgoing', List<Object?>.of(value));
  @override
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  @override
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  @override
  BpmnGatewayDirection? get gatewayDirection => BpmnGatewayDirection.fromXml(get('gatewayDirection') as String?);
  @override
  set gatewayDirection(BpmnGatewayDirection? value) => set('gatewayDirection', value?.xmlValue);
  BpmnSequenceFlow? get defaultValue => get('default') as BpmnSequenceFlow?;
  set defaultValue(BpmnSequenceFlow? value) => set('default', value);
}

class BpmnParallelGateway extends ModdleElement implements BpmnGateway {
  BpmnParallelGateway({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get incoming => (get('incoming') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set incoming(List<BpmnSequenceFlow> value) => set('incoming', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get outgoing => (get('outgoing') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set outgoing(List<BpmnSequenceFlow> value) => set('outgoing', List<Object?>.of(value));
  @override
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  @override
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  @override
  BpmnGatewayDirection? get gatewayDirection => BpmnGatewayDirection.fromXml(get('gatewayDirection') as String?);
  @override
  set gatewayDirection(BpmnGatewayDirection? value) => set('gatewayDirection', value?.xmlValue);
}

abstract interface class BpmnRootElement implements BpmnBaseElement {
}

class BpmnRelationship extends ModdleElement implements BpmnBaseElement {
  BpmnRelationship({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  String? get elementType => get('type') as String?;
  set elementType(String? value) => set('type', value);
  BpmnRelationshipDirection? get direction => BpmnRelationshipDirection.fromXml(get('direction') as String?);
  set direction(BpmnRelationshipDirection? value) => set('direction', value?.xmlValue);
  List<ModdleElement> get source => (get('source') as List<Object?>).cast<ModdleElement>();
  set source(List<ModdleElement> value) => set('source', List<Object?>.of(value));
  List<ModdleElement> get target => (get('target') as List<Object?>).cast<ModdleElement>();
  set target(List<ModdleElement> value) => set('target', List<Object?>.of(value));
}

abstract interface class BpmnBaseElement implements ModdleElement {
  String? get id;
  set id(String? value);
  List<BpmnDocumentation> get documentation;
  set documentation(List<BpmnDocumentation> value);
  List<BpmnExtensionDefinition> get extensionDefinitions;
  set extensionDefinitions(List<BpmnExtensionDefinition> value);
  BpmnExtensionElements? get extensionElements;
  set extensionElements(BpmnExtensionElements? value);
}

class BpmnExtension extends ModdleElement {
  BpmnExtension({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  bool? get mustUnderstand => get('mustUnderstand') as bool?;
  set mustUnderstand(bool? value) => set('mustUnderstand', value);
  BpmnExtensionDefinition? get definition => get('definition') as BpmnExtensionDefinition?;
  set definition(BpmnExtensionDefinition? value) => set('definition', value);
}

class BpmnExtensionDefinition extends ModdleElement {
  BpmnExtensionDefinition({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  List<BpmnExtensionAttributeDefinition> get extensionAttributeDefinitions => (get('extensionAttributeDefinitions') as List<Object?>).cast<BpmnExtensionAttributeDefinition>();
  set extensionAttributeDefinitions(List<BpmnExtensionAttributeDefinition> value) => set('extensionAttributeDefinitions', List<Object?>.of(value));
}

class BpmnExtensionAttributeDefinition extends ModdleElement {
  BpmnExtensionAttributeDefinition({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  String? get elementType => get('type') as String?;
  set elementType(String? value) => set('type', value);
  bool? get isReference => get('isReference') as bool?;
  set isReference(bool? value) => set('isReference', value);
  BpmnExtensionDefinition? get extensionDefinition => get('extensionDefinition') as BpmnExtensionDefinition?;
  set extensionDefinition(BpmnExtensionDefinition? value) => set('extensionDefinition', value);
}

class BpmnExtensionElements extends ModdleElement {
  BpmnExtensionElements({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  ModdleElement? get valueRef => get('valueRef') as ModdleElement?;
  set valueRef(ModdleElement? value) => set('valueRef', value);
  List<ModdleElement> get values => (get('values') as List<Object?>).cast<ModdleElement>();
  set values(List<ModdleElement> value) => set('values', List<Object?>.of(value));
  BpmnExtensionAttributeDefinition? get extensionAttributeDefinition => get('extensionAttributeDefinition') as BpmnExtensionAttributeDefinition?;
  set extensionAttributeDefinition(BpmnExtensionAttributeDefinition? value) => set('extensionAttributeDefinition', value);
}

class BpmnDocumentation extends ModdleElement implements BpmnBaseElement {
  BpmnDocumentation({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  String? get text => get('text') as String?;
  set text(String? value) => set('text', value);
  String? get textFormat => get('textFormat') as String?;
  set textFormat(String? value) => set('textFormat', value);
}

abstract interface class BpmnEvent implements BpmnFlowNode, BpmnInteractionNode {
  List<BpmnProperty> get properties;
  set properties(List<BpmnProperty> value);
}

class BpmnIntermediateCatchEvent extends ModdleElement implements BpmnCatchEvent {
  BpmnIntermediateCatchEvent({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get incoming => (get('incoming') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set incoming(List<BpmnSequenceFlow> value) => set('incoming', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get outgoing => (get('outgoing') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set outgoing(List<BpmnSequenceFlow> value) => set('outgoing', List<Object?>.of(value));
  @override
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  @override
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get incomingConversationLinks => (get('incomingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set incomingConversationLinks(List<BpmnConversationLink> value) => set('incomingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get outgoingConversationLinks => (get('outgoingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set outgoingConversationLinks(List<BpmnConversationLink> value) => set('outgoingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnProperty> get properties => (get('properties') as List<Object?>).cast<BpmnProperty>();
  @override
  set properties(List<BpmnProperty> value) => set('properties', List<Object?>.of(value));
  @override
  bool? get parallelMultiple => get('parallelMultiple') as bool?;
  @override
  set parallelMultiple(bool? value) => set('parallelMultiple', value);
  @override
  List<BpmnDataOutput> get dataOutputs => (get('dataOutputs') as List<Object?>).cast<BpmnDataOutput>();
  @override
  set dataOutputs(List<BpmnDataOutput> value) => set('dataOutputs', List<Object?>.of(value));
  @override
  List<BpmnDataOutputAssociation> get dataOutputAssociations => (get('dataOutputAssociations') as List<Object?>).cast<BpmnDataOutputAssociation>();
  @override
  set dataOutputAssociations(List<BpmnDataOutputAssociation> value) => set('dataOutputAssociations', List<Object?>.of(value));
  @override
  BpmnOutputSet? get outputSet => get('outputSet') as BpmnOutputSet?;
  @override
  set outputSet(BpmnOutputSet? value) => set('outputSet', value);
  @override
  List<BpmnEventDefinition> get eventDefinitions => (get('eventDefinitions') as List<Object?>).cast<BpmnEventDefinition>();
  @override
  set eventDefinitions(List<BpmnEventDefinition> value) => set('eventDefinitions', List<Object?>.of(value));
  @override
  List<BpmnEventDefinition> get eventDefinitionRef => (get('eventDefinitionRef') as List<Object?>).cast<BpmnEventDefinition>();
  @override
  set eventDefinitionRef(List<BpmnEventDefinition> value) => set('eventDefinitionRef', List<Object?>.of(value));
}

class BpmnIntermediateThrowEvent extends ModdleElement implements BpmnThrowEvent {
  BpmnIntermediateThrowEvent({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get incoming => (get('incoming') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set incoming(List<BpmnSequenceFlow> value) => set('incoming', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get outgoing => (get('outgoing') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set outgoing(List<BpmnSequenceFlow> value) => set('outgoing', List<Object?>.of(value));
  @override
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  @override
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get incomingConversationLinks => (get('incomingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set incomingConversationLinks(List<BpmnConversationLink> value) => set('incomingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get outgoingConversationLinks => (get('outgoingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set outgoingConversationLinks(List<BpmnConversationLink> value) => set('outgoingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnProperty> get properties => (get('properties') as List<Object?>).cast<BpmnProperty>();
  @override
  set properties(List<BpmnProperty> value) => set('properties', List<Object?>.of(value));
  @override
  List<BpmnDataInput> get dataInputs => (get('dataInputs') as List<Object?>).cast<BpmnDataInput>();
  @override
  set dataInputs(List<BpmnDataInput> value) => set('dataInputs', List<Object?>.of(value));
  @override
  List<BpmnDataInputAssociation> get dataInputAssociations => (get('dataInputAssociations') as List<Object?>).cast<BpmnDataInputAssociation>();
  @override
  set dataInputAssociations(List<BpmnDataInputAssociation> value) => set('dataInputAssociations', List<Object?>.of(value));
  @override
  BpmnInputSet? get inputSet => get('inputSet') as BpmnInputSet?;
  @override
  set inputSet(BpmnInputSet? value) => set('inputSet', value);
  @override
  List<BpmnEventDefinition> get eventDefinitions => (get('eventDefinitions') as List<Object?>).cast<BpmnEventDefinition>();
  @override
  set eventDefinitions(List<BpmnEventDefinition> value) => set('eventDefinitions', List<Object?>.of(value));
  @override
  List<BpmnEventDefinition> get eventDefinitionRef => (get('eventDefinitionRef') as List<Object?>).cast<BpmnEventDefinition>();
  @override
  set eventDefinitionRef(List<BpmnEventDefinition> value) => set('eventDefinitionRef', List<Object?>.of(value));
}

class BpmnEndEvent extends ModdleElement implements BpmnThrowEvent {
  BpmnEndEvent({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get incoming => (get('incoming') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set incoming(List<BpmnSequenceFlow> value) => set('incoming', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get outgoing => (get('outgoing') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set outgoing(List<BpmnSequenceFlow> value) => set('outgoing', List<Object?>.of(value));
  @override
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  @override
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get incomingConversationLinks => (get('incomingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set incomingConversationLinks(List<BpmnConversationLink> value) => set('incomingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get outgoingConversationLinks => (get('outgoingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set outgoingConversationLinks(List<BpmnConversationLink> value) => set('outgoingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnProperty> get properties => (get('properties') as List<Object?>).cast<BpmnProperty>();
  @override
  set properties(List<BpmnProperty> value) => set('properties', List<Object?>.of(value));
  @override
  List<BpmnDataInput> get dataInputs => (get('dataInputs') as List<Object?>).cast<BpmnDataInput>();
  @override
  set dataInputs(List<BpmnDataInput> value) => set('dataInputs', List<Object?>.of(value));
  @override
  List<BpmnDataInputAssociation> get dataInputAssociations => (get('dataInputAssociations') as List<Object?>).cast<BpmnDataInputAssociation>();
  @override
  set dataInputAssociations(List<BpmnDataInputAssociation> value) => set('dataInputAssociations', List<Object?>.of(value));
  @override
  BpmnInputSet? get inputSet => get('inputSet') as BpmnInputSet?;
  @override
  set inputSet(BpmnInputSet? value) => set('inputSet', value);
  @override
  List<BpmnEventDefinition> get eventDefinitions => (get('eventDefinitions') as List<Object?>).cast<BpmnEventDefinition>();
  @override
  set eventDefinitions(List<BpmnEventDefinition> value) => set('eventDefinitions', List<Object?>.of(value));
  @override
  List<BpmnEventDefinition> get eventDefinitionRef => (get('eventDefinitionRef') as List<Object?>).cast<BpmnEventDefinition>();
  @override
  set eventDefinitionRef(List<BpmnEventDefinition> value) => set('eventDefinitionRef', List<Object?>.of(value));
}

class BpmnStartEvent extends ModdleElement implements BpmnCatchEvent {
  BpmnStartEvent({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get incoming => (get('incoming') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set incoming(List<BpmnSequenceFlow> value) => set('incoming', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get outgoing => (get('outgoing') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set outgoing(List<BpmnSequenceFlow> value) => set('outgoing', List<Object?>.of(value));
  @override
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  @override
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get incomingConversationLinks => (get('incomingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set incomingConversationLinks(List<BpmnConversationLink> value) => set('incomingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get outgoingConversationLinks => (get('outgoingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set outgoingConversationLinks(List<BpmnConversationLink> value) => set('outgoingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnProperty> get properties => (get('properties') as List<Object?>).cast<BpmnProperty>();
  @override
  set properties(List<BpmnProperty> value) => set('properties', List<Object?>.of(value));
  @override
  bool? get parallelMultiple => get('parallelMultiple') as bool?;
  @override
  set parallelMultiple(bool? value) => set('parallelMultiple', value);
  @override
  List<BpmnDataOutput> get dataOutputs => (get('dataOutputs') as List<Object?>).cast<BpmnDataOutput>();
  @override
  set dataOutputs(List<BpmnDataOutput> value) => set('dataOutputs', List<Object?>.of(value));
  @override
  List<BpmnDataOutputAssociation> get dataOutputAssociations => (get('dataOutputAssociations') as List<Object?>).cast<BpmnDataOutputAssociation>();
  @override
  set dataOutputAssociations(List<BpmnDataOutputAssociation> value) => set('dataOutputAssociations', List<Object?>.of(value));
  @override
  BpmnOutputSet? get outputSet => get('outputSet') as BpmnOutputSet?;
  @override
  set outputSet(BpmnOutputSet? value) => set('outputSet', value);
  @override
  List<BpmnEventDefinition> get eventDefinitions => (get('eventDefinitions') as List<Object?>).cast<BpmnEventDefinition>();
  @override
  set eventDefinitions(List<BpmnEventDefinition> value) => set('eventDefinitions', List<Object?>.of(value));
  @override
  List<BpmnEventDefinition> get eventDefinitionRef => (get('eventDefinitionRef') as List<Object?>).cast<BpmnEventDefinition>();
  @override
  set eventDefinitionRef(List<BpmnEventDefinition> value) => set('eventDefinitionRef', List<Object?>.of(value));
  bool? get isInterrupting => get('isInterrupting') as bool?;
  set isInterrupting(bool? value) => set('isInterrupting', value);
}

abstract interface class BpmnThrowEvent implements BpmnEvent {
  List<BpmnDataInput> get dataInputs;
  set dataInputs(List<BpmnDataInput> value);
  List<BpmnDataInputAssociation> get dataInputAssociations;
  set dataInputAssociations(List<BpmnDataInputAssociation> value);
  BpmnInputSet? get inputSet;
  set inputSet(BpmnInputSet? value);
  List<BpmnEventDefinition> get eventDefinitions;
  set eventDefinitions(List<BpmnEventDefinition> value);
  List<BpmnEventDefinition> get eventDefinitionRef;
  set eventDefinitionRef(List<BpmnEventDefinition> value);
}

abstract interface class BpmnCatchEvent implements BpmnEvent {
  bool? get parallelMultiple;
  set parallelMultiple(bool? value);
  List<BpmnDataOutput> get dataOutputs;
  set dataOutputs(List<BpmnDataOutput> value);
  List<BpmnDataOutputAssociation> get dataOutputAssociations;
  set dataOutputAssociations(List<BpmnDataOutputAssociation> value);
  BpmnOutputSet? get outputSet;
  set outputSet(BpmnOutputSet? value);
  List<BpmnEventDefinition> get eventDefinitions;
  set eventDefinitions(List<BpmnEventDefinition> value);
  List<BpmnEventDefinition> get eventDefinitionRef;
  set eventDefinitionRef(List<BpmnEventDefinition> value);
}

class BpmnBoundaryEvent extends ModdleElement implements BpmnCatchEvent {
  BpmnBoundaryEvent({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get incoming => (get('incoming') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set incoming(List<BpmnSequenceFlow> value) => set('incoming', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get outgoing => (get('outgoing') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set outgoing(List<BpmnSequenceFlow> value) => set('outgoing', List<Object?>.of(value));
  @override
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  @override
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get incomingConversationLinks => (get('incomingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set incomingConversationLinks(List<BpmnConversationLink> value) => set('incomingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get outgoingConversationLinks => (get('outgoingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set outgoingConversationLinks(List<BpmnConversationLink> value) => set('outgoingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnProperty> get properties => (get('properties') as List<Object?>).cast<BpmnProperty>();
  @override
  set properties(List<BpmnProperty> value) => set('properties', List<Object?>.of(value));
  @override
  bool? get parallelMultiple => get('parallelMultiple') as bool?;
  @override
  set parallelMultiple(bool? value) => set('parallelMultiple', value);
  @override
  List<BpmnDataOutput> get dataOutputs => (get('dataOutputs') as List<Object?>).cast<BpmnDataOutput>();
  @override
  set dataOutputs(List<BpmnDataOutput> value) => set('dataOutputs', List<Object?>.of(value));
  @override
  List<BpmnDataOutputAssociation> get dataOutputAssociations => (get('dataOutputAssociations') as List<Object?>).cast<BpmnDataOutputAssociation>();
  @override
  set dataOutputAssociations(List<BpmnDataOutputAssociation> value) => set('dataOutputAssociations', List<Object?>.of(value));
  @override
  BpmnOutputSet? get outputSet => get('outputSet') as BpmnOutputSet?;
  @override
  set outputSet(BpmnOutputSet? value) => set('outputSet', value);
  @override
  List<BpmnEventDefinition> get eventDefinitions => (get('eventDefinitions') as List<Object?>).cast<BpmnEventDefinition>();
  @override
  set eventDefinitions(List<BpmnEventDefinition> value) => set('eventDefinitions', List<Object?>.of(value));
  @override
  List<BpmnEventDefinition> get eventDefinitionRef => (get('eventDefinitionRef') as List<Object?>).cast<BpmnEventDefinition>();
  @override
  set eventDefinitionRef(List<BpmnEventDefinition> value) => set('eventDefinitionRef', List<Object?>.of(value));
  bool? get cancelActivity => get('cancelActivity') as bool?;
  set cancelActivity(bool? value) => set('cancelActivity', value);
  BpmnActivity? get attachedToRef => get('attachedToRef') as BpmnActivity?;
  set attachedToRef(BpmnActivity? value) => set('attachedToRef', value);
}

abstract interface class BpmnEventDefinition implements BpmnRootElement {
}

class BpmnCancelEventDefinition extends ModdleElement implements BpmnEventDefinition {
  BpmnCancelEventDefinition({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
}

class BpmnErrorEventDefinition extends ModdleElement implements BpmnEventDefinition {
  BpmnErrorEventDefinition({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  BpmnError? get errorRef => get('errorRef') as BpmnError?;
  set errorRef(BpmnError? value) => set('errorRef', value);
}

class BpmnTerminateEventDefinition extends ModdleElement implements BpmnEventDefinition {
  BpmnTerminateEventDefinition({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
}

class BpmnEscalationEventDefinition extends ModdleElement implements BpmnEventDefinition {
  BpmnEscalationEventDefinition({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  BpmnEscalation? get escalationRef => get('escalationRef') as BpmnEscalation?;
  set escalationRef(BpmnEscalation? value) => set('escalationRef', value);
}

class BpmnEscalation extends ModdleElement implements BpmnRootElement {
  BpmnEscalation({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  BpmnItemDefinition? get structureRef => get('structureRef') as BpmnItemDefinition?;
  set structureRef(BpmnItemDefinition? value) => set('structureRef', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  String? get escalationCode => get('escalationCode') as String?;
  set escalationCode(String? value) => set('escalationCode', value);
}

class BpmnCompensateEventDefinition extends ModdleElement implements BpmnEventDefinition {
  BpmnCompensateEventDefinition({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  bool? get waitForCompletion => get('waitForCompletion') as bool?;
  set waitForCompletion(bool? value) => set('waitForCompletion', value);
  BpmnActivity? get activityRef => get('activityRef') as BpmnActivity?;
  set activityRef(BpmnActivity? value) => set('activityRef', value);
}

class BpmnTimerEventDefinition extends ModdleElement implements BpmnEventDefinition {
  BpmnTimerEventDefinition({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  BpmnExpression? get timeDate => get('timeDate') as BpmnExpression?;
  set timeDate(BpmnExpression? value) => set('timeDate', value);
  BpmnExpression? get timeCycle => get('timeCycle') as BpmnExpression?;
  set timeCycle(BpmnExpression? value) => set('timeCycle', value);
  BpmnExpression? get timeDuration => get('timeDuration') as BpmnExpression?;
  set timeDuration(BpmnExpression? value) => set('timeDuration', value);
}

class BpmnLinkEventDefinition extends ModdleElement implements BpmnEventDefinition {
  BpmnLinkEventDefinition({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  BpmnLinkEventDefinition? get target => get('target') as BpmnLinkEventDefinition?;
  set target(BpmnLinkEventDefinition? value) => set('target', value);
  List<BpmnLinkEventDefinition> get source => (get('source') as List<Object?>).cast<BpmnLinkEventDefinition>();
  set source(List<BpmnLinkEventDefinition> value) => set('source', List<Object?>.of(value));
}

class BpmnMessageEventDefinition extends ModdleElement implements BpmnEventDefinition {
  BpmnMessageEventDefinition({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  BpmnMessage? get messageRef => get('messageRef') as BpmnMessage?;
  set messageRef(BpmnMessage? value) => set('messageRef', value);
  BpmnOperation? get operationRef => get('operationRef') as BpmnOperation?;
  set operationRef(BpmnOperation? value) => set('operationRef', value);
}

class BpmnConditionalEventDefinition extends ModdleElement implements BpmnEventDefinition {
  BpmnConditionalEventDefinition({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  BpmnExpression? get condition => get('condition') as BpmnExpression?;
  set condition(BpmnExpression? value) => set('condition', value);
}

class BpmnSignalEventDefinition extends ModdleElement implements BpmnEventDefinition {
  BpmnSignalEventDefinition({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  BpmnSignal? get signalRef => get('signalRef') as BpmnSignal?;
  set signalRef(BpmnSignal? value) => set('signalRef', value);
}

class BpmnSignal extends ModdleElement implements BpmnRootElement {
  BpmnSignal({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  BpmnItemDefinition? get structureRef => get('structureRef') as BpmnItemDefinition?;
  set structureRef(BpmnItemDefinition? value) => set('structureRef', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
}

class BpmnImplicitThrowEvent extends ModdleElement implements BpmnThrowEvent {
  BpmnImplicitThrowEvent({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get incoming => (get('incoming') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set incoming(List<BpmnSequenceFlow> value) => set('incoming', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get outgoing => (get('outgoing') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set outgoing(List<BpmnSequenceFlow> value) => set('outgoing', List<Object?>.of(value));
  @override
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  @override
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get incomingConversationLinks => (get('incomingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set incomingConversationLinks(List<BpmnConversationLink> value) => set('incomingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get outgoingConversationLinks => (get('outgoingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set outgoingConversationLinks(List<BpmnConversationLink> value) => set('outgoingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnProperty> get properties => (get('properties') as List<Object?>).cast<BpmnProperty>();
  @override
  set properties(List<BpmnProperty> value) => set('properties', List<Object?>.of(value));
  @override
  List<BpmnDataInput> get dataInputs => (get('dataInputs') as List<Object?>).cast<BpmnDataInput>();
  @override
  set dataInputs(List<BpmnDataInput> value) => set('dataInputs', List<Object?>.of(value));
  @override
  List<BpmnDataInputAssociation> get dataInputAssociations => (get('dataInputAssociations') as List<Object?>).cast<BpmnDataInputAssociation>();
  @override
  set dataInputAssociations(List<BpmnDataInputAssociation> value) => set('dataInputAssociations', List<Object?>.of(value));
  @override
  BpmnInputSet? get inputSet => get('inputSet') as BpmnInputSet?;
  @override
  set inputSet(BpmnInputSet? value) => set('inputSet', value);
  @override
  List<BpmnEventDefinition> get eventDefinitions => (get('eventDefinitions') as List<Object?>).cast<BpmnEventDefinition>();
  @override
  set eventDefinitions(List<BpmnEventDefinition> value) => set('eventDefinitions', List<Object?>.of(value));
  @override
  List<BpmnEventDefinition> get eventDefinitionRef => (get('eventDefinitionRef') as List<Object?>).cast<BpmnEventDefinition>();
  @override
  set eventDefinitionRef(List<BpmnEventDefinition> value) => set('eventDefinitionRef', List<Object?>.of(value));
}

class BpmnDataState extends ModdleElement implements BpmnBaseElement {
  BpmnDataState({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
}

class BpmnItemAwareElement extends ModdleElement implements BpmnBaseElement {
  BpmnItemAwareElement({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  BpmnItemDefinition? get itemSubjectRef => get('itemSubjectRef') as BpmnItemDefinition?;
  set itemSubjectRef(BpmnItemDefinition? value) => set('itemSubjectRef', value);
  BpmnDataState? get dataState => get('dataState') as BpmnDataState?;
  set dataState(BpmnDataState? value) => set('dataState', value);
}

class BpmnDataAssociation extends ModdleElement implements BpmnBaseElement {
  BpmnDataAssociation({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  List<BpmnItemAwareElement> get sourceRef => (get('sourceRef') as List<Object?>).cast<BpmnItemAwareElement>();
  set sourceRef(List<BpmnItemAwareElement> value) => set('sourceRef', List<Object?>.of(value));
  BpmnItemAwareElement? get targetRef => get('targetRef') as BpmnItemAwareElement?;
  set targetRef(BpmnItemAwareElement? value) => set('targetRef', value);
  BpmnFormalExpression? get transformation => get('transformation') as BpmnFormalExpression?;
  set transformation(BpmnFormalExpression? value) => set('transformation', value);
  List<BpmnAssignment> get assignment => (get('assignment') as List<Object?>).cast<BpmnAssignment>();
  set assignment(List<BpmnAssignment> value) => set('assignment', List<Object?>.of(value));
}

class BpmnDataInput extends ModdleElement implements BpmnItemAwareElement {
  BpmnDataInput({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  BpmnItemDefinition? get itemSubjectRef => get('itemSubjectRef') as BpmnItemDefinition?;
  @override
  set itemSubjectRef(BpmnItemDefinition? value) => set('itemSubjectRef', value);
  @override
  BpmnDataState? get dataState => get('dataState') as BpmnDataState?;
  @override
  set dataState(BpmnDataState? value) => set('dataState', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  bool? get isCollection => get('isCollection') as bool?;
  set isCollection(bool? value) => set('isCollection', value);
  List<BpmnInputSet> get inputSetRef => (get('inputSetRef') as List<Object?>).cast<BpmnInputSet>();
  set inputSetRef(List<BpmnInputSet> value) => set('inputSetRef', List<Object?>.of(value));
  List<BpmnInputSet> get inputSetWithOptional => (get('inputSetWithOptional') as List<Object?>).cast<BpmnInputSet>();
  set inputSetWithOptional(List<BpmnInputSet> value) => set('inputSetWithOptional', List<Object?>.of(value));
  List<BpmnInputSet> get inputSetWithWhileExecuting => (get('inputSetWithWhileExecuting') as List<Object?>).cast<BpmnInputSet>();
  set inputSetWithWhileExecuting(List<BpmnInputSet> value) => set('inputSetWithWhileExecuting', List<Object?>.of(value));
}

class BpmnDataOutput extends ModdleElement implements BpmnItemAwareElement {
  BpmnDataOutput({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  BpmnItemDefinition? get itemSubjectRef => get('itemSubjectRef') as BpmnItemDefinition?;
  @override
  set itemSubjectRef(BpmnItemDefinition? value) => set('itemSubjectRef', value);
  @override
  BpmnDataState? get dataState => get('dataState') as BpmnDataState?;
  @override
  set dataState(BpmnDataState? value) => set('dataState', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  bool? get isCollection => get('isCollection') as bool?;
  set isCollection(bool? value) => set('isCollection', value);
  List<BpmnOutputSet> get outputSetRef => (get('outputSetRef') as List<Object?>).cast<BpmnOutputSet>();
  set outputSetRef(List<BpmnOutputSet> value) => set('outputSetRef', List<Object?>.of(value));
  List<BpmnOutputSet> get outputSetWithOptional => (get('outputSetWithOptional') as List<Object?>).cast<BpmnOutputSet>();
  set outputSetWithOptional(List<BpmnOutputSet> value) => set('outputSetWithOptional', List<Object?>.of(value));
  List<BpmnOutputSet> get outputSetWithWhileExecuting => (get('outputSetWithWhileExecuting') as List<Object?>).cast<BpmnOutputSet>();
  set outputSetWithWhileExecuting(List<BpmnOutputSet> value) => set('outputSetWithWhileExecuting', List<Object?>.of(value));
}

class BpmnInputSet extends ModdleElement implements BpmnBaseElement {
  BpmnInputSet({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  List<BpmnDataInput> get dataInputRefs => (get('dataInputRefs') as List<Object?>).cast<BpmnDataInput>();
  set dataInputRefs(List<BpmnDataInput> value) => set('dataInputRefs', List<Object?>.of(value));
  List<BpmnDataInput> get optionalInputRefs => (get('optionalInputRefs') as List<Object?>).cast<BpmnDataInput>();
  set optionalInputRefs(List<BpmnDataInput> value) => set('optionalInputRefs', List<Object?>.of(value));
  List<BpmnDataInput> get whileExecutingInputRefs => (get('whileExecutingInputRefs') as List<Object?>).cast<BpmnDataInput>();
  set whileExecutingInputRefs(List<BpmnDataInput> value) => set('whileExecutingInputRefs', List<Object?>.of(value));
  List<BpmnOutputSet> get outputSetRefs => (get('outputSetRefs') as List<Object?>).cast<BpmnOutputSet>();
  set outputSetRefs(List<BpmnOutputSet> value) => set('outputSetRefs', List<Object?>.of(value));
}

class BpmnOutputSet extends ModdleElement implements BpmnBaseElement {
  BpmnOutputSet({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  List<BpmnDataOutput> get dataOutputRefs => (get('dataOutputRefs') as List<Object?>).cast<BpmnDataOutput>();
  set dataOutputRefs(List<BpmnDataOutput> value) => set('dataOutputRefs', List<Object?>.of(value));
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  List<BpmnInputSet> get inputSetRefs => (get('inputSetRefs') as List<Object?>).cast<BpmnInputSet>();
  set inputSetRefs(List<BpmnInputSet> value) => set('inputSetRefs', List<Object?>.of(value));
  List<BpmnDataOutput> get optionalOutputRefs => (get('optionalOutputRefs') as List<Object?>).cast<BpmnDataOutput>();
  set optionalOutputRefs(List<BpmnDataOutput> value) => set('optionalOutputRefs', List<Object?>.of(value));
  List<BpmnDataOutput> get whileExecutingOutputRefs => (get('whileExecutingOutputRefs') as List<Object?>).cast<BpmnDataOutput>();
  set whileExecutingOutputRefs(List<BpmnDataOutput> value) => set('whileExecutingOutputRefs', List<Object?>.of(value));
}

class BpmnProperty extends ModdleElement implements BpmnItemAwareElement {
  BpmnProperty({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  BpmnItemDefinition? get itemSubjectRef => get('itemSubjectRef') as BpmnItemDefinition?;
  @override
  set itemSubjectRef(BpmnItemDefinition? value) => set('itemSubjectRef', value);
  @override
  BpmnDataState? get dataState => get('dataState') as BpmnDataState?;
  @override
  set dataState(BpmnDataState? value) => set('dataState', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
}

class BpmnDataInputAssociation extends ModdleElement implements BpmnDataAssociation {
  BpmnDataInputAssociation({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  List<BpmnItemAwareElement> get sourceRef => (get('sourceRef') as List<Object?>).cast<BpmnItemAwareElement>();
  @override
  set sourceRef(List<BpmnItemAwareElement> value) => set('sourceRef', List<Object?>.of(value));
  @override
  BpmnItemAwareElement? get targetRef => get('targetRef') as BpmnItemAwareElement?;
  @override
  set targetRef(BpmnItemAwareElement? value) => set('targetRef', value);
  @override
  BpmnFormalExpression? get transformation => get('transformation') as BpmnFormalExpression?;
  @override
  set transformation(BpmnFormalExpression? value) => set('transformation', value);
  @override
  List<BpmnAssignment> get assignment => (get('assignment') as List<Object?>).cast<BpmnAssignment>();
  @override
  set assignment(List<BpmnAssignment> value) => set('assignment', List<Object?>.of(value));
}

class BpmnDataOutputAssociation extends ModdleElement implements BpmnDataAssociation {
  BpmnDataOutputAssociation({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  List<BpmnItemAwareElement> get sourceRef => (get('sourceRef') as List<Object?>).cast<BpmnItemAwareElement>();
  @override
  set sourceRef(List<BpmnItemAwareElement> value) => set('sourceRef', List<Object?>.of(value));
  @override
  BpmnItemAwareElement? get targetRef => get('targetRef') as BpmnItemAwareElement?;
  @override
  set targetRef(BpmnItemAwareElement? value) => set('targetRef', value);
  @override
  BpmnFormalExpression? get transformation => get('transformation') as BpmnFormalExpression?;
  @override
  set transformation(BpmnFormalExpression? value) => set('transformation', value);
  @override
  List<BpmnAssignment> get assignment => (get('assignment') as List<Object?>).cast<BpmnAssignment>();
  @override
  set assignment(List<BpmnAssignment> value) => set('assignment', List<Object?>.of(value));
}

class BpmnInputOutputSpecification extends ModdleElement implements BpmnBaseElement {
  BpmnInputOutputSpecification({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  List<BpmnDataInput> get dataInputs => (get('dataInputs') as List<Object?>).cast<BpmnDataInput>();
  set dataInputs(List<BpmnDataInput> value) => set('dataInputs', List<Object?>.of(value));
  List<BpmnDataOutput> get dataOutputs => (get('dataOutputs') as List<Object?>).cast<BpmnDataOutput>();
  set dataOutputs(List<BpmnDataOutput> value) => set('dataOutputs', List<Object?>.of(value));
  List<BpmnInputSet> get inputSets => (get('inputSets') as List<Object?>).cast<BpmnInputSet>();
  set inputSets(List<BpmnInputSet> value) => set('inputSets', List<Object?>.of(value));
  List<BpmnOutputSet> get outputSets => (get('outputSets') as List<Object?>).cast<BpmnOutputSet>();
  set outputSets(List<BpmnOutputSet> value) => set('outputSets', List<Object?>.of(value));
}

class BpmnDataObject extends ModdleElement implements BpmnFlowElement, BpmnItemAwareElement {
  BpmnDataObject({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  BpmnItemDefinition? get itemSubjectRef => get('itemSubjectRef') as BpmnItemDefinition?;
  @override
  set itemSubjectRef(BpmnItemDefinition? value) => set('itemSubjectRef', value);
  @override
  BpmnDataState? get dataState => get('dataState') as BpmnDataState?;
  @override
  set dataState(BpmnDataState? value) => set('dataState', value);
  bool? get isCollection => get('isCollection') as bool?;
  set isCollection(bool? value) => set('isCollection', value);
}

class BpmnInputOutputBinding extends ModdleElement {
  BpmnInputOutputBinding({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  BpmnInputSet? get inputDataRef => get('inputDataRef') as BpmnInputSet?;
  set inputDataRef(BpmnInputSet? value) => set('inputDataRef', value);
  BpmnOutputSet? get outputDataRef => get('outputDataRef') as BpmnOutputSet?;
  set outputDataRef(BpmnOutputSet? value) => set('outputDataRef', value);
  BpmnOperation? get operationRef => get('operationRef') as BpmnOperation?;
  set operationRef(BpmnOperation? value) => set('operationRef', value);
}

class BpmnAssignment extends ModdleElement implements BpmnBaseElement {
  BpmnAssignment({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  BpmnExpression? get from => get('from') as BpmnExpression?;
  set from(BpmnExpression? value) => set('from', value);
  BpmnExpression? get to => get('to') as BpmnExpression?;
  set to(BpmnExpression? value) => set('to', value);
}

class BpmnDataStore extends ModdleElement implements BpmnRootElement, BpmnItemAwareElement {
  BpmnDataStore({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  BpmnItemDefinition? get itemSubjectRef => get('itemSubjectRef') as BpmnItemDefinition?;
  @override
  set itemSubjectRef(BpmnItemDefinition? value) => set('itemSubjectRef', value);
  @override
  BpmnDataState? get dataState => get('dataState') as BpmnDataState?;
  @override
  set dataState(BpmnDataState? value) => set('dataState', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  int? get capacity => get('capacity') as int?;
  set capacity(int? value) => set('capacity', value);
  bool? get isUnlimited => get('isUnlimited') as bool?;
  set isUnlimited(bool? value) => set('isUnlimited', value);
}

class BpmnDataStoreReference extends ModdleElement implements BpmnItemAwareElement, BpmnFlowElement {
  BpmnDataStoreReference({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  BpmnItemDefinition? get itemSubjectRef => get('itemSubjectRef') as BpmnItemDefinition?;
  @override
  set itemSubjectRef(BpmnItemDefinition? value) => set('itemSubjectRef', value);
  @override
  BpmnDataState? get dataState => get('dataState') as BpmnDataState?;
  @override
  set dataState(BpmnDataState? value) => set('dataState', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  BpmnDataStore? get dataStoreRef => get('dataStoreRef') as BpmnDataStore?;
  set dataStoreRef(BpmnDataStore? value) => set('dataStoreRef', value);
}

class BpmnDataObjectReference extends ModdleElement implements BpmnItemAwareElement, BpmnFlowElement {
  BpmnDataObjectReference({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  BpmnItemDefinition? get itemSubjectRef => get('itemSubjectRef') as BpmnItemDefinition?;
  @override
  set itemSubjectRef(BpmnItemDefinition? value) => set('itemSubjectRef', value);
  @override
  BpmnDataState? get dataState => get('dataState') as BpmnDataState?;
  @override
  set dataState(BpmnDataState? value) => set('dataState', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  BpmnDataObject? get dataObjectRef => get('dataObjectRef') as BpmnDataObject?;
  set dataObjectRef(BpmnDataObject? value) => set('dataObjectRef', value);
}

class BpmnConversationLink extends ModdleElement implements BpmnBaseElement {
  BpmnConversationLink({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  BpmnInteractionNode? get sourceRef => get('sourceRef') as BpmnInteractionNode?;
  set sourceRef(BpmnInteractionNode? value) => set('sourceRef', value);
  BpmnInteractionNode? get targetRef => get('targetRef') as BpmnInteractionNode?;
  set targetRef(BpmnInteractionNode? value) => set('targetRef', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
}

class BpmnConversationAssociation extends ModdleElement implements BpmnBaseElement {
  BpmnConversationAssociation({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  BpmnConversationNode? get innerConversationNodeRef => get('innerConversationNodeRef') as BpmnConversationNode?;
  set innerConversationNodeRef(BpmnConversationNode? value) => set('innerConversationNodeRef', value);
  BpmnConversationNode? get outerConversationNodeRef => get('outerConversationNodeRef') as BpmnConversationNode?;
  set outerConversationNodeRef(BpmnConversationNode? value) => set('outerConversationNodeRef', value);
}

class BpmnCallConversation extends ModdleElement implements BpmnConversationNode {
  BpmnCallConversation({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  List<BpmnConversationLink> get incomingConversationLinks => (get('incomingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set incomingConversationLinks(List<BpmnConversationLink> value) => set('incomingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get outgoingConversationLinks => (get('outgoingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set outgoingConversationLinks(List<BpmnConversationLink> value) => set('outgoingConversationLinks', List<Object?>.of(value));
  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  List<BpmnParticipant> get participantRef => (get('participantRef') as List<Object?>).cast<BpmnParticipant>();
  @override
  set participantRef(List<BpmnParticipant> value) => set('participantRef', List<Object?>.of(value));
  @override
  List<BpmnMessageFlow> get messageFlowRefs => (get('messageFlowRefs') as List<Object?>).cast<BpmnMessageFlow>();
  @override
  set messageFlowRefs(List<BpmnMessageFlow> value) => set('messageFlowRefs', List<Object?>.of(value));
  @override
  List<BpmnCorrelationKey> get correlationKeys => (get('correlationKeys') as List<Object?>).cast<BpmnCorrelationKey>();
  @override
  set correlationKeys(List<BpmnCorrelationKey> value) => set('correlationKeys', List<Object?>.of(value));
  BpmnCollaboration? get calledCollaborationRef => get('calledCollaborationRef') as BpmnCollaboration?;
  set calledCollaborationRef(BpmnCollaboration? value) => set('calledCollaborationRef', value);
  List<BpmnParticipantAssociation> get participantAssociations => (get('participantAssociations') as List<Object?>).cast<BpmnParticipantAssociation>();
  set participantAssociations(List<BpmnParticipantAssociation> value) => set('participantAssociations', List<Object?>.of(value));
}

class BpmnConversation extends ModdleElement implements BpmnConversationNode {
  BpmnConversation({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  List<BpmnConversationLink> get incomingConversationLinks => (get('incomingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set incomingConversationLinks(List<BpmnConversationLink> value) => set('incomingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get outgoingConversationLinks => (get('outgoingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set outgoingConversationLinks(List<BpmnConversationLink> value) => set('outgoingConversationLinks', List<Object?>.of(value));
  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  List<BpmnParticipant> get participantRef => (get('participantRef') as List<Object?>).cast<BpmnParticipant>();
  @override
  set participantRef(List<BpmnParticipant> value) => set('participantRef', List<Object?>.of(value));
  @override
  List<BpmnMessageFlow> get messageFlowRefs => (get('messageFlowRefs') as List<Object?>).cast<BpmnMessageFlow>();
  @override
  set messageFlowRefs(List<BpmnMessageFlow> value) => set('messageFlowRefs', List<Object?>.of(value));
  @override
  List<BpmnCorrelationKey> get correlationKeys => (get('correlationKeys') as List<Object?>).cast<BpmnCorrelationKey>();
  @override
  set correlationKeys(List<BpmnCorrelationKey> value) => set('correlationKeys', List<Object?>.of(value));
}

class BpmnSubConversation extends ModdleElement implements BpmnConversationNode {
  BpmnSubConversation({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  List<BpmnConversationLink> get incomingConversationLinks => (get('incomingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set incomingConversationLinks(List<BpmnConversationLink> value) => set('incomingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get outgoingConversationLinks => (get('outgoingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set outgoingConversationLinks(List<BpmnConversationLink> value) => set('outgoingConversationLinks', List<Object?>.of(value));
  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  List<BpmnParticipant> get participantRef => (get('participantRef') as List<Object?>).cast<BpmnParticipant>();
  @override
  set participantRef(List<BpmnParticipant> value) => set('participantRef', List<Object?>.of(value));
  @override
  List<BpmnMessageFlow> get messageFlowRefs => (get('messageFlowRefs') as List<Object?>).cast<BpmnMessageFlow>();
  @override
  set messageFlowRefs(List<BpmnMessageFlow> value) => set('messageFlowRefs', List<Object?>.of(value));
  @override
  List<BpmnCorrelationKey> get correlationKeys => (get('correlationKeys') as List<Object?>).cast<BpmnCorrelationKey>();
  @override
  set correlationKeys(List<BpmnCorrelationKey> value) => set('correlationKeys', List<Object?>.of(value));
  List<BpmnConversationNode> get conversationNodes => (get('conversationNodes') as List<Object?>).cast<BpmnConversationNode>();
  set conversationNodes(List<BpmnConversationNode> value) => set('conversationNodes', List<Object?>.of(value));
}

abstract interface class BpmnConversationNode implements BpmnInteractionNode, BpmnBaseElement {
  String? get name;
  set name(String? value);
  List<BpmnParticipant> get participantRef;
  set participantRef(List<BpmnParticipant> value);
  List<BpmnMessageFlow> get messageFlowRefs;
  set messageFlowRefs(List<BpmnMessageFlow> value);
  List<BpmnCorrelationKey> get correlationKeys;
  set correlationKeys(List<BpmnCorrelationKey> value);
}

class BpmnGlobalConversation extends ModdleElement implements BpmnCollaboration {
  BpmnGlobalConversation({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  bool? get isClosed => get('isClosed') as bool?;
  @override
  set isClosed(bool? value) => set('isClosed', value);
  @override
  List<BpmnParticipant> get participants => (get('participants') as List<Object?>).cast<BpmnParticipant>();
  @override
  set participants(List<BpmnParticipant> value) => set('participants', List<Object?>.of(value));
  @override
  List<BpmnMessageFlow> get messageFlows => (get('messageFlows') as List<Object?>).cast<BpmnMessageFlow>();
  @override
  set messageFlows(List<BpmnMessageFlow> value) => set('messageFlows', List<Object?>.of(value));
  @override
  List<BpmnArtifact> get artifacts => (get('artifacts') as List<Object?>).cast<BpmnArtifact>();
  @override
  set artifacts(List<BpmnArtifact> value) => set('artifacts', List<Object?>.of(value));
  @override
  List<BpmnConversationNode> get conversations => (get('conversations') as List<Object?>).cast<BpmnConversationNode>();
  @override
  set conversations(List<BpmnConversationNode> value) => set('conversations', List<Object?>.of(value));
  @override
  BpmnConversationAssociation? get conversationAssociations => get('conversationAssociations') as BpmnConversationAssociation?;
  @override
  set conversationAssociations(BpmnConversationAssociation? value) => set('conversationAssociations', value);
  @override
  List<BpmnParticipantAssociation> get participantAssociations => (get('participantAssociations') as List<Object?>).cast<BpmnParticipantAssociation>();
  @override
  set participantAssociations(List<BpmnParticipantAssociation> value) => set('participantAssociations', List<Object?>.of(value));
  @override
  List<BpmnMessageFlowAssociation> get messageFlowAssociations => (get('messageFlowAssociations') as List<Object?>).cast<BpmnMessageFlowAssociation>();
  @override
  set messageFlowAssociations(List<BpmnMessageFlowAssociation> value) => set('messageFlowAssociations', List<Object?>.of(value));
  @override
  List<BpmnCorrelationKey> get correlationKeys => (get('correlationKeys') as List<Object?>).cast<BpmnCorrelationKey>();
  @override
  set correlationKeys(List<BpmnCorrelationKey> value) => set('correlationKeys', List<Object?>.of(value));
  @override
  List<BpmnChoreography> get choreographyRef => (get('choreographyRef') as List<Object?>).cast<BpmnChoreography>();
  @override
  set choreographyRef(List<BpmnChoreography> value) => set('choreographyRef', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get conversationLinks => (get('conversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set conversationLinks(List<BpmnConversationLink> value) => set('conversationLinks', List<Object?>.of(value));
}

class BpmnPartnerEntity extends ModdleElement implements BpmnRootElement {
  BpmnPartnerEntity({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  List<BpmnParticipant> get participantRef => (get('participantRef') as List<Object?>).cast<BpmnParticipant>();
  set participantRef(List<BpmnParticipant> value) => set('participantRef', List<Object?>.of(value));
}

class BpmnPartnerRole extends ModdleElement implements BpmnRootElement {
  BpmnPartnerRole({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  List<BpmnParticipant> get participantRef => (get('participantRef') as List<Object?>).cast<BpmnParticipant>();
  set participantRef(List<BpmnParticipant> value) => set('participantRef', List<Object?>.of(value));
}

class BpmnCorrelationProperty extends ModdleElement implements BpmnRootElement {
  BpmnCorrelationProperty({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  List<BpmnCorrelationPropertyRetrievalExpression> get correlationPropertyRetrievalExpression => (get('correlationPropertyRetrievalExpression') as List<Object?>).cast<BpmnCorrelationPropertyRetrievalExpression>();
  set correlationPropertyRetrievalExpression(List<BpmnCorrelationPropertyRetrievalExpression> value) => set('correlationPropertyRetrievalExpression', List<Object?>.of(value));
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  BpmnItemDefinition? get elementType => get('type') as BpmnItemDefinition?;
  set elementType(BpmnItemDefinition? value) => set('type', value);
}

class BpmnError extends ModdleElement implements BpmnRootElement {
  BpmnError({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  BpmnItemDefinition? get structureRef => get('structureRef') as BpmnItemDefinition?;
  set structureRef(BpmnItemDefinition? value) => set('structureRef', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  String? get errorCode => get('errorCode') as String?;
  set errorCode(String? value) => set('errorCode', value);
}

class BpmnCorrelationKey extends ModdleElement implements BpmnBaseElement {
  BpmnCorrelationKey({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  List<BpmnCorrelationProperty> get correlationPropertyRef => (get('correlationPropertyRef') as List<Object?>).cast<BpmnCorrelationProperty>();
  set correlationPropertyRef(List<BpmnCorrelationProperty> value) => set('correlationPropertyRef', List<Object?>.of(value));
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
}

class BpmnExpression extends ModdleElement implements BpmnBaseElement {
  BpmnExpression({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  String? get body => get('body') as String?;
  set body(String? value) => set('body', value);
}

class BpmnFormalExpression extends ModdleElement implements BpmnExpression {
  BpmnFormalExpression({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get body => get('body') as String?;
  @override
  set body(String? value) => set('body', value);
  String? get language => get('language') as String?;
  set language(String? value) => set('language', value);
  BpmnItemDefinition? get evaluatesToTypeRef => get('evaluatesToTypeRef') as BpmnItemDefinition?;
  set evaluatesToTypeRef(BpmnItemDefinition? value) => set('evaluatesToTypeRef', value);
}

class BpmnMessage extends ModdleElement implements BpmnRootElement {
  BpmnMessage({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  BpmnItemDefinition? get itemRef => get('itemRef') as BpmnItemDefinition?;
  set itemRef(BpmnItemDefinition? value) => set('itemRef', value);
}

class BpmnItemDefinition extends ModdleElement implements BpmnRootElement {
  BpmnItemDefinition({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  BpmnItemKind? get itemKind => BpmnItemKind.fromXml(get('itemKind') as String?);
  set itemKind(BpmnItemKind? value) => set('itemKind', value?.xmlValue);
  String? get structureRef => get('structureRef') as String?;
  set structureRef(String? value) => set('structureRef', value);
  bool? get isCollection => get('isCollection') as bool?;
  set isCollection(bool? value) => set('isCollection', value);
  BpmnImport? get importRef => get('import') as BpmnImport?;
  set importRef(BpmnImport? value) => set('import', value);
}

abstract interface class BpmnFlowElement implements BpmnBaseElement {
  String? get name;
  set name(String? value);
  BpmnAuditing? get auditing;
  set auditing(BpmnAuditing? value);
  BpmnMonitoring? get monitoring;
  set monitoring(BpmnMonitoring? value);
  List<BpmnCategoryValue> get categoryValueRef;
  set categoryValueRef(List<BpmnCategoryValue> value);
}

class BpmnSequenceFlow extends ModdleElement implements BpmnFlowElement {
  BpmnSequenceFlow({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  bool? get isImmediate => get('isImmediate') as bool?;
  set isImmediate(bool? value) => set('isImmediate', value);
  BpmnExpression? get conditionExpression => get('conditionExpression') as BpmnExpression?;
  set conditionExpression(BpmnExpression? value) => set('conditionExpression', value);
  BpmnFlowNode? get sourceRef => get('sourceRef') as BpmnFlowNode?;
  set sourceRef(BpmnFlowNode? value) => set('sourceRef', value);
  BpmnFlowNode? get targetRef => get('targetRef') as BpmnFlowNode?;
  set targetRef(BpmnFlowNode? value) => set('targetRef', value);
}

abstract interface class BpmnFlowElementsContainer implements BpmnBaseElement {
  List<BpmnLaneSet> get laneSets;
  set laneSets(List<BpmnLaneSet> value);
  List<BpmnFlowElement> get flowElements;
  set flowElements(List<BpmnFlowElement> value);
}

abstract interface class BpmnCallableElement implements BpmnRootElement {
  String? get name;
  set name(String? value);
  BpmnInputOutputSpecification? get ioSpecification;
  set ioSpecification(BpmnInputOutputSpecification? value);
  List<BpmnInterface> get supportedInterfaceRef;
  set supportedInterfaceRef(List<BpmnInterface> value);
  List<BpmnInputOutputBinding> get ioBinding;
  set ioBinding(List<BpmnInputOutputBinding> value);
}

abstract interface class BpmnFlowNode implements BpmnFlowElement {
  List<BpmnSequenceFlow> get incoming;
  set incoming(List<BpmnSequenceFlow> value);
  List<BpmnSequenceFlow> get outgoing;
  set outgoing(List<BpmnSequenceFlow> value);
  List<BpmnLane> get lanes;
  set lanes(List<BpmnLane> value);
}

class BpmnCorrelationPropertyRetrievalExpression extends ModdleElement implements BpmnBaseElement {
  BpmnCorrelationPropertyRetrievalExpression({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  BpmnFormalExpression? get messagePath => get('messagePath') as BpmnFormalExpression?;
  set messagePath(BpmnFormalExpression? value) => set('messagePath', value);
  BpmnMessage? get messageRef => get('messageRef') as BpmnMessage?;
  set messageRef(BpmnMessage? value) => set('messageRef', value);
}

class BpmnCorrelationPropertyBinding extends ModdleElement implements BpmnBaseElement {
  BpmnCorrelationPropertyBinding({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  BpmnFormalExpression? get dataPath => get('dataPath') as BpmnFormalExpression?;
  set dataPath(BpmnFormalExpression? value) => set('dataPath', value);
  BpmnCorrelationProperty? get correlationPropertyRef => get('correlationPropertyRef') as BpmnCorrelationProperty?;
  set correlationPropertyRef(BpmnCorrelationProperty? value) => set('correlationPropertyRef', value);
}

class BpmnResource extends ModdleElement implements BpmnRootElement {
  BpmnResource({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  List<BpmnResourceParameter> get resourceParameters => (get('resourceParameters') as List<Object?>).cast<BpmnResourceParameter>();
  set resourceParameters(List<BpmnResourceParameter> value) => set('resourceParameters', List<Object?>.of(value));
}

class BpmnResourceParameter extends ModdleElement implements BpmnBaseElement {
  BpmnResourceParameter({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  bool? get isRequired => get('isRequired') as bool?;
  set isRequired(bool? value) => set('isRequired', value);
  BpmnItemDefinition? get elementType => get('type') as BpmnItemDefinition?;
  set elementType(BpmnItemDefinition? value) => set('type', value);
}

class BpmnCorrelationSubscription extends ModdleElement implements BpmnBaseElement {
  BpmnCorrelationSubscription({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  BpmnCorrelationKey? get correlationKeyRef => get('correlationKeyRef') as BpmnCorrelationKey?;
  set correlationKeyRef(BpmnCorrelationKey? value) => set('correlationKeyRef', value);
  List<BpmnCorrelationPropertyBinding> get correlationPropertyBinding => (get('correlationPropertyBinding') as List<Object?>).cast<BpmnCorrelationPropertyBinding>();
  set correlationPropertyBinding(List<BpmnCorrelationPropertyBinding> value) => set('correlationPropertyBinding', List<Object?>.of(value));
}

class BpmnMessageFlow extends ModdleElement implements BpmnBaseElement {
  BpmnMessageFlow({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  BpmnInteractionNode? get sourceRef => get('sourceRef') as BpmnInteractionNode?;
  set sourceRef(BpmnInteractionNode? value) => set('sourceRef', value);
  BpmnInteractionNode? get targetRef => get('targetRef') as BpmnInteractionNode?;
  set targetRef(BpmnInteractionNode? value) => set('targetRef', value);
  BpmnMessage? get messageRef => get('messageRef') as BpmnMessage?;
  set messageRef(BpmnMessage? value) => set('messageRef', value);
}

class BpmnMessageFlowAssociation extends ModdleElement implements BpmnBaseElement {
  BpmnMessageFlowAssociation({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  BpmnMessageFlow? get innerMessageFlowRef => get('innerMessageFlowRef') as BpmnMessageFlow?;
  set innerMessageFlowRef(BpmnMessageFlow? value) => set('innerMessageFlowRef', value);
  BpmnMessageFlow? get outerMessageFlowRef => get('outerMessageFlowRef') as BpmnMessageFlow?;
  set outerMessageFlowRef(BpmnMessageFlow? value) => set('outerMessageFlowRef', value);
}

abstract interface class BpmnInteractionNode implements ModdleElement {
  List<BpmnConversationLink> get incomingConversationLinks;
  set incomingConversationLinks(List<BpmnConversationLink> value);
  List<BpmnConversationLink> get outgoingConversationLinks;
  set outgoingConversationLinks(List<BpmnConversationLink> value);
}

class BpmnParticipant extends ModdleElement implements BpmnInteractionNode, BpmnBaseElement {
  BpmnParticipant({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  List<BpmnConversationLink> get incomingConversationLinks => (get('incomingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set incomingConversationLinks(List<BpmnConversationLink> value) => set('incomingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get outgoingConversationLinks => (get('outgoingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set outgoingConversationLinks(List<BpmnConversationLink> value) => set('outgoingConversationLinks', List<Object?>.of(value));
  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  List<BpmnInterface> get interfaceRef => (get('interfaceRef') as List<Object?>).cast<BpmnInterface>();
  set interfaceRef(List<BpmnInterface> value) => set('interfaceRef', List<Object?>.of(value));
  BpmnParticipantMultiplicity? get participantMultiplicity => get('participantMultiplicity') as BpmnParticipantMultiplicity?;
  set participantMultiplicity(BpmnParticipantMultiplicity? value) => set('participantMultiplicity', value);
  List<BpmnEndPoint> get endPointRefs => (get('endPointRefs') as List<Object?>).cast<BpmnEndPoint>();
  set endPointRefs(List<BpmnEndPoint> value) => set('endPointRefs', List<Object?>.of(value));
  BpmnProcess? get processRef => get('processRef') as BpmnProcess?;
  set processRef(BpmnProcess? value) => set('processRef', value);
}

class BpmnParticipantAssociation extends ModdleElement implements BpmnBaseElement {
  BpmnParticipantAssociation({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  BpmnParticipant? get innerParticipantRef => get('innerParticipantRef') as BpmnParticipant?;
  set innerParticipantRef(BpmnParticipant? value) => set('innerParticipantRef', value);
  BpmnParticipant? get outerParticipantRef => get('outerParticipantRef') as BpmnParticipant?;
  set outerParticipantRef(BpmnParticipant? value) => set('outerParticipantRef', value);
}

class BpmnParticipantMultiplicity extends ModdleElement implements BpmnBaseElement {
  BpmnParticipantMultiplicity({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  int? get minimum => get('minimum') as int?;
  set minimum(int? value) => set('minimum', value);
  int? get maximum => get('maximum') as int?;
  set maximum(int? value) => set('maximum', value);
}

class BpmnCollaboration extends ModdleElement implements BpmnRootElement {
  BpmnCollaboration({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  bool? get isClosed => get('isClosed') as bool?;
  set isClosed(bool? value) => set('isClosed', value);
  List<BpmnParticipant> get participants => (get('participants') as List<Object?>).cast<BpmnParticipant>();
  set participants(List<BpmnParticipant> value) => set('participants', List<Object?>.of(value));
  List<BpmnMessageFlow> get messageFlows => (get('messageFlows') as List<Object?>).cast<BpmnMessageFlow>();
  set messageFlows(List<BpmnMessageFlow> value) => set('messageFlows', List<Object?>.of(value));
  List<BpmnArtifact> get artifacts => (get('artifacts') as List<Object?>).cast<BpmnArtifact>();
  set artifacts(List<BpmnArtifact> value) => set('artifacts', List<Object?>.of(value));
  List<BpmnConversationNode> get conversations => (get('conversations') as List<Object?>).cast<BpmnConversationNode>();
  set conversations(List<BpmnConversationNode> value) => set('conversations', List<Object?>.of(value));
  BpmnConversationAssociation? get conversationAssociations => get('conversationAssociations') as BpmnConversationAssociation?;
  set conversationAssociations(BpmnConversationAssociation? value) => set('conversationAssociations', value);
  List<BpmnParticipantAssociation> get participantAssociations => (get('participantAssociations') as List<Object?>).cast<BpmnParticipantAssociation>();
  set participantAssociations(List<BpmnParticipantAssociation> value) => set('participantAssociations', List<Object?>.of(value));
  List<BpmnMessageFlowAssociation> get messageFlowAssociations => (get('messageFlowAssociations') as List<Object?>).cast<BpmnMessageFlowAssociation>();
  set messageFlowAssociations(List<BpmnMessageFlowAssociation> value) => set('messageFlowAssociations', List<Object?>.of(value));
  List<BpmnCorrelationKey> get correlationKeys => (get('correlationKeys') as List<Object?>).cast<BpmnCorrelationKey>();
  set correlationKeys(List<BpmnCorrelationKey> value) => set('correlationKeys', List<Object?>.of(value));
  List<BpmnChoreography> get choreographyRef => (get('choreographyRef') as List<Object?>).cast<BpmnChoreography>();
  set choreographyRef(List<BpmnChoreography> value) => set('choreographyRef', List<Object?>.of(value));
  List<BpmnConversationLink> get conversationLinks => (get('conversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  set conversationLinks(List<BpmnConversationLink> value) => set('conversationLinks', List<Object?>.of(value));
}

abstract interface class BpmnChoreographyActivity implements BpmnFlowNode {
  List<BpmnParticipant> get participantRef;
  set participantRef(List<BpmnParticipant> value);
  BpmnParticipant? get initiatingParticipantRef;
  set initiatingParticipantRef(BpmnParticipant? value);
  List<BpmnCorrelationKey> get correlationKeys;
  set correlationKeys(List<BpmnCorrelationKey> value);
  BpmnChoreographyLoopType? get loopType;
  set loopType(BpmnChoreographyLoopType? value);
}

class BpmnCallChoreography extends ModdleElement implements BpmnChoreographyActivity {
  BpmnCallChoreography({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get incoming => (get('incoming') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set incoming(List<BpmnSequenceFlow> value) => set('incoming', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get outgoing => (get('outgoing') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set outgoing(List<BpmnSequenceFlow> value) => set('outgoing', List<Object?>.of(value));
  @override
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  @override
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  @override
  List<BpmnParticipant> get participantRef => (get('participantRef') as List<Object?>).cast<BpmnParticipant>();
  @override
  set participantRef(List<BpmnParticipant> value) => set('participantRef', List<Object?>.of(value));
  @override
  BpmnParticipant? get initiatingParticipantRef => get('initiatingParticipantRef') as BpmnParticipant?;
  @override
  set initiatingParticipantRef(BpmnParticipant? value) => set('initiatingParticipantRef', value);
  @override
  List<BpmnCorrelationKey> get correlationKeys => (get('correlationKeys') as List<Object?>).cast<BpmnCorrelationKey>();
  @override
  set correlationKeys(List<BpmnCorrelationKey> value) => set('correlationKeys', List<Object?>.of(value));
  @override
  BpmnChoreographyLoopType? get loopType => BpmnChoreographyLoopType.fromXml(get('loopType') as String?);
  @override
  set loopType(BpmnChoreographyLoopType? value) => set('loopType', value?.xmlValue);
  BpmnChoreography? get calledChoreographyRef => get('calledChoreographyRef') as BpmnChoreography?;
  set calledChoreographyRef(BpmnChoreography? value) => set('calledChoreographyRef', value);
  List<BpmnParticipantAssociation> get participantAssociations => (get('participantAssociations') as List<Object?>).cast<BpmnParticipantAssociation>();
  set participantAssociations(List<BpmnParticipantAssociation> value) => set('participantAssociations', List<Object?>.of(value));
}

class BpmnSubChoreography extends ModdleElement implements BpmnChoreographyActivity, BpmnFlowElementsContainer {
  BpmnSubChoreography({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get incoming => (get('incoming') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set incoming(List<BpmnSequenceFlow> value) => set('incoming', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get outgoing => (get('outgoing') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set outgoing(List<BpmnSequenceFlow> value) => set('outgoing', List<Object?>.of(value));
  @override
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  @override
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  @override
  List<BpmnParticipant> get participantRef => (get('participantRef') as List<Object?>).cast<BpmnParticipant>();
  @override
  set participantRef(List<BpmnParticipant> value) => set('participantRef', List<Object?>.of(value));
  @override
  BpmnParticipant? get initiatingParticipantRef => get('initiatingParticipantRef') as BpmnParticipant?;
  @override
  set initiatingParticipantRef(BpmnParticipant? value) => set('initiatingParticipantRef', value);
  @override
  List<BpmnCorrelationKey> get correlationKeys => (get('correlationKeys') as List<Object?>).cast<BpmnCorrelationKey>();
  @override
  set correlationKeys(List<BpmnCorrelationKey> value) => set('correlationKeys', List<Object?>.of(value));
  @override
  BpmnChoreographyLoopType? get loopType => BpmnChoreographyLoopType.fromXml(get('loopType') as String?);
  @override
  set loopType(BpmnChoreographyLoopType? value) => set('loopType', value?.xmlValue);
  @override
  List<BpmnLaneSet> get laneSets => (get('laneSets') as List<Object?>).cast<BpmnLaneSet>();
  @override
  set laneSets(List<BpmnLaneSet> value) => set('laneSets', List<Object?>.of(value));
  @override
  List<BpmnFlowElement> get flowElements => (get('flowElements') as List<Object?>).cast<BpmnFlowElement>();
  @override
  set flowElements(List<BpmnFlowElement> value) => set('flowElements', List<Object?>.of(value));
  List<BpmnArtifact> get artifacts => (get('artifacts') as List<Object?>).cast<BpmnArtifact>();
  set artifacts(List<BpmnArtifact> value) => set('artifacts', List<Object?>.of(value));
}

class BpmnChoreographyTask extends ModdleElement implements BpmnChoreographyActivity {
  BpmnChoreographyTask({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get incoming => (get('incoming') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set incoming(List<BpmnSequenceFlow> value) => set('incoming', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get outgoing => (get('outgoing') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set outgoing(List<BpmnSequenceFlow> value) => set('outgoing', List<Object?>.of(value));
  @override
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  @override
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  @override
  List<BpmnParticipant> get participantRef => (get('participantRef') as List<Object?>).cast<BpmnParticipant>();
  @override
  set participantRef(List<BpmnParticipant> value) => set('participantRef', List<Object?>.of(value));
  @override
  BpmnParticipant? get initiatingParticipantRef => get('initiatingParticipantRef') as BpmnParticipant?;
  @override
  set initiatingParticipantRef(BpmnParticipant? value) => set('initiatingParticipantRef', value);
  @override
  List<BpmnCorrelationKey> get correlationKeys => (get('correlationKeys') as List<Object?>).cast<BpmnCorrelationKey>();
  @override
  set correlationKeys(List<BpmnCorrelationKey> value) => set('correlationKeys', List<Object?>.of(value));
  @override
  BpmnChoreographyLoopType? get loopType => BpmnChoreographyLoopType.fromXml(get('loopType') as String?);
  @override
  set loopType(BpmnChoreographyLoopType? value) => set('loopType', value?.xmlValue);
  List<BpmnMessageFlow> get messageFlowRef => (get('messageFlowRef') as List<Object?>).cast<BpmnMessageFlow>();
  set messageFlowRef(List<BpmnMessageFlow> value) => set('messageFlowRef', List<Object?>.of(value));
}

class BpmnChoreography extends ModdleElement implements BpmnCollaboration, BpmnFlowElementsContainer {
  BpmnChoreography({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  bool? get isClosed => get('isClosed') as bool?;
  @override
  set isClosed(bool? value) => set('isClosed', value);
  @override
  List<BpmnParticipant> get participants => (get('participants') as List<Object?>).cast<BpmnParticipant>();
  @override
  set participants(List<BpmnParticipant> value) => set('participants', List<Object?>.of(value));
  @override
  List<BpmnMessageFlow> get messageFlows => (get('messageFlows') as List<Object?>).cast<BpmnMessageFlow>();
  @override
  set messageFlows(List<BpmnMessageFlow> value) => set('messageFlows', List<Object?>.of(value));
  @override
  List<BpmnArtifact> get artifacts => (get('artifacts') as List<Object?>).cast<BpmnArtifact>();
  @override
  set artifacts(List<BpmnArtifact> value) => set('artifacts', List<Object?>.of(value));
  @override
  List<BpmnConversationNode> get conversations => (get('conversations') as List<Object?>).cast<BpmnConversationNode>();
  @override
  set conversations(List<BpmnConversationNode> value) => set('conversations', List<Object?>.of(value));
  @override
  BpmnConversationAssociation? get conversationAssociations => get('conversationAssociations') as BpmnConversationAssociation?;
  @override
  set conversationAssociations(BpmnConversationAssociation? value) => set('conversationAssociations', value);
  @override
  List<BpmnParticipantAssociation> get participantAssociations => (get('participantAssociations') as List<Object?>).cast<BpmnParticipantAssociation>();
  @override
  set participantAssociations(List<BpmnParticipantAssociation> value) => set('participantAssociations', List<Object?>.of(value));
  @override
  List<BpmnMessageFlowAssociation> get messageFlowAssociations => (get('messageFlowAssociations') as List<Object?>).cast<BpmnMessageFlowAssociation>();
  @override
  set messageFlowAssociations(List<BpmnMessageFlowAssociation> value) => set('messageFlowAssociations', List<Object?>.of(value));
  @override
  List<BpmnCorrelationKey> get correlationKeys => (get('correlationKeys') as List<Object?>).cast<BpmnCorrelationKey>();
  @override
  set correlationKeys(List<BpmnCorrelationKey> value) => set('correlationKeys', List<Object?>.of(value));
  @override
  List<BpmnChoreography> get choreographyRef => (get('choreographyRef') as List<Object?>).cast<BpmnChoreography>();
  @override
  set choreographyRef(List<BpmnChoreography> value) => set('choreographyRef', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get conversationLinks => (get('conversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set conversationLinks(List<BpmnConversationLink> value) => set('conversationLinks', List<Object?>.of(value));
  @override
  List<BpmnLaneSet> get laneSets => (get('laneSets') as List<Object?>).cast<BpmnLaneSet>();
  @override
  set laneSets(List<BpmnLaneSet> value) => set('laneSets', List<Object?>.of(value));
  @override
  List<BpmnFlowElement> get flowElements => (get('flowElements') as List<Object?>).cast<BpmnFlowElement>();
  @override
  set flowElements(List<BpmnFlowElement> value) => set('flowElements', List<Object?>.of(value));
}

class BpmnGlobalChoreographyTask extends ModdleElement implements BpmnChoreography {
  BpmnGlobalChoreographyTask({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  bool? get isClosed => get('isClosed') as bool?;
  @override
  set isClosed(bool? value) => set('isClosed', value);
  @override
  List<BpmnParticipant> get participants => (get('participants') as List<Object?>).cast<BpmnParticipant>();
  @override
  set participants(List<BpmnParticipant> value) => set('participants', List<Object?>.of(value));
  @override
  List<BpmnMessageFlow> get messageFlows => (get('messageFlows') as List<Object?>).cast<BpmnMessageFlow>();
  @override
  set messageFlows(List<BpmnMessageFlow> value) => set('messageFlows', List<Object?>.of(value));
  @override
  List<BpmnArtifact> get artifacts => (get('artifacts') as List<Object?>).cast<BpmnArtifact>();
  @override
  set artifacts(List<BpmnArtifact> value) => set('artifacts', List<Object?>.of(value));
  @override
  List<BpmnConversationNode> get conversations => (get('conversations') as List<Object?>).cast<BpmnConversationNode>();
  @override
  set conversations(List<BpmnConversationNode> value) => set('conversations', List<Object?>.of(value));
  @override
  BpmnConversationAssociation? get conversationAssociations => get('conversationAssociations') as BpmnConversationAssociation?;
  @override
  set conversationAssociations(BpmnConversationAssociation? value) => set('conversationAssociations', value);
  @override
  List<BpmnParticipantAssociation> get participantAssociations => (get('participantAssociations') as List<Object?>).cast<BpmnParticipantAssociation>();
  @override
  set participantAssociations(List<BpmnParticipantAssociation> value) => set('participantAssociations', List<Object?>.of(value));
  @override
  List<BpmnMessageFlowAssociation> get messageFlowAssociations => (get('messageFlowAssociations') as List<Object?>).cast<BpmnMessageFlowAssociation>();
  @override
  set messageFlowAssociations(List<BpmnMessageFlowAssociation> value) => set('messageFlowAssociations', List<Object?>.of(value));
  @override
  List<BpmnCorrelationKey> get correlationKeys => (get('correlationKeys') as List<Object?>).cast<BpmnCorrelationKey>();
  @override
  set correlationKeys(List<BpmnCorrelationKey> value) => set('correlationKeys', List<Object?>.of(value));
  @override
  List<BpmnChoreography> get choreographyRef => (get('choreographyRef') as List<Object?>).cast<BpmnChoreography>();
  @override
  set choreographyRef(List<BpmnChoreography> value) => set('choreographyRef', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get conversationLinks => (get('conversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set conversationLinks(List<BpmnConversationLink> value) => set('conversationLinks', List<Object?>.of(value));
  @override
  List<BpmnLaneSet> get laneSets => (get('laneSets') as List<Object?>).cast<BpmnLaneSet>();
  @override
  set laneSets(List<BpmnLaneSet> value) => set('laneSets', List<Object?>.of(value));
  @override
  List<BpmnFlowElement> get flowElements => (get('flowElements') as List<Object?>).cast<BpmnFlowElement>();
  @override
  set flowElements(List<BpmnFlowElement> value) => set('flowElements', List<Object?>.of(value));
  BpmnParticipant? get initiatingParticipantRef => get('initiatingParticipantRef') as BpmnParticipant?;
  set initiatingParticipantRef(BpmnParticipant? value) => set('initiatingParticipantRef', value);
}

class BpmnTextAnnotation extends ModdleElement implements BpmnArtifact {
  BpmnTextAnnotation({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  String? get text => get('text') as String?;
  set text(String? value) => set('text', value);
  String? get textFormat => get('textFormat') as String?;
  set textFormat(String? value) => set('textFormat', value);
}

class BpmnGroup extends ModdleElement implements BpmnArtifact {
  BpmnGroup({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  BpmnCategoryValue? get categoryValueRef => get('categoryValueRef') as BpmnCategoryValue?;
  set categoryValueRef(BpmnCategoryValue? value) => set('categoryValueRef', value);
}

class BpmnAssociation extends ModdleElement implements BpmnArtifact {
  BpmnAssociation({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  BpmnAssociationDirection? get associationDirection => BpmnAssociationDirection.fromXml(get('associationDirection') as String?);
  set associationDirection(BpmnAssociationDirection? value) => set('associationDirection', value?.xmlValue);
  BpmnBaseElement? get sourceRef => get('sourceRef') as BpmnBaseElement?;
  set sourceRef(BpmnBaseElement? value) => set('sourceRef', value);
  BpmnBaseElement? get targetRef => get('targetRef') as BpmnBaseElement?;
  set targetRef(BpmnBaseElement? value) => set('targetRef', value);
}

class BpmnCategory extends ModdleElement implements BpmnRootElement {
  BpmnCategory({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  List<BpmnCategoryValue> get categoryValue => (get('categoryValue') as List<Object?>).cast<BpmnCategoryValue>();
  set categoryValue(List<BpmnCategoryValue> value) => set('categoryValue', List<Object?>.of(value));
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
}

abstract interface class BpmnArtifact implements BpmnBaseElement {
}

class BpmnCategoryValue extends ModdleElement implements BpmnBaseElement {
  BpmnCategoryValue({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  List<BpmnFlowElement> get categorizedFlowElements => (get('categorizedFlowElements') as List<Object?>).cast<BpmnFlowElement>();
  set categorizedFlowElements(List<BpmnFlowElement> value) => set('categorizedFlowElements', List<Object?>.of(value));
  String? get value => get('value') as String?;
  set value(String? value) => set('value', value);
}

abstract interface class BpmnActivity implements BpmnFlowNode {
  bool? get isForCompensation;
  set isForCompensation(bool? value);
  BpmnSequenceFlow? get defaultValue;
  set defaultValue(BpmnSequenceFlow? value);
  BpmnInputOutputSpecification? get ioSpecification;
  set ioSpecification(BpmnInputOutputSpecification? value);
  List<BpmnBoundaryEvent> get boundaryEventRefs;
  set boundaryEventRefs(List<BpmnBoundaryEvent> value);
  List<BpmnProperty> get properties;
  set properties(List<BpmnProperty> value);
  List<BpmnDataInputAssociation> get dataInputAssociations;
  set dataInputAssociations(List<BpmnDataInputAssociation> value);
  List<BpmnDataOutputAssociation> get dataOutputAssociations;
  set dataOutputAssociations(List<BpmnDataOutputAssociation> value);
  int? get startQuantity;
  set startQuantity(int? value);
  List<BpmnResourceRole> get resources;
  set resources(List<BpmnResourceRole> value);
  int? get completionQuantity;
  set completionQuantity(int? value);
  BpmnLoopCharacteristics? get loopCharacteristics;
  set loopCharacteristics(BpmnLoopCharacteristics? value);
}

class BpmnServiceTask extends ModdleElement implements BpmnTask {
  BpmnServiceTask({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get incoming => (get('incoming') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set incoming(List<BpmnSequenceFlow> value) => set('incoming', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get outgoing => (get('outgoing') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set outgoing(List<BpmnSequenceFlow> value) => set('outgoing', List<Object?>.of(value));
  @override
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  @override
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  @override
  bool? get isForCompensation => get('isForCompensation') as bool?;
  @override
  set isForCompensation(bool? value) => set('isForCompensation', value);
  @override
  BpmnSequenceFlow? get defaultValue => get('default') as BpmnSequenceFlow?;
  @override
  set defaultValue(BpmnSequenceFlow? value) => set('default', value);
  @override
  BpmnInputOutputSpecification? get ioSpecification => get('ioSpecification') as BpmnInputOutputSpecification?;
  @override
  set ioSpecification(BpmnInputOutputSpecification? value) => set('ioSpecification', value);
  @override
  List<BpmnBoundaryEvent> get boundaryEventRefs => (get('boundaryEventRefs') as List<Object?>).cast<BpmnBoundaryEvent>();
  @override
  set boundaryEventRefs(List<BpmnBoundaryEvent> value) => set('boundaryEventRefs', List<Object?>.of(value));
  @override
  List<BpmnProperty> get properties => (get('properties') as List<Object?>).cast<BpmnProperty>();
  @override
  set properties(List<BpmnProperty> value) => set('properties', List<Object?>.of(value));
  @override
  List<BpmnDataInputAssociation> get dataInputAssociations => (get('dataInputAssociations') as List<Object?>).cast<BpmnDataInputAssociation>();
  @override
  set dataInputAssociations(List<BpmnDataInputAssociation> value) => set('dataInputAssociations', List<Object?>.of(value));
  @override
  List<BpmnDataOutputAssociation> get dataOutputAssociations => (get('dataOutputAssociations') as List<Object?>).cast<BpmnDataOutputAssociation>();
  @override
  set dataOutputAssociations(List<BpmnDataOutputAssociation> value) => set('dataOutputAssociations', List<Object?>.of(value));
  @override
  int? get startQuantity => get('startQuantity') as int?;
  @override
  set startQuantity(int? value) => set('startQuantity', value);
  @override
  List<BpmnResourceRole> get resources => (get('resources') as List<Object?>).cast<BpmnResourceRole>();
  @override
  set resources(List<BpmnResourceRole> value) => set('resources', List<Object?>.of(value));
  @override
  int? get completionQuantity => get('completionQuantity') as int?;
  @override
  set completionQuantity(int? value) => set('completionQuantity', value);
  @override
  BpmnLoopCharacteristics? get loopCharacteristics => get('loopCharacteristics') as BpmnLoopCharacteristics?;
  @override
  set loopCharacteristics(BpmnLoopCharacteristics? value) => set('loopCharacteristics', value);
  @override
  List<BpmnConversationLink> get incomingConversationLinks => (get('incomingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set incomingConversationLinks(List<BpmnConversationLink> value) => set('incomingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get outgoingConversationLinks => (get('outgoingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set outgoingConversationLinks(List<BpmnConversationLink> value) => set('outgoingConversationLinks', List<Object?>.of(value));
  String? get implementation => get('implementation') as String?;
  set implementation(String? value) => set('implementation', value);
  BpmnOperation? get operationRef => get('operationRef') as BpmnOperation?;
  set operationRef(BpmnOperation? value) => set('operationRef', value);
}

class BpmnSubProcess extends ModdleElement implements BpmnActivity, BpmnFlowElementsContainer, BpmnInteractionNode {
  BpmnSubProcess({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get incoming => (get('incoming') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set incoming(List<BpmnSequenceFlow> value) => set('incoming', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get outgoing => (get('outgoing') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set outgoing(List<BpmnSequenceFlow> value) => set('outgoing', List<Object?>.of(value));
  @override
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  @override
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  @override
  bool? get isForCompensation => get('isForCompensation') as bool?;
  @override
  set isForCompensation(bool? value) => set('isForCompensation', value);
  @override
  BpmnSequenceFlow? get defaultValue => get('default') as BpmnSequenceFlow?;
  @override
  set defaultValue(BpmnSequenceFlow? value) => set('default', value);
  @override
  BpmnInputOutputSpecification? get ioSpecification => get('ioSpecification') as BpmnInputOutputSpecification?;
  @override
  set ioSpecification(BpmnInputOutputSpecification? value) => set('ioSpecification', value);
  @override
  List<BpmnBoundaryEvent> get boundaryEventRefs => (get('boundaryEventRefs') as List<Object?>).cast<BpmnBoundaryEvent>();
  @override
  set boundaryEventRefs(List<BpmnBoundaryEvent> value) => set('boundaryEventRefs', List<Object?>.of(value));
  @override
  List<BpmnProperty> get properties => (get('properties') as List<Object?>).cast<BpmnProperty>();
  @override
  set properties(List<BpmnProperty> value) => set('properties', List<Object?>.of(value));
  @override
  List<BpmnDataInputAssociation> get dataInputAssociations => (get('dataInputAssociations') as List<Object?>).cast<BpmnDataInputAssociation>();
  @override
  set dataInputAssociations(List<BpmnDataInputAssociation> value) => set('dataInputAssociations', List<Object?>.of(value));
  @override
  List<BpmnDataOutputAssociation> get dataOutputAssociations => (get('dataOutputAssociations') as List<Object?>).cast<BpmnDataOutputAssociation>();
  @override
  set dataOutputAssociations(List<BpmnDataOutputAssociation> value) => set('dataOutputAssociations', List<Object?>.of(value));
  @override
  int? get startQuantity => get('startQuantity') as int?;
  @override
  set startQuantity(int? value) => set('startQuantity', value);
  @override
  List<BpmnResourceRole> get resources => (get('resources') as List<Object?>).cast<BpmnResourceRole>();
  @override
  set resources(List<BpmnResourceRole> value) => set('resources', List<Object?>.of(value));
  @override
  int? get completionQuantity => get('completionQuantity') as int?;
  @override
  set completionQuantity(int? value) => set('completionQuantity', value);
  @override
  BpmnLoopCharacteristics? get loopCharacteristics => get('loopCharacteristics') as BpmnLoopCharacteristics?;
  @override
  set loopCharacteristics(BpmnLoopCharacteristics? value) => set('loopCharacteristics', value);
  @override
  List<BpmnLaneSet> get laneSets => (get('laneSets') as List<Object?>).cast<BpmnLaneSet>();
  @override
  set laneSets(List<BpmnLaneSet> value) => set('laneSets', List<Object?>.of(value));
  @override
  List<BpmnFlowElement> get flowElements => (get('flowElements') as List<Object?>).cast<BpmnFlowElement>();
  @override
  set flowElements(List<BpmnFlowElement> value) => set('flowElements', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get incomingConversationLinks => (get('incomingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set incomingConversationLinks(List<BpmnConversationLink> value) => set('incomingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get outgoingConversationLinks => (get('outgoingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set outgoingConversationLinks(List<BpmnConversationLink> value) => set('outgoingConversationLinks', List<Object?>.of(value));
  bool? get triggeredByEvent => get('triggeredByEvent') as bool?;
  set triggeredByEvent(bool? value) => set('triggeredByEvent', value);
  List<BpmnArtifact> get artifacts => (get('artifacts') as List<Object?>).cast<BpmnArtifact>();
  set artifacts(List<BpmnArtifact> value) => set('artifacts', List<Object?>.of(value));
}

abstract interface class BpmnLoopCharacteristics implements BpmnBaseElement {
}

class BpmnMultiInstanceLoopCharacteristics extends ModdleElement implements BpmnLoopCharacteristics {
  BpmnMultiInstanceLoopCharacteristics({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  bool? get isSequential => get('isSequential') as bool?;
  set isSequential(bool? value) => set('isSequential', value);
  BpmnMultiInstanceBehavior? get behavior => BpmnMultiInstanceBehavior.fromXml(get('behavior') as String?);
  set behavior(BpmnMultiInstanceBehavior? value) => set('behavior', value?.xmlValue);
  BpmnExpression? get loopCardinality => get('loopCardinality') as BpmnExpression?;
  set loopCardinality(BpmnExpression? value) => set('loopCardinality', value);
  BpmnItemAwareElement? get loopDataInputRef => get('loopDataInputRef') as BpmnItemAwareElement?;
  set loopDataInputRef(BpmnItemAwareElement? value) => set('loopDataInputRef', value);
  BpmnItemAwareElement? get loopDataOutputRef => get('loopDataOutputRef') as BpmnItemAwareElement?;
  set loopDataOutputRef(BpmnItemAwareElement? value) => set('loopDataOutputRef', value);
  BpmnDataInput? get inputDataItem => get('inputDataItem') as BpmnDataInput?;
  set inputDataItem(BpmnDataInput? value) => set('inputDataItem', value);
  BpmnDataOutput? get outputDataItem => get('outputDataItem') as BpmnDataOutput?;
  set outputDataItem(BpmnDataOutput? value) => set('outputDataItem', value);
  List<BpmnComplexBehaviorDefinition> get complexBehaviorDefinition => (get('complexBehaviorDefinition') as List<Object?>).cast<BpmnComplexBehaviorDefinition>();
  set complexBehaviorDefinition(List<BpmnComplexBehaviorDefinition> value) => set('complexBehaviorDefinition', List<Object?>.of(value));
  BpmnExpression? get completionCondition => get('completionCondition') as BpmnExpression?;
  set completionCondition(BpmnExpression? value) => set('completionCondition', value);
  BpmnEventDefinition? get oneBehaviorEventRef => get('oneBehaviorEventRef') as BpmnEventDefinition?;
  set oneBehaviorEventRef(BpmnEventDefinition? value) => set('oneBehaviorEventRef', value);
  BpmnEventDefinition? get noneBehaviorEventRef => get('noneBehaviorEventRef') as BpmnEventDefinition?;
  set noneBehaviorEventRef(BpmnEventDefinition? value) => set('noneBehaviorEventRef', value);
}

class BpmnStandardLoopCharacteristics extends ModdleElement implements BpmnLoopCharacteristics {
  BpmnStandardLoopCharacteristics({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  bool? get testBefore => get('testBefore') as bool?;
  set testBefore(bool? value) => set('testBefore', value);
  BpmnExpression? get loopCondition => get('loopCondition') as BpmnExpression?;
  set loopCondition(BpmnExpression? value) => set('loopCondition', value);
  int? get loopMaximum => get('loopMaximum') as int?;
  set loopMaximum(int? value) => set('loopMaximum', value);
}

class BpmnCallActivity extends ModdleElement implements BpmnActivity, BpmnInteractionNode {
  BpmnCallActivity({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get incoming => (get('incoming') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set incoming(List<BpmnSequenceFlow> value) => set('incoming', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get outgoing => (get('outgoing') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set outgoing(List<BpmnSequenceFlow> value) => set('outgoing', List<Object?>.of(value));
  @override
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  @override
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  @override
  bool? get isForCompensation => get('isForCompensation') as bool?;
  @override
  set isForCompensation(bool? value) => set('isForCompensation', value);
  @override
  BpmnSequenceFlow? get defaultValue => get('default') as BpmnSequenceFlow?;
  @override
  set defaultValue(BpmnSequenceFlow? value) => set('default', value);
  @override
  BpmnInputOutputSpecification? get ioSpecification => get('ioSpecification') as BpmnInputOutputSpecification?;
  @override
  set ioSpecification(BpmnInputOutputSpecification? value) => set('ioSpecification', value);
  @override
  List<BpmnBoundaryEvent> get boundaryEventRefs => (get('boundaryEventRefs') as List<Object?>).cast<BpmnBoundaryEvent>();
  @override
  set boundaryEventRefs(List<BpmnBoundaryEvent> value) => set('boundaryEventRefs', List<Object?>.of(value));
  @override
  List<BpmnProperty> get properties => (get('properties') as List<Object?>).cast<BpmnProperty>();
  @override
  set properties(List<BpmnProperty> value) => set('properties', List<Object?>.of(value));
  @override
  List<BpmnDataInputAssociation> get dataInputAssociations => (get('dataInputAssociations') as List<Object?>).cast<BpmnDataInputAssociation>();
  @override
  set dataInputAssociations(List<BpmnDataInputAssociation> value) => set('dataInputAssociations', List<Object?>.of(value));
  @override
  List<BpmnDataOutputAssociation> get dataOutputAssociations => (get('dataOutputAssociations') as List<Object?>).cast<BpmnDataOutputAssociation>();
  @override
  set dataOutputAssociations(List<BpmnDataOutputAssociation> value) => set('dataOutputAssociations', List<Object?>.of(value));
  @override
  int? get startQuantity => get('startQuantity') as int?;
  @override
  set startQuantity(int? value) => set('startQuantity', value);
  @override
  List<BpmnResourceRole> get resources => (get('resources') as List<Object?>).cast<BpmnResourceRole>();
  @override
  set resources(List<BpmnResourceRole> value) => set('resources', List<Object?>.of(value));
  @override
  int? get completionQuantity => get('completionQuantity') as int?;
  @override
  set completionQuantity(int? value) => set('completionQuantity', value);
  @override
  BpmnLoopCharacteristics? get loopCharacteristics => get('loopCharacteristics') as BpmnLoopCharacteristics?;
  @override
  set loopCharacteristics(BpmnLoopCharacteristics? value) => set('loopCharacteristics', value);
  @override
  List<BpmnConversationLink> get incomingConversationLinks => (get('incomingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set incomingConversationLinks(List<BpmnConversationLink> value) => set('incomingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get outgoingConversationLinks => (get('outgoingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set outgoingConversationLinks(List<BpmnConversationLink> value) => set('outgoingConversationLinks', List<Object?>.of(value));
  String? get calledElement => get('calledElement') as String?;
  set calledElement(String? value) => set('calledElement', value);
}

class BpmnTask extends ModdleElement implements BpmnActivity, BpmnInteractionNode {
  BpmnTask({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get incoming => (get('incoming') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set incoming(List<BpmnSequenceFlow> value) => set('incoming', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get outgoing => (get('outgoing') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set outgoing(List<BpmnSequenceFlow> value) => set('outgoing', List<Object?>.of(value));
  @override
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  @override
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  @override
  bool? get isForCompensation => get('isForCompensation') as bool?;
  @override
  set isForCompensation(bool? value) => set('isForCompensation', value);
  @override
  BpmnSequenceFlow? get defaultValue => get('default') as BpmnSequenceFlow?;
  @override
  set defaultValue(BpmnSequenceFlow? value) => set('default', value);
  @override
  BpmnInputOutputSpecification? get ioSpecification => get('ioSpecification') as BpmnInputOutputSpecification?;
  @override
  set ioSpecification(BpmnInputOutputSpecification? value) => set('ioSpecification', value);
  @override
  List<BpmnBoundaryEvent> get boundaryEventRefs => (get('boundaryEventRefs') as List<Object?>).cast<BpmnBoundaryEvent>();
  @override
  set boundaryEventRefs(List<BpmnBoundaryEvent> value) => set('boundaryEventRefs', List<Object?>.of(value));
  @override
  List<BpmnProperty> get properties => (get('properties') as List<Object?>).cast<BpmnProperty>();
  @override
  set properties(List<BpmnProperty> value) => set('properties', List<Object?>.of(value));
  @override
  List<BpmnDataInputAssociation> get dataInputAssociations => (get('dataInputAssociations') as List<Object?>).cast<BpmnDataInputAssociation>();
  @override
  set dataInputAssociations(List<BpmnDataInputAssociation> value) => set('dataInputAssociations', List<Object?>.of(value));
  @override
  List<BpmnDataOutputAssociation> get dataOutputAssociations => (get('dataOutputAssociations') as List<Object?>).cast<BpmnDataOutputAssociation>();
  @override
  set dataOutputAssociations(List<BpmnDataOutputAssociation> value) => set('dataOutputAssociations', List<Object?>.of(value));
  @override
  int? get startQuantity => get('startQuantity') as int?;
  @override
  set startQuantity(int? value) => set('startQuantity', value);
  @override
  List<BpmnResourceRole> get resources => (get('resources') as List<Object?>).cast<BpmnResourceRole>();
  @override
  set resources(List<BpmnResourceRole> value) => set('resources', List<Object?>.of(value));
  @override
  int? get completionQuantity => get('completionQuantity') as int?;
  @override
  set completionQuantity(int? value) => set('completionQuantity', value);
  @override
  BpmnLoopCharacteristics? get loopCharacteristics => get('loopCharacteristics') as BpmnLoopCharacteristics?;
  @override
  set loopCharacteristics(BpmnLoopCharacteristics? value) => set('loopCharacteristics', value);
  @override
  List<BpmnConversationLink> get incomingConversationLinks => (get('incomingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set incomingConversationLinks(List<BpmnConversationLink> value) => set('incomingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get outgoingConversationLinks => (get('outgoingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set outgoingConversationLinks(List<BpmnConversationLink> value) => set('outgoingConversationLinks', List<Object?>.of(value));
}

class BpmnSendTask extends ModdleElement implements BpmnTask {
  BpmnSendTask({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get incoming => (get('incoming') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set incoming(List<BpmnSequenceFlow> value) => set('incoming', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get outgoing => (get('outgoing') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set outgoing(List<BpmnSequenceFlow> value) => set('outgoing', List<Object?>.of(value));
  @override
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  @override
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  @override
  bool? get isForCompensation => get('isForCompensation') as bool?;
  @override
  set isForCompensation(bool? value) => set('isForCompensation', value);
  @override
  BpmnSequenceFlow? get defaultValue => get('default') as BpmnSequenceFlow?;
  @override
  set defaultValue(BpmnSequenceFlow? value) => set('default', value);
  @override
  BpmnInputOutputSpecification? get ioSpecification => get('ioSpecification') as BpmnInputOutputSpecification?;
  @override
  set ioSpecification(BpmnInputOutputSpecification? value) => set('ioSpecification', value);
  @override
  List<BpmnBoundaryEvent> get boundaryEventRefs => (get('boundaryEventRefs') as List<Object?>).cast<BpmnBoundaryEvent>();
  @override
  set boundaryEventRefs(List<BpmnBoundaryEvent> value) => set('boundaryEventRefs', List<Object?>.of(value));
  @override
  List<BpmnProperty> get properties => (get('properties') as List<Object?>).cast<BpmnProperty>();
  @override
  set properties(List<BpmnProperty> value) => set('properties', List<Object?>.of(value));
  @override
  List<BpmnDataInputAssociation> get dataInputAssociations => (get('dataInputAssociations') as List<Object?>).cast<BpmnDataInputAssociation>();
  @override
  set dataInputAssociations(List<BpmnDataInputAssociation> value) => set('dataInputAssociations', List<Object?>.of(value));
  @override
  List<BpmnDataOutputAssociation> get dataOutputAssociations => (get('dataOutputAssociations') as List<Object?>).cast<BpmnDataOutputAssociation>();
  @override
  set dataOutputAssociations(List<BpmnDataOutputAssociation> value) => set('dataOutputAssociations', List<Object?>.of(value));
  @override
  int? get startQuantity => get('startQuantity') as int?;
  @override
  set startQuantity(int? value) => set('startQuantity', value);
  @override
  List<BpmnResourceRole> get resources => (get('resources') as List<Object?>).cast<BpmnResourceRole>();
  @override
  set resources(List<BpmnResourceRole> value) => set('resources', List<Object?>.of(value));
  @override
  int? get completionQuantity => get('completionQuantity') as int?;
  @override
  set completionQuantity(int? value) => set('completionQuantity', value);
  @override
  BpmnLoopCharacteristics? get loopCharacteristics => get('loopCharacteristics') as BpmnLoopCharacteristics?;
  @override
  set loopCharacteristics(BpmnLoopCharacteristics? value) => set('loopCharacteristics', value);
  @override
  List<BpmnConversationLink> get incomingConversationLinks => (get('incomingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set incomingConversationLinks(List<BpmnConversationLink> value) => set('incomingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get outgoingConversationLinks => (get('outgoingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set outgoingConversationLinks(List<BpmnConversationLink> value) => set('outgoingConversationLinks', List<Object?>.of(value));
  String? get implementation => get('implementation') as String?;
  set implementation(String? value) => set('implementation', value);
  BpmnOperation? get operationRef => get('operationRef') as BpmnOperation?;
  set operationRef(BpmnOperation? value) => set('operationRef', value);
  BpmnMessage? get messageRef => get('messageRef') as BpmnMessage?;
  set messageRef(BpmnMessage? value) => set('messageRef', value);
}

class BpmnReceiveTask extends ModdleElement implements BpmnTask {
  BpmnReceiveTask({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get incoming => (get('incoming') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set incoming(List<BpmnSequenceFlow> value) => set('incoming', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get outgoing => (get('outgoing') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set outgoing(List<BpmnSequenceFlow> value) => set('outgoing', List<Object?>.of(value));
  @override
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  @override
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  @override
  bool? get isForCompensation => get('isForCompensation') as bool?;
  @override
  set isForCompensation(bool? value) => set('isForCompensation', value);
  @override
  BpmnSequenceFlow? get defaultValue => get('default') as BpmnSequenceFlow?;
  @override
  set defaultValue(BpmnSequenceFlow? value) => set('default', value);
  @override
  BpmnInputOutputSpecification? get ioSpecification => get('ioSpecification') as BpmnInputOutputSpecification?;
  @override
  set ioSpecification(BpmnInputOutputSpecification? value) => set('ioSpecification', value);
  @override
  List<BpmnBoundaryEvent> get boundaryEventRefs => (get('boundaryEventRefs') as List<Object?>).cast<BpmnBoundaryEvent>();
  @override
  set boundaryEventRefs(List<BpmnBoundaryEvent> value) => set('boundaryEventRefs', List<Object?>.of(value));
  @override
  List<BpmnProperty> get properties => (get('properties') as List<Object?>).cast<BpmnProperty>();
  @override
  set properties(List<BpmnProperty> value) => set('properties', List<Object?>.of(value));
  @override
  List<BpmnDataInputAssociation> get dataInputAssociations => (get('dataInputAssociations') as List<Object?>).cast<BpmnDataInputAssociation>();
  @override
  set dataInputAssociations(List<BpmnDataInputAssociation> value) => set('dataInputAssociations', List<Object?>.of(value));
  @override
  List<BpmnDataOutputAssociation> get dataOutputAssociations => (get('dataOutputAssociations') as List<Object?>).cast<BpmnDataOutputAssociation>();
  @override
  set dataOutputAssociations(List<BpmnDataOutputAssociation> value) => set('dataOutputAssociations', List<Object?>.of(value));
  @override
  int? get startQuantity => get('startQuantity') as int?;
  @override
  set startQuantity(int? value) => set('startQuantity', value);
  @override
  List<BpmnResourceRole> get resources => (get('resources') as List<Object?>).cast<BpmnResourceRole>();
  @override
  set resources(List<BpmnResourceRole> value) => set('resources', List<Object?>.of(value));
  @override
  int? get completionQuantity => get('completionQuantity') as int?;
  @override
  set completionQuantity(int? value) => set('completionQuantity', value);
  @override
  BpmnLoopCharacteristics? get loopCharacteristics => get('loopCharacteristics') as BpmnLoopCharacteristics?;
  @override
  set loopCharacteristics(BpmnLoopCharacteristics? value) => set('loopCharacteristics', value);
  @override
  List<BpmnConversationLink> get incomingConversationLinks => (get('incomingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set incomingConversationLinks(List<BpmnConversationLink> value) => set('incomingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get outgoingConversationLinks => (get('outgoingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set outgoingConversationLinks(List<BpmnConversationLink> value) => set('outgoingConversationLinks', List<Object?>.of(value));
  String? get implementation => get('implementation') as String?;
  set implementation(String? value) => set('implementation', value);
  bool? get instantiate => get('instantiate') as bool?;
  set instantiate(bool? value) => set('instantiate', value);
  BpmnOperation? get operationRef => get('operationRef') as BpmnOperation?;
  set operationRef(BpmnOperation? value) => set('operationRef', value);
  BpmnMessage? get messageRef => get('messageRef') as BpmnMessage?;
  set messageRef(BpmnMessage? value) => set('messageRef', value);
}

class BpmnScriptTask extends ModdleElement implements BpmnTask {
  BpmnScriptTask({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get incoming => (get('incoming') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set incoming(List<BpmnSequenceFlow> value) => set('incoming', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get outgoing => (get('outgoing') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set outgoing(List<BpmnSequenceFlow> value) => set('outgoing', List<Object?>.of(value));
  @override
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  @override
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  @override
  bool? get isForCompensation => get('isForCompensation') as bool?;
  @override
  set isForCompensation(bool? value) => set('isForCompensation', value);
  @override
  BpmnSequenceFlow? get defaultValue => get('default') as BpmnSequenceFlow?;
  @override
  set defaultValue(BpmnSequenceFlow? value) => set('default', value);
  @override
  BpmnInputOutputSpecification? get ioSpecification => get('ioSpecification') as BpmnInputOutputSpecification?;
  @override
  set ioSpecification(BpmnInputOutputSpecification? value) => set('ioSpecification', value);
  @override
  List<BpmnBoundaryEvent> get boundaryEventRefs => (get('boundaryEventRefs') as List<Object?>).cast<BpmnBoundaryEvent>();
  @override
  set boundaryEventRefs(List<BpmnBoundaryEvent> value) => set('boundaryEventRefs', List<Object?>.of(value));
  @override
  List<BpmnProperty> get properties => (get('properties') as List<Object?>).cast<BpmnProperty>();
  @override
  set properties(List<BpmnProperty> value) => set('properties', List<Object?>.of(value));
  @override
  List<BpmnDataInputAssociation> get dataInputAssociations => (get('dataInputAssociations') as List<Object?>).cast<BpmnDataInputAssociation>();
  @override
  set dataInputAssociations(List<BpmnDataInputAssociation> value) => set('dataInputAssociations', List<Object?>.of(value));
  @override
  List<BpmnDataOutputAssociation> get dataOutputAssociations => (get('dataOutputAssociations') as List<Object?>).cast<BpmnDataOutputAssociation>();
  @override
  set dataOutputAssociations(List<BpmnDataOutputAssociation> value) => set('dataOutputAssociations', List<Object?>.of(value));
  @override
  int? get startQuantity => get('startQuantity') as int?;
  @override
  set startQuantity(int? value) => set('startQuantity', value);
  @override
  List<BpmnResourceRole> get resources => (get('resources') as List<Object?>).cast<BpmnResourceRole>();
  @override
  set resources(List<BpmnResourceRole> value) => set('resources', List<Object?>.of(value));
  @override
  int? get completionQuantity => get('completionQuantity') as int?;
  @override
  set completionQuantity(int? value) => set('completionQuantity', value);
  @override
  BpmnLoopCharacteristics? get loopCharacteristics => get('loopCharacteristics') as BpmnLoopCharacteristics?;
  @override
  set loopCharacteristics(BpmnLoopCharacteristics? value) => set('loopCharacteristics', value);
  @override
  List<BpmnConversationLink> get incomingConversationLinks => (get('incomingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set incomingConversationLinks(List<BpmnConversationLink> value) => set('incomingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get outgoingConversationLinks => (get('outgoingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set outgoingConversationLinks(List<BpmnConversationLink> value) => set('outgoingConversationLinks', List<Object?>.of(value));
  String? get scriptFormat => get('scriptFormat') as String?;
  set scriptFormat(String? value) => set('scriptFormat', value);
  String? get script => get('script') as String?;
  set script(String? value) => set('script', value);
}

class BpmnBusinessRuleTask extends ModdleElement implements BpmnTask {
  BpmnBusinessRuleTask({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get incoming => (get('incoming') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set incoming(List<BpmnSequenceFlow> value) => set('incoming', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get outgoing => (get('outgoing') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set outgoing(List<BpmnSequenceFlow> value) => set('outgoing', List<Object?>.of(value));
  @override
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  @override
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  @override
  bool? get isForCompensation => get('isForCompensation') as bool?;
  @override
  set isForCompensation(bool? value) => set('isForCompensation', value);
  @override
  BpmnSequenceFlow? get defaultValue => get('default') as BpmnSequenceFlow?;
  @override
  set defaultValue(BpmnSequenceFlow? value) => set('default', value);
  @override
  BpmnInputOutputSpecification? get ioSpecification => get('ioSpecification') as BpmnInputOutputSpecification?;
  @override
  set ioSpecification(BpmnInputOutputSpecification? value) => set('ioSpecification', value);
  @override
  List<BpmnBoundaryEvent> get boundaryEventRefs => (get('boundaryEventRefs') as List<Object?>).cast<BpmnBoundaryEvent>();
  @override
  set boundaryEventRefs(List<BpmnBoundaryEvent> value) => set('boundaryEventRefs', List<Object?>.of(value));
  @override
  List<BpmnProperty> get properties => (get('properties') as List<Object?>).cast<BpmnProperty>();
  @override
  set properties(List<BpmnProperty> value) => set('properties', List<Object?>.of(value));
  @override
  List<BpmnDataInputAssociation> get dataInputAssociations => (get('dataInputAssociations') as List<Object?>).cast<BpmnDataInputAssociation>();
  @override
  set dataInputAssociations(List<BpmnDataInputAssociation> value) => set('dataInputAssociations', List<Object?>.of(value));
  @override
  List<BpmnDataOutputAssociation> get dataOutputAssociations => (get('dataOutputAssociations') as List<Object?>).cast<BpmnDataOutputAssociation>();
  @override
  set dataOutputAssociations(List<BpmnDataOutputAssociation> value) => set('dataOutputAssociations', List<Object?>.of(value));
  @override
  int? get startQuantity => get('startQuantity') as int?;
  @override
  set startQuantity(int? value) => set('startQuantity', value);
  @override
  List<BpmnResourceRole> get resources => (get('resources') as List<Object?>).cast<BpmnResourceRole>();
  @override
  set resources(List<BpmnResourceRole> value) => set('resources', List<Object?>.of(value));
  @override
  int? get completionQuantity => get('completionQuantity') as int?;
  @override
  set completionQuantity(int? value) => set('completionQuantity', value);
  @override
  BpmnLoopCharacteristics? get loopCharacteristics => get('loopCharacteristics') as BpmnLoopCharacteristics?;
  @override
  set loopCharacteristics(BpmnLoopCharacteristics? value) => set('loopCharacteristics', value);
  @override
  List<BpmnConversationLink> get incomingConversationLinks => (get('incomingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set incomingConversationLinks(List<BpmnConversationLink> value) => set('incomingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get outgoingConversationLinks => (get('outgoingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set outgoingConversationLinks(List<BpmnConversationLink> value) => set('outgoingConversationLinks', List<Object?>.of(value));
  String? get implementation => get('implementation') as String?;
  set implementation(String? value) => set('implementation', value);
}

class BpmnAdHocSubProcess extends ModdleElement implements BpmnSubProcess {
  BpmnAdHocSubProcess({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get incoming => (get('incoming') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set incoming(List<BpmnSequenceFlow> value) => set('incoming', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get outgoing => (get('outgoing') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set outgoing(List<BpmnSequenceFlow> value) => set('outgoing', List<Object?>.of(value));
  @override
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  @override
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  @override
  bool? get isForCompensation => get('isForCompensation') as bool?;
  @override
  set isForCompensation(bool? value) => set('isForCompensation', value);
  @override
  BpmnSequenceFlow? get defaultValue => get('default') as BpmnSequenceFlow?;
  @override
  set defaultValue(BpmnSequenceFlow? value) => set('default', value);
  @override
  BpmnInputOutputSpecification? get ioSpecification => get('ioSpecification') as BpmnInputOutputSpecification?;
  @override
  set ioSpecification(BpmnInputOutputSpecification? value) => set('ioSpecification', value);
  @override
  List<BpmnBoundaryEvent> get boundaryEventRefs => (get('boundaryEventRefs') as List<Object?>).cast<BpmnBoundaryEvent>();
  @override
  set boundaryEventRefs(List<BpmnBoundaryEvent> value) => set('boundaryEventRefs', List<Object?>.of(value));
  @override
  List<BpmnProperty> get properties => (get('properties') as List<Object?>).cast<BpmnProperty>();
  @override
  set properties(List<BpmnProperty> value) => set('properties', List<Object?>.of(value));
  @override
  List<BpmnDataInputAssociation> get dataInputAssociations => (get('dataInputAssociations') as List<Object?>).cast<BpmnDataInputAssociation>();
  @override
  set dataInputAssociations(List<BpmnDataInputAssociation> value) => set('dataInputAssociations', List<Object?>.of(value));
  @override
  List<BpmnDataOutputAssociation> get dataOutputAssociations => (get('dataOutputAssociations') as List<Object?>).cast<BpmnDataOutputAssociation>();
  @override
  set dataOutputAssociations(List<BpmnDataOutputAssociation> value) => set('dataOutputAssociations', List<Object?>.of(value));
  @override
  int? get startQuantity => get('startQuantity') as int?;
  @override
  set startQuantity(int? value) => set('startQuantity', value);
  @override
  List<BpmnResourceRole> get resources => (get('resources') as List<Object?>).cast<BpmnResourceRole>();
  @override
  set resources(List<BpmnResourceRole> value) => set('resources', List<Object?>.of(value));
  @override
  int? get completionQuantity => get('completionQuantity') as int?;
  @override
  set completionQuantity(int? value) => set('completionQuantity', value);
  @override
  BpmnLoopCharacteristics? get loopCharacteristics => get('loopCharacteristics') as BpmnLoopCharacteristics?;
  @override
  set loopCharacteristics(BpmnLoopCharacteristics? value) => set('loopCharacteristics', value);
  @override
  List<BpmnLaneSet> get laneSets => (get('laneSets') as List<Object?>).cast<BpmnLaneSet>();
  @override
  set laneSets(List<BpmnLaneSet> value) => set('laneSets', List<Object?>.of(value));
  @override
  List<BpmnFlowElement> get flowElements => (get('flowElements') as List<Object?>).cast<BpmnFlowElement>();
  @override
  set flowElements(List<BpmnFlowElement> value) => set('flowElements', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get incomingConversationLinks => (get('incomingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set incomingConversationLinks(List<BpmnConversationLink> value) => set('incomingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get outgoingConversationLinks => (get('outgoingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set outgoingConversationLinks(List<BpmnConversationLink> value) => set('outgoingConversationLinks', List<Object?>.of(value));
  @override
  bool? get triggeredByEvent => get('triggeredByEvent') as bool?;
  @override
  set triggeredByEvent(bool? value) => set('triggeredByEvent', value);
  @override
  List<BpmnArtifact> get artifacts => (get('artifacts') as List<Object?>).cast<BpmnArtifact>();
  @override
  set artifacts(List<BpmnArtifact> value) => set('artifacts', List<Object?>.of(value));
  BpmnExpression? get completionCondition => get('completionCondition') as BpmnExpression?;
  set completionCondition(BpmnExpression? value) => set('completionCondition', value);
  BpmnAdHocOrdering? get ordering => BpmnAdHocOrdering.fromXml(get('ordering') as String?);
  set ordering(BpmnAdHocOrdering? value) => set('ordering', value?.xmlValue);
  bool? get cancelRemainingInstances => get('cancelRemainingInstances') as bool?;
  set cancelRemainingInstances(bool? value) => set('cancelRemainingInstances', value);
}

class BpmnTransaction extends ModdleElement implements BpmnSubProcess {
  BpmnTransaction({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnAuditing? get auditing => get('auditing') as BpmnAuditing?;
  @override
  set auditing(BpmnAuditing? value) => set('auditing', value);
  @override
  BpmnMonitoring? get monitoring => get('monitoring') as BpmnMonitoring?;
  @override
  set monitoring(BpmnMonitoring? value) => set('monitoring', value);
  @override
  List<BpmnCategoryValue> get categoryValueRef => (get('categoryValueRef') as List<Object?>).cast<BpmnCategoryValue>();
  @override
  set categoryValueRef(List<BpmnCategoryValue> value) => set('categoryValueRef', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get incoming => (get('incoming') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set incoming(List<BpmnSequenceFlow> value) => set('incoming', List<Object?>.of(value));
  @override
  List<BpmnSequenceFlow> get outgoing => (get('outgoing') as List<Object?>).cast<BpmnSequenceFlow>();
  @override
  set outgoing(List<BpmnSequenceFlow> value) => set('outgoing', List<Object?>.of(value));
  @override
  List<BpmnLane> get lanes => (get('lanes') as List<Object?>).cast<BpmnLane>();
  @override
  set lanes(List<BpmnLane> value) => set('lanes', List<Object?>.of(value));
  @override
  bool? get isForCompensation => get('isForCompensation') as bool?;
  @override
  set isForCompensation(bool? value) => set('isForCompensation', value);
  @override
  BpmnSequenceFlow? get defaultValue => get('default') as BpmnSequenceFlow?;
  @override
  set defaultValue(BpmnSequenceFlow? value) => set('default', value);
  @override
  BpmnInputOutputSpecification? get ioSpecification => get('ioSpecification') as BpmnInputOutputSpecification?;
  @override
  set ioSpecification(BpmnInputOutputSpecification? value) => set('ioSpecification', value);
  @override
  List<BpmnBoundaryEvent> get boundaryEventRefs => (get('boundaryEventRefs') as List<Object?>).cast<BpmnBoundaryEvent>();
  @override
  set boundaryEventRefs(List<BpmnBoundaryEvent> value) => set('boundaryEventRefs', List<Object?>.of(value));
  @override
  List<BpmnProperty> get properties => (get('properties') as List<Object?>).cast<BpmnProperty>();
  @override
  set properties(List<BpmnProperty> value) => set('properties', List<Object?>.of(value));
  @override
  List<BpmnDataInputAssociation> get dataInputAssociations => (get('dataInputAssociations') as List<Object?>).cast<BpmnDataInputAssociation>();
  @override
  set dataInputAssociations(List<BpmnDataInputAssociation> value) => set('dataInputAssociations', List<Object?>.of(value));
  @override
  List<BpmnDataOutputAssociation> get dataOutputAssociations => (get('dataOutputAssociations') as List<Object?>).cast<BpmnDataOutputAssociation>();
  @override
  set dataOutputAssociations(List<BpmnDataOutputAssociation> value) => set('dataOutputAssociations', List<Object?>.of(value));
  @override
  int? get startQuantity => get('startQuantity') as int?;
  @override
  set startQuantity(int? value) => set('startQuantity', value);
  @override
  List<BpmnResourceRole> get resources => (get('resources') as List<Object?>).cast<BpmnResourceRole>();
  @override
  set resources(List<BpmnResourceRole> value) => set('resources', List<Object?>.of(value));
  @override
  int? get completionQuantity => get('completionQuantity') as int?;
  @override
  set completionQuantity(int? value) => set('completionQuantity', value);
  @override
  BpmnLoopCharacteristics? get loopCharacteristics => get('loopCharacteristics') as BpmnLoopCharacteristics?;
  @override
  set loopCharacteristics(BpmnLoopCharacteristics? value) => set('loopCharacteristics', value);
  @override
  List<BpmnLaneSet> get laneSets => (get('laneSets') as List<Object?>).cast<BpmnLaneSet>();
  @override
  set laneSets(List<BpmnLaneSet> value) => set('laneSets', List<Object?>.of(value));
  @override
  List<BpmnFlowElement> get flowElements => (get('flowElements') as List<Object?>).cast<BpmnFlowElement>();
  @override
  set flowElements(List<BpmnFlowElement> value) => set('flowElements', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get incomingConversationLinks => (get('incomingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set incomingConversationLinks(List<BpmnConversationLink> value) => set('incomingConversationLinks', List<Object?>.of(value));
  @override
  List<BpmnConversationLink> get outgoingConversationLinks => (get('outgoingConversationLinks') as List<Object?>).cast<BpmnConversationLink>();
  @override
  set outgoingConversationLinks(List<BpmnConversationLink> value) => set('outgoingConversationLinks', List<Object?>.of(value));
  @override
  bool? get triggeredByEvent => get('triggeredByEvent') as bool?;
  @override
  set triggeredByEvent(bool? value) => set('triggeredByEvent', value);
  @override
  List<BpmnArtifact> get artifacts => (get('artifacts') as List<Object?>).cast<BpmnArtifact>();
  @override
  set artifacts(List<BpmnArtifact> value) => set('artifacts', List<Object?>.of(value));
  String? get protocol => get('protocol') as String?;
  set protocol(String? value) => set('protocol', value);
  String? get method => get('method') as String?;
  set method(String? value) => set('method', value);
}

class BpmnGlobalScriptTask extends ModdleElement implements BpmnGlobalTask {
  BpmnGlobalScriptTask({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnInputOutputSpecification? get ioSpecification => get('ioSpecification') as BpmnInputOutputSpecification?;
  @override
  set ioSpecification(BpmnInputOutputSpecification? value) => set('ioSpecification', value);
  @override
  List<BpmnInterface> get supportedInterfaceRef => (get('supportedInterfaceRef') as List<Object?>).cast<BpmnInterface>();
  @override
  set supportedInterfaceRef(List<BpmnInterface> value) => set('supportedInterfaceRef', List<Object?>.of(value));
  @override
  List<BpmnInputOutputBinding> get ioBinding => (get('ioBinding') as List<Object?>).cast<BpmnInputOutputBinding>();
  @override
  set ioBinding(List<BpmnInputOutputBinding> value) => set('ioBinding', List<Object?>.of(value));
  @override
  List<BpmnResourceRole> get resources => (get('resources') as List<Object?>).cast<BpmnResourceRole>();
  @override
  set resources(List<BpmnResourceRole> value) => set('resources', List<Object?>.of(value));
  String? get scriptLanguage => get('scriptLanguage') as String?;
  set scriptLanguage(String? value) => set('scriptLanguage', value);
  String? get script => get('script') as String?;
  set script(String? value) => set('script', value);
}

class BpmnGlobalBusinessRuleTask extends ModdleElement implements BpmnGlobalTask {
  BpmnGlobalBusinessRuleTask({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  BpmnInputOutputSpecification? get ioSpecification => get('ioSpecification') as BpmnInputOutputSpecification?;
  @override
  set ioSpecification(BpmnInputOutputSpecification? value) => set('ioSpecification', value);
  @override
  List<BpmnInterface> get supportedInterfaceRef => (get('supportedInterfaceRef') as List<Object?>).cast<BpmnInterface>();
  @override
  set supportedInterfaceRef(List<BpmnInterface> value) => set('supportedInterfaceRef', List<Object?>.of(value));
  @override
  List<BpmnInputOutputBinding> get ioBinding => (get('ioBinding') as List<Object?>).cast<BpmnInputOutputBinding>();
  @override
  set ioBinding(List<BpmnInputOutputBinding> value) => set('ioBinding', List<Object?>.of(value));
  @override
  List<BpmnResourceRole> get resources => (get('resources') as List<Object?>).cast<BpmnResourceRole>();
  @override
  set resources(List<BpmnResourceRole> value) => set('resources', List<Object?>.of(value));
  String? get implementation => get('implementation') as String?;
  set implementation(String? value) => set('implementation', value);
}

class BpmnComplexBehaviorDefinition extends ModdleElement implements BpmnBaseElement {
  BpmnComplexBehaviorDefinition({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  BpmnFormalExpression? get condition => get('condition') as BpmnFormalExpression?;
  set condition(BpmnFormalExpression? value) => set('condition', value);
  BpmnImplicitThrowEvent? get event => get('event') as BpmnImplicitThrowEvent?;
  set event(BpmnImplicitThrowEvent? value) => set('event', value);
}

class BpmnResourceRole extends ModdleElement implements BpmnBaseElement {
  BpmnResourceRole({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  BpmnResource? get resourceRef => get('resourceRef') as BpmnResource?;
  set resourceRef(BpmnResource? value) => set('resourceRef', value);
  List<BpmnResourceParameterBinding> get resourceParameterBindings => (get('resourceParameterBindings') as List<Object?>).cast<BpmnResourceParameterBinding>();
  set resourceParameterBindings(List<BpmnResourceParameterBinding> value) => set('resourceParameterBindings', List<Object?>.of(value));
  BpmnResourceAssignmentExpression? get resourceAssignmentExpression => get('resourceAssignmentExpression') as BpmnResourceAssignmentExpression?;
  set resourceAssignmentExpression(BpmnResourceAssignmentExpression? value) => set('resourceAssignmentExpression', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
}

class BpmnResourceParameterBinding extends ModdleElement implements BpmnBaseElement {
  BpmnResourceParameterBinding({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  BpmnExpression? get expression => get('expression') as BpmnExpression?;
  set expression(BpmnExpression? value) => set('expression', value);
  BpmnResourceParameter? get parameterRef => get('parameterRef') as BpmnResourceParameter?;
  set parameterRef(BpmnResourceParameter? value) => set('parameterRef', value);
}

class BpmnResourceAssignmentExpression extends ModdleElement implements BpmnBaseElement {
  BpmnResourceAssignmentExpression({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  BpmnExpression? get expression => get('expression') as BpmnExpression?;
  set expression(BpmnExpression? value) => set('expression', value);
}

class BpmnImport extends ModdleElement {
  BpmnImport({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get importType => get('importType') as String?;
  set importType(String? value) => set('importType', value);
  String? get location => get('location') as String?;
  set location(String? value) => set('location', value);
  String? get namespace => get('namespace') as String?;
  set namespace(String? value) => set('namespace', value);
}

class BpmnDefinitions extends ModdleElement implements BpmnBaseElement {
  BpmnDefinitions({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get id => get('id') as String?;
  @override
  set id(String? value) => set('id', value);
  @override
  List<BpmnDocumentation> get documentation => (get('documentation') as List<Object?>).cast<BpmnDocumentation>();
  @override
  set documentation(List<BpmnDocumentation> value) => set('documentation', List<Object?>.of(value));
  @override
  List<BpmnExtensionDefinition> get extensionDefinitions => (get('extensionDefinitions') as List<Object?>).cast<BpmnExtensionDefinition>();
  @override
  set extensionDefinitions(List<BpmnExtensionDefinition> value) => set('extensionDefinitions', List<Object?>.of(value));
  @override
  BpmnExtensionElements? get extensionElements => get('extensionElements') as BpmnExtensionElements?;
  @override
  set extensionElements(BpmnExtensionElements? value) => set('extensionElements', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  String? get targetNamespace => get('targetNamespace') as String?;
  set targetNamespace(String? value) => set('targetNamespace', value);
  String? get expressionLanguage => get('expressionLanguage') as String?;
  set expressionLanguage(String? value) => set('expressionLanguage', value);
  String? get typeLanguage => get('typeLanguage') as String?;
  set typeLanguage(String? value) => set('typeLanguage', value);
  List<BpmnImport> get imports => (get('imports') as List<Object?>).cast<BpmnImport>();
  set imports(List<BpmnImport> value) => set('imports', List<Object?>.of(value));
  List<BpmnExtension> get extensions => (get('extensions') as List<Object?>).cast<BpmnExtension>();
  set extensions(List<BpmnExtension> value) => set('extensions', List<Object?>.of(value));
  List<BpmnRootElement> get rootElements => (get('rootElements') as List<Object?>).cast<BpmnRootElement>();
  set rootElements(List<BpmnRootElement> value) => set('rootElements', List<Object?>.of(value));
  List<BpmndiBpmnDiagram> get diagrams => (get('diagrams') as List<Object?>).cast<BpmndiBpmnDiagram>();
  set diagrams(List<BpmndiBpmnDiagram> value) => set('diagrams', List<Object?>.of(value));
  String? get exporter => get('exporter') as String?;
  set exporter(String? value) => set('exporter', value);
  List<BpmnRelationship> get relationships => (get('relationships') as List<Object?>).cast<BpmnRelationship>();
  set relationships(List<BpmnRelationship> value) => set('relationships', List<Object?>.of(value));
  String? get exporterVersion => get('exporterVersion') as String?;
  set exporterVersion(String? value) => set('exporterVersion', value);
}

