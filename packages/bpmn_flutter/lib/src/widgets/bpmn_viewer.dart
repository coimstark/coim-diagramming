import 'package:bpmn_modeler/bpmn_modeler.dart';
import 'package:diagram_core/diagram_core.dart';
import 'package:diagram_flutter/diagram_flutter.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../controller/bpmn_modeler_controller.dart';
import '../l10n/bpmn_localizations.dart';
import '../rendering/bpmn_theme.dart';
import 'bpmn_minimap.dart';
import 'bpmn_search_bar.dart';

/// Public read-only BPMN 2.0.2 viewer widget with pan/zoom, element tap,
/// search, minimap, status highlighting, and collapsed subprocess drilldown.
class BpmnViewer extends StatefulWidget {
  const BpmnViewer({
    super.key,
    required this.xml,
    this.controller,
    this.theme,
    this.showMinimap = true,
    this.showZoomControls = true,
    this.showSearch = true,
    this.onElementTap,
    this.onImportComplete,
    this.onError,
  });

  final String xml;
  final BpmnModelerController? controller;
  final BpmnThemeData? theme;
  final bool showMinimap;
  final bool showZoomControls;
  final bool showSearch;
  final void Function(DiagramElement element)? onElementTap;
  final void Function(BpmnImportResult result)? onImportComplete;
  final void Function(Object error)? onError;

  @override
  State<BpmnViewer> createState() => _BpmnViewerState();
}

class _BpmnViewerState extends State<BpmnViewer> {
  late BpmnModelerController _controller;
  bool _ownsController = false;
  bool _searchVisible = false;
  Object? _importError;

  @override
  void initState() {
    super.initState();
    _initController();
    _importXml(widget.xml);
  }

  void _initController() {
    _ownsController = widget.controller == null;
    _controller = widget.controller ??
        BpmnModelerController(
          theme: widget.theme,
          readOnly: true,
        );
  }

  void _importXml(String xml) {
    try {
      final result = _controller.importXmlSync(xml);
      _importError = null;
      widget.onImportComplete?.call(result);
    } catch (err) {
      _importError = err;
      widget.onError?.call(err);
    }
  }

  @override
  void didUpdateWidget(covariant BpmnViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (_ownsController) _controller.dispose();
      _initController();
      _importXml(widget.xml);
    } else {
      if (widget.theme != null && widget.theme != _controller.theme) {
        _controller.updateTheme(widget.theme!, notify: false);
      }
      if (oldWidget.xml != widget.xml) {
        _importXml(widget.xml);
      }
    }
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_importError != null) {
      return Center(
        child: Text(
          'Failed to import BPMN diagram: $_importError',
          textAlign: TextAlign.center,
        ),
      );
    }

    final effectiveTheme = widget.theme ?? _controller.theme;
    final l10n = BpmnLocalizations.of(context);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            DiagramCanvasWidget(
              diagram: _controller.modeler.diagram,
              viewportController: _controller.viewport,
              sceneController: _controller.scene,
              interactionController: _controller.interaction,
              rendererRegistry: _controller.rendererRegistry,
              overlayController: _controller.overlays,
              theme: effectiveTheme.diagramTheme,
              readOnly: true,
              labelResolver: getLabel,
              onElementTap: widget.onElementTap,
              onElementDoubleTap: (el) {
                if (el is DiagramShape && _controller.canDrillInto(el)) {
                  _controller.drillInto(el);
                }
              },
              onRequestSearch: widget.showSearch
                  ? () => setState(() => _searchVisible = !_searchVisible)
                  : null,
            ),
            if (_controller.breadcrumbs.length > 1)
              Positioned(
                left: 12,
                top: 12,
                child: _BreadcrumbBar(controller: _controller),
              ),
            if (widget.showSearch && _searchVisible)
              Positioned(
                top: 12,
                right: 12,
                child: BpmnSearchOverlay(
                  controller: _controller,
                  onClose: () => setState(() => _searchVisible = false),
                ),
              ),
            if (widget.showMinimap)
              Positioned(
                left: 12,
                bottom: 12,
                child: BpmnMinimap(
                  scene: _controller.scene,
                  viewport: _controller.viewport,
                  width: 156,
                  height: 104,
                ),
              ),
            if (widget.showZoomControls)
              Positioned(
                right: 12,
                bottom: 12,
                child: Material(
                  elevation: 3,
                  borderRadius: BorderRadius.circular(10),
                  color: Theme.of(context).colorScheme.surface,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (widget.showSearch)
                        IconButton(
                          tooltip: l10n.search,
                          icon: const Icon(Icons.search, size: 18),
                          onPressed: () =>
                              setState(() => _searchVisible = !_searchVisible),
                        ),
                      IconButton(
                        tooltip: l10n.zoomIn,
                        icon: const Icon(Icons.add, size: 18),
                        onPressed: () => _controller.viewport.zoomByFactor(1.2),
                      ),
                      IconButton(
                        tooltip: l10n.zoomOut,
                        icon: const Icon(Icons.remove, size: 18),
                        onPressed: () =>
                            _controller.viewport.zoomByFactor(1 / 1.2),
                      ),
                      IconButton(
                        tooltip: l10n.zoomToFit,
                        icon: const Icon(Icons.fit_screen, size: 18),
                        onPressed: _controller.viewport.zoomToFit,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _BreadcrumbBar extends StatelessWidget {
  const _BreadcrumbBar({required this.controller});

  final BpmnModelerController controller;

  @override
  Widget build(BuildContext context) {
    final crumbs = controller.breadcrumbs;
    return Material(
      elevation: 3,
      borderRadius: BorderRadius.circular(8),
      color: Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (var i = 0; i < crumbs.length; i++) ...<Widget>[
              if (i > 0) const Icon(Icons.chevron_right, size: 16),
              TextButton(
                onPressed: i == crumbs.length - 1
                    ? null
                    : () => controller.drillToRoot(crumbs[i]),
                child: Text(
                  getLabel(crumbs[i]).isNotEmpty
                      ? getLabel(crumbs[i])
                      : crumbs[i].id,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
