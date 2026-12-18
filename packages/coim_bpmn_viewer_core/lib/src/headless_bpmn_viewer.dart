import 'dart:convert';
import 'dart:typed_data';

import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import 'bpmn_viewer_element_factory.dart';
import 'export/bpmn_svg_exporter.dart';
import 'import/bpmn_importer.dart';
import 'util/drilldown_util.dart';

/// Supported vendor extension profiles for BPMN metamodel loading.
enum BpmnModdleProfile {
  /// Standard BPMN 2.0.2 + BPMNDI + DC + DI + BPMN-in-Color (`bioc` & `color`).
  standard,

  /// Adds Camunda 7 (`camunda:*`) metamodel descriptors.
  camunda7,

  /// Adds Camunda 8 / Zeebe (`zeebe:*`) metamodel descriptors.
  zeebe,
}

/// Lightweight pure-Dart read-only BPMN 2.0.2 viewer scene engine.
///
/// Allocates only [BpmnModdle], [BpmnViewerElementFactory], [DiagramScene],
/// and [BpmnImporter] — zero `CommandStack`, `Rules`, `Modeling`, `Linter`,
/// `Differ`, `AutoLayout`, `BpmnTokenSimulator`, FEEL, or Element Templates.
class HeadlessBpmnViewer {
  HeadlessBpmnViewer({
    this.profile = BpmnModdleProfile.standard,
    List<ModdlePackageDescriptor> additionalPackages =
        const <ModdlePackageDescriptor>[],
    List<DiagramModule> modules = const <DiagramModule>[],
    BpmnModdle? moddleInstance,
  }) {
    moddle =
        moddleInstance ??
        switch (profile) {
          BpmnModdleProfile.standard => BpmnModdle(
            additionalPackages: additionalPackages,
          ),
          BpmnModdleProfile.camunda7 => BpmnModdle.withCamunda(
            additionalPackages: additionalPackages,
          ),
          BpmnModdleProfile.zeebe => BpmnModdle.withZeebe(
            additionalPackages: additionalPackages,
          ),
        };
    elementFactory = BpmnViewerElementFactory();
    diagramScene = DiagramScene(
      elementFactory: elementFactory,
      modules: modules,
    );
    importer = BpmnImporter(
      eventBus: diagramScene.eventBus,
      canvas: diagramScene.canvas,
      elementFactory: elementFactory,
      elementRegistry: diagramScene.elementRegistry,
      moddle: moddle,
    );
    diagramScene.services
      ..register<HeadlessBpmnViewer>(this)
      ..register<BpmnModdle>(moddle)
      ..register<BpmnViewerElementFactory>(elementFactory);
  }

  final BpmnModdleProfile profile;
  late final BpmnModdle moddle;
  late final BpmnViewerElementFactory elementFactory;
  late final DiagramScene diagramScene;
  late final BpmnImporter importer;

  BpmnDefinitions? _definitions;

  BpmnDefinitions? get definitions => _definitions;
  List<BpmndiBpmnDiagram> get diagrams =>
      _definitions?.diagrams ?? const <BpmndiBpmnDiagram>[];
  DiagramRoot? get activePlane => canvas.rootElement;
  EventBus get eventBus => diagramScene.eventBus;
  DiagramCanvas get canvas => diagramScene.canvas;
  ElementRegistry get elementRegistry => diagramScene.elementRegistry;
  Selection get selection => diagramScene.selection;
  DiagramSearch get search => diagramScene.search;
  DiagramServices get services => diagramScene.services;
  bool get isDisposed => diagramScene.isDisposed;

  void _ensureNotDisposed() {
    if (isDisposed) {
      throw StateError('HeadlessBpmnViewer has been disposed');
    }
  }

  Future<BpmnImportResult> importXml(
    String xml, {
    String? diagramId,
    bool lax = true,
    XmlSecurityOptions security = const XmlSecurityOptions(),
  }) async =>
      importXmlSync(xml, diagramId: diagramId, lax: lax, security: security);

  BpmnImportResult importXmlSync(
    String xml, {
    String? diagramId,
    bool lax = true,
    XmlSecurityOptions security = const XmlSecurityOptions(),
  }) {
    _ensureNotDisposed();
    eventBus.fire('import.parse.start', <String, Object?>{'xml': xml});
    final parseResult = moddle.fromXmlSync(xml, lax: lax, security: security);
    final defs = parseResult.rootElement;
    if (defs is! BpmnDefinitions) {
      throw StateError(
        'Expected bpmn:Definitions root element, got ${defs.moddleType}',
      );
    }
    eventBus.fire('import.parse.complete', <String, Object?>{
      'definitions': defs,
      'warnings': parseResult.warnings,
    });
    BpmndiBpmnDiagram? targetDiagram;
    if (diagramId != null) {
      targetDiagram = defs.diagrams.cast<BpmndiBpmnDiagram?>().firstWhere(
        (d) => d?.id == diagramId,
        orElse: () => null,
      );
    }
    return importDefinitions(
      defs,
      diagram: targetDiagram,
      parseWarnings: parseResult.warnings,
    );
  }

  Future<BpmnImportResult> importBytes(
    Uint8List bytes, {
    String? diagramId,
    bool lax = true,
    XmlSecurityOptions security = const XmlSecurityOptions(),
  }) => importXml(
    utf8.decode(bytes),
    diagramId: diagramId,
    lax: lax,
    security: security,
  );

  BpmnImportResult importDefinitions(
    BpmnDefinitions defs, {
    BpmndiBpmnDiagram? diagram,
    List<BpmnXmlDiagnostic> parseWarnings = const <BpmnXmlDiagnostic>[],
  }) {
    _ensureNotDisposed();
    _definitions = defs;
    return importer.importDefinitions(
      defs,
      diagram: diagram,
      parseWarnings: parseWarnings,
    );
  }

  void openDiagram(BpmndiBpmnDiagram diagram) {
    _ensureNotDisposed();
    final planeDi = diagram.plane;
    if (planeDi != null) {
      for (final root in canvas.rootElements) {
        if (identical(root.di, planeDi)) {
          selection.clear();
          canvas.setRootElement(root);
          return;
        }
      }
    }
    final defs = _definitions;
    if (defs == null) {
      throw StateError('No definitions imported in HeadlessBpmnViewer');
    }
    importDefinitions(defs, diagram: diagram);
  }

  void openDiagramById(String diagramId) {
    _ensureNotDisposed();
    final match = diagrams.cast<BpmndiBpmnDiagram?>().firstWhere(
      (d) => d?.id == diagramId,
      orElse: () => null,
    );
    if (match == null) {
      throw ArgumentError.value(
        diagramId,
        'diagramId',
        'No diagram with ID "$diagramId" found',
      );
    }
    openDiagram(match);
  }

  bool switchToPlane(String planeOrShapeId) {
    _ensureNotDisposed();
    final planeId = toPlaneId(planeOrShapeId);
    for (final root in canvas.rootElements) {
      if (root.id == planeOrShapeId || root.id == planeId) {
        selection.clear();
        canvas.setRootElement(root);
        return true;
      }
    }
    return false;
  }

  bool drillUp() {
    _ensureNotDisposed();
    final current = canvas.rootElement;
    if (current == null || !current.id.endsWith(planeSuffix)) {
      return false;
    }
    final shapeId = getShapeIdFromPlane(current);
    final shape = elementRegistry.get(shapeId);
    final parentRoot = shape != null ? canvas.findRoot(shape) : null;
    if (parentRoot != null) {
      selection.clear();
      canvas.setRootElement(parentRoot);
      return true;
    }
    if (canvas.rootElements.isNotEmpty &&
        !identical(canvas.rootElements.first, current)) {
      selection.clear();
      canvas.setRootElement(canvas.rootElements.first);
      return true;
    }
    return false;
  }

  String saveSvg({
    BpmnSvgExportOptions options = const BpmnSvgExportOptions(),
  }) {
    _ensureNotDisposed();
    return const BpmnSvgExporter().exportCanvas(canvas, options: options);
  }

  void clear() {
    if (isDisposed) return;
    _definitions = null;
    moddle.ids.clear();
    selection.clear();
    diagramScene.clear();
  }

  void dispose() {
    if (isDisposed) return;
    _definitions = null;
    moddle.ids.clear();
    diagramScene.dispose();
  }
}
