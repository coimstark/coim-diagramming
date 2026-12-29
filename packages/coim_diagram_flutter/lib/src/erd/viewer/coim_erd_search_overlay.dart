// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'coim_erd_viewer_controller.dart';
import 'erd_localizations.dart';

/// Floating ERD schema search overlay finding tables, columns, and relationships.
class CoimErdSearchOverlay extends StatefulWidget {
  const CoimErdSearchOverlay({
    super.key,
    required this.target,
    required this.onClose,
  });

  final ErdSearchTarget target;
  final VoidCallback onClose;

  @override
  State<CoimErdSearchOverlay> createState() => _CoimErdSearchOverlayState();
}

class _CoimErdSearchOverlayState extends State<CoimErdSearchOverlay> {
  final TextEditingController _textCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ErdLocalizations.of(context);
    final q = _query.trim().toLowerCase();
    final hits = <_SearchHit>[];
    final doc = widget.target.document;
    if (q.isNotEmpty && doc != null) {
      for (final tbl in doc.tables) {
        if (tbl.name.toLowerCase().contains(q) ||
            tbl.logicalName.toLowerCase().contains(q)) {
          hits.add(
            _SearchHit(
              title: tbl.qualifiedName,
              subtitle: 'Table • ${tbl.columns.length} columns',
              tableId: tbl.id,
              isColumn: false,
            ),
          );
        }
        for (final col in tbl.columns) {
          if (col.name.toLowerCase().contains(q) ||
              col.logicalName.toLowerCase().contains(q)) {
            hits.add(
              _SearchHit(
                title: '${tbl.name}.${col.name}',
                subtitle: 'Column • ${col.dataType}',
                tableId: tbl.id,
                columnId: col.id,
                isColumn: true,
              ),
            );
          }
        }
      }
    }

    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(12),
      color: Theme.of(context).colorScheme.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320, maxHeight: 340),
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
                        hintText: l10n.findHint,
                        isDense: true,
                        border: const OutlineInputBorder(),
                      ),
                      onChanged: (v) => setState(() => _query = v),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.close,
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: widget.onClose,
                  ),
                ],
              ),
            ),
            if (hits.isNotEmpty)
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: hits.length,
                  itemBuilder: (context, idx) {
                    final hit = hits[idx];
                    return ListTile(
                      dense: true,
                      leading: Icon(
                        hit.isColumn ? Icons.view_column : Icons.table_chart,
                        size: 18,
                      ),
                      title: Text(hit.title),
                      subtitle: Text(hit.subtitle),
                      onTap: () {
                        final el = widget.target.viewport.canvas?.viewbox;
                        final targetEl = widget.target.search
                            .find(hit.tableId)
                            .firstOrNull
                            ?.element;
                        if (targetEl != null) {
                          widget.target.selection.select(targetEl);
                          widget.target.viewport.scrollToElement(targetEl);
                        } else if (el != null) {
                          widget.target.viewport.zoomToFit();
                        }
                        if (hit.isColumn && hit.columnId != null) {
                          widget.target.selectColumn(
                            hit.tableId,
                            hit.columnId!,
                          );
                        }
                        widget.onClose();
                      },
                    );
                  },
                ),
              )
            else if (q.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(14),
                child: Text(l10n.noMatches),
              ),
          ],
        ),
      ),
    );
  }
}

final class _SearchHit {
  const _SearchHit({
    required this.title,
    required this.subtitle,
    required this.tableId,
    required this.isColumn,
    this.columnId,
  });

  final String title;
  final String subtitle;
  final String tableId;
  final String? columnId;
  final bool isColumn;
}
