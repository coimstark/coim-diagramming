import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_uml_core/coim_uml_core.dart';

/// Diagram-type-specific UML 2.5 authoring rules & palette catalogs for all
/// 14 diagram types.
final class UmlRules {
  const UmlRules();

  bool canMove(DiagramElement element) => element.businessObject is UmlElement;
  bool canResize(DiagramElement element) => element.businessObject is UmlElement;

  /// Returns the canonical element kinds tailored to each UML diagram type.
  List<UmlElementKind> allowedElementKinds(UmlDiagramKind kind) => switch (kind) {
    UmlDiagramKind.classDiagram => const [
      UmlElementKind.umlClass,
      UmlElementKind.abstractClass,
      UmlElementKind.umlInterface,
      UmlElementKind.enumeration,
      UmlElementKind.dataType,
      UmlElementKind.umlPackage,
      UmlElementKind.note,
    ],
    UmlDiagramKind.objectDiagram => const [
      UmlElementKind.objectInstance,
      UmlElementKind.note,
    ],
    UmlDiagramKind.packageDiagram => const [
      UmlElementKind.umlPackage,
      UmlElementKind.umlClass,
      UmlElementKind.note,
    ],
    UmlDiagramKind.componentDiagram => const [
      UmlElementKind.component,
      UmlElementKind.umlInterface,
      UmlElementKind.port,
      UmlElementKind.artifact,
      UmlElementKind.note,
    ],
    UmlDiagramKind.compositeStructureDiagram => const [
      UmlElementKind.umlClass,
      UmlElementKind.part,
      UmlElementKind.port,
      UmlElementKind.collaboration,
      UmlElementKind.umlInterface,
      UmlElementKind.note,
    ],
    UmlDiagramKind.deploymentDiagram => const [
      UmlElementKind.node,
      UmlElementKind.device,
      UmlElementKind.executionEnvironment,
      UmlElementKind.artifact,
      UmlElementKind.component,
      UmlElementKind.note,
    ],
    UmlDiagramKind.profileDiagram => const [
      UmlElementKind.profile,
      UmlElementKind.stereotype,
      UmlElementKind.metaclass,
      UmlElementKind.enumeration,
      UmlElementKind.note,
    ],
    UmlDiagramKind.useCaseDiagram => const [
      UmlElementKind.actor,
      UmlElementKind.useCase,
      UmlElementKind.systemBoundary,
      UmlElementKind.note,
    ],
    UmlDiagramKind.activityDiagram => const [
      UmlElementKind.activityInitial,
      UmlElementKind.action,
      UmlElementKind.decisionNode,
      UmlElementKind.mergeNode,
      UmlElementKind.forkNode,
      UmlElementKind.joinNode,
      UmlElementKind.objectNode,
      UmlElementKind.swimlanePartition,
      UmlElementKind.activityFinal,
      UmlElementKind.flowFinal,
      UmlElementKind.note,
    ],
    UmlDiagramKind.stateMachineDiagram => const [
      UmlElementKind.stateInitial,
      UmlElementKind.state,
      UmlElementKind.compositeState,
      UmlElementKind.stateChoice,
      UmlElementKind.stateJunction,
      UmlElementKind.stateFinal,
      UmlElementKind.note,
    ],
    UmlDiagramKind.sequenceDiagram => const [
      UmlElementKind.lifeline,
      UmlElementKind.combinedFragment,
      UmlElementKind.interactionUse,
      UmlElementKind.note,
    ],
    UmlDiagramKind.communicationDiagram => const [
      UmlElementKind.lifeline,
      UmlElementKind.objectInstance,
      UmlElementKind.note,
    ],
    UmlDiagramKind.interactionOverviewDiagram => const [
      UmlElementKind.activityInitial,
      UmlElementKind.interactionUse,
      UmlElementKind.decisionNode,
      UmlElementKind.mergeNode,
      UmlElementKind.forkNode,
      UmlElementKind.joinNode,
      UmlElementKind.activityFinal,
      UmlElementKind.note,
    ],
    UmlDiagramKind.timingDiagram => const [
      UmlElementKind.timingTimeline,
      UmlElementKind.note,
    ],
  };

  /// Returns canonical relationship kinds for each UML diagram type.
  List<UmlRelationshipKind> allowedRelationshipKinds(UmlDiagramKind kind) => switch (kind) {
    UmlDiagramKind.classDiagram => const [
      UmlRelationshipKind.association,
      UmlRelationshipKind.directedAssociation,
      UmlRelationshipKind.aggregation,
      UmlRelationshipKind.composition,
      UmlRelationshipKind.generalization,
      UmlRelationshipKind.realization,
      UmlRelationshipKind.dependency,
    ],
    UmlDiagramKind.objectDiagram => const [UmlRelationshipKind.link, UmlRelationshipKind.noteLink],
    UmlDiagramKind.packageDiagram => const [
      UmlRelationshipKind.packageImport,
      UmlRelationshipKind.packageMerge,
      UmlRelationshipKind.dependency,
    ],
    UmlDiagramKind.componentDiagram => const [
      UmlRelationshipKind.realization,
      UmlRelationshipKind.dependency,
      UmlRelationshipKind.connector,
    ],
    UmlDiagramKind.compositeStructureDiagram => const [
      UmlRelationshipKind.connector,
      UmlRelationshipKind.dependency,
      UmlRelationshipKind.realization,
    ],
    UmlDiagramKind.deploymentDiagram => const [
      UmlRelationshipKind.communicationPath,
      UmlRelationshipKind.deployment,
      UmlRelationshipKind.dependency,
    ],
    UmlDiagramKind.profileDiagram => const [
      UmlRelationshipKind.profileExtension,
      UmlRelationshipKind.generalization,
      UmlRelationshipKind.dependency,
    ],
    UmlDiagramKind.useCaseDiagram => const [
      UmlRelationshipKind.association,
      UmlRelationshipKind.include,
      UmlRelationshipKind.extend,
      UmlRelationshipKind.generalization,
    ],
    UmlDiagramKind.activityDiagram || UmlDiagramKind.interactionOverviewDiagram => const [
      UmlRelationshipKind.controlFlow,
      UmlRelationshipKind.objectFlow,
    ],
    UmlDiagramKind.stateMachineDiagram => const [UmlRelationshipKind.transition],
    UmlDiagramKind.sequenceDiagram => const [
      UmlRelationshipKind.syncMessage,
      UmlRelationshipKind.asyncMessage,
      UmlRelationshipKind.replyMessage,
      UmlRelationshipKind.createMessage,
      UmlRelationshipKind.destroyMessage,
    ],
    UmlDiagramKind.communicationDiagram => const [UmlRelationshipKind.communicationLink],
    UmlDiagramKind.timingDiagram => const [UmlRelationshipKind.timingMessage],
  };

  bool canConnect(
    UmlDiagramKind diagKind,
    UmlRelationshipKind relKind,
    UmlElement source,
    UmlElement target,
  ) {
    if (relKind == UmlRelationshipKind.noteLink) {
      return source.kind == UmlElementKind.note || target.kind == UmlElementKind.note;
    }
    if (relKind == UmlRelationshipKind.generalization && source.id == target.id) {
      return false;
    }
    if (relKind == UmlRelationshipKind.profileExtension) {
      return source.kind == UmlElementKind.stereotype && target.kind == UmlElementKind.metaclass;
    }
    return allowedRelationshipKinds(diagKind).contains(relKind);
  }
}
