import 'dart:math' as math;

import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Native inline text editor matching `diagram-js-direct-editing`.
class DiagramDirectEditor extends StatefulWidget {
  const DiagramDirectEditor({
    super.key,
    required this.target,
    required this.initialText,
    required this.screenBounds,
    required this.viewportSize,
    required this.onSubmit,
    required this.onCancel,
    this.textStyle,
    this.backgroundColor = const Color(0xFFFFFFFF),
    this.borderColor = const Color(0xFF2563EB),
    this.textColor = const Color(0xFF0F172A),
  });

  final DiagramElement target;
  final String initialText;
  final Rect screenBounds;
  final Size viewportSize;
  final void Function(String value) onSubmit;
  final VoidCallback onCancel;
  final TextStyle? textStyle;
  final Color backgroundColor;
  final Color borderColor;
  final Color textColor;

  @override
  State<DiagramDirectEditor> createState() => _DiagramDirectEditorState();
}

class _DiagramDirectEditorState extends State<DiagramDirectEditor> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText)
      ..selection = TextSelection(
        baseOffset: 0,
        extentOffset: widget.initialText.length,
      );
    _focusNode = FocusNode(
      onKeyEvent: (_, event) {
        if (event is KeyDownEvent) {
          if (event.logicalKey == LogicalKeyboardKey.escape) {
            _cancel();
            return KeyEventResult.handled;
          }
          if ((event.logicalKey == LogicalKeyboardKey.enter ||
                  event.logicalKey == LogicalKeyboardKey.numpadEnter) &&
              !HardwareKeyboard.instance.isShiftPressed) {
            _commit();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
    );
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus && !_done) {
        _commit();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  void _commit() {
    if (_done) return;
    _done = true;
    widget.onSubmit(_controller.text);
  }

  void _cancel() {
    if (_done) return;
    _done = true;
    widget.onCancel();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = math.max(
      140.0,
      math.min(280.0, widget.screenBounds.width + 24),
    );
    const minHeight = 38.0;
    final left = (widget.screenBounds.center.dx - width / 2)
        .clamp(8.0, math.max(8.0, widget.viewportSize.width - width - 8))
        .toDouble();
    final top = (widget.screenBounds.center.dy - minHeight / 2)
        .clamp(8.0, math.max(8.0, widget.viewportSize.height - minHeight - 8))
        .toDouble();

    final style =
        (widget.textStyle ?? const TextStyle(fontSize: 13.0, height: 1.3))
            .copyWith(color: widget.textColor);

    return Positioned(
      left: left,
      top: top,
      width: width,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: minHeight, maxHeight: 140),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: widget.backgroundColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: widget.borderColor, width: 1.5),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x22000000),
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: EditableText(
              controller: _controller,
              focusNode: _focusNode,
              autofocus: true,
              maxLines: null,
              keyboardType: TextInputType.multiline,
              textAlign: TextAlign.center,
              style: style,
              cursorColor: widget.borderColor,
              backgroundCursorColor: const Color(0xFF94A3B8),
              selectionColor: widget.borderColor.withValues(alpha: 0.25),
              onSubmitted: (_) => _commit(),
            ),
          ),
        ),
      ),
    );
  }
}
