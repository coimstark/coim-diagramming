import 'package:coim_diagram_flutter/erd_editor.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'sample_sql_schemas.dart';

/// Standalone read-only ERD Viewer showcase (zero editing controls).
class ErdViewerStudioPage extends StatefulWidget {
  const ErdViewerStudioPage({super.key, required this.darkMode});

  final bool darkMode;

  @override
  State<ErdViewerStudioPage> createState() => _ErdViewerStudioPageState();
}

class _ErdViewerStudioPageState extends State<ErdViewerStudioPage> {
  SampleSqlSchema _sample = sampleSqlSchemas.first;
  late CoimErdViewerController _controller;

  @override
  void initState() {
    super.initState();
    _initController();
  }

  void _initController() {
    _controller = CoimErdViewerController(
      theme: widget.darkMode ? ErdThemeData.dark() : ErdThemeData.light(),
    )..importSql(_sample.sql, dialect: _sample.dialect, documentName: _sample.title);
  }

  @override
  void didUpdateWidget(covariant ErdViewerStudioPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.darkMode != widget.darkMode) {
      _controller.updateTheme(
        widget.darkMode ? ErdThemeData.dark() : ErdThemeData.light(),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _selectSample(SampleSqlSchema next) {
    setState(() {
      _sample = next;
      _controller.importSql(next.sql, dialect: next.dialect, documentName: next.title);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        _SampleStrip(
          active: _sample,
          onSelect: _selectSample,
          trailing: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => SegmentedButton<ErdModelingMode>(
              showSelectedIcon: false,
              segments: const <ButtonSegment<ErdModelingMode>>[
                ButtonSegment(value: ErdModelingMode.physical, label: Text('Physical')),
                ButtonSegment(value: ErdModelingMode.logical, label: Text('Logical')),
              ],
              selected: <ErdModelingMode>{_controller.modelingMode},
              onSelectionChanged: (s) => _controller.setModelingMode(s.first),
            ),
          ),
        ),
        Expanded(
          child: CoimErdViewer.controller(
            controller: _controller,
            onTableTap: (table) {
              _controller.highlightRelatedTables(table.id);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  duration: const Duration(seconds: 2),
                  content: Text(
                    '${table.qualifiedName} (${table.columns.length} cols)',
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Full native ERD Editor showcase using `CoimErdEditor`.
class ErdEditorStudioPage extends StatefulWidget {
  const ErdEditorStudioPage({super.key, required this.darkMode});

  final bool darkMode;

  @override
  State<ErdEditorStudioPage> createState() => _ErdEditorStudioPageState();
}

class _ErdEditorStudioPageState extends State<ErdEditorStudioPage> {
  SampleSqlSchema _sample = sampleSqlSchemas.first;
  late CoimErdController _controller;

  @override
  void initState() {
    super.initState();
    _controller = CoimErdController(
      theme: widget.darkMode ? ErdThemeData.dark() : ErdThemeData.light(),
    )..importSql(_sample.sql, dialect: _sample.dialect, documentName: _sample.title);
  }

  @override
  void didUpdateWidget(covariant ErdEditorStudioPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.darkMode != widget.darkMode) {
      _controller.updateTheme(
        widget.darkMode ? ErdThemeData.dark() : ErdThemeData.light(),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _selectSample(SampleSqlSchema next) {
    setState(() {
      _sample = next;
      _controller.importSql(next.sql, dialect: next.dialect, documentName: next.title);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        _SampleStrip(active: _sample, onSelect: _selectSample),
        Expanded(child: CoimErdEditor(controller: _controller)),
      ],
    );
  }
}

class _SampleStrip extends StatelessWidget {
  const _SampleStrip({
    required this.active,
    required this.onSelect,
    this.trailing,
  });

  final SampleSqlSchema active;
  final ValueChanged<SampleSqlSchema> onSelect;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLowest,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          children: <Widget>[
            for (final s in sampleSqlSchemas)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(s.title, style: const TextStyle(fontSize: 12)),
                  selected: s.id == active.id,
                  onSelected: (_) => onSelect(s),
                ),
              ),
            if (trailing != null) ...<Widget>[
              const SizedBox(width: 8),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}
