// GENERATED CODE - DO NOT MODIFY BY HAND.
// Package: zeebe (zeebe)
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
import 'di_types.g.dart';

extension ZeebeZeebeServiceTaskOnBpmnAdHocSubProcess0 on BpmnAdHocSubProcess {
  String? get zeebeRetryCounter => get('zeebe:retryCounter') as String?;
  set zeebeRetryCounter(String? value) => set('zeebe:retryCounter', value);
}

extension ZeebeZeebeServiceTaskOnBpmnBusinessRuleTask1 on BpmnBusinessRuleTask {
  String? get zeebeRetryCounter => get('zeebe:retryCounter') as String?;
  set zeebeRetryCounter(String? value) => set('zeebe:retryCounter', value);
}

extension ZeebeZeebeServiceTaskOnBpmnEndEvent2 on BpmnEndEvent {
  String? get zeebeRetryCounter => get('zeebe:retryCounter') as String?;
  set zeebeRetryCounter(String? value) => set('zeebe:retryCounter', value);
}

extension ZeebeZeebeServiceTaskOnBpmnIntermediateThrowEvent3 on BpmnIntermediateThrowEvent {
  String? get zeebeRetryCounter => get('zeebe:retryCounter') as String?;
  set zeebeRetryCounter(String? value) => set('zeebe:retryCounter', value);
}

extension ZeebeZeebeServiceTaskOnBpmnScriptTask4 on BpmnScriptTask {
  String? get zeebeRetryCounter => get('zeebe:retryCounter') as String?;
  set zeebeRetryCounter(String? value) => set('zeebe:retryCounter', value);
}

extension ZeebeZeebeServiceTaskOnBpmnSendTask5 on BpmnSendTask {
  String? get zeebeRetryCounter => get('zeebe:retryCounter') as String?;
  set zeebeRetryCounter(String? value) => set('zeebe:retryCounter', value);
}

extension ZeebeZeebeServiceTaskOnBpmnServiceTask6 on BpmnServiceTask {
  String? get zeebeRetryCounter => get('zeebe:retryCounter') as String?;
  set zeebeRetryCounter(String? value) => set('zeebe:retryCounter', value);
}

class ZeebeIoMapping extends ModdleElement {
  ZeebeIoMapping({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  ZeebeIoMapping? get ioMapping => get('ioMapping') as ZeebeIoMapping?;
  set ioMapping(ZeebeIoMapping? value) => set('ioMapping', value);
  List<ZeebeInput> get inputParameters => (get('inputParameters') as List<Object?>).cast<ZeebeInput>();
  set inputParameters(List<ZeebeInput> value) => set('inputParameters', List<Object?>.of(value));
  List<ZeebeOutput> get outputParameters => (get('outputParameters') as List<Object?>).cast<ZeebeOutput>();
  set outputParameters(List<ZeebeOutput> value) => set('outputParameters', List<Object?>.of(value));
}

class ZeebeInputOutputParameter extends ModdleElement {
  ZeebeInputOutputParameter({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get source => get('source') as String?;
  set source(String? value) => set('source', value);
  String? get target => get('target') as String?;
  set target(String? value) => set('target', value);
}

class ZeebeSubscription extends ModdleElement {
  ZeebeSubscription({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get correlationKey => get('correlationKey') as String?;
  set correlationKey(String? value) => set('correlationKey', value);
}

class ZeebeInput extends ModdleElement implements ZeebeInputOutputParameter {
  ZeebeInput({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get source => get('source') as String?;
  @override
  set source(String? value) => set('source', value);
  @override
  String? get target => get('target') as String?;
  @override
  set target(String? value) => set('target', value);
}

class ZeebeOutput extends ModdleElement implements ZeebeInputOutputParameter {
  ZeebeOutput({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  @override
  String? get source => get('source') as String?;
  @override
  set source(String? value) => set('source', value);
  @override
  String? get target => get('target') as String?;
  @override
  set target(String? value) => set('target', value);
}

class ZeebeTaskHeaders extends ModdleElement {
  ZeebeTaskHeaders({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  List<ZeebeHeader> get values => (get('values') as List<Object?>).cast<ZeebeHeader>();
  set values(List<ZeebeHeader> value) => set('values', List<Object?>.of(value));
}

class ZeebeHeader extends ModdleElement {
  ZeebeHeader({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get id => get('id') as String?;
  set id(String? value) => set('id', value);
  String? get key => get('key') as String?;
  set key(String? value) => set('key', value);
  String? get value => get('value') as String?;
  set value(String? value) => set('value', value);
}

class ZeebeTaskDefinition extends ModdleElement {
  ZeebeTaskDefinition({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get elementType => get('type') as String?;
  set elementType(String? value) => set('type', value);
  String? get retries => get('retries') as String?;
  set retries(String? value) => set('retries', value);
}

class ZeebeLoopCharacteristics extends ModdleElement {
  ZeebeLoopCharacteristics({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get inputCollection => get('inputCollection') as String?;
  set inputCollection(String? value) => set('inputCollection', value);
  String? get inputElement => get('inputElement') as String?;
  set inputElement(String? value) => set('inputElement', value);
  String? get outputCollection => get('outputCollection') as String?;
  set outputCollection(String? value) => set('outputCollection', value);
  String? get outputElement => get('outputElement') as String?;
  set outputElement(String? value) => set('outputElement', value);
}

class ZeebeCalledElement extends ModdleElement {
  ZeebeCalledElement({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get processId => get('processId') as String?;
  set processId(String? value) => set('processId', value);
  String? get processIdExpression => get('processIdExpression') as String?;
  set processIdExpression(String? value) => set('processIdExpression', value);
  bool? get propagateAllChildVariables => get('propagateAllChildVariables') as bool?;
  set propagateAllChildVariables(bool? value) => set('propagateAllChildVariables', value);
  bool? get propagateAllParentVariables => get('propagateAllParentVariables') as bool?;
  set propagateAllParentVariables(bool? value) => set('propagateAllParentVariables', value);
  String? get businessId => get('businessId') as String?;
  set businessId(String? value) => set('businessId', value);
}

class ZeebeUserTaskForm extends ModdleElement {
  ZeebeUserTaskForm({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get id => get('id') as String?;
  set id(String? value) => set('id', value);
  String? get body => get('body') as String?;
  set body(String? value) => set('body', value);
}

class ZeebeFormDefinition extends ModdleElement {
  ZeebeFormDefinition({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get formKey => get('formKey') as String?;
  set formKey(String? value) => set('formKey', value);
  String? get formId => get('formId') as String?;
  set formId(String? value) => set('formId', value);
  String? get externalReference => get('externalReference') as String?;
  set externalReference(String? value) => set('externalReference', value);
}

class ZeebeLinkedResource extends ModdleElement {
  ZeebeLinkedResource({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get resourceId => get('resourceId') as String?;
  set resourceId(String? value) => set('resourceId', value);
  String? get resourceType => get('resourceType') as String?;
  set resourceType(String? value) => set('resourceType', value);
  String? get linkName => get('linkName') as String?;
  set linkName(String? value) => set('linkName', value);
}

class ZeebeLinkedResources extends ModdleElement {
  ZeebeLinkedResources({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  List<ZeebeLinkedResource> get values => (get('values') as List<Object?>).cast<ZeebeLinkedResource>();
  set values(List<ZeebeLinkedResource> value) => set('values', List<Object?>.of(value));
}

class ZeebeUserTask extends ModdleElement {
  ZeebeUserTask({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

}

class ZeebeCalledDecision extends ModdleElement {
  ZeebeCalledDecision({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get decisionId => get('decisionId') as String?;
  set decisionId(String? value) => set('decisionId', value);
  String? get resultVariable => get('resultVariable') as String?;
  set resultVariable(String? value) => set('resultVariable', value);
}

class ZeebeAssignmentDefinition extends ModdleElement {
  ZeebeAssignmentDefinition({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get assignee => get('assignee') as String?;
  set assignee(String? value) => set('assignee', value);
  String? get candidateGroups => get('candidateGroups') as String?;
  set candidateGroups(String? value) => set('candidateGroups', value);
  String? get candidateUsers => get('candidateUsers') as String?;
  set candidateUsers(String? value) => set('candidateUsers', value);
}

class ZeebePriorityDefinition extends ModdleElement {
  ZeebePriorityDefinition({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get priority => get('priority') as String?;
  set priority(String? value) => set('priority', value);
}

class ZeebeJobPriorityDefinition extends ModdleElement {
  ZeebeJobPriorityDefinition({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get priority => get('priority') as String?;
  set priority(String? value) => set('priority', value);
}

class ZeebeTaskSchedule extends ModdleElement {
  ZeebeTaskSchedule({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get dueDate => get('dueDate') as String?;
  set dueDate(String? value) => set('dueDate', value);
  String? get followUpDate => get('followUpDate') as String?;
  set followUpDate(String? value) => set('followUpDate', value);
}

class ZeebeProperties extends ModdleElement {
  ZeebeProperties({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  List<ZeebeProperty> get properties => (get('properties') as List<Object?>).cast<ZeebeProperty>();
  set properties(List<ZeebeProperty> value) => set('properties', List<Object?>.of(value));
}

class ZeebeProperty extends ModdleElement {
  ZeebeProperty({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get name => get('name') as String?;
  set name(String? value) => set('name', value);
  String? get value => get('value') as String?;
  set value(String? value) => set('value', value);
}

extension ZeebeTemplateSupportedOnBpmnCollaboration0 on BpmnCollaboration {
  String? get zeebeModelerTemplate => get('zeebe:modelerTemplate') as String?;
  set zeebeModelerTemplate(String? value) => set('zeebe:modelerTemplate', value);
  int? get zeebeModelerTemplateVersion => get('zeebe:modelerTemplateVersion') as int?;
  set zeebeModelerTemplateVersion(int? value) => set('zeebe:modelerTemplateVersion', value);
  String? get zeebeModelerTemplateIcon => get('zeebe:modelerTemplateIcon') as String?;
  set zeebeModelerTemplateIcon(String? value) => set('zeebe:modelerTemplateIcon', value);
}

extension ZeebeTemplateSupportedOnBpmnFlowElement1 on BpmnFlowElement {
  String? get zeebeModelerTemplate => get('zeebe:modelerTemplate') as String?;
  set zeebeModelerTemplate(String? value) => set('zeebe:modelerTemplate', value);
  int? get zeebeModelerTemplateVersion => get('zeebe:modelerTemplateVersion') as int?;
  set zeebeModelerTemplateVersion(int? value) => set('zeebe:modelerTemplateVersion', value);
  String? get zeebeModelerTemplateIcon => get('zeebe:modelerTemplateIcon') as String?;
  set zeebeModelerTemplateIcon(String? value) => set('zeebe:modelerTemplateIcon', value);
}

extension ZeebeTemplateSupportedOnBpmnProcess2 on BpmnProcess {
  String? get zeebeModelerTemplate => get('zeebe:modelerTemplate') as String?;
  set zeebeModelerTemplate(String? value) => set('zeebe:modelerTemplate', value);
  int? get zeebeModelerTemplateVersion => get('zeebe:modelerTemplateVersion') as int?;
  set zeebeModelerTemplateVersion(int? value) => set('zeebe:modelerTemplateVersion', value);
  String? get zeebeModelerTemplateIcon => get('zeebe:modelerTemplateIcon') as String?;
  set zeebeModelerTemplateIcon(String? value) => set('zeebe:modelerTemplateIcon', value);
}

extension ZeebeConfigurationSupportedOnZeebeInput0 on ZeebeInput {
  String? get zeebeModelerConfigurationTemplate => get('zeebe:modelerConfigurationTemplate') as String?;
  set zeebeModelerConfigurationTemplate(String? value) => set('zeebe:modelerConfigurationTemplate', value);
  String? get zeebeModelerConfigurationName => get('zeebe:modelerConfigurationName') as String?;
  set zeebeModelerConfigurationName(String? value) => set('zeebe:modelerConfigurationName', value);
}

extension ZeebeConfigurationSupportedOnZeebeProperty1 on ZeebeProperty {
  String? get zeebeModelerConfigurationTemplate => get('zeebe:modelerConfigurationTemplate') as String?;
  set zeebeModelerConfigurationTemplate(String? value) => set('zeebe:modelerConfigurationTemplate', value);
  String? get zeebeModelerConfigurationName => get('zeebe:modelerConfigurationName') as String?;
  set zeebeModelerConfigurationName(String? value) => set('zeebe:modelerConfigurationName', value);
}

extension ZeebeTemplatedRootElementOnBpmnError0 on BpmnError {
  String? get zeebeModelerTemplate => get('zeebe:modelerTemplate') as String?;
  set zeebeModelerTemplate(String? value) => set('zeebe:modelerTemplate', value);
}

extension ZeebeTemplatedRootElementOnBpmnEscalation1 on BpmnEscalation {
  String? get zeebeModelerTemplate => get('zeebe:modelerTemplate') as String?;
  set zeebeModelerTemplate(String? value) => set('zeebe:modelerTemplate', value);
}

extension ZeebeTemplatedRootElementOnBpmnMessage2 on BpmnMessage {
  String? get zeebeModelerTemplate => get('zeebe:modelerTemplate') as String?;
  set zeebeModelerTemplate(String? value) => set('zeebe:modelerTemplate', value);
}

extension ZeebeTemplatedRootElementOnBpmnSignal3 on BpmnSignal {
  String? get zeebeModelerTemplate => get('zeebe:modelerTemplate') as String?;
  set zeebeModelerTemplate(String? value) => set('zeebe:modelerTemplate', value);
}

class ZeebeScript extends ModdleElement {
  ZeebeScript({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get expression => get('expression') as String?;
  set expression(String? value) => set('expression', value);
  String? get resultVariable => get('resultVariable') as String?;
  set resultVariable(String? value) => set('resultVariable', value);
}

class ZeebeExecutionListeners extends ModdleElement {
  ZeebeExecutionListeners({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  List<ZeebeExecutionListener> get listeners => (get('listeners') as List<Object?>).cast<ZeebeExecutionListener>();
  set listeners(List<ZeebeExecutionListener> value) => set('listeners', List<Object?>.of(value));
}

class ZeebeExecutionListener extends ModdleElement {
  ZeebeExecutionListener({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get eventType => get('eventType') as String?;
  set eventType(String? value) => set('eventType', value);
  String? get retries => get('retries') as String?;
  set retries(String? value) => set('retries', value);
  String? get elementType => get('type') as String?;
  set elementType(String? value) => set('type', value);
  ZeebeTaskHeaders? get headers => get('headers') as ZeebeTaskHeaders?;
  set headers(ZeebeTaskHeaders? value) => set('headers', value);
}

class ZeebeTaskListeners extends ModdleElement {
  ZeebeTaskListeners({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  List<ZeebeTaskListener> get listeners => (get('listeners') as List<Object?>).cast<ZeebeTaskListener>();
  set listeners(List<ZeebeTaskListener> value) => set('listeners', List<Object?>.of(value));
}

class ZeebeTaskListener extends ModdleElement {
  ZeebeTaskListener({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get eventType => get('eventType') as String?;
  set eventType(String? value) => set('eventType', value);
  String? get retries => get('retries') as String?;
  set retries(String? value) => set('retries', value);
  String? get elementType => get('type') as String?;
  set elementType(String? value) => set('type', value);
}

class ZeebeVersionTag extends ModdleElement {
  ZeebeVersionTag({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get value => get('value') as String?;
  set value(String? value) => set('value', value);
}

class ZeebeCase extends ModdleElement {
  ZeebeCase({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get title => get('title') as String?;
  set title(String? value) => set('title', value);
}

class ZeebeStage extends ModdleElement {
  ZeebeStage({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  bool? get alternative => get('alternative') as bool?;
  set alternative(bool? value) => set('alternative', value);
}

extension ZeebeBindingTypeSupportedOnZeebeCalledDecision0 on ZeebeCalledDecision {
  String? get zeebeBindingType => get('zeebe:bindingType') as String?;
  set zeebeBindingType(String? value) => set('zeebe:bindingType', value);
  String? get zeebeVersionTag => get('zeebe:versionTag') as String?;
  set zeebeVersionTag(String? value) => set('zeebe:versionTag', value);
}

extension ZeebeBindingTypeSupportedOnZeebeCalledElement1 on ZeebeCalledElement {
  String? get zeebeBindingType => get('zeebe:bindingType') as String?;
  set zeebeBindingType(String? value) => set('zeebe:bindingType', value);
  String? get zeebeVersionTag => get('zeebe:versionTag') as String?;
  set zeebeVersionTag(String? value) => set('zeebe:versionTag', value);
}

extension ZeebeBindingTypeSupportedOnZeebeFormDefinition2 on ZeebeFormDefinition {
  String? get zeebeBindingType => get('zeebe:bindingType') as String?;
  set zeebeBindingType(String? value) => set('zeebe:bindingType', value);
  String? get zeebeVersionTag => get('zeebe:versionTag') as String?;
  set zeebeVersionTag(String? value) => set('zeebe:versionTag', value);
}

extension ZeebeBindingTypeSupportedOnZeebeLinkedResource3 on ZeebeLinkedResource {
  String? get zeebeBindingType => get('zeebe:bindingType') as String?;
  set zeebeBindingType(String? value) => set('zeebe:bindingType', value);
  String? get zeebeVersionTag => get('zeebe:versionTag') as String?;
  set zeebeVersionTag(String? value) => set('zeebe:versionTag', value);
}

class ZeebeAdHoc extends ModdleElement {
  ZeebeAdHoc({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get activeElementsCollection => get('activeElementsCollection') as String?;
  set activeElementsCollection(String? value) => set('activeElementsCollection', value);
  String? get outputCollection => get('outputCollection') as String?;
  set outputCollection(String? value) => set('outputCollection', value);
  String? get outputElement => get('outputElement') as String?;
  set outputElement(String? value) => set('outputElement', value);
}

class ZeebeConditionalFilter extends ModdleElement {
  ZeebeConditionalFilter({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get variableEvents => get('variableEvents') as String?;
  set variableEvents(String? value) => set('variableEvents', value);
}

class ZeebeAgentDefinition extends ModdleElement {
  ZeebeAgentDefinition({
    required super.moddleModel,
    required super.moddleDescriptor,
    super.initialValues,
  });

  String? get agentType => get('agentType') as String?;
  set agentType(String? value) => set('agentType', value);
}

