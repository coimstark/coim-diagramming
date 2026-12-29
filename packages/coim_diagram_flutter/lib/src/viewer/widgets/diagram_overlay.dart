import 'package:flutter/widgets.dart';

/// Builder for a Flutter widget overlay anchored to a diagram element.
typedef DiagramOverlayBuilder = Widget Function(
  BuildContext context,
  String elementId,
);

/// Declarative widget overlay anchored to [elementId] (matching
/// `diagram-js/lib/features/overlays`).
final class DiagramOverlayEntry {
  const DiagramOverlayEntry({
    required this.id,
    required this.elementId,
    required this.builder,
    this.alignment = Alignment.topRight,
    this.offset = Offset.zero,
    this.scaleWithZoom = false,
  });

  final String id;
  final String elementId;
  final Alignment alignment;
  final Offset offset;
  final bool scaleWithZoom;
  final DiagramOverlayBuilder builder;
}

/// Manages active [DiagramOverlayEntry] items displayed over the canvas.
class DiagramOverlayController extends ChangeNotifier {
  final Map<String, DiagramOverlayEntry> _entries =
      <String, DiagramOverlayEntry>{};

  List<DiagramOverlayEntry> get entries =>
      List<DiagramOverlayEntry>.unmodifiable(_entries.values);

  String add(DiagramOverlayEntry entry) {
    _entries[entry.id] = entry;
    notifyListeners();
    return entry.id;
  }

  bool remove(String id) {
    final removed = _entries.remove(id) != null;
    if (removed) notifyListeners();
    return removed;
  }

  void removeForElement(String elementId) {
    final before = _entries.length;
    _entries.removeWhere((_, e) => e.elementId == elementId);
    if (_entries.length != before) {
      notifyListeners();
    }
  }

  void clear() {
    if (_entries.isEmpty) return;
    _entries.clear();
    notifyListeners();
  }
}
