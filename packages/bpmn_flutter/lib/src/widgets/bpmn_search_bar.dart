import 'package:bpmn_modeler/bpmn_modeler.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../controller/bpmn_modeler_controller.dart';
import '../l10n/bpmn_localizations.dart';
import '../rendering/bpmn_icon.dart';

/// Floating BPMN element search pad (`diagram-js/lib/features/search`).
class BpmnSearchOverlay extends StatefulWidget {
  const BpmnSearchOverlay({
    super.key,
    required this.controller,
    required this.onClose,
  });

  final BpmnModelerController controller;
  final VoidCallback onClose;

  @override
  State<BpmnSearchOverlay> createState() => _BpmnSearchOverlayState();
}

class _BpmnSearchOverlayState extends State<BpmnSearchOverlay> {
  final TextEditingController _textCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = BpmnLocalizations.of(context);
    final results = widget.controller.modeler.search.find(
      _query,
      labelExtractor: getLabel,
    );

    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(12),
      color: Theme.of(context).colorScheme.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340, maxHeight: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _textCtrl,
                      autofocus: true,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search, size: 18),
                        hintText: l10n.findElementHint,
                        isDense: true,
                        border: const OutlineInputBorder(),
                      ),
                      onChanged: (v) => setState(() => _query = v),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.closeSearch,
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: widget.onClose,
                  ),
                ],
              ),
            ),
            if (results.isNotEmpty)
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: results.length,
                  itemBuilder: (context, idx) {
                    final hit = results[idx];
                    final el = hit.element;
                    final label = getLabel(el);
                    return ListTile(
                      dense: true,
                      leading: BpmnSymbolIcon(
                        type: el.type,
                        eventDefinitionType: getEventDefinition(el)?.moddleType,
                        size: 20,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      title: Text(label.isNotEmpty ? label : el.id),
                      subtitle: Text('${el.type} • ${el.id}'),
                      onTap: () {
                        widget.controller.modeler.selection.select(el);
                        widget.controller.viewport.scrollToElement(el);
                        widget.onClose();
                      },
                    );
                  },
                ),
              )
            else if (_query.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(14),
                child: Text(l10n.noMatchingElements),
              ),
          ],
        ),
      ),
    );
  }
}
