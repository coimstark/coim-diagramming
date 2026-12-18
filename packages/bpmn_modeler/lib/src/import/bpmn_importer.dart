import 'package:bpmn_moddle/bpmn_moddle.dart';
import 'package:diagram_core/diagram_core.dart';

import '../modeling/bpmn_element_factory.dart';
import '../util/di_util.dart';
import '../util/label_util.dart';
import '../util/model_util.dart';
import 'bpmn_tree_walker.dart';

/// Structured warning/error produced while importing a BPMN document into the
/// diagram canvas.
final class BpmnImportDiagnostic {
  const BpmnImportDiagnostic({
    required this.message,
    this.element,
    this.error,
  });

  final String message;
  final Object? element;
  final Object? error;

  @override
  String toString() => message;
}

/// Result of importing BPMN XML into a [HeadlessBpmnModeler] / diagram canvas.
final class BpmnImportResult {
  const BpmnImportResult({
    required this.definitions,
    required this.warnings,
    required this.roots,
  });

  final BpmnDefinitions definitions;
  final List<BpmnImportDiagnostic> warnings;
  final List<DiagramRoot> roots;
}

/// Imports parsed [BpmnDefinitions] into [DiagramCanvas] & [ElementRegistry],
/// handling roots, shapes, connections, boundary attachments, and external
/// labels (ports `bpmn-js/lib/import/BpmnImporter.js`).
class BpmnImporter implements BpmnWalkHandler {
  BpmnImporter({
    required this.eventBus,
    required this.canvas,
    required this.elementFactory,
    required this.elementRegistry,
    required this.moddle,
  });

  final EventBus eventBus;
  final DiagramCanvas canvas;
  final BpmnElementFactory elementFactory;
  final ElementRegistry elementRegistry;
  final BpmnModdle moddle;

  final List<BpmnImportDiagnostic> _warnings = <BpmnImportDiagnostic>[];
  final List<DiagramRoot> _importedRoots = <DiagramRoot>[];

  /// Imports [definitions] into the canvas, collecting IDs and creating
  /// primary and secondary (drilldown subprocess) diagram planes.
  BpmnImportResult importDefinitions(
    BpmnDefinitions definitions, {
    BpmndiBpmnDiagram? diagram,
    List<BpmnXmlDiagnostic> parseWarnings = const <BpmnXmlDiagnostic>[],
  }) {
    _warnings.clear();
    _importedRoots.clear();

    for (final w in parseWarnings) {
      _warnings.add(
        BpmnImportDiagnostic(message: w.message, element: w.element),
      );
    }

    canvas.clear();
    moddle.ids.clear();
    _collectIds(definitions);

    eventBus.fire('import.render.start', <String, Object?>{
      'definitions': definitions,
    });

    final diagramsToImport = diagram != null
        ? <BpmndiBpmnDiagram>[diagram]
        : definitions.diagrams;

    if (diagramsToImport.isEmpty) {
      _warnings.add(
        const BpmnImportDiagnostic(message: 'no diagram to display'),
      );
      return BpmnImportResult(
        definitions: definitions,
        warnings: List<BpmnImportDiagnostic>.unmodifiable(_warnings),
        roots: const <DiagramRoot>[],
      );
    }

    // Import primary diagram first, then any additional drilldown planes.
    for (var i = 0; i < diagramsToImport.length; i++) {
      final d = diagramsToImport[i];
      final walker = BpmnTreeWalker(this);
      try {
        walker.handleDefinitions(definitions, diagram: d);
      } catch (err) {
        _warnings.add(
          BpmnImportDiagnostic(
            message: err.toString(),
            element: d,
            error: err,
          ),
        );
      }
    }

    if (_importedRoots.isNotEmpty) {
      canvas.setRootElement(_importedRoots.first);
    }

    eventBus.fire('import.render.complete', <String, Object?>{
      'definitions': definitions,
      'warnings': _warnings,
    });
    eventBus.fire('import.done', <String, Object?>{
      'definitions': definitions,
      'warnings': _warnings,
    });

    return BpmnImportResult(
      definitions: definitions,
      warnings: List<BpmnImportDiagnostic>.unmodifiable(_warnings),
      roots: List<DiagramRoot>.unmodifiable(_importedRoots),
    );
  }

  void _collectIds(ModdleElement root) {
    final visited = <ModdleElement>{};
    void visit(ModdleElement el) {
      if (!visited.add(el)) return;
      final id = el.get('id');
      if (id is String && id.isNotEmpty) {
        moddle.ids.claim(id, el);
      }
      for (final prop in el.moddleDescriptor.properties) {
        if (prop.isVirtual || prop.isReference || !el.hasProperty(prop.name)) {
          continue;
        }
        final val = el.get(prop.name);
        if (val is ModdleElement) {
          visit(val);
        } else if (val is List<Object?>) {
          for (final item in val) {
            if (item is ModdleElement) visit(item);
          }
        }
      }
    }

    visit(root);
  }

  @override
  DiagramRoot root(
    ModdleElement semantic,
    ModdleElement di,
    BpmndiBpmnDiagram diagram,
  ) {
    final id = (semantic.instanceOf('bpmn:SubProcess') ||
            semantic.instanceOf('bpmn:SubChoreography'))
        ? '${semantic.get('id')}_plane'
        : (semantic.get('id') as String?);
    final rootEl = elementFactory.createRoot(
      id: id,
      type: semantic.moddleType,
      businessObject: semantic,
      di: di,
    );
    canvas.addRootElement(rootEl, activate: _importedRoots.isEmpty);
    _importedRoots.add(rootEl);
    return rootEl;
  }

  @override
  DiagramElement? element(
    ModdleElement semantic,
    ModdleElement di,
    DiagramElement? parentContext,
  ) {
    final parentContainer = parentContext is DiagramContainer
        ? parentContext as DiagramContainer
        : canvas.rootElement;
    final parentHidden = parentContext != null &&
        (parentContext.hidden ||
            (parentContext is DiagramShape && parentContext.collapsed));

    late final DiagramElement created;

    if (di.instanceOf('bpmndi:BPMNShape')) {
      final bounds = di.get('bounds') as ModdleElement?;
      final bx = (bounds?.get('x') as num?)?.toDouble() ?? 0.0;
      final by = (bounds?.get('y') as num?)?.toDouble() ?? 0.0;
      final bw = (bounds?.get('width') as num?)?.toDouble() ?? 0.0;
      final bh = (bounds?.get('height') as num?)?.toDouble() ?? 0.0;

      final collapsed = !isExpanded(semantic, di);
      final shape = elementFactory.createBpmnShape(
        id: semantic.get('id') as String?,
        businessObject: semantic,
        di: di,
        x: bx.roundToDouble(),
        y: by.roundToDouble(),
        width: bw.roundToDouble(),
        height: bh.roundToDouble(),
        collapsed: collapsed,
        isFrame: semantic.instanceOf('bpmn:Group'),
      )..hidden = parentHidden;

      if (semantic.instanceOf('bpmn:BoundaryEvent')) {
        _attachBoundary(semantic, shape);
      }

      var targetParent = parentContainer;
      int? parentIndex;
      if (semantic.instanceOf('bpmn:Lane')) {
        parentIndex = 0;
      }
      if (semantic.instanceOf('bpmn:DataStoreReference') &&
          parentContext != null) {
        final mid = DiagramPoint(
          bx + bw / 2,
          by + bh / 2,
        );
        if (!parentContext.bounds.containsPoint(mid)) {
          targetParent = canvas.findRoot(parentContext) ?? targetParent;
        }
      }

      canvas.addShape(shape, targetParent, parentIndex);
      created = shape;
    } else if (di.instanceOf('bpmndi:BPMNEdge')) {
      final source = _getSource(semantic);
      final target = _getTarget(semantic);
      final waypoints = _extractWaypoints(di, source, target);

      final conn = elementFactory.createBpmnConnection(
        id: semantic.get('id') as String?,
        businessObject: semantic,
        di: di,
        source: source,
        target: target,
        waypoints: waypoints,
      )..hidden = parentHidden;

      var targetParent = parentContainer;
      if (semantic.instanceOf('bpmn:DataAssociation') &&
          parentContext != null) {
        targetParent = canvas.findRoot(parentContext) ?? targetParent;
      }

      canvas.addConnection(conn, targetParent);
      created = conn;
    } else {
      throw StateError(
        'unknown di ${bpmnElementToString(di)} for '
        '${bpmnElementToString(semantic)}',
      );
    }

    if (isLabelExternal(semantic) && getLabel(created).isNotEmpty) {
      _addLabel(semantic, di, created);
    }

    eventBus.fire('bpmnElement.added', <String, Object?>{'element': created});
    return created;
  }

  void _attachBoundary(ModdleElement boundarySemantic, DiagramShape boundaryEl) {
    final hostSemantic = boundarySemantic.get('attachedToRef');
    if (hostSemantic is! ModdleElement) {
      throw StateError(
        'missing ${bpmnElementToString(boundarySemantic)}#attachedToRef',
      );
    }
    final hostId = hostSemantic.get('id') as String?;
    final host = hostId != null ? elementRegistry.get(hostId) : null;
    if (host is! DiagramShape) {
      throw StateError(
        'element ${bpmnElementToString(hostSemantic)} referenced by '
        '${bpmnElementToString(boundarySemantic)}#attachedToRef not yet drawn',
      );
    }
    boundaryEl.host = host;
  }

  DiagramElement _getSource(ModdleElement semantic) =>
      _getEndpoint(semantic, isSource: true);

  DiagramElement _getTarget(ModdleElement semantic) =>
      _getEndpoint(semantic, isSource: false);

  DiagramElement _getEndpoint(
    ModdleElement semantic, {
    required bool isSource,
  }) {
    late final String propName;
    Object? ref;

    if (semantic.instanceOf('bpmn:DataInputAssociation')) {
      if (isSource) {
        propName = 'sourceRef';
        final list = semantic.get('sourceRef') as List<Object?>? ?? const [];
        ref = list.firstOrNull;
      } else {
        propName = 'targetRef';
        ref = semantic.moddleParent ?? semantic.get('targetRef');
      }
    } else if (semantic.instanceOf('bpmn:DataOutputAssociation')) {
      if (isSource) {
        propName = 'sourceRef';
        final list = semantic.get('sourceRef') as List<Object?>? ?? const [];
        ref = semantic.moddleParent ?? list.firstOrNull;
      } else {
        propName = 'targetRef';
        ref = semantic.get('targetRef');
      }
    } else {
      propName = isSource ? 'sourceRef' : 'targetRef';
      ref = semantic.get(propName);
    }

    if (ref is! ModdleElement) {
      throw StateError(
        'missing ${bpmnElementToString(semantic)}#$propName',
      );
    }
    final refId = ref.get('id') as String?;
    final drawn = refId != null ? elementRegistry.get(refId) : null;
    if (drawn == null) {
      throw StateError(
        'element ${bpmnElementToString(ref)} referenced by '
        '${bpmnElementToString(semantic)}#$propName not yet drawn',
      );
    }
    return drawn;
  }

  List<DiagramPoint> _extractWaypoints(
    ModdleElement di,
    DiagramElement source,
    DiagramElement target,
  ) {
    final raw = di.get('waypoint') as List<Object?>? ?? const [];
    if (raw.length < 2) {
      return <DiagramPoint>[source.mid, target.mid];
    }
    return raw.whereType<ModdleElement>().map((pt) {
      final x = (pt.get('x') as num?)?.toDouble() ?? 0.0;
      final y = (pt.get('y') as num?)?.toDouble() ?? 0.0;
      return DiagramPoint(x, y);
    }).toList();
  }

  void _addLabel(
    ModdleElement semantic,
    ModdleElement di,
    DiagramElement element,
  ) {
    final bounds = getExternalLabelBounds(di, element);
    final labelText = getLabel(element);
    final label = elementFactory.createLabel(
      id: '${element.id}_label',
      x: bounds.x.roundToDouble(),
      y: bounds.y.roundToDouble(),
      width: bounds.width.roundToDouble(),
      height: bounds.height.roundToDouble(),
      labelTarget: element,
      businessObject: semantic,
      di: di,
    )..hidden = element.hidden || labelText.isEmpty;

    canvas.addShape(label, element.parent);
  }

  @override
  void error(String message, {Object? element, Object? error}) {
    _warnings.add(
      BpmnImportDiagnostic(
        message: message,
        element: element,
        error: error,
      ),
    );
  }
}
