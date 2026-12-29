// GENERATED CODE - DO NOT MODIFY BY HAND.
// Package: Camunda (camunda)
// ignore_for_file: unused_import

import '../moddle/descriptor.dart';
import '../moddle/moddle.dart';
import '../moddle/moddle_element.dart';
import 'bioc_types.g.dart';
import 'bpmn_types.g.dart';
import 'bpmndi_types.g.dart';
import 'color_types.g.dart';
import 'dc_types.g.dart';
import 'di_types.g.dart';
import 'zeebe_types.g.dart';

extension CamundaDefinitionsOnBpmnDefinitions on BpmnDefinitions {
  String? get camundaDiagramRelationId => get('camunda:diagramRelationId') as String?;
  set camundaDiagramRelationId(String? value) => set('camunda:diagramRelationId', value);
}

abstract interface class CamundaInOutBinding implements ModdleElement {
  String? get source;
  set source(String? value);
  String? get sourceExpression;
  set sourceExpression(String? value);
  String? get target;
  set target(String? value);
  String? get businessKey;
  set businessKey(String? value);
  bool? get local;
  set local(bool? value);
  String? get variables;
  set variables(String? value);
}

class CamundaIn extends ModdleElement implements CamundaInOutBinding {
  CamundaIn({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get source => get('source') as String?;
  @override
  set source(String? value) => set('source', value);
  @override
  String? get sourceExpression => get('sourceExpression') as String?;
  @override
  set sourceExpression(String? value) => set('sourceExpression', value);
  @override
  String? get target => get('target') as String?;
  @override
  set target(String? value) => set('target', value);
  @override
  String? get businessKey => get('businessKey') as String?;
  @override
  set businessKey(String? value) => set('businessKey', value);
  @override
  bool? get local => get('local') as bool?;
  @override
  set local(bool? value) => set('local', value);
  @override
  String? get variables => get('variables') as String?;
  @override
  set variables(String? value) => set('variables', value);
}

class CamundaOut extends ModdleElement implements CamundaInOutBinding {
  CamundaOut({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get source => get('source') as String?;
  @override
  set source(String? value) => set('source', value);
  @override
  String? get sourceExpression => get('sourceExpression') as String?;
  @override
  set sourceExpression(String? value) => set('sourceExpression', value);
  @override
  String? get target => get('target') as String?;
  @override
  set target(String? value) => set('target', value);
  @override
  String? get businessKey => get('businessKey') as String?;
  @override
  set businessKey(String? value) => set('businessKey', value);
  @override
  bool? get local => get('local') as bool?;
  @override
  set local(bool? value) => set('local', value);
  @override
  String? get variables => get('variables') as String?;
  @override
  set variables(String? value) => set('variables', value);
}

extension CamundaAsyncCapableOnBpmnActivity0 on BpmnActivity {
  bool? get camundaAsync => get('camunda:async') as bool?;
  set camundaAsync(bool? value) => set('camunda:async', value);
  bool? get camundaAsyncBefore => get('camunda:asyncBefore') as bool?;
  set camundaAsyncBefore(bool? value) => set('camunda:asyncBefore', value);
  bool? get camundaAsyncAfter => get('camunda:asyncAfter') as bool?;
  set camundaAsyncAfter(bool? value) => set('camunda:asyncAfter', value);
  bool? get camundaExclusive => get('camunda:exclusive') as bool?;
  set camundaExclusive(bool? value) => set('camunda:exclusive', value);
}

extension CamundaAsyncCapableOnBpmnEvent1 on BpmnEvent {
  bool? get camundaAsync => get('camunda:async') as bool?;
  set camundaAsync(bool? value) => set('camunda:async', value);
  bool? get camundaAsyncBefore => get('camunda:asyncBefore') as bool?;
  set camundaAsyncBefore(bool? value) => set('camunda:asyncBefore', value);
  bool? get camundaAsyncAfter => get('camunda:asyncAfter') as bool?;
  set camundaAsyncAfter(bool? value) => set('camunda:asyncAfter', value);
  bool? get camundaExclusive => get('camunda:exclusive') as bool?;
  set camundaExclusive(bool? value) => set('camunda:exclusive', value);
}

extension CamundaAsyncCapableOnBpmnGateway2 on BpmnGateway {
  bool? get camundaAsync => get('camunda:async') as bool?;
  set camundaAsync(bool? value) => set('camunda:async', value);
  bool? get camundaAsyncBefore => get('camunda:asyncBefore') as bool?;
  set camundaAsyncBefore(bool? value) => set('camunda:asyncBefore', value);
  bool? get camundaAsyncAfter => get('camunda:asyncAfter') as bool?;
  set camundaAsyncAfter(bool? value) => set('camunda:asyncAfter', value);
  bool? get camundaExclusive => get('camunda:exclusive') as bool?;
  set camundaExclusive(bool? value) => set('camunda:exclusive', value);
}

extension CamundaJobPriorizedOnBpmnActivity0 on BpmnActivity {
  String? get camundaJobPriority => get('camunda:jobPriority') as String?;
  set camundaJobPriority(String? value) => set('camunda:jobPriority', value);
}

extension CamundaJobPriorizedOnBpmnEvent1 on BpmnEvent {
  String? get camundaJobPriority => get('camunda:jobPriority') as String?;
  set camundaJobPriority(String? value) => set('camunda:jobPriority', value);
}

extension CamundaJobPriorizedOnBpmnGateway2 on BpmnGateway {
  String? get camundaJobPriority => get('camunda:jobPriority') as String?;
  set camundaJobPriority(String? value) => set('camunda:jobPriority', value);
}

extension CamundaJobPriorizedOnBpmnProcess3 on BpmnProcess {
  String? get camundaJobPriority => get('camunda:jobPriority') as String?;
  set camundaJobPriority(String? value) => set('camunda:jobPriority', value);
}

extension CamundaSignalEventDefinitionExtensionOnBpmnSignalEventDefinition on BpmnSignalEventDefinition {
  bool? get camundaAsync => get('camunda:async') as bool?;
  set camundaAsync(bool? value) => set('camunda:async', value);
}

extension CamundaErrorEventDefinitionExtensionOnBpmnErrorEventDefinition on BpmnErrorEventDefinition {
  String? get camundaErrorCodeVariable => get('camunda:errorCodeVariable') as String?;
  set camundaErrorCodeVariable(String? value) => set('camunda:errorCodeVariable', value);
  String? get camundaErrorMessageVariable => get('camunda:errorMessageVariable') as String?;
  set camundaErrorMessageVariable(String? value) => set('camunda:errorMessageVariable', value);
}

class CamundaErrorEventDefinition extends ModdleElement implements BpmnErrorEventDefinition {
  CamundaErrorEventDefinition({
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
  BpmnError? get errorRef => get('errorRef') as BpmnError?;
  @override
  set errorRef(BpmnError? value) => set('errorRef', value);
  String? get expression => get('expression') as String?;
  set expression(String? value) => set('expression', value);
}

extension CamundaErrorOnBpmnError on BpmnError {
  String? get camundaErrorMessage => get('camunda:errorMessage') as String?;
  set camundaErrorMessage(String? value) => set('camunda:errorMessage', value);
}

class CamundaPotentialStarter extends ModdleElement {
  CamundaPotentialStarter({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  BpmnResourceAssignmentExpression? get resourceAssignmentExpression => get('resourceAssignmentExpression') as BpmnResourceAssignmentExpression?;
  set resourceAssignmentExpression(BpmnResourceAssignmentExpression? value) => set('resourceAssignmentExpression', value);
}

extension CamundaFormSupportedOnBpmnStartEvent0 on BpmnStartEvent {
  String? get camundaFormHandlerClass => get('camunda:formHandlerClass') as String?;
  set camundaFormHandlerClass(String? value) => set('camunda:formHandlerClass', value);
  String? get camundaFormKey => get('camunda:formKey') as String?;
  set camundaFormKey(String? value) => set('camunda:formKey', value);
  String? get camundaFormRef => get('camunda:formRef') as String?;
  set camundaFormRef(String? value) => set('camunda:formRef', value);
  String? get camundaFormRefBinding => get('camunda:formRefBinding') as String?;
  set camundaFormRefBinding(String? value) => set('camunda:formRefBinding', value);
  String? get camundaFormRefVersion => get('camunda:formRefVersion') as String?;
  set camundaFormRefVersion(String? value) => set('camunda:formRefVersion', value);
}

extension CamundaFormSupportedOnBpmnUserTask1 on BpmnUserTask {
  String? get camundaFormHandlerClass => get('camunda:formHandlerClass') as String?;
  set camundaFormHandlerClass(String? value) => set('camunda:formHandlerClass', value);
  String? get camundaFormKey => get('camunda:formKey') as String?;
  set camundaFormKey(String? value) => set('camunda:formKey', value);
  String? get camundaFormRef => get('camunda:formRef') as String?;
  set camundaFormRef(String? value) => set('camunda:formRef', value);
  String? get camundaFormRefBinding => get('camunda:formRefBinding') as String?;
  set camundaFormRefBinding(String? value) => set('camunda:formRefBinding', value);
  String? get camundaFormRefVersion => get('camunda:formRefVersion') as String?;
  set camundaFormRefVersion(String? value) => set('camunda:formRefVersion', value);
}

extension CamundaTemplateSupportedOnBpmnCollaboration0 on BpmnCollaboration {
  String? get camundaModelerTemplate => get('camunda:modelerTemplate') as String?;
  set camundaModelerTemplate(String? value) => set('camunda:modelerTemplate', value);
  int? get camundaModelerTemplateVersion => get('camunda:modelerTemplateVersion') as int?;
  set camundaModelerTemplateVersion(int? value) => set('camunda:modelerTemplateVersion', value);
}

extension CamundaTemplateSupportedOnBpmnFlowElement1 on BpmnFlowElement {
  String? get camundaModelerTemplate => get('camunda:modelerTemplate') as String?;
  set camundaModelerTemplate(String? value) => set('camunda:modelerTemplate', value);
  int? get camundaModelerTemplateVersion => get('camunda:modelerTemplateVersion') as int?;
  set camundaModelerTemplateVersion(int? value) => set('camunda:modelerTemplateVersion', value);
}

extension CamundaTemplateSupportedOnBpmnProcess2 on BpmnProcess {
  String? get camundaModelerTemplate => get('camunda:modelerTemplate') as String?;
  set camundaModelerTemplate(String? value) => set('camunda:modelerTemplate', value);
  int? get camundaModelerTemplateVersion => get('camunda:modelerTemplateVersion') as int?;
  set camundaModelerTemplateVersion(int? value) => set('camunda:modelerTemplateVersion', value);
}

extension CamundaInitiatorOnBpmnStartEvent on BpmnStartEvent {
  String? get camundaInitiator => get('camunda:initiator') as String?;
  set camundaInitiator(String? value) => set('camunda:initiator', value);
}

extension CamundaScriptTaskOnBpmnScriptTask on BpmnScriptTask {
  String? get camundaResultVariable => get('camunda:resultVariable') as String?;
  set camundaResultVariable(String? value) => set('camunda:resultVariable', value);
  String? get camundaResource => get('camunda:resource') as String?;
  set camundaResource(String? value) => set('camunda:resource', value);
}

extension CamundaProcessOnBpmnProcess on BpmnProcess {
  String? get camundaCandidateStarterGroups => get('camunda:candidateStarterGroups') as String?;
  set camundaCandidateStarterGroups(String? value) => set('camunda:candidateStarterGroups', value);
  String? get camundaCandidateStarterUsers => get('camunda:candidateStarterUsers') as String?;
  set camundaCandidateStarterUsers(String? value) => set('camunda:candidateStarterUsers', value);
  String? get camundaVersionTag => get('camunda:versionTag') as String?;
  set camundaVersionTag(String? value) => set('camunda:versionTag', value);
  String? get camundaHistoryTimeToLive => get('camunda:historyTimeToLive') as String?;
  set camundaHistoryTimeToLive(String? value) => set('camunda:historyTimeToLive', value);
  bool? get camundaIsStartableInTasklist => get('camunda:isStartableInTasklist') as bool?;
  set camundaIsStartableInTasklist(bool? value) => set('camunda:isStartableInTasklist', value);
}

extension CamundaEscalationEventDefinitionExtensionOnBpmnEscalationEventDefinition on BpmnEscalationEventDefinition {
  String? get camundaEscalationCodeVariable => get('camunda:escalationCodeVariable') as String?;
  set camundaEscalationCodeVariable(String? value) => set('camunda:escalationCodeVariable', value);
}

extension CamundaFormalExpressionOnBpmnFormalExpression on BpmnFormalExpression {
  String? get camundaResource => get('camunda:resource') as String?;
  set camundaResource(String? value) => set('camunda:resource', value);
}

extension CamundaAssignableOnBpmnUserTask on BpmnUserTask {
  String? get camundaAssignee => get('camunda:assignee') as String?;
  set camundaAssignee(String? value) => set('camunda:assignee', value);
  String? get camundaCandidateUsers => get('camunda:candidateUsers') as String?;
  set camundaCandidateUsers(String? value) => set('camunda:candidateUsers', value);
  String? get camundaCandidateGroups => get('camunda:candidateGroups') as String?;
  set camundaCandidateGroups(String? value) => set('camunda:candidateGroups', value);
  String? get camundaDueDate => get('camunda:dueDate') as String?;
  set camundaDueDate(String? value) => set('camunda:dueDate', value);
  String? get camundaFollowUpDate => get('camunda:followUpDate') as String?;
  set camundaFollowUpDate(String? value) => set('camunda:followUpDate', value);
  String? get camundaPriority => get('camunda:priority') as String?;
  set camundaPriority(String? value) => set('camunda:priority', value);
}

extension CamundaCallActivityOnBpmnCallActivity on BpmnCallActivity {
  String? get camundaCalledElementBinding => get('camunda:calledElementBinding') as String?;
  set camundaCalledElementBinding(String? value) => set('camunda:calledElementBinding', value);
  String? get camundaCalledElementVersion => get('camunda:calledElementVersion') as String?;
  set camundaCalledElementVersion(String? value) => set('camunda:calledElementVersion', value);
  String? get camundaCalledElementVersionTag => get('camunda:calledElementVersionTag') as String?;
  set camundaCalledElementVersionTag(String? value) => set('camunda:calledElementVersionTag', value);
  String? get camundaCalledElementTenantId => get('camunda:calledElementTenantId') as String?;
  set camundaCalledElementTenantId(String? value) => set('camunda:calledElementTenantId', value);
  String? get camundaCaseRef => get('camunda:caseRef') as String?;
  set camundaCaseRef(String? value) => set('camunda:caseRef', value);
  String? get camundaCaseBinding => get('camunda:caseBinding') as String?;
  set camundaCaseBinding(String? value) => set('camunda:caseBinding', value);
  String? get camundaCaseVersion => get('camunda:caseVersion') as String?;
  set camundaCaseVersion(String? value) => set('camunda:caseVersion', value);
  String? get camundaCaseTenantId => get('camunda:caseTenantId') as String?;
  set camundaCaseTenantId(String? value) => set('camunda:caseTenantId', value);
  String? get camundaVariableMappingClass => get('camunda:variableMappingClass') as String?;
  set camundaVariableMappingClass(String? value) => set('camunda:variableMappingClass', value);
  String? get camundaVariableMappingDelegateExpression => get('camunda:variableMappingDelegateExpression') as String?;
  set camundaVariableMappingDelegateExpression(String? value) => set('camunda:variableMappingDelegateExpression', value);
}

extension CamundaServiceTaskLikeOnBpmnBusinessRuleTask0 on BpmnBusinessRuleTask {
  String? get camundaExpression => get('camunda:expression') as String?;
  set camundaExpression(String? value) => set('camunda:expression', value);
  String? get camundaClass => get('camunda:class') as String?;
  set camundaClass(String? value) => set('camunda:class', value);
  String? get camundaDelegateExpression => get('camunda:delegateExpression') as String?;
  set camundaDelegateExpression(String? value) => set('camunda:delegateExpression', value);
  String? get camundaResultVariable => get('camunda:resultVariable') as String?;
  set camundaResultVariable(String? value) => set('camunda:resultVariable', value);
}

extension CamundaServiceTaskLikeOnBpmnMessageEventDefinition1 on BpmnMessageEventDefinition {
  String? get camundaExpression => get('camunda:expression') as String?;
  set camundaExpression(String? value) => set('camunda:expression', value);
  String? get camundaClass => get('camunda:class') as String?;
  set camundaClass(String? value) => set('camunda:class', value);
  String? get camundaDelegateExpression => get('camunda:delegateExpression') as String?;
  set camundaDelegateExpression(String? value) => set('camunda:delegateExpression', value);
  String? get camundaResultVariable => get('camunda:resultVariable') as String?;
  set camundaResultVariable(String? value) => set('camunda:resultVariable', value);
}

extension CamundaServiceTaskLikeOnBpmnSendTask2 on BpmnSendTask {
  String? get camundaExpression => get('camunda:expression') as String?;
  set camundaExpression(String? value) => set('camunda:expression', value);
  String? get camundaClass => get('camunda:class') as String?;
  set camundaClass(String? value) => set('camunda:class', value);
  String? get camundaDelegateExpression => get('camunda:delegateExpression') as String?;
  set camundaDelegateExpression(String? value) => set('camunda:delegateExpression', value);
  String? get camundaResultVariable => get('camunda:resultVariable') as String?;
  set camundaResultVariable(String? value) => set('camunda:resultVariable', value);
}

extension CamundaServiceTaskLikeOnBpmnServiceTask3 on BpmnServiceTask {
  String? get camundaExpression => get('camunda:expression') as String?;
  set camundaExpression(String? value) => set('camunda:expression', value);
  String? get camundaClass => get('camunda:class') as String?;
  set camundaClass(String? value) => set('camunda:class', value);
  String? get camundaDelegateExpression => get('camunda:delegateExpression') as String?;
  set camundaDelegateExpression(String? value) => set('camunda:delegateExpression', value);
  String? get camundaResultVariable => get('camunda:resultVariable') as String?;
  set camundaResultVariable(String? value) => set('camunda:resultVariable', value);
}

extension CamundaDmnCapableOnBpmnBusinessRuleTask on BpmnBusinessRuleTask {
  String? get camundaDecisionRef => get('camunda:decisionRef') as String?;
  set camundaDecisionRef(String? value) => set('camunda:decisionRef', value);
  String? get camundaDecisionRefBinding => get('camunda:decisionRefBinding') as String?;
  set camundaDecisionRefBinding(String? value) => set('camunda:decisionRefBinding', value);
  String? get camundaDecisionRefVersion => get('camunda:decisionRefVersion') as String?;
  set camundaDecisionRefVersion(String? value) => set('camunda:decisionRefVersion', value);
  String? get camundaMapDecisionResult => get('camunda:mapDecisionResult') as String?;
  set camundaMapDecisionResult(String? value) => set('camunda:mapDecisionResult', value);
  String? get camundaDecisionRefTenantId => get('camunda:decisionRefTenantId') as String?;
  set camundaDecisionRefTenantId(String? value) => set('camunda:decisionRefTenantId', value);
}

extension CamundaExternalCapableOnBpmnBusinessRuleTask0 on BpmnBusinessRuleTask {
  String? get camundaType => get('camunda:type') as String?;
  set camundaType(String? value) => set('camunda:type', value);
  String? get camundaTopic => get('camunda:topic') as String?;
  set camundaTopic(String? value) => set('camunda:topic', value);
}

extension CamundaExternalCapableOnBpmnMessageEventDefinition1 on BpmnMessageEventDefinition {
  String? get camundaType => get('camunda:type') as String?;
  set camundaType(String? value) => set('camunda:type', value);
  String? get camundaTopic => get('camunda:topic') as String?;
  set camundaTopic(String? value) => set('camunda:topic', value);
}

extension CamundaExternalCapableOnBpmnSendTask2 on BpmnSendTask {
  String? get camundaType => get('camunda:type') as String?;
  set camundaType(String? value) => set('camunda:type', value);
  String? get camundaTopic => get('camunda:topic') as String?;
  set camundaTopic(String? value) => set('camunda:topic', value);
}

extension CamundaExternalCapableOnBpmnServiceTask3 on BpmnServiceTask {
  String? get camundaType => get('camunda:type') as String?;
  set camundaType(String? value) => set('camunda:type', value);
  String? get camundaTopic => get('camunda:topic') as String?;
  set camundaTopic(String? value) => set('camunda:topic', value);
}

extension CamundaTaskPriorizedOnBpmnBusinessRuleTask0 on BpmnBusinessRuleTask {
  String? get camundaTaskPriority => get('camunda:taskPriority') as String?;
  set camundaTaskPriority(String? value) => set('camunda:taskPriority', value);
}

extension CamundaTaskPriorizedOnBpmnMessageEventDefinition1 on BpmnMessageEventDefinition {
  String? get camundaTaskPriority => get('camunda:taskPriority') as String?;
  set camundaTaskPriority(String? value) => set('camunda:taskPriority', value);
}

extension CamundaTaskPriorizedOnBpmnProcess2 on BpmnProcess {
  String? get camundaTaskPriority => get('camunda:taskPriority') as String?;
  set camundaTaskPriority(String? value) => set('camunda:taskPriority', value);
}

extension CamundaTaskPriorizedOnBpmnSendTask3 on BpmnSendTask {
  String? get camundaTaskPriority => get('camunda:taskPriority') as String?;
  set camundaTaskPriority(String? value) => set('camunda:taskPriority', value);
}

extension CamundaTaskPriorizedOnBpmnServiceTask4 on BpmnServiceTask {
  String? get camundaTaskPriority => get('camunda:taskPriority') as String?;
  set camundaTaskPriority(String? value) => set('camunda:taskPriority', value);
}

class CamundaProperties extends ModdleElement {
  CamundaProperties({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  List<CamundaProperty> get values => (get('values') as List<Object?>).cast<CamundaProperty>();
  set values(List<CamundaProperty> value) => set('values', List<Object?>.of(value));
}

class CamundaProperty extends ModdleElement {
  CamundaProperty({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get id => get('id') as String?;
  set id(String? value) => set('id', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  String? get value => get('value') as String?;
  set value(String? value) => set('value', value);
}

class CamundaConnector extends ModdleElement {
  CamundaConnector({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  CamundaInputOutput? get inputOutput => get('inputOutput') as CamundaInputOutput?;
  set inputOutput(CamundaInputOutput? value) => set('inputOutput', value);
  String? get connectorId => get('connectorId') as String?;
  set connectorId(String? value) => set('connectorId', value);
}

class CamundaInputOutput extends ModdleElement {
  CamundaInputOutput({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  CamundaInputOutput? get inputOutput => get('inputOutput') as CamundaInputOutput?;
  set inputOutput(CamundaInputOutput? value) => set('inputOutput', value);
  String? get connectorId => get('connectorId') as String?;
  set connectorId(String? value) => set('connectorId', value);
  List<CamundaInputParameter> get inputParameters => (get('inputParameters') as List<Object?>).cast<CamundaInputParameter>();
  set inputParameters(List<CamundaInputParameter> value) => set('inputParameters', List<Object?>.of(value));
  List<CamundaOutputParameter> get outputParameters => (get('outputParameters') as List<Object?>).cast<CamundaOutputParameter>();
  set outputParameters(List<CamundaOutputParameter> value) => set('outputParameters', List<Object?>.of(value));
}

class CamundaInputOutputParameter extends ModdleElement {
  CamundaInputOutputParameter({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  String? get value => get('value') as String?;
  set value(String? value) => set('value', value);
  CamundaInputOutputParameterDefinition? get definition => get('definition') as CamundaInputOutputParameterDefinition?;
  set definition(CamundaInputOutputParameterDefinition? value) => set('definition', value);
}

abstract interface class CamundaInputOutputParameterDefinition implements ModdleElement {
}

class CamundaList extends ModdleElement implements CamundaInputOutputParameterDefinition {
  CamundaList({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  List<CamundaInputOutputParameterDefinition> get items => (get('items') as List<Object?>).cast<CamundaInputOutputParameterDefinition>();
  set items(List<CamundaInputOutputParameterDefinition> value) => set('items', List<Object?>.of(value));
}

class CamundaMap extends ModdleElement implements CamundaInputOutputParameterDefinition {
  CamundaMap({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  List<CamundaEntry> get entries => (get('entries') as List<Object?>).cast<CamundaEntry>();
  set entries(List<CamundaEntry> value) => set('entries', List<Object?>.of(value));
}

class CamundaEntry extends ModdleElement {
  CamundaEntry({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get key => get('key') as String?;
  set key(String? value) => set('key', value);
  String? get value => get('value') as String?;
  set value(String? value) => set('value', value);
  CamundaInputOutputParameterDefinition? get definition => get('definition') as CamundaInputOutputParameterDefinition?;
  set definition(CamundaInputOutputParameterDefinition? value) => set('definition', value);
}

class CamundaValue extends ModdleElement implements CamundaInputOutputParameterDefinition {
  CamundaValue({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get id => get('id') as String?;
  set id(String? value) => set('id', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  String? get value => get('value') as String?;
  set value(String? value) => set('value', value);
}

class CamundaScript extends ModdleElement implements CamundaInputOutputParameterDefinition {
  CamundaScript({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get scriptFormat => get('scriptFormat') as String?;
  set scriptFormat(String? value) => set('scriptFormat', value);
  String? get resource => get('resource') as String?;
  set resource(String? value) => set('resource', value);
  String? get value => get('value') as String?;
  set value(String? value) => set('value', value);
}

class CamundaField extends ModdleElement {
  CamundaField({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  String? get expression => get('expression') as String?;
  set expression(String? value) => set('expression', value);
  String? get stringValue => get('stringValue') as String?;
  set stringValue(String? value) => set('stringValue', value);
  String? get string => get('string') as String?;
  set string(String? value) => set('string', value);
}

class CamundaInputParameter extends ModdleElement implements CamundaInputOutputParameter {
  CamundaInputParameter({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  String? get value => get('value') as String?;
  @override
  set value(String? value) => set('value', value);
  @override
  CamundaInputOutputParameterDefinition? get definition => get('definition') as CamundaInputOutputParameterDefinition?;
  @override
  set definition(CamundaInputOutputParameterDefinition? value) => set('definition', value);
}

class CamundaOutputParameter extends ModdleElement implements CamundaInputOutputParameter {
  CamundaOutputParameter({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get name => get('name') as String?;
  @override
  set name(String? value) => set('name', value);
  @override
  String? get value => get('value') as String?;
  @override
  set value(String? value) => set('value', value);
  @override
  CamundaInputOutputParameterDefinition? get definition => get('definition') as CamundaInputOutputParameterDefinition?;
  @override
  set definition(CamundaInputOutputParameterDefinition? value) => set('definition', value);
}

extension CamundaCollectableOnBpmnMultiInstanceLoopCharacteristics on BpmnMultiInstanceLoopCharacteristics {
  String? get camundaCollection => get('camunda:collection') as String?;
  set camundaCollection(String? value) => set('camunda:collection', value);
  String? get camundaElementVariable => get('camunda:elementVariable') as String?;
  set camundaElementVariable(String? value) => set('camunda:elementVariable', value);
}

class CamundaFailedJobRetryTimeCycle extends ModdleElement {
  CamundaFailedJobRetryTimeCycle({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get body => get('body') as String?;
  set body(String? value) => set('body', value);
}

class CamundaExecutionListener extends ModdleElement {
  CamundaExecutionListener({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get expression => get('expression') as String?;
  set expression(String? value) => set('expression', value);
  String? get className => get('class') as String?;
  set className(String? value) => set('class', value);
  String? get delegateExpression => get('delegateExpression') as String?;
  set delegateExpression(String? value) => set('delegateExpression', value);
  String? get event => get('event') as String?;
  set event(String? value) => set('event', value);
  CamundaScript? get script => get('script') as CamundaScript?;
  set script(CamundaScript? value) => set('script', value);
  List<CamundaField> get fields => (get('fields') as List<Object?>).cast<CamundaField>();
  set fields(List<CamundaField> value) => set('fields', List<Object?>.of(value));
}

class CamundaTaskListener extends ModdleElement {
  CamundaTaskListener({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get expression => get('expression') as String?;
  set expression(String? value) => set('expression', value);
  String? get className => get('class') as String?;
  set className(String? value) => set('class', value);
  String? get delegateExpression => get('delegateExpression') as String?;
  set delegateExpression(String? value) => set('delegateExpression', value);
  String? get event => get('event') as String?;
  set event(String? value) => set('event', value);
  CamundaScript? get script => get('script') as CamundaScript?;
  set script(CamundaScript? value) => set('script', value);
  List<CamundaField> get fields => (get('fields') as List<Object?>).cast<CamundaField>();
  set fields(List<CamundaField> value) => set('fields', List<Object?>.of(value));
  String? get id => get('id') as String?;
  set id(String? value) => set('id', value);
  List<BpmnTimerEventDefinition> get eventDefinitions => (get('eventDefinitions') as List<Object?>).cast<BpmnTimerEventDefinition>();
  set eventDefinitions(List<BpmnTimerEventDefinition> value) => set('eventDefinitions', List<Object?>.of(value));
}

class CamundaFormProperty extends ModdleElement {
  CamundaFormProperty({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get id => get('id') as String?;
  set id(String? value) => set('id', value);
  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  String? get elementType => get('type') as String?;
  set elementType(String? value) => set('type', value);
  String? get requiredValue => get('required') as String?;
  set requiredValue(String? value) => set('required', value);
  String? get readable => get('readable') as String?;
  set readable(String? value) => set('readable', value);
  String? get writable => get('writable') as String?;
  set writable(String? value) => set('writable', value);
  String? get variable => get('variable') as String?;
  set variable(String? value) => set('variable', value);
  String? get expression => get('expression') as String?;
  set expression(String? value) => set('expression', value);
  String? get datePattern => get('datePattern') as String?;
  set datePattern(String? value) => set('datePattern', value);
  String? get defaultValue => get('default') as String?;
  set defaultValue(String? value) => set('default', value);
  List<CamundaValue> get values => (get('values') as List<Object?>).cast<CamundaValue>();
  set values(List<CamundaValue> value) => set('values', List<Object?>.of(value));
}

class CamundaFormData extends ModdleElement {
  CamundaFormData({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  List<CamundaFormField> get fields => (get('fields') as List<Object?>).cast<CamundaFormField>();
  set fields(List<CamundaFormField> value) => set('fields', List<Object?>.of(value));
  String? get businessKey => get('businessKey') as String?;
  set businessKey(String? value) => set('businessKey', value);
}

class CamundaFormField extends ModdleElement {
  CamundaFormField({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get id => get('id') as String?;
  set id(String? value) => set('id', value);
  String? get label => get('label') as String?;
  set label(String? value) => set('label', value);
  String? get elementType => get('type') as String?;
  set elementType(String? value) => set('type', value);
  String? get datePattern => get('datePattern') as String?;
  set datePattern(String? value) => set('datePattern', value);
  String? get defaultValue => get('defaultValue') as String?;
  set defaultValue(String? value) => set('defaultValue', value);
  CamundaProperties? get properties => get('properties') as CamundaProperties?;
  set properties(CamundaProperties? value) => set('properties', value);
  CamundaValidation? get validation => get('validation') as CamundaValidation?;
  set validation(CamundaValidation? value) => set('validation', value);
  List<CamundaValue> get values => (get('values') as List<Object?>).cast<CamundaValue>();
  set values(List<CamundaValue> value) => set('values', List<Object?>.of(value));
}

class CamundaValidation extends ModdleElement {
  CamundaValidation({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  List<CamundaConstraint> get constraints => (get('constraints') as List<Object?>).cast<CamundaConstraint>();
  set constraints(List<CamundaConstraint> value) => set('constraints', List<Object?>.of(value));
}

class CamundaConstraint extends ModdleElement {
  CamundaConstraint({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  String? get config => get('config') as String?;
  set config(String? value) => set('config', value);
}

extension CamundaConditionalEventDefinitionExtensionOnBpmnConditionalEventDefinition on BpmnConditionalEventDefinition {
  String? get camundaVariableName => get('camunda:variableName') as String?;
  set camundaVariableName(String? value) => set('camunda:variableName', value);
  String? get camundaVariableEvents => get('camunda:variableEvents') as String?;
  set camundaVariableEvents(String? value) => set('camunda:variableEvents', value);
}

