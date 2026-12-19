import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';
import 'package:coim_uml_core/coim_uml_core.dart';

/// Server-side structural validator for UML 2.5 collaboration operations.
final class UmlCollabServerValidator implements CollabServerDomainValidator {
  const UmlCollabServerValidator();

  @override
  String get domain => 'uml';

  @override
  CollabValidationResult validateOperation({
    required CollabOperation operation,
    required CollabSnapshot? latestSnapshot,
    required List<CollabOperation> committedOps,
  }) {
    final errors = <String>[];
    final knownElementIds = <String>{};
    final deletedElementIds = <String>{};

    if (latestSnapshot != null && latestSnapshot.serializedDocument.trim().isNotEmpty) {
      try {
        final model = const UmlJsonCodec().decode(latestSnapshot.serializedDocument);
        for (final el in model.elements) {
          knownElementIds.add(el.id);
        }
      } catch (e) {
        errors.add('Corrupt latest UML snapshot: $e');
      }
    }

    for (final op in committedOps) {
      for (final m in op.mutations) {
        if (m is CreateElementMutation) {
          knownElementIds.add(m.elementId);
          deletedElementIds.remove(m.elementId);
        } else if (m is DeleteElementMutation) {
          knownElementIds.remove(m.elementId);
          deletedElementIds.add(m.elementId);
        } else if (m is DomainCustomMutation &&
            m.action == 'documentReplace' &&
            m.payload['json'] is String) {
          try {
            final model = const UmlJsonCodec().decode(m.payload['json']! as String);
            knownElementIds
              ..clear()
              ..addAll(model.elements.map((e) => e.id));
            deletedElementIds.clear();
          } catch (_) {}
        }
      }
    }

    final createdInOp = <String>{};
    final deletedInOp = <String>{};

    for (final m in operation.mutations) {
      if (m is CreateElementMutation) {
        if (m.elementId.trim().isEmpty) {
          errors.add('CreateElementMutation requires a non-empty elementId.');
        } else if (knownElementIds.contains(m.elementId) && !deletedInOp.contains(m.elementId)) {
          errors.add('UML element "${m.elementId}" already exists.');
        } else {
          createdInOp.add(m.elementId);
        }
      } else if (m is DeleteElementMutation) {
        if (m.elementId.trim().isEmpty) {
          errors.add('DeleteElementMutation requires a non-empty elementId.');
        } else {
          deletedInOp.add(m.elementId);
        }
      } else if (m is ResizeElementMutation) {
        if (m.bounds.width <= 0 || m.bounds.height <= 0) {
          errors.add('UML resize for "${m.elementId}" must have positive width and height.');
        }
      } else if (m is DomainCustomMutation && m.action == 'documentReplace') {
        final raw = m.payload['json'];
        if (raw is! String) {
          errors.add('UML documentReplace mutation requires a JSON string payload.');
        } else {
          try {
            const UmlJsonCodec().decode(raw);
          } catch (e) {
            errors.add('Invalid UML documentReplace JSON payload: $e');
          }
        }
      }
    }

    final hasAuthoritativeState = latestSnapshot != null || committedOps.isNotEmpty;
    for (final m in operation.mutations) {
      if (m is CreateConnectionMutation) {
        if (m.connectionType == 'uml:generalization' && m.sourceId == m.targetId) {
          errors.add('UML element "${m.sourceId}" cannot generalize itself.');
        }
        if (deletedElementIds.contains(m.sourceId) ||
            deletedElementIds.contains(m.targetId) ||
            deletedInOp.contains(m.sourceId) ||
            deletedInOp.contains(m.targetId)) {
          errors.add('UML relationship "${m.connectionId}" references a deleted element.');
        } else if (hasAuthoritativeState &&
            (!(knownElementIds.contains(m.sourceId) || createdInOp.contains(m.sourceId)) ||
                !(knownElementIds.contains(m.targetId) || createdInOp.contains(m.targetId)))) {
          errors.add('UML relationship "${m.connectionId}" references a missing element.');
        }
      }
    }

    return CollabValidationResult(structuralErrors: errors);
  }
}
