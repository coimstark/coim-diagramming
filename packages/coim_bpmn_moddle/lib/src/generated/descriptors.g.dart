// GENERATED CODE - DO NOT MODIFY BY HAND.
// Source: packages/coim_bpmn_moddle/descriptors/*.json

import '../moddle/descriptor.dart';

const ModdlePackageDescriptor dcPackageDescriptor = ModdlePackageDescriptor(
  name: 'DC',
  prefix: 'dc',
  uri: 'http://www.omg.org/spec/DD/20100524/DC',
  types: <ModdleTypeDescriptor>[
    ModdleTypeDescriptor(
      name: 'Boolean',
    ),
    ModdleTypeDescriptor(
      name: 'Integer',
    ),
    ModdleTypeDescriptor(
      name: 'Real',
    ),
    ModdleTypeDescriptor(
      name: 'String',
    ),
    ModdleTypeDescriptor(
      name: 'Font',
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'size',
          type: 'Real',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'isBold',
          type: 'Boolean',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'isItalic',
          type: 'Boolean',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'isUnderline',
          type: 'Boolean',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'isStrikeThrough',
          type: 'Boolean',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Point',
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'x',
          type: 'Real',
          isAttr: true,
          defaultValue: '0',
        ),
        ModdlePropertyDescriptor(
          name: 'y',
          type: 'Real',
          isAttr: true,
          defaultValue: '0',
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Bounds',
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'x',
          type: 'Real',
          isAttr: true,
          defaultValue: '0',
        ),
        ModdlePropertyDescriptor(
          name: 'y',
          type: 'Real',
          isAttr: true,
          defaultValue: '0',
        ),
        ModdlePropertyDescriptor(
          name: 'width',
          type: 'Real',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'height',
          type: 'Real',
          isAttr: true,
        ),
      ],
    ),
  ],
);

const ModdlePackageDescriptor diPackageDescriptor = ModdlePackageDescriptor(
  name: 'DI',
  prefix: 'di',
  uri: 'http://www.omg.org/spec/DD/20100524/DI',
  xml: ModdleXmlPackageOptions(
    tagAlias: 'lowerCase',
  ),
  types: <ModdleTypeDescriptor>[
    ModdleTypeDescriptor(
      name: 'DiagramElement',
      isAbstract: true,
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'id',
          type: 'String',
          isAttr: true,
          isId: true,
        ),
        ModdlePropertyDescriptor(
          name: 'extension',
          type: 'Extension',
        ),
        ModdlePropertyDescriptor(
          name: 'owningDiagram',
          type: 'Diagram',
          isReference: true,
          isVirtual: true,
        ),
        ModdlePropertyDescriptor(
          name: 'owningElement',
          type: 'DiagramElement',
          isReference: true,
          isVirtual: true,
        ),
        ModdlePropertyDescriptor(
          name: 'modelElement',
          type: 'Element',
          isReference: true,
          isVirtual: true,
        ),
        ModdlePropertyDescriptor(
          name: 'style',
          type: 'Style',
          isReference: true,
          isVirtual: true,
        ),
        ModdlePropertyDescriptor(
          name: 'ownedElement',
          type: 'DiagramElement',
          isMany: true,
          isVirtual: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Node',
      isAbstract: true,
      superClass: <String>['DiagramElement'],
    ),
    ModdleTypeDescriptor(
      name: 'Edge',
      isAbstract: true,
      superClass: <String>['DiagramElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'source',
          type: 'DiagramElement',
          isReference: true,
          isVirtual: true,
        ),
        ModdlePropertyDescriptor(
          name: 'target',
          type: 'DiagramElement',
          isReference: true,
          isVirtual: true,
        ),
        ModdlePropertyDescriptor(
          name: 'waypoint',
          type: 'dc:Point',
          isMany: true,
          xml: ModdleXmlPropertyOptions(serialize: 'xsi:type'),
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Diagram',
      isAbstract: true,
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'id',
          type: 'String',
          isAttr: true,
          isId: true,
        ),
        ModdlePropertyDescriptor(
          name: 'rootElement',
          type: 'DiagramElement',
          isVirtual: true,
        ),
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'documentation',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'resolution',
          type: 'Real',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'ownedStyle',
          type: 'Style',
          isMany: true,
          isVirtual: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Shape',
      isAbstract: true,
      superClass: <String>['Node'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'bounds',
          type: 'dc:Bounds',
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Plane',
      isAbstract: true,
      superClass: <String>['Node'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'planeElement',
          type: 'DiagramElement',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'LabeledEdge',
      isAbstract: true,
      superClass: <String>['Edge'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'ownedLabel',
          type: 'Label',
          isMany: true,
          isVirtual: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'LabeledShape',
      isAbstract: true,
      superClass: <String>['Shape'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'ownedLabel',
          type: 'Label',
          isMany: true,
          isVirtual: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Label',
      isAbstract: true,
      superClass: <String>['Node'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'bounds',
          type: 'dc:Bounds',
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Style',
      isAbstract: true,
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'id',
          type: 'String',
          isAttr: true,
          isId: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Extension',
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'values',
          type: 'Element',
          isMany: true,
        ),
      ],
    ),
  ],
);

const ModdlePackageDescriptor bpmnPackageDescriptor = ModdlePackageDescriptor(
  name: 'BPMN20',
  prefix: 'bpmn',
  uri: 'http://www.omg.org/spec/BPMN/20100524/MODEL',
  xml: ModdleXmlPackageOptions(
    tagAlias: 'lowerCase',
    typePrefix: 't',
  ),
  enumerations: <ModdleEnumDescriptor>[
    ModdleEnumDescriptor(
      name: 'ProcessType',
      literalValues: <ModdleEnumLiteral>[
        ModdleEnumLiteral(name: 'None'),
        ModdleEnumLiteral(name: 'Public'),
        ModdleEnumLiteral(name: 'Private'),
      ],
    ),
    ModdleEnumDescriptor(
      name: 'GatewayDirection',
      literalValues: <ModdleEnumLiteral>[
        ModdleEnumLiteral(name: 'Unspecified'),
        ModdleEnumLiteral(name: 'Converging'),
        ModdleEnumLiteral(name: 'Diverging'),
        ModdleEnumLiteral(name: 'Mixed'),
      ],
    ),
    ModdleEnumDescriptor(
      name: 'EventBasedGatewayType',
      literalValues: <ModdleEnumLiteral>[
        ModdleEnumLiteral(name: 'Parallel'),
        ModdleEnumLiteral(name: 'Exclusive'),
      ],
    ),
    ModdleEnumDescriptor(
      name: 'RelationshipDirection',
      literalValues: <ModdleEnumLiteral>[
        ModdleEnumLiteral(name: 'None'),
        ModdleEnumLiteral(name: 'Forward'),
        ModdleEnumLiteral(name: 'Backward'),
        ModdleEnumLiteral(name: 'Both'),
      ],
    ),
    ModdleEnumDescriptor(
      name: 'ItemKind',
      literalValues: <ModdleEnumLiteral>[
        ModdleEnumLiteral(name: 'Physical'),
        ModdleEnumLiteral(name: 'Information'),
      ],
    ),
    ModdleEnumDescriptor(
      name: 'ChoreographyLoopType',
      literalValues: <ModdleEnumLiteral>[
        ModdleEnumLiteral(name: 'None'),
        ModdleEnumLiteral(name: 'Standard'),
        ModdleEnumLiteral(name: 'MultiInstanceSequential'),
        ModdleEnumLiteral(name: 'MultiInstanceParallel'),
      ],
    ),
    ModdleEnumDescriptor(
      name: 'AssociationDirection',
      literalValues: <ModdleEnumLiteral>[
        ModdleEnumLiteral(name: 'None'),
        ModdleEnumLiteral(name: 'One'),
        ModdleEnumLiteral(name: 'Both'),
      ],
    ),
    ModdleEnumDescriptor(
      name: 'MultiInstanceBehavior',
      literalValues: <ModdleEnumLiteral>[
        ModdleEnumLiteral(name: 'None'),
        ModdleEnumLiteral(name: 'One'),
        ModdleEnumLiteral(name: 'All'),
        ModdleEnumLiteral(name: 'Complex'),
      ],
    ),
    ModdleEnumDescriptor(
      name: 'AdHocOrdering',
      literalValues: <ModdleEnumLiteral>[
        ModdleEnumLiteral(name: 'Parallel'),
        ModdleEnumLiteral(name: 'Sequential'),
      ],
    ),
  ],
  types: <ModdleTypeDescriptor>[
    ModdleTypeDescriptor(
      name: 'Interface',
      superClass: <String>['RootElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'operations',
          type: 'Operation',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'implementationRef',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Operation',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'inMessageRef',
          type: 'Message',
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'outMessageRef',
          type: 'Message',
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'errorRef',
          type: 'Error',
          isMany: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'implementationRef',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'EndPoint',
      superClass: <String>['RootElement'],
    ),
    ModdleTypeDescriptor(
      name: 'Auditing',
      superClass: <String>['BaseElement'],
    ),
    ModdleTypeDescriptor(
      name: 'GlobalTask',
      superClass: <String>['CallableElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'resources',
          type: 'ResourceRole',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Monitoring',
      superClass: <String>['BaseElement'],
    ),
    ModdleTypeDescriptor(
      name: 'Performer',
      superClass: <String>['ResourceRole'],
    ),
    ModdleTypeDescriptor(
      name: 'Process',
      superClass: <String>['FlowElementsContainer', 'CallableElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'processType',
          type: 'ProcessType',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'isClosed',
          type: 'Boolean',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'auditing',
          type: 'Auditing',
        ),
        ModdlePropertyDescriptor(
          name: 'monitoring',
          type: 'Monitoring',
        ),
        ModdlePropertyDescriptor(
          name: 'properties',
          type: 'Property',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'laneSets',
          type: 'LaneSet',
          isMany: true,
          replaces: 'FlowElementsContainer#laneSets',
        ),
        ModdlePropertyDescriptor(
          name: 'flowElements',
          type: 'FlowElement',
          isMany: true,
          replaces: 'FlowElementsContainer#flowElements',
        ),
        ModdlePropertyDescriptor(
          name: 'artifacts',
          type: 'Artifact',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'resources',
          type: 'ResourceRole',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'correlationSubscriptions',
          type: 'CorrelationSubscription',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'supports',
          type: 'Process',
          isMany: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'definitionalCollaborationRef',
          type: 'Collaboration',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'isExecutable',
          type: 'Boolean',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'LaneSet',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'lanes',
          type: 'Lane',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Lane',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'partitionElementRef',
          type: 'BaseElement',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'partitionElement',
          type: 'BaseElement',
        ),
        ModdlePropertyDescriptor(
          name: 'flowNodeRef',
          type: 'FlowNode',
          isMany: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'childLaneSet',
          type: 'LaneSet',
          xml: ModdleXmlPropertyOptions(serialize: 'xsi:type'),
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'GlobalManualTask',
      superClass: <String>['GlobalTask'],
    ),
    ModdleTypeDescriptor(
      name: 'ManualTask',
      superClass: <String>['Task'],
    ),
    ModdleTypeDescriptor(
      name: 'UserTask',
      superClass: <String>['Task'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'renderings',
          type: 'Rendering',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'implementation',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Rendering',
      superClass: <String>['BaseElement'],
    ),
    ModdleTypeDescriptor(
      name: 'HumanPerformer',
      superClass: <String>['Performer'],
    ),
    ModdleTypeDescriptor(
      name: 'PotentialOwner',
      superClass: <String>['HumanPerformer'],
    ),
    ModdleTypeDescriptor(
      name: 'GlobalUserTask',
      superClass: <String>['GlobalTask'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'implementation',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'renderings',
          type: 'Rendering',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Gateway',
      isAbstract: true,
      superClass: <String>['FlowNode'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'gatewayDirection',
          type: 'GatewayDirection',
          isAttr: true,
          defaultValue: 'Unspecified',
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'EventBasedGateway',
      superClass: <String>['Gateway'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'instantiate',
          type: 'Boolean',
          isAttr: true,
          defaultValue: false,
        ),
        ModdlePropertyDescriptor(
          name: 'eventGatewayType',
          type: 'EventBasedGatewayType',
          isAttr: true,
          defaultValue: 'Exclusive',
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ComplexGateway',
      superClass: <String>['Gateway'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'activationCondition',
          type: 'Expression',
          xml: ModdleXmlPropertyOptions(serialize: 'xsi:type'),
        ),
        ModdlePropertyDescriptor(
          name: 'default',
          type: 'SequenceFlow',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ExclusiveGateway',
      superClass: <String>['Gateway'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'default',
          type: 'SequenceFlow',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'InclusiveGateway',
      superClass: <String>['Gateway'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'default',
          type: 'SequenceFlow',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ParallelGateway',
      superClass: <String>['Gateway'],
    ),
    ModdleTypeDescriptor(
      name: 'RootElement',
      isAbstract: true,
      superClass: <String>['BaseElement'],
    ),
    ModdleTypeDescriptor(
      name: 'Relationship',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'type',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'direction',
          type: 'RelationshipDirection',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'source',
          type: 'Element',
          isMany: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'target',
          type: 'Element',
          isMany: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'BaseElement',
      isAbstract: true,
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'id',
          type: 'String',
          isAttr: true,
          isId: true,
        ),
        ModdlePropertyDescriptor(
          name: 'documentation',
          type: 'Documentation',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'extensionDefinitions',
          type: 'ExtensionDefinition',
          isMany: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'extensionElements',
          type: 'ExtensionElements',
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Extension',
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'mustUnderstand',
          type: 'Boolean',
          isAttr: true,
          defaultValue: false,
        ),
        ModdlePropertyDescriptor(
          name: 'definition',
          type: 'ExtensionDefinition',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ExtensionDefinition',
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'extensionAttributeDefinitions',
          type: 'ExtensionAttributeDefinition',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ExtensionAttributeDefinition',
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'type',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'isReference',
          type: 'Boolean',
          isAttr: true,
          defaultValue: false,
        ),
        ModdlePropertyDescriptor(
          name: 'extensionDefinition',
          type: 'ExtensionDefinition',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ExtensionElements',
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'valueRef',
          type: 'Element',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'values',
          type: 'Element',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'extensionAttributeDefinition',
          type: 'ExtensionAttributeDefinition',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Documentation',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'text',
          type: 'String',
          isBody: true,
        ),
        ModdlePropertyDescriptor(
          name: 'textFormat',
          type: 'String',
          isAttr: true,
          defaultValue: 'text/plain',
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Event',
      isAbstract: true,
      superClass: <String>['FlowNode', 'InteractionNode'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'properties',
          type: 'Property',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'IntermediateCatchEvent',
      superClass: <String>['CatchEvent'],
    ),
    ModdleTypeDescriptor(
      name: 'IntermediateThrowEvent',
      superClass: <String>['ThrowEvent'],
    ),
    ModdleTypeDescriptor(
      name: 'EndEvent',
      superClass: <String>['ThrowEvent'],
    ),
    ModdleTypeDescriptor(
      name: 'StartEvent',
      superClass: <String>['CatchEvent'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'isInterrupting',
          type: 'Boolean',
          isAttr: true,
          defaultValue: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ThrowEvent',
      isAbstract: true,
      superClass: <String>['Event'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'dataInputs',
          type: 'DataInput',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'dataInputAssociations',
          type: 'DataInputAssociation',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'inputSet',
          type: 'InputSet',
        ),
        ModdlePropertyDescriptor(
          name: 'eventDefinitions',
          type: 'EventDefinition',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'eventDefinitionRef',
          type: 'EventDefinition',
          isMany: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'CatchEvent',
      isAbstract: true,
      superClass: <String>['Event'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'parallelMultiple',
          type: 'Boolean',
          isAttr: true,
          defaultValue: false,
        ),
        ModdlePropertyDescriptor(
          name: 'dataOutputs',
          type: 'DataOutput',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'dataOutputAssociations',
          type: 'DataOutputAssociation',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'outputSet',
          type: 'OutputSet',
        ),
        ModdlePropertyDescriptor(
          name: 'eventDefinitions',
          type: 'EventDefinition',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'eventDefinitionRef',
          type: 'EventDefinition',
          isMany: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'BoundaryEvent',
      superClass: <String>['CatchEvent'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'cancelActivity',
          type: 'Boolean',
          isAttr: true,
          defaultValue: true,
        ),
        ModdlePropertyDescriptor(
          name: 'attachedToRef',
          type: 'Activity',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'EventDefinition',
      isAbstract: true,
      superClass: <String>['RootElement'],
    ),
    ModdleTypeDescriptor(
      name: 'CancelEventDefinition',
      superClass: <String>['EventDefinition'],
    ),
    ModdleTypeDescriptor(
      name: 'ErrorEventDefinition',
      superClass: <String>['EventDefinition'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'errorRef',
          type: 'Error',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'TerminateEventDefinition',
      superClass: <String>['EventDefinition'],
    ),
    ModdleTypeDescriptor(
      name: 'EscalationEventDefinition',
      superClass: <String>['EventDefinition'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'escalationRef',
          type: 'Escalation',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Escalation',
      superClass: <String>['RootElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'structureRef',
          type: 'ItemDefinition',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'escalationCode',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'CompensateEventDefinition',
      superClass: <String>['EventDefinition'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'waitForCompletion',
          type: 'Boolean',
          isAttr: true,
          defaultValue: true,
        ),
        ModdlePropertyDescriptor(
          name: 'activityRef',
          type: 'Activity',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'TimerEventDefinition',
      superClass: <String>['EventDefinition'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'timeDate',
          type: 'Expression',
          xml: ModdleXmlPropertyOptions(serialize: 'xsi:type'),
        ),
        ModdlePropertyDescriptor(
          name: 'timeCycle',
          type: 'Expression',
          xml: ModdleXmlPropertyOptions(serialize: 'xsi:type'),
        ),
        ModdlePropertyDescriptor(
          name: 'timeDuration',
          type: 'Expression',
          xml: ModdleXmlPropertyOptions(serialize: 'xsi:type'),
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'LinkEventDefinition',
      superClass: <String>['EventDefinition'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'target',
          type: 'LinkEventDefinition',
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'source',
          type: 'LinkEventDefinition',
          isMany: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'MessageEventDefinition',
      superClass: <String>['EventDefinition'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'messageRef',
          type: 'Message',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'operationRef',
          type: 'Operation',
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ConditionalEventDefinition',
      superClass: <String>['EventDefinition'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'condition',
          type: 'Expression',
          xml: ModdleXmlPropertyOptions(serialize: 'xsi:type'),
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'SignalEventDefinition',
      superClass: <String>['EventDefinition'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'signalRef',
          type: 'Signal',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Signal',
      superClass: <String>['RootElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'structureRef',
          type: 'ItemDefinition',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ImplicitThrowEvent',
      superClass: <String>['ThrowEvent'],
    ),
    ModdleTypeDescriptor(
      name: 'DataState',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ItemAwareElement',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'itemSubjectRef',
          type: 'ItemDefinition',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'dataState',
          type: 'DataState',
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'DataAssociation',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'sourceRef',
          type: 'ItemAwareElement',
          isMany: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'targetRef',
          type: 'ItemAwareElement',
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'transformation',
          type: 'FormalExpression',
          xml: ModdleXmlPropertyOptions(serialize: 'property'),
        ),
        ModdlePropertyDescriptor(
          name: 'assignment',
          type: 'Assignment',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'DataInput',
      superClass: <String>['ItemAwareElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'isCollection',
          type: 'Boolean',
          isAttr: true,
          defaultValue: false,
        ),
        ModdlePropertyDescriptor(
          name: 'inputSetRef',
          type: 'InputSet',
          isMany: true,
          isReference: true,
          isVirtual: true,
        ),
        ModdlePropertyDescriptor(
          name: 'inputSetWithOptional',
          type: 'InputSet',
          isMany: true,
          isReference: true,
          isVirtual: true,
        ),
        ModdlePropertyDescriptor(
          name: 'inputSetWithWhileExecuting',
          type: 'InputSet',
          isMany: true,
          isReference: true,
          isVirtual: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'DataOutput',
      superClass: <String>['ItemAwareElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'isCollection',
          type: 'Boolean',
          isAttr: true,
          defaultValue: false,
        ),
        ModdlePropertyDescriptor(
          name: 'outputSetRef',
          type: 'OutputSet',
          isMany: true,
          isReference: true,
          isVirtual: true,
        ),
        ModdlePropertyDescriptor(
          name: 'outputSetWithOptional',
          type: 'OutputSet',
          isMany: true,
          isReference: true,
          isVirtual: true,
        ),
        ModdlePropertyDescriptor(
          name: 'outputSetWithWhileExecuting',
          type: 'OutputSet',
          isMany: true,
          isReference: true,
          isVirtual: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'InputSet',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'dataInputRefs',
          type: 'DataInput',
          isMany: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'optionalInputRefs',
          type: 'DataInput',
          isMany: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'whileExecutingInputRefs',
          type: 'DataInput',
          isMany: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'outputSetRefs',
          type: 'OutputSet',
          isMany: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'OutputSet',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'dataOutputRefs',
          type: 'DataOutput',
          isMany: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'inputSetRefs',
          type: 'InputSet',
          isMany: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'optionalOutputRefs',
          type: 'DataOutput',
          isMany: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'whileExecutingOutputRefs',
          type: 'DataOutput',
          isMany: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Property',
      superClass: <String>['ItemAwareElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'DataInputAssociation',
      superClass: <String>['DataAssociation'],
    ),
    ModdleTypeDescriptor(
      name: 'DataOutputAssociation',
      superClass: <String>['DataAssociation'],
    ),
    ModdleTypeDescriptor(
      name: 'InputOutputSpecification',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'dataInputs',
          type: 'DataInput',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'dataOutputs',
          type: 'DataOutput',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'inputSets',
          type: 'InputSet',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'outputSets',
          type: 'OutputSet',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'DataObject',
      superClass: <String>['FlowElement', 'ItemAwareElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'isCollection',
          type: 'Boolean',
          isAttr: true,
          defaultValue: false,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'InputOutputBinding',
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'inputDataRef',
          type: 'InputSet',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'outputDataRef',
          type: 'OutputSet',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'operationRef',
          type: 'Operation',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Assignment',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'from',
          type: 'Expression',
          xml: ModdleXmlPropertyOptions(serialize: 'xsi:type'),
        ),
        ModdlePropertyDescriptor(
          name: 'to',
          type: 'Expression',
          xml: ModdleXmlPropertyOptions(serialize: 'xsi:type'),
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'DataStore',
      superClass: <String>['RootElement', 'ItemAwareElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'capacity',
          type: 'Integer',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'isUnlimited',
          type: 'Boolean',
          isAttr: true,
          defaultValue: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'DataStoreReference',
      superClass: <String>['ItemAwareElement', 'FlowElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'dataStoreRef',
          type: 'DataStore',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'DataObjectReference',
      superClass: <String>['ItemAwareElement', 'FlowElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'dataObjectRef',
          type: 'DataObject',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ConversationLink',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'sourceRef',
          type: 'InteractionNode',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'targetRef',
          type: 'InteractionNode',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ConversationAssociation',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'innerConversationNodeRef',
          type: 'ConversationNode',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'outerConversationNodeRef',
          type: 'ConversationNode',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'CallConversation',
      superClass: <String>['ConversationNode'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'calledCollaborationRef',
          type: 'Collaboration',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'participantAssociations',
          type: 'ParticipantAssociation',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Conversation',
      superClass: <String>['ConversationNode'],
    ),
    ModdleTypeDescriptor(
      name: 'SubConversation',
      superClass: <String>['ConversationNode'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'conversationNodes',
          type: 'ConversationNode',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ConversationNode',
      isAbstract: true,
      superClass: <String>['InteractionNode', 'BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'participantRef',
          type: 'Participant',
          isMany: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'messageFlowRefs',
          type: 'MessageFlow',
          isMany: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'correlationKeys',
          type: 'CorrelationKey',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'GlobalConversation',
      superClass: <String>['Collaboration'],
    ),
    ModdleTypeDescriptor(
      name: 'PartnerEntity',
      superClass: <String>['RootElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'participantRef',
          type: 'Participant',
          isMany: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'PartnerRole',
      superClass: <String>['RootElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'participantRef',
          type: 'Participant',
          isMany: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'CorrelationProperty',
      superClass: <String>['RootElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'correlationPropertyRetrievalExpression',
          type: 'CorrelationPropertyRetrievalExpression',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'type',
          type: 'ItemDefinition',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Error',
      superClass: <String>['RootElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'structureRef',
          type: 'ItemDefinition',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'errorCode',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'CorrelationKey',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'correlationPropertyRef',
          type: 'CorrelationProperty',
          isMany: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Expression',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'body',
          type: 'String',
          isBody: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'FormalExpression',
      superClass: <String>['Expression'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'language',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'evaluatesToTypeRef',
          type: 'ItemDefinition',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Message',
      superClass: <String>['RootElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'itemRef',
          type: 'ItemDefinition',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ItemDefinition',
      superClass: <String>['RootElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'itemKind',
          type: 'ItemKind',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'structureRef',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'isCollection',
          type: 'Boolean',
          isAttr: true,
          defaultValue: false,
        ),
        ModdlePropertyDescriptor(
          name: 'import',
          type: 'Import',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'FlowElement',
      isAbstract: true,
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'auditing',
          type: 'Auditing',
        ),
        ModdlePropertyDescriptor(
          name: 'monitoring',
          type: 'Monitoring',
        ),
        ModdlePropertyDescriptor(
          name: 'categoryValueRef',
          type: 'CategoryValue',
          isMany: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'SequenceFlow',
      superClass: <String>['FlowElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'isImmediate',
          type: 'Boolean',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'conditionExpression',
          type: 'Expression',
          xml: ModdleXmlPropertyOptions(serialize: 'xsi:type'),
        ),
        ModdlePropertyDescriptor(
          name: 'sourceRef',
          type: 'FlowNode',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'targetRef',
          type: 'FlowNode',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'FlowElementsContainer',
      isAbstract: true,
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'laneSets',
          type: 'LaneSet',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'flowElements',
          type: 'FlowElement',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'CallableElement',
      isAbstract: true,
      superClass: <String>['RootElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'ioSpecification',
          type: 'InputOutputSpecification',
          xml: ModdleXmlPropertyOptions(serialize: 'property'),
        ),
        ModdlePropertyDescriptor(
          name: 'supportedInterfaceRef',
          type: 'Interface',
          isMany: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'ioBinding',
          type: 'InputOutputBinding',
          isMany: true,
          xml: ModdleXmlPropertyOptions(serialize: 'property'),
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'FlowNode',
      isAbstract: true,
      superClass: <String>['FlowElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'incoming',
          type: 'SequenceFlow',
          isMany: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'outgoing',
          type: 'SequenceFlow',
          isMany: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'lanes',
          type: 'Lane',
          isMany: true,
          isReference: true,
          isVirtual: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'CorrelationPropertyRetrievalExpression',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'messagePath',
          type: 'FormalExpression',
        ),
        ModdlePropertyDescriptor(
          name: 'messageRef',
          type: 'Message',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'CorrelationPropertyBinding',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'dataPath',
          type: 'FormalExpression',
        ),
        ModdlePropertyDescriptor(
          name: 'correlationPropertyRef',
          type: 'CorrelationProperty',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Resource',
      superClass: <String>['RootElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'resourceParameters',
          type: 'ResourceParameter',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ResourceParameter',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'isRequired',
          type: 'Boolean',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'type',
          type: 'ItemDefinition',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'CorrelationSubscription',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'correlationKeyRef',
          type: 'CorrelationKey',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'correlationPropertyBinding',
          type: 'CorrelationPropertyBinding',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'MessageFlow',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'sourceRef',
          type: 'InteractionNode',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'targetRef',
          type: 'InteractionNode',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'messageRef',
          type: 'Message',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'MessageFlowAssociation',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'innerMessageFlowRef',
          type: 'MessageFlow',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'outerMessageFlowRef',
          type: 'MessageFlow',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'InteractionNode',
      isAbstract: true,
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'incomingConversationLinks',
          type: 'ConversationLink',
          isMany: true,
          isReference: true,
          isVirtual: true,
        ),
        ModdlePropertyDescriptor(
          name: 'outgoingConversationLinks',
          type: 'ConversationLink',
          isMany: true,
          isReference: true,
          isVirtual: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Participant',
      superClass: <String>['InteractionNode', 'BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'interfaceRef',
          type: 'Interface',
          isMany: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'participantMultiplicity',
          type: 'ParticipantMultiplicity',
        ),
        ModdlePropertyDescriptor(
          name: 'endPointRefs',
          type: 'EndPoint',
          isMany: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'processRef',
          type: 'Process',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ParticipantAssociation',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'innerParticipantRef',
          type: 'Participant',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'outerParticipantRef',
          type: 'Participant',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ParticipantMultiplicity',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'minimum',
          type: 'Integer',
          isAttr: true,
          defaultValue: 0,
        ),
        ModdlePropertyDescriptor(
          name: 'maximum',
          type: 'Integer',
          isAttr: true,
          defaultValue: 1,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Collaboration',
      superClass: <String>['RootElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'isClosed',
          type: 'Boolean',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'participants',
          type: 'Participant',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'messageFlows',
          type: 'MessageFlow',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'artifacts',
          type: 'Artifact',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'conversations',
          type: 'ConversationNode',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'conversationAssociations',
          type: 'ConversationAssociation',
        ),
        ModdlePropertyDescriptor(
          name: 'participantAssociations',
          type: 'ParticipantAssociation',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'messageFlowAssociations',
          type: 'MessageFlowAssociation',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'correlationKeys',
          type: 'CorrelationKey',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'choreographyRef',
          type: 'Choreography',
          isMany: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'conversationLinks',
          type: 'ConversationLink',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ChoreographyActivity',
      isAbstract: true,
      superClass: <String>['FlowNode'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'participantRef',
          type: 'Participant',
          isMany: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'initiatingParticipantRef',
          type: 'Participant',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'correlationKeys',
          type: 'CorrelationKey',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'loopType',
          type: 'ChoreographyLoopType',
          isAttr: true,
          defaultValue: 'None',
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'CallChoreography',
      superClass: <String>['ChoreographyActivity'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'calledChoreographyRef',
          type: 'Choreography',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'participantAssociations',
          type: 'ParticipantAssociation',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'SubChoreography',
      superClass: <String>['ChoreographyActivity', 'FlowElementsContainer'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'artifacts',
          type: 'Artifact',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ChoreographyTask',
      superClass: <String>['ChoreographyActivity'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'messageFlowRef',
          type: 'MessageFlow',
          isMany: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Choreography',
      superClass: <String>['Collaboration', 'FlowElementsContainer'],
    ),
    ModdleTypeDescriptor(
      name: 'GlobalChoreographyTask',
      superClass: <String>['Choreography'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'initiatingParticipantRef',
          type: 'Participant',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'TextAnnotation',
      superClass: <String>['Artifact'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'text',
          type: 'String',
        ),
        ModdlePropertyDescriptor(
          name: 'textFormat',
          type: 'String',
          isAttr: true,
          defaultValue: 'text/plain',
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Group',
      superClass: <String>['Artifact'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'categoryValueRef',
          type: 'CategoryValue',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Association',
      superClass: <String>['Artifact'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'associationDirection',
          type: 'AssociationDirection',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'sourceRef',
          type: 'BaseElement',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'targetRef',
          type: 'BaseElement',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Category',
      superClass: <String>['RootElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'categoryValue',
          type: 'CategoryValue',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Artifact',
      isAbstract: true,
      superClass: <String>['BaseElement'],
    ),
    ModdleTypeDescriptor(
      name: 'CategoryValue',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'categorizedFlowElements',
          type: 'FlowElement',
          isMany: true,
          isReference: true,
          isVirtual: true,
        ),
        ModdlePropertyDescriptor(
          name: 'value',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Activity',
      isAbstract: true,
      superClass: <String>['FlowNode'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'isForCompensation',
          type: 'Boolean',
          isAttr: true,
          defaultValue: false,
        ),
        ModdlePropertyDescriptor(
          name: 'default',
          type: 'SequenceFlow',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'ioSpecification',
          type: 'InputOutputSpecification',
          xml: ModdleXmlPropertyOptions(serialize: 'property'),
        ),
        ModdlePropertyDescriptor(
          name: 'boundaryEventRefs',
          type: 'BoundaryEvent',
          isMany: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'properties',
          type: 'Property',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'dataInputAssociations',
          type: 'DataInputAssociation',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'dataOutputAssociations',
          type: 'DataOutputAssociation',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'startQuantity',
          type: 'Integer',
          isAttr: true,
          defaultValue: 1,
        ),
        ModdlePropertyDescriptor(
          name: 'resources',
          type: 'ResourceRole',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'completionQuantity',
          type: 'Integer',
          isAttr: true,
          defaultValue: 1,
        ),
        ModdlePropertyDescriptor(
          name: 'loopCharacteristics',
          type: 'LoopCharacteristics',
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ServiceTask',
      superClass: <String>['Task'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'implementation',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'operationRef',
          type: 'Operation',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'SubProcess',
      superClass: <String>['Activity', 'FlowElementsContainer', 'InteractionNode'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'triggeredByEvent',
          type: 'Boolean',
          isAttr: true,
          defaultValue: false,
        ),
        ModdlePropertyDescriptor(
          name: 'artifacts',
          type: 'Artifact',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'LoopCharacteristics',
      isAbstract: true,
      superClass: <String>['BaseElement'],
    ),
    ModdleTypeDescriptor(
      name: 'MultiInstanceLoopCharacteristics',
      superClass: <String>['LoopCharacteristics'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'isSequential',
          type: 'Boolean',
          isAttr: true,
          defaultValue: false,
        ),
        ModdlePropertyDescriptor(
          name: 'behavior',
          type: 'MultiInstanceBehavior',
          isAttr: true,
          defaultValue: 'All',
        ),
        ModdlePropertyDescriptor(
          name: 'loopCardinality',
          type: 'Expression',
          xml: ModdleXmlPropertyOptions(serialize: 'xsi:type'),
        ),
        ModdlePropertyDescriptor(
          name: 'loopDataInputRef',
          type: 'ItemAwareElement',
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'loopDataOutputRef',
          type: 'ItemAwareElement',
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'inputDataItem',
          type: 'DataInput',
          xml: ModdleXmlPropertyOptions(serialize: 'property'),
        ),
        ModdlePropertyDescriptor(
          name: 'outputDataItem',
          type: 'DataOutput',
          xml: ModdleXmlPropertyOptions(serialize: 'property'),
        ),
        ModdlePropertyDescriptor(
          name: 'complexBehaviorDefinition',
          type: 'ComplexBehaviorDefinition',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'completionCondition',
          type: 'Expression',
          xml: ModdleXmlPropertyOptions(serialize: 'xsi:type'),
        ),
        ModdlePropertyDescriptor(
          name: 'oneBehaviorEventRef',
          type: 'EventDefinition',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'noneBehaviorEventRef',
          type: 'EventDefinition',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'StandardLoopCharacteristics',
      superClass: <String>['LoopCharacteristics'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'testBefore',
          type: 'Boolean',
          isAttr: true,
          defaultValue: false,
        ),
        ModdlePropertyDescriptor(
          name: 'loopCondition',
          type: 'Expression',
          xml: ModdleXmlPropertyOptions(serialize: 'xsi:type'),
        ),
        ModdlePropertyDescriptor(
          name: 'loopMaximum',
          type: 'Integer',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'CallActivity',
      superClass: <String>['Activity', 'InteractionNode'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'calledElement',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Task',
      superClass: <String>['Activity', 'InteractionNode'],
    ),
    ModdleTypeDescriptor(
      name: 'SendTask',
      superClass: <String>['Task'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'implementation',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'operationRef',
          type: 'Operation',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'messageRef',
          type: 'Message',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ReceiveTask',
      superClass: <String>['Task'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'implementation',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'instantiate',
          type: 'Boolean',
          isAttr: true,
          defaultValue: false,
        ),
        ModdlePropertyDescriptor(
          name: 'operationRef',
          type: 'Operation',
          isAttr: true,
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'messageRef',
          type: 'Message',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ScriptTask',
      superClass: <String>['Task'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'scriptFormat',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'script',
          type: 'String',
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'BusinessRuleTask',
      superClass: <String>['Task'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'implementation',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'AdHocSubProcess',
      superClass: <String>['SubProcess'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'completionCondition',
          type: 'Expression',
          xml: ModdleXmlPropertyOptions(serialize: 'xsi:type'),
        ),
        ModdlePropertyDescriptor(
          name: 'ordering',
          type: 'AdHocOrdering',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'cancelRemainingInstances',
          type: 'Boolean',
          isAttr: true,
          defaultValue: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Transaction',
      superClass: <String>['SubProcess'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'protocol',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'method',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'GlobalScriptTask',
      superClass: <String>['GlobalTask'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'scriptLanguage',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'script',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'GlobalBusinessRuleTask',
      superClass: <String>['GlobalTask'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'implementation',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ComplexBehaviorDefinition',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'condition',
          type: 'FormalExpression',
        ),
        ModdlePropertyDescriptor(
          name: 'event',
          type: 'ImplicitThrowEvent',
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ResourceRole',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'resourceRef',
          type: 'Resource',
          isReference: true,
        ),
        ModdlePropertyDescriptor(
          name: 'resourceParameterBindings',
          type: 'ResourceParameterBinding',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'resourceAssignmentExpression',
          type: 'ResourceAssignmentExpression',
        ),
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ResourceParameterBinding',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'expression',
          type: 'Expression',
          xml: ModdleXmlPropertyOptions(serialize: 'xsi:type'),
        ),
        ModdlePropertyDescriptor(
          name: 'parameterRef',
          type: 'ResourceParameter',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ResourceAssignmentExpression',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'expression',
          type: 'Expression',
          xml: ModdleXmlPropertyOptions(serialize: 'xsi:type'),
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Import',
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'importType',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'location',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'namespace',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Definitions',
      superClass: <String>['BaseElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'targetNamespace',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'expressionLanguage',
          type: 'String',
          isAttr: true,
          defaultValue: 'http://www.w3.org/1999/XPath',
        ),
        ModdlePropertyDescriptor(
          name: 'typeLanguage',
          type: 'String',
          isAttr: true,
          defaultValue: 'http://www.w3.org/2001/XMLSchema',
        ),
        ModdlePropertyDescriptor(
          name: 'imports',
          type: 'Import',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'extensions',
          type: 'Extension',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'rootElements',
          type: 'RootElement',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'diagrams',
          type: 'bpmndi:BPMNDiagram',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'exporter',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'relationships',
          type: 'Relationship',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'exporterVersion',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
  ],
);

const ModdlePackageDescriptor bpmndiPackageDescriptor = ModdlePackageDescriptor(
  name: 'BPMNDI',
  prefix: 'bpmndi',
  uri: 'http://www.omg.org/spec/BPMN/20100524/DI',
  enumerations: <ModdleEnumDescriptor>[
    ModdleEnumDescriptor(
      name: 'ParticipantBandKind',
      literalValues: <ModdleEnumLiteral>[
        ModdleEnumLiteral(name: 'top_initiating'),
        ModdleEnumLiteral(name: 'middle_initiating'),
        ModdleEnumLiteral(name: 'bottom_initiating'),
        ModdleEnumLiteral(name: 'top_non_initiating'),
        ModdleEnumLiteral(name: 'middle_non_initiating'),
        ModdleEnumLiteral(name: 'bottom_non_initiating'),
      ],
    ),
    ModdleEnumDescriptor(
      name: 'MessageVisibleKind',
      literalValues: <ModdleEnumLiteral>[
        ModdleEnumLiteral(name: 'initiating'),
        ModdleEnumLiteral(name: 'non_initiating'),
      ],
    ),
  ],
  types: <ModdleTypeDescriptor>[
    ModdleTypeDescriptor(
      name: 'BPMNDiagram',
      superClass: <String>['di:Diagram'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'plane',
          type: 'BPMNPlane',
          redefines: 'di:Diagram#rootElement',
        ),
        ModdlePropertyDescriptor(
          name: 'labelStyle',
          type: 'BPMNLabelStyle',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'BPMNPlane',
      superClass: <String>['di:Plane'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'bpmnElement',
          type: 'bpmn:BaseElement',
          isAttr: true,
          isReference: true,
          redefines: 'di:DiagramElement#modelElement',
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'BPMNShape',
      superClass: <String>['di:LabeledShape'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'bpmnElement',
          type: 'bpmn:BaseElement',
          isAttr: true,
          isReference: true,
          redefines: 'di:DiagramElement#modelElement',
        ),
        ModdlePropertyDescriptor(
          name: 'isHorizontal',
          type: 'Boolean',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'isExpanded',
          type: 'Boolean',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'isMarkerVisible',
          type: 'Boolean',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'label',
          type: 'BPMNLabel',
        ),
        ModdlePropertyDescriptor(
          name: 'isMessageVisible',
          type: 'Boolean',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'participantBandKind',
          type: 'ParticipantBandKind',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'choreographyActivityShape',
          type: 'BPMNShape',
          isAttr: true,
          isReference: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'BPMNEdge',
      superClass: <String>['di:LabeledEdge'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'label',
          type: 'BPMNLabel',
        ),
        ModdlePropertyDescriptor(
          name: 'bpmnElement',
          type: 'bpmn:BaseElement',
          isAttr: true,
          isReference: true,
          redefines: 'di:DiagramElement#modelElement',
        ),
        ModdlePropertyDescriptor(
          name: 'sourceElement',
          type: 'di:DiagramElement',
          isAttr: true,
          isReference: true,
          redefines: 'di:Edge#source',
        ),
        ModdlePropertyDescriptor(
          name: 'targetElement',
          type: 'di:DiagramElement',
          isAttr: true,
          isReference: true,
          redefines: 'di:Edge#target',
        ),
        ModdlePropertyDescriptor(
          name: 'messageVisibleKind',
          type: 'MessageVisibleKind',
          isAttr: true,
          defaultValue: 'initiating',
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'BPMNLabel',
      superClass: <String>['di:Label'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'labelStyle',
          type: 'BPMNLabelStyle',
          isAttr: true,
          isReference: true,
          redefines: 'di:DiagramElement#style',
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'BPMNLabelStyle',
      superClass: <String>['di:Style'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'font',
          type: 'dc:Font',
        ),
      ],
    ),
  ],
);

const ModdlePackageDescriptor biocPackageDescriptor = ModdlePackageDescriptor(
  name: 'bpmn.io colors for BPMN',
  prefix: 'bioc',
  uri: 'http://bpmn.io/schema/bpmn/biocolor/1.0',
  types: <ModdleTypeDescriptor>[
    ModdleTypeDescriptor(
      name: 'ColoredShape',
      extendsTypes: <String>['bpmndi:BPMNShape'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'stroke',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'fill',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ColoredEdge',
      extendsTypes: <String>['bpmndi:BPMNEdge'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'stroke',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'fill',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
  ],
);

const ModdlePackageDescriptor colorPackageDescriptor = ModdlePackageDescriptor(
  name: 'BPMN in Color',
  prefix: 'color',
  uri: 'http://www.omg.org/spec/BPMN/non-normative/color/1.0',
  types: <ModdleTypeDescriptor>[
    ModdleTypeDescriptor(
      name: 'ColoredLabel',
      extendsTypes: <String>['bpmndi:BPMNLabel'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'color',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ColoredShape',
      extendsTypes: <String>['bpmndi:BPMNShape'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'background-color',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'border-color',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ColoredEdge',
      extendsTypes: <String>['bpmndi:BPMNEdge'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'border-color',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
  ],
);

const ModdlePackageDescriptor camundaPackageDescriptor = ModdlePackageDescriptor(
  name: 'Camunda',
  prefix: 'camunda',
  uri: 'http://camunda.org/schema/1.0/bpmn',
  xml: ModdleXmlPackageOptions(
    tagAlias: 'lowerCase',
  ),
  types: <ModdleTypeDescriptor>[
    ModdleTypeDescriptor(
      name: 'Definitions',
      isAbstract: true,
      extendsTypes: <String>['bpmn:Definitions'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'diagramRelationId',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'InOutBinding',
      isAbstract: true,
      superClass: <String>['Element'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'source',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'sourceExpression',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'target',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'businessKey',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'local',
          type: 'Boolean',
          isAttr: true,
          defaultValue: false,
        ),
        ModdlePropertyDescriptor(
          name: 'variables',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'In',
      superClass: <String>['InOutBinding'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:CallActivity', 'bpmn:SignalEventDefinition']},
    ),
    ModdleTypeDescriptor(
      name: 'Out',
      superClass: <String>['InOutBinding'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:CallActivity']},
    ),
    ModdleTypeDescriptor(
      name: 'AsyncCapable',
      isAbstract: true,
      extendsTypes: <String>['bpmn:Activity', 'bpmn:Gateway', 'bpmn:Event'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'async',
          type: 'Boolean',
          isAttr: true,
          defaultValue: false,
        ),
        ModdlePropertyDescriptor(
          name: 'asyncBefore',
          type: 'Boolean',
          isAttr: true,
          defaultValue: false,
        ),
        ModdlePropertyDescriptor(
          name: 'asyncAfter',
          type: 'Boolean',
          isAttr: true,
          defaultValue: false,
        ),
        ModdlePropertyDescriptor(
          name: 'exclusive',
          type: 'Boolean',
          isAttr: true,
          defaultValue: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'JobPriorized',
      isAbstract: true,
      extendsTypes: <String>['bpmn:Process', 'camunda:AsyncCapable'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'jobPriority',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'SignalEventDefinitionExtension',
      isAbstract: true,
      extendsTypes: <String>['bpmn:SignalEventDefinition'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'async',
          type: 'Boolean',
          isAttr: true,
          defaultValue: false,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ErrorEventDefinitionExtension',
      isAbstract: true,
      extendsTypes: <String>['bpmn:ErrorEventDefinition'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'errorCodeVariable',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'errorMessageVariable',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ErrorEventDefinition',
      superClass: <String>['bpmn:ErrorEventDefinition', 'Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:ServiceTask']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'expression',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Error',
      isAbstract: true,
      extendsTypes: <String>['bpmn:Error'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'camunda:errorMessage',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'PotentialStarter',
      superClass: <String>['Element'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'resourceAssignmentExpression',
          type: 'bpmn:ResourceAssignmentExpression',
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'FormSupported',
      isAbstract: true,
      extendsTypes: <String>['bpmn:StartEvent', 'bpmn:UserTask'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'formHandlerClass',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'formKey',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'formRef',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'formRefBinding',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'formRefVersion',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'TemplateSupported',
      isAbstract: true,
      extendsTypes: <String>['bpmn:Collaboration', 'bpmn:Process', 'bpmn:FlowElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'modelerTemplate',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'modelerTemplateVersion',
          type: 'Integer',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Initiator',
      isAbstract: true,
      extendsTypes: <String>['bpmn:StartEvent'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'initiator',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ScriptTask',
      isAbstract: true,
      extendsTypes: <String>['bpmn:ScriptTask'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'resultVariable',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'resource',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Process',
      isAbstract: true,
      extendsTypes: <String>['bpmn:Process'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'candidateStarterGroups',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'candidateStarterUsers',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'versionTag',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'historyTimeToLive',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'isStartableInTasklist',
          type: 'Boolean',
          isAttr: true,
          defaultValue: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'EscalationEventDefinitionExtension',
      isAbstract: true,
      extendsTypes: <String>['bpmn:EscalationEventDefinition'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'escalationCodeVariable',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'FormalExpression',
      isAbstract: true,
      extendsTypes: <String>['bpmn:FormalExpression'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'resource',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Assignable',
      extendsTypes: <String>['bpmn:UserTask'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'assignee',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'candidateUsers',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'candidateGroups',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'dueDate',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'followUpDate',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'priority',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'CallActivity',
      extendsTypes: <String>['bpmn:CallActivity'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'calledElementBinding',
          type: 'String',
          isAttr: true,
          defaultValue: 'latest',
        ),
        ModdlePropertyDescriptor(
          name: 'calledElementVersion',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'calledElementVersionTag',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'calledElementTenantId',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'caseRef',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'caseBinding',
          type: 'String',
          isAttr: true,
          defaultValue: 'latest',
        ),
        ModdlePropertyDescriptor(
          name: 'caseVersion',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'caseTenantId',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'variableMappingClass',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'variableMappingDelegateExpression',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ServiceTaskLike',
      extendsTypes: <String>['bpmn:ServiceTask', 'bpmn:BusinessRuleTask', 'bpmn:SendTask', 'bpmn:MessageEventDefinition'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'expression',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'class',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'delegateExpression',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'resultVariable',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'DmnCapable',
      extendsTypes: <String>['bpmn:BusinessRuleTask'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'decisionRef',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'decisionRefBinding',
          type: 'String',
          isAttr: true,
          defaultValue: 'latest',
        ),
        ModdlePropertyDescriptor(
          name: 'decisionRefVersion',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'mapDecisionResult',
          type: 'String',
          isAttr: true,
          defaultValue: 'resultList',
        ),
        ModdlePropertyDescriptor(
          name: 'decisionRefTenantId',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ExternalCapable',
      extendsTypes: <String>['camunda:ServiceTaskLike'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'type',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'topic',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'TaskPriorized',
      extendsTypes: <String>['bpmn:Process', 'camunda:ExternalCapable'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'taskPriority',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Properties',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['*']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'values',
          type: 'Property',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Property',
      superClass: <String>['Element'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'id',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'value',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Connector',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['camunda:ServiceTaskLike']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'inputOutput',
          type: 'InputOutput',
        ),
        ModdlePropertyDescriptor(
          name: 'connectorId',
          type: 'String',
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'InputOutput',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:FlowNode', 'camunda:Connector']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'inputOutput',
          type: 'InputOutput',
        ),
        ModdlePropertyDescriptor(
          name: 'connectorId',
          type: 'String',
        ),
        ModdlePropertyDescriptor(
          name: 'inputParameters',
          type: 'InputParameter',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'outputParameters',
          type: 'OutputParameter',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'InputOutputParameter',
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'value',
          type: 'String',
          isBody: true,
        ),
        ModdlePropertyDescriptor(
          name: 'definition',
          type: 'InputOutputParameterDefinition',
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'InputOutputParameterDefinition',
      isAbstract: true,
    ),
    ModdleTypeDescriptor(
      name: 'List',
      superClass: <String>['InputOutputParameterDefinition'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'items',
          type: 'InputOutputParameterDefinition',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Map',
      superClass: <String>['InputOutputParameterDefinition'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'entries',
          type: 'Entry',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Entry',
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'key',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'value',
          type: 'String',
          isBody: true,
        ),
        ModdlePropertyDescriptor(
          name: 'definition',
          type: 'InputOutputParameterDefinition',
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Value',
      superClass: <String>['InputOutputParameterDefinition'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'id',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'value',
          type: 'String',
          isBody: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Script',
      superClass: <String>['InputOutputParameterDefinition'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'scriptFormat',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'resource',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'value',
          type: 'String',
          isBody: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Field',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['camunda:ServiceTaskLike', 'camunda:ExecutionListener', 'camunda:TaskListener']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'expression',
          type: 'String',
        ),
        ModdlePropertyDescriptor(
          name: 'stringValue',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'string',
          type: 'String',
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'InputParameter',
      superClass: <String>['InputOutputParameter'],
    ),
    ModdleTypeDescriptor(
      name: 'OutputParameter',
      superClass: <String>['InputOutputParameter'],
    ),
    ModdleTypeDescriptor(
      name: 'Collectable',
      isAbstract: true,
      superClass: <String>['camunda:AsyncCapable'],
      extendsTypes: <String>['bpmn:MultiInstanceLoopCharacteristics'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'collection',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'elementVariable',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'FailedJobRetryTimeCycle',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['camunda:AsyncCapable', 'bpmn:MultiInstanceLoopCharacteristics']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'body',
          type: 'String',
          isBody: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ExecutionListener',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:Task', 'bpmn:ServiceTask', 'bpmn:UserTask', 'bpmn:BusinessRuleTask', 'bpmn:ScriptTask', 'bpmn:ReceiveTask', 'bpmn:ManualTask', 'bpmn:ExclusiveGateway', 'bpmn:SequenceFlow', 'bpmn:ParallelGateway', 'bpmn:InclusiveGateway', 'bpmn:EventBasedGateway', 'bpmn:StartEvent', 'bpmn:IntermediateCatchEvent', 'bpmn:IntermediateThrowEvent', 'bpmn:EndEvent', 'bpmn:BoundaryEvent', 'bpmn:CallActivity', 'bpmn:SubProcess', 'bpmn:Process']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'expression',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'class',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'delegateExpression',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'event',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'script',
          type: 'Script',
        ),
        ModdlePropertyDescriptor(
          name: 'fields',
          type: 'Field',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'TaskListener',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:UserTask']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'expression',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'class',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'delegateExpression',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'event',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'script',
          type: 'Script',
        ),
        ModdlePropertyDescriptor(
          name: 'fields',
          type: 'Field',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'id',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'eventDefinitions',
          type: 'bpmn:TimerEventDefinition',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'FormProperty',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:StartEvent', 'bpmn:UserTask']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'id',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'type',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'required',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'readable',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'writable',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'variable',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'expression',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'datePattern',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'default',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'values',
          type: 'Value',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'FormData',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:StartEvent', 'bpmn:UserTask']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'fields',
          type: 'FormField',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'businessKey',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'FormField',
      superClass: <String>['Element'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'id',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'label',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'type',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'datePattern',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'defaultValue',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'properties',
          type: 'Properties',
        ),
        ModdlePropertyDescriptor(
          name: 'validation',
          type: 'Validation',
        ),
        ModdlePropertyDescriptor(
          name: 'values',
          type: 'Value',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Validation',
      superClass: <String>['Element'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'constraints',
          type: 'Constraint',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Constraint',
      superClass: <String>['Element'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'config',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ConditionalEventDefinitionExtension',
      isAbstract: true,
      extendsTypes: <String>['bpmn:ConditionalEventDefinition'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'variableName',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'variableEvents',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
  ],
);

const ModdlePackageDescriptor zeebePackageDescriptor = ModdlePackageDescriptor(
  name: 'zeebe',
  prefix: 'zeebe',
  uri: 'http://camunda.org/schema/zeebe/1.0',
  xml: ModdleXmlPackageOptions(
    tagAlias: 'lowerCase',
  ),
  types: <ModdleTypeDescriptor>[
    ModdleTypeDescriptor(
      name: 'ZeebeServiceTask',
      extendsTypes: <String>['bpmn:ServiceTask', 'bpmn:BusinessRuleTask', 'bpmn:ScriptTask', 'bpmn:SendTask', 'bpmn:EndEvent', 'bpmn:IntermediateThrowEvent', 'bpmn:AdHocSubProcess'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'retryCounter',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'IoMapping',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:CallActivity', 'bpmn:Event', 'bpmn:ReceiveTask', 'zeebe:ZeebeServiceTask', 'bpmn:SubProcess', 'bpmn:UserTask']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'ioMapping',
          type: 'IoMapping',
        ),
        ModdlePropertyDescriptor(
          name: 'inputParameters',
          type: 'Input',
          isMany: true,
        ),
        ModdlePropertyDescriptor(
          name: 'outputParameters',
          type: 'Output',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'InputOutputParameter',
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'source',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'target',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Subscription',
      superClass: <String>['Element'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'correlationKey',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Input',
      superClass: <String>['InputOutputParameter'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:CallActivity', 'zeebe:ZeebeServiceTask', 'bpmn:SubProcess', 'bpmn:UserTask']},
    ),
    ModdleTypeDescriptor(
      name: 'Output',
      superClass: <String>['InputOutputParameter'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:CallActivity', 'bpmn:Event', 'bpmn:ReceiveTask', 'zeebe:ZeebeServiceTask', 'bpmn:SubProcess', 'bpmn:UserTask']},
    ),
    ModdleTypeDescriptor(
      name: 'TaskHeaders',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:UserTask', 'zeebe:ExecutionListener', 'zeebe:ZeebeServiceTask']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'values',
          type: 'Header',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Header',
      superClass: <String>['Element'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'id',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'key',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'value',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'TaskDefinition',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['zeebe:ZeebeServiceTask']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'type',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'retries',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'LoopCharacteristics',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:MultiInstanceLoopCharacteristics']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'inputCollection',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'inputElement',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'outputCollection',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'outputElement',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'CalledElement',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:CallActivity']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'processId',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'processIdExpression',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'propagateAllChildVariables',
          type: 'Boolean',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'propagateAllParentVariables',
          type: 'Boolean',
          isAttr: true,
          defaultValue: true,
        ),
        ModdlePropertyDescriptor(
          name: 'businessId',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'UserTaskForm',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:Process']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'id',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'body',
          type: 'String',
          isBody: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'FormDefinition',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:UserTask', 'bpmn:StartEvent']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'formKey',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'formId',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'externalReference',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'LinkedResource',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:ServiceTask']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'resourceId',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'resourceType',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'linkName',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'LinkedResources',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:ServiceTask']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'values',
          type: 'LinkedResource',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'UserTask',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:UserTask']},
    ),
    ModdleTypeDescriptor(
      name: 'CalledDecision',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:BusinessRuleTask']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'decisionId',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'resultVariable',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'AssignmentDefinition',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:UserTask']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'assignee',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'candidateGroups',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'candidateUsers',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'PriorityDefinition',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:UserTask']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'priority',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'JobPriorityDefinition',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:Process', 'zeebe:ZeebeServiceTask']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'priority',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'TaskSchedule',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:UserTask']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'dueDate',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'followUpDate',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Properties',
      superClass: <String>['Element'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'properties',
          type: 'Property',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Property',
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'name',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'value',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'TemplateSupported',
      isAbstract: true,
      extendsTypes: <String>['bpmn:Collaboration', 'bpmn:Process', 'bpmn:FlowElement'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'modelerTemplate',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'modelerTemplateVersion',
          type: 'Integer',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'modelerTemplateIcon',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ConfigurationSupported',
      isAbstract: true,
      extendsTypes: <String>['zeebe:Input', 'zeebe:Property'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'modelerConfigurationTemplate',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'modelerConfigurationName',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'TemplatedRootElement',
      isAbstract: true,
      extendsTypes: <String>['bpmn:Error', 'bpmn:Escalation', 'bpmn:Message', 'bpmn:Signal'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'modelerTemplate',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Script',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:ScriptTask']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'expression',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'resultVariable',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ExecutionListeners',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:Event', 'bpmn:Activity', 'bpmn:Process', 'bpmn:ExclusiveGateway', 'bpmn:InclusiveGateway', 'bpmn:ParallelGateway', 'bpmn:EventBasedGateway']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'listeners',
          type: 'ExecutionListener',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ExecutionListener',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['zeebe:ExecutionListeners']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'eventType',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'retries',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'type',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'headers',
          type: 'TaskHeaders',
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'TaskListeners',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:UserTask']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'listeners',
          type: 'TaskListener',
          isMany: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'TaskListener',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['zeebe:TaskListeners']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'eventType',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'retries',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'type',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'VersionTag',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:Process']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'value',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Case',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:Process']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'title',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'Stage',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:SubProcess']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'alternative',
          type: 'Boolean',
          isAttr: true,
          defaultValue: false,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'BindingTypeSupported',
      isAbstract: true,
      extendsTypes: <String>['zeebe:CalledDecision', 'zeebe:CalledElement', 'zeebe:FormDefinition', 'zeebe:LinkedResource'],
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'bindingType',
          type: 'String',
          isAttr: true,
          defaultValue: 'latest',
        ),
        ModdlePropertyDescriptor(
          name: 'versionTag',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'AdHoc',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:AdHocSubProcess']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'activeElementsCollection',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'outputCollection',
          type: 'String',
          isAttr: true,
        ),
        ModdlePropertyDescriptor(
          name: 'outputElement',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'ConditionalFilter',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:ConditionalEventDefinition']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'variableEvents',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
    ModdleTypeDescriptor(
      name: 'AgentDefinition',
      superClass: <String>['Element'],
      meta: <String, Object?>{'allowedIn': <String>['bpmn:ServiceTask', 'bpmn:AdHocSubProcess']},
      properties: <ModdlePropertyDescriptor>[
        ModdlePropertyDescriptor(
          name: 'agentType',
          type: 'String',
          isAttr: true,
        ),
      ],
    ),
  ],
);

const List<ModdlePackageDescriptor> defaultBpmnPackages = <ModdlePackageDescriptor>[
  dcPackageDescriptor,
  diPackageDescriptor,
  bpmnPackageDescriptor,
  bpmndiPackageDescriptor,
  biocPackageDescriptor,
  colorPackageDescriptor,
];

const List<ModdlePackageDescriptor> allBuiltInBpmnPackages = <ModdlePackageDescriptor>[
  dcPackageDescriptor,
  diPackageDescriptor,
  bpmnPackageDescriptor,
  bpmndiPackageDescriptor,
  biocPackageDescriptor,
  colorPackageDescriptor,
  camundaPackageDescriptor,
  zeebePackageDescriptor,
];
