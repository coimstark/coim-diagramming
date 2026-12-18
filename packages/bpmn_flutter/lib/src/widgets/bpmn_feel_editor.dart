import 'package:bpmn_modeler/bpmn_modeler.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// How a [BpmnFeelEditor] treats FEEL parsing & leading `=` syntax.
enum BpmnFeelMode {
  /// Expression is always treated as FEEL (e.g. `zeebe:Script.expression`).
  always,

  /// Leading `=` activates FEEL syntax highlighting, diagnostics, and autocomplete;
  /// a toggle chip lets the user switch between literal text and `= FEEL`.
  optional,

  /// Expression must be valid FEEL starting with `=` (or FEEL expression).
  required,
}

/// Syntax highlighting palette for [FeelTextEditingController].
final class FeelEditorColorScheme {
  const FeelEditorColorScheme({
    required this.text,
    required this.keyword,
    required this.builtinFunction,
    required this.stringLiteral,
    required this.numberLiteral,
    required this.temporalLiteral,
    required this.booleanLiteral,
    required this.identifier,
    required this.operatorToken,
    required this.comment,
    required this.errorUnderline,
  });

  factory FeelEditorColorScheme.light() => const FeelEditorColorScheme(
        text: Color(0xFF1E293B),
        keyword: Color(0xFF7C3AED),
        builtinFunction: Color(0xFF0284C7),
        stringLiteral: Color(0xFF15803D),
        numberLiteral: Color(0xFFB45309),
        temporalLiteral: Color(0xFF0F766E),
        booleanLiteral: Color(0xFFC026D3),
        identifier: Color(0xFF0F172A),
        operatorToken: Color(0xFF475569),
        comment: Color(0xFF64748B),
        errorUnderline: Color(0xFFDC2626),
      );

  factory FeelEditorColorScheme.dark() => const FeelEditorColorScheme(
        text: Color(0xFFE2E8F0),
        keyword: Color(0xFFC084FC),
        builtinFunction: Color(0xFF38BDF8),
        stringLiteral: Color(0xFF4ADE80),
        numberLiteral: Color(0xFFFBBF24),
        temporalLiteral: Color(0xFF2DD4BF),
        booleanLiteral: Color(0xFFF472B6),
        identifier: Color(0xFFF1F5F9),
        operatorToken: Color(0xFF94A3B8),
        comment: Color(0xFF94A3B8),
        errorUnderline: Color(0xFFF87171),
      );

  final Color text;
  final Color keyword;
  final Color builtinFunction;
  final Color stringLiteral;
  final Color numberLiteral;
  final Color temporalLiteral;
  final Color booleanLiteral;
  final Color identifier;
  final Color operatorToken;
  final Color comment;
  final Color errorUnderline;
}

/// Custom [TextEditingController] providing real-time FEEL syntax highlighting
/// and exact error-span underlines directly via [FeelParser].
class FeelTextEditingController extends TextEditingController {
  FeelTextEditingController({
    super.text,
    this.mode = BpmnFeelMode.always,
    this.dialect = FeelDialect.expression,
    FeelEditorColorScheme? colorScheme,
  }) : _colorScheme = colorScheme ?? FeelEditorColorScheme.light() {
    _reparse();
  }

  BpmnFeelMode mode;
  FeelDialect dialect;
  FeelEditorColorScheme _colorScheme;

  FeelEditorColorScheme get colorScheme => _colorScheme;
  set colorScheme(FeelEditorColorScheme next) {
    _colorScheme = next;
    notifyListeners();
  }

  FeelParseResult? _lastParse;

  bool get isFeelActive {
    switch (mode) {
      case BpmnFeelMode.always:
      case BpmnFeelMode.required:
        return true;
      case BpmnFeelMode.optional:
        return text.trimLeft().startsWith('=');
    }
  }

  FeelParseResult get parseResult {
    if (_lastParse == null ||
        _lastParse!.source != text ||
        _lastParse!.dialect != dialect) {
      _reparse();
    }
    return _lastParse!;
  }

  void _reparse() {
    if (!isFeelActive) {
      _lastParse = FeelParseResult(
        source: text,
        tokens: const <FeelToken>[],
        diagnostics: const <FeelDiagnostic>[],
        ast: null,
        dialect: dialect,
        hadLeadingEquals: false,
      );
      return;
    }
    _lastParse = FeelParser.parse(
      text,
      dialect: dialect,
      allowLeadingEquals: mode != BpmnFeelMode.always || text.trimLeft().startsWith('='),
    );
  }

  @override
  set value(TextEditingValue newValue) {
    super.value = newValue;
    _reparse();
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final baseStyle = style ?? const TextStyle();
    if (!isFeelActive || text.isEmpty) {
      return TextSpan(style: baseStyle, text: text);
    }

    final parsed = parseResult;
    final tokens = parsed.tokens;
    final diags = parsed.diagnostics;
    FeelToken? lastCodeTok;
    for (var i = tokens.length - 1; i >= 0; i--) {
      if (!tokens[i].isTrivia && tokens[i].kind != FeelTokenKind.eof) {
        lastCodeTok = tokens[i];
        break;
      }
    }
    final spans = <InlineSpan>[];

    for (final tok in tokens) {
      if (tok.kind == FeelTokenKind.eof) continue;
      if (tok.start < 0 || tok.end > text.length || tok.start >= tok.end) {
        continue;
      }

      final hasErr = tok.kind == FeelTokenKind.invalid ||
          diags.any(
            (d) =>
                d.severity == FeelDiagnosticSeverity.error &&
                ((tok.end > d.start && tok.start < d.end) ||
                    (d.start == d.end && identical(tok, lastCodeTok))),
          );

      spans.add(
        TextSpan(
          text: text.substring(tok.start, tok.end),
          style: _styleForToken(baseStyle, tok.kind, hasError: hasErr),
        ),
      );
    }

    return TextSpan(style: baseStyle, children: spans);
  }

  TextStyle _styleForToken(
    TextStyle base,
    FeelTokenKind kind, {
    required bool hasError,
  }) {
    Color color;
    FontWeight? weight;
    FontStyle? fontStyle;

    switch (kind) {
      case FeelTokenKind.keyword:
        color = _colorScheme.keyword;
        weight = FontWeight.w600;
      case FeelTokenKind.builtinFunction:
        color = _colorScheme.builtinFunction;
        weight = FontWeight.w600;
      case FeelTokenKind.stringLiteral:
        color = _colorScheme.stringLiteral;
      case FeelTokenKind.numberLiteral:
        color = _colorScheme.numberLiteral;
      case FeelTokenKind.temporalLiteral:
        color = _colorScheme.temporalLiteral;
        weight = FontWeight.w500;
      case FeelTokenKind.booleanLiteral:
      case FeelTokenKind.nullLiteral:
        color = _colorScheme.booleanLiteral;
        weight = FontWeight.w600;
      case FeelTokenKind.identifier:
        color = _colorScheme.identifier;
      case FeelTokenKind.operator:
      case FeelTokenKind.rangeDots:
        color = _colorScheme.operatorToken;
        weight = FontWeight.w600;
      case FeelTokenKind.comment:
        color = _colorScheme.comment;
        fontStyle = FontStyle.italic;
      case FeelTokenKind.punctuation:
      case FeelTokenKind.whitespace:
      case FeelTokenKind.eof:
        color = _colorScheme.text;
      case FeelTokenKind.invalid:
        color = _colorScheme.errorUnderline;
    }

    return base.copyWith(
      color: color,
      fontWeight: weight ?? base.fontWeight,
      fontStyle: fontStyle ?? base.fontStyle,
      decoration: hasError ? TextDecoration.underline : base.decoration,
      decorationStyle:
          hasError ? TextDecorationStyle.wavy : base.decorationStyle,
      decorationColor: hasError ? _colorScheme.errorUnderline : null,
      decorationThickness: hasError ? 1.8 : null,
    );
  }
}

/// Native, accessible, mobile- and desktop-ready FEEL expression editor with:
/// - Real-time syntax highlighting via [FeelTextEditingController]
/// - Exact cursor-aware autocomplete (`FeelCompletionEngine`) for variables,
///   nested dot paths, 75+ built-in functions, operators, and snippets
/// - Live syntax diagnostics strip with line/column spans
/// - Mobile quick-insert FEEL symbol keys (`=`, `!=`, `<=`, `..`, `{}`, `[]`, `@""`, `if`)
/// - Optional `=` mode switcher and blur/submit single-commit editing.
class BpmnFeelEditor extends StatefulWidget {
  const BpmnFeelEditor({
    super.key,
    required this.initialValue,
    this.label,
    this.helperText,
    this.hintText,
    this.mode = BpmnFeelMode.optional,
    this.dialect = FeelDialect.expression,
    this.variables = const <FeelVariableInfo>[],
    this.readOnly = false,
    this.minLines = 1,
    this.maxLines = 6,
    this.validator,
    this.onChanged,
    this.onCommit,
    this.showMobileQuickKeys = true,
  });

  final String initialValue;
  final String? label;
  final String? helperText;
  final String? hintText;
  final BpmnFeelMode mode;
  final FeelDialect dialect;
  final List<FeelVariableInfo> variables;
  final bool readOnly;
  final int minLines;
  final int maxLines;
  final String? Function(String value)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCommit;
  final bool showMobileQuickKeys;

  @override
  State<BpmnFeelEditor> createState() => _BpmnFeelEditorState();
}

class _BpmnFeelEditorState extends State<BpmnFeelEditor> {
  late final FeelTextEditingController _ctrl;
  late final FocusNode _focusNode;
  late String _lastCommitted;
  List<FeelCompletionItem> _completions = const <FeelCompletionItem>[];
  int _highlightedIndex = 0;
  bool _showSuggestions = false;

  static const List<({String label, String insert, int? cursorBack})>
      _quickKeys = <({String label, String insert, int? cursorBack})>[
    (label: '=', insert: '=', cursorBack: null),
    (label: '!=', insert: '!= ', cursorBack: null),
    (label: '<=', insert: '<= ', cursorBack: null),
    (label: '>=', insert: '>= ', cursorBack: null),
    (label: '..', insert: '..', cursorBack: null),
    (label: '{}', insert: '{}', cursorBack: 1),
    (label: '[]', insert: '[]', cursorBack: 1),
    (label: '""', insert: '""', cursorBack: 1),
    (label: '@""', insert: '@""', cursorBack: 1),
    (label: 'if', insert: 'if  then  else ', cursorBack: 12),
  ];

  @override
  void initState() {
    super.initState();
    _lastCommitted = widget.initialValue;
    _ctrl = FeelTextEditingController(
      text: widget.initialValue,
      mode: widget.mode,
      dialect: widget.dialect,
    );
    _focusNode = FocusNode();
    _focusNode.addListener(_onFocusChange);
    _ctrl.addListener(_onTextOrSelectionChanged);
  }

  @override
  void didUpdateWidget(covariant BpmnFeelEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    _ctrl.mode = widget.mode;
    _ctrl.dialect = widget.dialect;
    if (widget.initialValue != oldWidget.initialValue &&
        widget.initialValue != _ctrl.text &&
        !_focusNode.hasFocus) {
      _lastCommitted = widget.initialValue;
      _ctrl.text = widget.initialValue;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    _ctrl.colorScheme =
        isDark ? FeelEditorColorScheme.dark() : FeelEditorColorScheme.light();
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _ctrl.removeListener(_onTextOrSelectionChanged);
    _focusNode.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus) {
      if (_showSuggestions) {
        setState(() => _showSuggestions = false);
      }
      _commitIfChanged();
    } else {
      _refreshCompletions();
    }
  }

  void _onTextOrSelectionChanged() {
    if (widget.onChanged != null && _ctrl.text != _lastCommitted) {
      widget.onChanged!(_ctrl.text);
    }
    _refreshCompletions();
  }

  void _commitIfChanged() {
    if (_ctrl.text == _lastCommitted) return;
    _lastCommitted = _ctrl.text;
    widget.onCommit?.call(_ctrl.text);
  }

  void _refreshCompletions() {
    if (widget.readOnly || !_focusNode.hasFocus || !_ctrl.isFeelActive) {
      if (_completions.isNotEmpty || _showSuggestions) {
        setState(() {
          _completions = const <FeelCompletionItem>[];
          _showSuggestions = false;
        });
      }
      return;
    }
    final sel = _ctrl.selection;
    final cursor = sel.isValid ? sel.extentOffset : _ctrl.text.length;
    final items = FeelCompletionEngine.complete(
      _ctrl.text,
      cursor,
      variables: widget.variables,
      dialect: widget.dialect,
      allowLeadingEquals: widget.mode != BpmnFeelMode.always,
    );
    setState(() {
      _completions = items.take(8).toList();
      _highlightedIndex = 0;
      _showSuggestions = _completions.isNotEmpty;
    });
  }

  void _applyCompletion(FeelCompletionItem item) {
    final start = item.replaceStart.clamp(0, _ctrl.text.length);
    final end = item.replaceEnd.clamp(start, _ctrl.text.length);
    final nextText = _ctrl.text.replaceRange(start, end, item.insertText);
    final nextCursor = start + item.insertText.length;
    _ctrl.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: nextCursor),
    );
    _focusNode.requestFocus();
    _refreshCompletions();
  }

  void _insertQuickToken(({String label, String insert, int? cursorBack}) qk) {
    if (widget.readOnly) return;
    if (qk.label == '=' && widget.mode == BpmnFeelMode.optional) {
      _toggleEqualsPrefix();
      return;
    }
    final sel = _ctrl.selection;
    final start = sel.isValid ? sel.start : _ctrl.text.length;
    final end = sel.isValid ? sel.end : _ctrl.text.length;
    final nextText = _ctrl.text.replaceRange(start, end, qk.insert);
    final cursorOffset =
        start + qk.insert.length - (qk.cursorBack ?? 0);
    _ctrl.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: cursorOffset),
    );
    _focusNode.requestFocus();
  }

  void _toggleEqualsPrefix() {
    final trimmed = _ctrl.text.trimLeft();
    if (trimmed.startsWith('=')) {
      final idx = _ctrl.text.indexOf('=');
      final stripped =
          _ctrl.text.replaceRange(idx, idx + 1, '').trimLeft();
      _ctrl.value = TextEditingValue(
        text: stripped,
        selection: TextSelection.collapsed(offset: stripped.length),
      );
    } else {
      final prefixed = _ctrl.text.isEmpty ? '=' : '= ${_ctrl.text}';
      _ctrl.value = TextEditingValue(
        text: prefixed,
        selection: TextSelection.collapsed(offset: prefixed.length),
      );
    }
    _focusNode.requestFocus();
    _refreshCompletions();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || !_showSuggestions || _completions.isEmpty) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      setState(() {
        _highlightedIndex = (_highlightedIndex + 1) % _completions.length;
      });
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      setState(() {
        _highlightedIndex =
            (_highlightedIndex - 1 + _completions.length) % _completions.length;
      });
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.tab ||
        event.logicalKey == LogicalKeyboardKey.enter) {
      _applyCompletion(_completions[_highlightedIndex]);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      setState(() => _showSuggestions = false);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final parsed = _ctrl.parseResult;
    final externalError = widget.validator?.call(_ctrl.text);
    final firstDiag =
        parsed.diagnostics.isNotEmpty ? parsed.diagnostics.first : null;
    final isFeel = _ctrl.isFeelActive;
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      textField: true,
      label: widget.label ?? 'FEEL expression editor',
      hint: firstDiag?.message ?? externalError,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Focus(
            onKeyEvent: _handleKeyEvent,
            skipTraversal: true,
            child: TextField(
              controller: _ctrl,
              focusNode: _focusNode,
              readOnly: widget.readOnly,
              minLines: widget.minLines,
              maxLines: widget.maxLines,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontFamily: 'monospace',
                    fontSize: 13,
                  ),
              decoration: InputDecoration(
                labelText: widget.label,
                hintText: widget.hintText ??
                    (isFeel ? '= amount > 100 and vip' : 'Plain text or = FEEL'),
                helperText: widget.helperText,
                errorText: externalError,
                isDense: true,
                border: const OutlineInputBorder(),
                suffixIcon: widget.mode == BpmnFeelMode.optional
                    ? Tooltip(
                        message: isFeel
                            ? 'FEEL Expression active (= prefix)'
                            : 'Switch to FEEL expression (=)',
                        child: Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: ChoiceChip(
                            label: const Text(
                              '=',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            selected: isFeel,
                            visualDensity: VisualDensity.compact,
                            onSelected: widget.readOnly
                                ? null
                                : (_) => _toggleEqualsPrefix(),
                          ),
                        ),
                      )
                    : Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Icon(
                          firstDiag == null
                              ? Icons.functions
                              : Icons.error_outline,
                          size: 18,
                          color: firstDiag == null
                              ? scheme.primary
                              : scheme.error,
                        ),
                      ),
              ),
              onSubmitted: (_) => _commitIfChanged(),
            ),
          ),
          if (widget.showMobileQuickKeys &&
              !widget.readOnly &&
              (_focusNode.hasFocus || isFeel))
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: <Widget>[
                    for (final qk in _quickKeys)
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: ActionChip(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          label: Text(
                            qk.label,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onPressed: () => _insertQuickToken(qk),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          if (firstDiag != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: scheme.errorContainer.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: scheme.error.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(Icons.error_outline, size: 15, color: scheme.error),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'L${firstDiag.line}:${firstDiag.column} — ${firstDiag.message}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: scheme.onErrorContainer,
                              fontSize: 11.5,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (_showSuggestions && _completions.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 4),
              constraints: const BoxConstraints(maxHeight: 200),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Theme.of(context).dividerColor),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: const Color(0xFF000000).withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _completions.length,
                itemBuilder: (context, idx) {
                  final item = _completions[idx];
                  final selected = idx == _highlightedIndex;
                  return InkWell(
                    onTap: () => _applyCompletion(item),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      color: selected
                          ? scheme.primaryContainer.withValues(alpha: 0.6)
                          : null,
                      child: Row(
                        children: <Widget>[
                          _completionBadge(context, item.kind),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  item.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (item.detail != null)
                                  Text(
                                    item.detail!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(fontSize: 10.5),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _completionBadge(BuildContext context, FeelCompletionKind kind) {
    final (String tag, Color color) = switch (kind) {
      FeelCompletionKind.variable => ('VAR', const Color(0xFF0284C7)),
      FeelCompletionKind.property => ('PROP', const Color(0xFF0D9488)),
      FeelCompletionKind.function => ('FN', const Color(0xFF7C3AED)),
      FeelCompletionKind.keyword => ('KW', const Color(0xFFDB2777)),
      FeelCompletionKind.operator => ('OP', const Color(0xFFD97706)),
      FeelCompletionKind.snippet => ('SNIP', const Color(0xFF4F46E5)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        tag,
        style: TextStyle(
          color: color,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
