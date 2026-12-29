import 'dart:convert';

import 'package:coim_diagram_flutter/bpmn_editor.dart';
import 'package:file_picker/file_picker.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:share_plus/share_plus.dart';

import 'all_domains_studio_views.dart';
import 'collab_demo_views.dart';
import 'erd_studio_views.dart';
import 'sample_diagrams.dart';

/// All 19 modes showcased by Coim Studio covering Viewer + Editor for all 8 domains plus collaboration.
enum CoimStudioMode {
  bpmnViewer('BPMN Viewer', Icons.visibility_outlined),
  bpmnEditor('BPMN', Icons.account_tree_outlined),
  erdViewer('ERD Viewer', Icons.table_view_outlined),
  erdEditor('ERD', Icons.schema_outlined),
  dmnViewer('DMN Viewer', Icons.visibility_outlined),
  dmnEditor('DMN', Icons.grid_on_outlined),
  cmmnViewer('CMMN Viewer', Icons.visibility_outlined),
  cmmnEditor('CMMN', Icons.work_outline),
  umlViewer('UML Viewer', Icons.visibility_outlined),
  umlEditor('UML (14)', Icons.class_outlined),
  flowchartViewer('Flowchart Viewer', Icons.visibility_outlined),
  flowchartEditor('Flowchart', Icons.mediation_outlined),
  mindmapViewer('Mind Map Viewer', Icons.visibility_outlined),
  mindmapEditor('Mind Map', Icons.hub_outlined),
  workflowViewer('Workflow Viewer', Icons.visibility_outlined),
  workflowEditor('Workflow', Icons.bolt_outlined),
  collabBpmn('Collab BPMN', Icons.groups_outlined),
  collabErd('Collab ERD', Icons.sync_alt_outlined),
  liveMonitor('Monitor', Icons.monitor_heart_outlined);

  const CoimStudioMode(this.label, this.icon);
  final String label;
  final IconData icon;

  bool get isViewer => name.endsWith('Viewer');

  CoimStudioMode get primaryNavMode => switch (this) {
        CoimStudioMode.bpmnViewer => CoimStudioMode.bpmnEditor,
        CoimStudioMode.erdViewer => CoimStudioMode.erdEditor,
        CoimStudioMode.dmnViewer => CoimStudioMode.dmnEditor,
        CoimStudioMode.cmmnViewer => CoimStudioMode.cmmnEditor,
        CoimStudioMode.umlViewer => CoimStudioMode.umlEditor,
        CoimStudioMode.flowchartViewer => CoimStudioMode.flowchartEditor,
        CoimStudioMode.mindmapViewer => CoimStudioMode.mindmapEditor,
        CoimStudioMode.workflowViewer => CoimStudioMode.workflowEditor,
        _ => this,
      };
}

const List<CoimStudioMode> _primaryNavModes = <CoimStudioMode>[
  CoimStudioMode.bpmnEditor,
  CoimStudioMode.erdEditor,
  CoimStudioMode.dmnEditor,
  CoimStudioMode.cmmnEditor,
  CoimStudioMode.umlEditor,
  CoimStudioMode.flowchartEditor,
  CoimStudioMode.mindmapEditor,
  CoimStudioMode.workflowEditor,
  CoimStudioMode.collabBpmn,
  CoimStudioMode.collabErd,
  CoimStudioMode.liveMonitor,
];

void main() {
  runApp(const BpmnExampleApp());
}

class BpmnExampleApp extends StatefulWidget {
  const BpmnExampleApp({super.key});

  @override
  State<BpmnExampleApp> createState() => _BpmnExampleAppState();
}

class _BpmnExampleAppState extends State<BpmnExampleApp> {
  static const String _envMode = String.fromEnvironment('COIM_INITIAL_MODE');
  static const bool _envDark = bool.fromEnvironment('COIM_DARK_MODE');

  bool _darkMode = _envDark;
  Locale _locale = const Locale('en');
  CoimStudioMode _mode = CoimStudioMode.values.firstWhere(
    (m) => m.name == _envMode,
    orElse: () => CoimStudioMode.bpmnEditor,
  );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Coim Studio',
      debugShowCheckedModeBanner: false,
      locale: _locale,
      supportedLocales: BpmnLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        BpmnLocalizations.delegate,
        // ignore: deprecated_member_use
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        // ignore: deprecated_member_use
        GlobalCupertinoLocalizations.delegate,
      ],
      themeMode: _darkMode ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF2563EB),
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF3B82F6),
        brightness: Brightness.dark,
      ),
      home: _CoimStudioShell(
        mode: _mode,
        darkMode: _darkMode,
        locale: _locale,
        onSelectMode: (next) => setState(() => _mode = next),
        onToggleDarkMode: () => setState(() => _darkMode = !_darkMode),
        onChangeLocale: (next) => setState(() => _locale = next),
      ),
    );
  }
}

class _CoimStudioShell extends StatelessWidget {
  const _CoimStudioShell({
    required this.mode,
    required this.darkMode,
    required this.locale,
    required this.onSelectMode,
    required this.onToggleDarkMode,
    required this.onChangeLocale,
  });

  final CoimStudioMode mode;
  final bool darkMode;
  final Locale locale;
  final ValueChanged<CoimStudioMode> onSelectMode;
  final VoidCallback onToggleDarkMode;
  final ValueChanged<Locale> onChangeLocale;

  Widget _buildDomainScaffold({
    required BuildContext context,
    required String title,
    required Widget body,
    required bool isNarrow,
    CoimStudioMode? viewerMode,
    CoimStudioMode? editorMode,
  }) {
    final canSwitch = viewerMode != null && editorMode != null;
    final inViewer = viewerMode != null && mode == viewerMode;
    return Scaffold(
      appBar: AppBar(
        leading: isNarrow
            ? PopupMenuButton<CoimStudioMode>(
                tooltip: 'Switch Coim domain',
                icon: const Icon(Icons.apps_outlined),
                initialValue: mode.primaryNavMode,
                onSelected: onSelectMode,
                itemBuilder: (_) => <PopupMenuEntry<CoimStudioMode>>[
                  for (final m in _primaryNavModes)
                    PopupMenuItem<CoimStudioMode>(
                      value: m,
                      child: Row(
                        children: <Widget>[
                          Icon(m.icon, size: 18),
                          const SizedBox(width: 10),
                          Text(m.label),
                        ],
                      ),
                    ),
                ],
              )
            : null,
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: <Widget>[
          if (canSwitch)
            IconButton(
              tooltip: inViewer ? 'Switch to Editor' : 'Switch to Viewer',
              icon: Icon(
                inViewer ? Icons.edit_outlined : Icons.visibility_outlined,
              ),
              onPressed: () => onSelectMode(inViewer ? editorMode : viewerMode),
            ),
          IconButton(
            tooltip: darkMode ? 'Light theme' : 'Dark theme',
            icon: Icon(darkMode ? Icons.light_mode : Icons.dark_mode),
            onPressed: onToggleDarkMode,
          ),
        ],
      ),
      body: body,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 900;
        final content = switch (mode) {
          CoimStudioMode.bpmnEditor => BpmnStudioHome(
              darkMode: darkMode,
              locale: locale,
              onToggleDarkMode: onToggleDarkMode,
              onChangeLocale: onChangeLocale,
              onSwitchMode: isNarrow ? onSelectMode : null,
            ),
          CoimStudioMode.bpmnViewer => _buildDomainScaffold(
              context: context,
              title: 'BPMN Viewer',
              isNarrow: isNarrow,
              viewerMode: CoimStudioMode.bpmnViewer,
              editorMode: CoimStudioMode.bpmnEditor,
              body: CoimBpmnViewer.xml(
                sampleBpmnDocuments.first.xml,
                theme: darkMode ? BpmnThemeData.dark() : BpmnThemeData.light(),
              ),
            ),
          CoimStudioMode.erdViewer => _buildDomainScaffold(
              context: context,
              title: 'ERD Viewer',
              isNarrow: isNarrow,
              viewerMode: CoimStudioMode.erdViewer,
              editorMode: CoimStudioMode.erdEditor,
              body: ErdViewerStudioPage(darkMode: darkMode),
            ),
          CoimStudioMode.erdEditor => _buildDomainScaffold(
              context: context,
              title: 'ERD Editor',
              isNarrow: isNarrow,
              viewerMode: CoimStudioMode.erdViewer,
              editorMode: CoimStudioMode.erdEditor,
              body: ErdEditorStudioPage(darkMode: darkMode),
            ),
          CoimStudioMode.dmnViewer => _buildDomainScaffold(
              context: context,
              title: 'DMN Viewer',
              isNarrow: isNarrow,
              viewerMode: CoimStudioMode.dmnViewer,
              editorMode: CoimStudioMode.dmnEditor,
              body: DmnStudioPage(darkMode: darkMode, viewerMode: true),
            ),
          CoimStudioMode.dmnEditor => _buildDomainScaffold(
              context: context,
              title: 'DMN 1.3 Studio',
              isNarrow: isNarrow,
              viewerMode: CoimStudioMode.dmnViewer,
              editorMode: CoimStudioMode.dmnEditor,
              body: DmnStudioPage(darkMode: darkMode),
            ),
          CoimStudioMode.cmmnViewer => _buildDomainScaffold(
              context: context,
              title: 'CMMN Viewer',
              isNarrow: isNarrow,
              viewerMode: CoimStudioMode.cmmnViewer,
              editorMode: CoimStudioMode.cmmnEditor,
              body: CmmnStudioPage(darkMode: darkMode, viewerMode: true),
            ),
          CoimStudioMode.cmmnEditor => _buildDomainScaffold(
              context: context,
              title: 'CMMN 1.1 Studio',
              isNarrow: isNarrow,
              viewerMode: CoimStudioMode.cmmnViewer,
              editorMode: CoimStudioMode.cmmnEditor,
              body: CmmnStudioPage(darkMode: darkMode),
            ),
          CoimStudioMode.umlViewer => _buildDomainScaffold(
              context: context,
              title: 'UML Viewer',
              isNarrow: isNarrow,
              viewerMode: CoimStudioMode.umlViewer,
              editorMode: CoimStudioMode.umlEditor,
              body: UmlStudioPage(darkMode: darkMode, viewerMode: true),
            ),
          CoimStudioMode.umlEditor => _buildDomainScaffold(
              context: context,
              title: 'UML 2.5 Studio (14)',
              isNarrow: isNarrow,
              viewerMode: CoimStudioMode.umlViewer,
              editorMode: CoimStudioMode.umlEditor,
              body: UmlStudioPage(darkMode: darkMode),
            ),
          CoimStudioMode.flowchartViewer => _buildDomainScaffold(
              context: context,
              title: 'Flowchart Viewer',
              isNarrow: isNarrow,
              viewerMode: CoimStudioMode.flowchartViewer,
              editorMode: CoimStudioMode.flowchartEditor,
              body: FlowchartStudioPage(darkMode: darkMode, viewerMode: true),
            ),
          CoimStudioMode.flowchartEditor => _buildDomainScaffold(
              context: context,
              title: 'Flowchart Studio',
              isNarrow: isNarrow,
              viewerMode: CoimStudioMode.flowchartViewer,
              editorMode: CoimStudioMode.flowchartEditor,
              body: FlowchartStudioPage(darkMode: darkMode),
            ),
          CoimStudioMode.mindmapViewer => _buildDomainScaffold(
              context: context,
              title: 'Mind Map Viewer',
              isNarrow: isNarrow,
              viewerMode: CoimStudioMode.mindmapViewer,
              editorMode: CoimStudioMode.mindmapEditor,
              body: MindMapStudioPage(darkMode: darkMode, viewerMode: true),
            ),
          CoimStudioMode.mindmapEditor => _buildDomainScaffold(
              context: context,
              title: 'Mind Map Studio',
              isNarrow: isNarrow,
              viewerMode: CoimStudioMode.mindmapViewer,
              editorMode: CoimStudioMode.mindmapEditor,
              body: MindMapStudioPage(darkMode: darkMode),
            ),
          CoimStudioMode.workflowViewer => _buildDomainScaffold(
              context: context,
              title: 'Workflow Viewer',
              isNarrow: isNarrow,
              viewerMode: CoimStudioMode.workflowViewer,
              editorMode: CoimStudioMode.workflowEditor,
              body: WorkflowStudioPage(darkMode: darkMode, viewerMode: true),
            ),
          CoimStudioMode.workflowEditor => _buildDomainScaffold(
              context: context,
              title: 'Workflow Studio',
              isNarrow: isNarrow,
              viewerMode: CoimStudioMode.workflowViewer,
              editorMode: CoimStudioMode.workflowEditor,
              body: WorkflowStudioPage(darkMode: darkMode),
            ),
          CoimStudioMode.collabBpmn => _buildDomainScaffold(
              context: context,
              title: 'Collaborative BPMN',
              isNarrow: isNarrow,
              body: CollabBpmnStudioPage(darkMode: darkMode),
            ),
          CoimStudioMode.collabErd => _buildDomainScaffold(
              context: context,
              title: 'Collaborative ERD',
              isNarrow: isNarrow,
              body: CollabErdStudioPage(darkMode: darkMode),
            ),
          CoimStudioMode.liveMonitor => _buildDomainScaffold(
              context: context,
              title: 'Live Read-Only Monitor',
              isNarrow: isNarrow,
              body: CollabBpmnStudioPage(darkMode: darkMode, monitorOnly: true),
            ),
        };

        if (!isNarrow) {
          final selectedIdx = _primaryNavModes.indexOf(mode.primaryNavMode);
          return Row(
            children: <Widget>[
              Material(
                elevation: 2,
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                child: SingleChildScrollView(
                  child: IntrinsicHeight(
                    child: NavigationRail(
                      selectedIndex: selectedIdx < 0 ? 0 : selectedIdx,
                      labelType: NavigationRailLabelType.all,
                      minWidth: 74,
                      onDestinationSelected: (i) =>
                          onSelectMode(_primaryNavModes[i]),
                      destinations: <NavigationRailDestination>[
                        for (final m in _primaryNavModes)
                          NavigationRailDestination(
                            icon: Icon(m.icon),
                            label: Text(
                              m.label,
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const VerticalDivider(width: 1),
              Expanded(child: content),
            ],
          );
        }

        // Phone & narrow tablet: zero double bottom bar — domain switching lives in AppBar menu/drawer.
        return content;
      },
    );
  }
}

final class _ExampleTaskNamingRule extends BpmnLintRule {
  const _ExampleTaskNamingRule();

  @override
  String get id => 'example/descriptive-task-name';

  @override
  BpmnLintCategory get category => BpmnLintCategory.organizational;

  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.warning;

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext context,
  ) {
    if (node.instanceOf('bpmn:Task')) {
      final name = (node.get('name') as String? ?? '').trim();
      if (name.length < 3) {
        reporter.report(
          node.get('id') as String?,
          'Task name should be at least 3 characters.',
          property: 'name',
        );
      }
    }
  }
}

class BpmnStudioHome extends StatefulWidget {
  const BpmnStudioHome({
    super.key,
    required this.darkMode,
    required this.locale,
    required this.onToggleDarkMode,
    required this.onChangeLocale,
    this.onSwitchMode,
  });

  final bool darkMode;
  final Locale locale;
  final VoidCallback onToggleDarkMode;
  final ValueChanged<Locale> onChangeLocale;
  final ValueChanged<CoimStudioMode>? onSwitchMode;

  @override
  State<BpmnStudioHome> createState() => _BpmnStudioHomeState();
}

class _BpmnStudioHomeState extends State<BpmnStudioHome> {
  SampleBpmnDocument _activeDoc = sampleBpmnDocuments.first;
  late CoimBpmnController _controller;
  late String _baselineXml;

  bool _viewerMode = false;
  bool _statusOverlayActive = false;
  bool _diffActive = false;
  String _loadedTitle = sampleBpmnDocuments.first.title;
  String _loadedXml = sampleBpmnDocuments.first.xml;

  @override
  void initState() {
    super.initState();
    _initController(_activeDoc);
  }

  @override
  void didUpdateWidget(covariant BpmnStudioHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.darkMode != widget.darkMode) {
      _controller.updateTheme(
        widget.darkMode ? BpmnThemeData.dark() : BpmnThemeData.light(),
      );
    }
  }

  void _configureController(CoimBpmnController ctrl) {
    ctrl.registerLintRule(const _ExampleTaskNamingRule());
    ctrl.registerElementTemplatesJson(builtInElementTemplatesJson);
    ctrl.feelContextVariables = const <FeelVariableInfo>[
      FeelVariableInfo(
        name: 'orderTotal',
        type: 'number',
        detail: 'Total order amount in USD',
      ),
      FeelVariableInfo(
        name: 'region',
        type: 'string',
        detail: 'Sales region (APAC, EMEA, NA)',
      ),
      FeelVariableInfo(
        name: 'customerTier',
        type: 'string',
        detail: 'Customer loyalty tier',
      ),
      FeelVariableInfo(
        name: 'approved',
        type: 'boolean',
        detail: 'Manual or policy approval flag',
      ),
    ];
  }

  void _initController(SampleBpmnDocument sample) {
    final theme = widget.darkMode ? BpmnThemeData.dark() : BpmnThemeData.light();
    final ctrl = CoimBpmnController(
      profile: sample.profile,
      theme: theme,
      readOnly: _viewerMode,
    );
    _configureController(ctrl);

    var xml = sample.xml;
    if (sample.requiresAutoLayout) {
      xml = const BpmnAutoLayout().layoutXml(xml).xml;
    }
    ctrl.importXmlSync(xml);

    _controller = ctrl;
    _loadedTitle = sample.title;
    _loadedXml = xml;
    _baselineXml = xml;
    _statusOverlayActive = false;
    _diffActive = false;
  }

  void _loadSample(SampleBpmnDocument sample) {
    _controller.dispose();
    setState(() {
      _activeDoc = sample;
      _initController(sample);
    });
  }

  void _createNewDiagram([String kind = 'process']) {
    _controller.dispose();
    final theme = widget.darkMode ? BpmnThemeData.dark() : BpmnThemeData.light();
    final ctrl = CoimBpmnController(
      profile: BpmnModdleProfile.standard,
      theme: theme,
      readOnly: _viewerMode,
    );
    _configureController(ctrl);
    final String title;
    switch (kind) {
      case 'choreography':
        ctrl.createChoreographyDiagram();
        title = 'Untitled Choreography';
      case 'conversation':
        ctrl.createConversationDiagram();
        title = 'Untitled Conversation';
      default:
        ctrl.createDiagram();
        title = 'Untitled Process';
    }
    final xml = ctrl.saveXmlSync().xml;
    setState(() {
      _controller = ctrl;
      _loadedTitle = title;
      _loadedXml = xml;
      _baselineXml = xml;
      _statusOverlayActive = false;
      _diffActive = false;
    });
  }

  Future<void> _openLocalFile() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const <String>['bpmn', 'xml'],
      );
      if (files.isEmpty) return;
      final bytes = await files.first.readAsBytes();
      final content = utf8.decode(bytes);
      _controller.importXmlSync(content);
      if (!mounted) return;
      setState(() {
        _loadedTitle = files.first.name;
        _loadedXml = content;
        _baselineXml = content;
        _statusOverlayActive = false;
        _diffActive = false;
      });
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to import BPMN file: $err')),
      );
    }
  }

  Future<void> _openPasteXmlDialog() async {
    final imported = await showDialog<String>(
      context: context,
      builder: (_) => _PasteXmlDialog(
        onTryImport: (xml) => _controller.importXmlSync(xml),
      ),
    );
    if (imported == null || !mounted) return;
    setState(() {
      _loadedTitle = 'Pasted BPMN Diagram';
      _loadedXml = imported;
      _baselineXml = imported;
      _statusOverlayActive = false;
      _diffActive = false;
    });
  }

  void _toggleStatusOverlay() {
    setState(() {
      _statusOverlayActive = !_statusOverlayActive;
      if (_statusOverlayActive) {
        final flowNodes = _controller.modeler.elementRegistry
            .getAll()
            .where((e) => !e.isRoot && e.isLabel == false)
            .where((e) => isBpmn(e, 'bpmn:FlowNode'))
            .toList();
        const statuses = <BpmnElementStatus>[
          BpmnElementStatus.completed,
          BpmnElementStatus.active,
          BpmnElementStatus.warning,
          BpmnElementStatus.pending,
        ];
        for (var i = 0; i < flowNodes.length; i++) {
          _controller.markElement(
            flowNodes[i].id,
            status: statuses[i % statuses.length],
          );
        }
      } else {
        _controller.clearAllStatuses();
      }
    });
  }

  void _toggleDiffOverlay() {
    setState(() {
      _diffActive = !_diffActive;
      if (_diffActive) {
        final diff = _controller.showDiff(_baselineXml);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Diff vs baseline: '
                '+${diff.added.length} added • '
                '~${diff.changed.length} changed • '
                '-${diff.removed.length} removed • '
                '↕${diff.layoutChanged.length} layout',
              ),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      } else {
        _controller.clearDiff();
      }
    });
  }

  Future<void> _shareExported(
    String kind, {
    String? textPayload,
    Uint8List? pngBytes,
  }) async {
    try {
      final baseName = _loadedTitle
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
          .replaceAll(RegExp(r'^_+|_+$'), '');
      final safeName = baseName.isEmpty ? 'diagram' : baseName;
      final XFile file;
      if (pngBytes != null) {
        file = XFile.fromData(
          pngBytes,
          mimeType: 'image/png',
          name: '$safeName.png',
        );
      } else if (kind == 'SVG') {
        file = XFile.fromData(
          Uint8List.fromList(utf8.encode(textPayload ?? '')),
          mimeType: 'image/svg+xml',
          name: '$safeName.svg',
        );
      } else {
        file = XFile.fromData(
          Uint8List.fromList(utf8.encode(textPayload ?? '')),
          mimeType: 'application/xml',
          name: '$safeName.bpmn',
        );
      }
      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[file],
          subject: '$_loadedTitle ($kind)',
        ),
      );
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Share unavailable: $err')),
      );
    }
  }

  Future<void> _showExportDialog(String kind) async {
    String? textPayload;
    Uint8List? pngBytes;
    if (kind == 'XML') {
      textPayload = _controller.saveXmlSync(format: true).xml;
    } else if (kind == 'SVG') {
      textPayload = _controller.exportSvg();
    } else if (kind == 'PNG') {
      pngBytes = await _controller.exportPng();
    }
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text('Exported $kind Preview'),
        content: SizedBox(
          width: 560,
          height: 360,
          child: pngBytes != null
              ? SingleChildScrollView(
                  child: Column(
                    children: <Widget>[
                      Image.memory(pngBytes),
                      const SizedBox(height: 8),
                      Text('${pngBytes.length} PNG bytes rendered natively'),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  child: SelectableText(
                    textPayload ?? '',
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                  ),
                ),
        ),
        actions: <Widget>[
          if (textPayload != null)
            TextButton.icon(
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('Copy'),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: textPayload!));
                if (!dialogCtx.mounted) return;
                ScaffoldMessenger.of(dialogCtx).showSnackBar(
                  SnackBar(content: Text('$kind copied to clipboard')),
                );
              },
            ),
          TextButton.icon(
            icon: const Icon(Icons.ios_share, size: 16),
            label: const Text('Share'),
            onPressed: () => _shareExported(
              kind,
              textPayload: textPayload,
              pngBytes: pngBytes,
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCompactBar = MediaQuery.sizeOf(context).width < 540;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _loadedTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: <Widget>[
          IconButton(
            tooltip: _viewerMode ? 'Switch to Modeler' : 'Switch to Viewer',
            visualDensity: VisualDensity.compact,
            icon: Icon(
              _viewerMode ? Icons.edit_outlined : Icons.visibility_outlined,
            ),
            onPressed: () {
              setState(() {
                _viewerMode = !_viewerMode;
                _controller.readOnly = _viewerMode;
                _loadedXml = _controller.saveXmlSync().xml;
              });
            },
          ),
          if (!isCompactBar) ...<Widget>[
            IconButton(
              tooltip: 'Process Status Visualization',
              visualDensity: VisualDensity.compact,
              icon: Icon(
                Icons.monitor_heart_outlined,
                color: _statusOverlayActive
                    ? Theme.of(context).colorScheme.primary
                    : null,
              ),
              onPressed: _toggleStatusOverlay,
            ),
            IconButton(
              tooltip: 'Highlight Changes vs Opened Baseline',
              visualDensity: VisualDensity.compact,
              icon: Icon(
                Icons.difference_outlined,
                color:
                    _diffActive ? Theme.of(context).colorScheme.primary : null,
              ),
              onPressed: _toggleDiffOverlay,
            ),
          ],
          IconButton(
            tooltip: widget.darkMode ? 'Light theme' : 'Dark theme',
            visualDensity: VisualDensity.compact,
            icon: Icon(
              widget.darkMode
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
            onPressed: widget.onToggleDarkMode,
          ),
          PopupMenuButton<String>(
            tooltip: 'Export Diagram',
            icon: const Icon(Icons.download_outlined),
            onSelected: (value) {
              switch (value) {
                case 'STATUS':
                  _toggleStatusOverlay();
                case 'DIFF':
                  _toggleDiffOverlay();
                default:
                  _showExportDialog(value);
              }
            },
            itemBuilder: (_) => <PopupMenuEntry<String>>[
              if (isCompactBar) ...<PopupMenuEntry<String>>[
                PopupMenuItem<String>(
                  value: 'STATUS',
                  child: Text(
                    _statusOverlayActive
                        ? 'Clear Process Status'
                        : 'Process Status Visualization',
                  ),
                ),
                PopupMenuItem<String>(
                  value: 'DIFF',
                  child: Text(
                    _diffActive
                        ? 'Hide Baseline Diff'
                        : 'Highlight Changes vs Baseline',
                  ),
                ),
                const PopupMenuDivider(),
              ],
              const PopupMenuItem<String>(
                value: 'XML',
                child: Text('Preview BPMN XML'),
              ),
              const PopupMenuItem<String>(
                value: 'SVG',
                child: Text('Preview SVG 1.1'),
              ),
              const PopupMenuItem<String>(
                value: 'PNG',
                child: Text('Preview Raster PNG'),
              ),
            ],
          ),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Text(
                  'BPMN Documents',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    PopupMenuButton<String>(
                      tooltip: 'New BPMN Diagram',
                      onSelected: (kind) {
                        Navigator.of(context).pop();
                        _createNewDiagram(kind);
                      },
                      itemBuilder: (_) => const <PopupMenuEntry<String>>[
                        PopupMenuItem<String>(
                          value: 'process',
                          child: Text('New Process'),
                        ),
                        PopupMenuItem<String>(
                          value: 'choreography',
                          child: Text('New Choreography'),
                        ),
                        PopupMenuItem<String>(
                          value: 'conversation',
                          child: Text('New Conversation'),
                        ),
                      ],
                      child: IgnorePointer(
                        child: FilledButton.tonalIcon(
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('New'),
                          onPressed: () {},
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.folder_open, size: 18),
                      label: const Text('Open'),
                      onPressed: () {
                        Navigator.of(context).pop();
                        _openLocalFile();
                      },
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.paste, size: 18),
                      label: const Text('Paste XML'),
                      onPressed: () {
                        Navigator.of(context).pop();
                        _openPasteXmlDialog();
                      },
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 2),
                child: Row(
                  children: <Widget>[
                    Text(
                      'Language',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SegmentedButton<String>(
                        style: SegmentedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        showSelectedIcon: false,
                        segments: const <ButtonSegment<String>>[
                          ButtonSegment<String>(value: 'en', label: Text('EN')),
                          ButtonSegment<String>(value: 'de', label: Text('DE')),
                          ButtonSegment<String>(value: 'id', label: Text('ID')),
                        ],
                        selected: <String>{widget.locale.languageCode},
                        onSelectionChanged: (s) {
                          if (s.isNotEmpty) {
                            widget.onChangeLocale(Locale(s.first));
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 20),
              Expanded(
                child: ListView(
                  children: <Widget>[
                    if (widget.onSwitchMode != null) ...<Widget>[
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 4, 16, 4),
                        child: Text(
                          'Switch Coim Domain',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      for (final m in _primaryNavModes)
                        ListTile(
                          dense: true,
                          leading: Icon(m.icon, size: 19),
                          title: Text(m.label),
                          onTap: () {
                            Navigator.of(context).pop();
                            widget.onSwitchMode!(m);
                          },
                        ),
                      const Divider(height: 16),
                    ],
                    for (final sample in sampleBpmnDocuments)
                      ListTile(
                        selected: identical(sample, _activeDoc) &&
                            _loadedTitle == sample.title,
                        leading: BpmnSymbolIcon(
                          type: sample.iconType,
                          size: 22,
                        ),
                        title: Text(sample.title),
                        subtitle: Text(sample.subtitle),
                        onTap: () {
                          Navigator.of(context).pop();
                          _loadSample(sample);
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      body: _viewerMode
          ? CoimBpmnViewer.xml(
              _loadedXml,
              key: ValueKey<String>('viewer::$_loadedTitle'),
              theme: _controller.theme,
            )
          : CoimBpmnEditor(
              key: ValueKey<String>('modeler::$_loadedTitle'),
              controller: _controller,
              theme: _controller.theme,
            ),
    );
  }
}

class _PasteXmlDialog extends StatefulWidget {
  const _PasteXmlDialog({required this.onTryImport});

  final void Function(String xml) onTryImport;

  @override
  State<_PasteXmlDialog> createState() => _PasteXmlDialogState();
}

class _PasteXmlDialogState extends State<_PasteXmlDialog> {
  final TextEditingController _xmlCtrl = TextEditingController();
  String? _errorMsg;

  @override
  void dispose() {
    _xmlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Paste BPMN 2.0 XML'),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextField(
              controller: _xmlCtrl,
              maxLines: 10,
              decoration: InputDecoration(
                hintText: '<bpmn:definitions ...>...</bpmn:definitions>',
                errorText: _errorMsg,
                border: const OutlineInputBorder(),
              ),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final xml = _xmlCtrl.text.trim();
            if (xml.isEmpty) {
              setState(() => _errorMsg = 'Please enter BPMN XML.');
              return;
            }
            try {
              widget.onTryImport(xml);
              Navigator.of(context).pop(xml);
            } catch (err) {
              setState(() => _errorMsg = 'Invalid BPMN XML: $err');
            }
          },
          child: const Text('Import XML'),
        ),
      ],
    );
  }
}
