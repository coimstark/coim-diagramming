import 'dart:collection';

import '../geometry/geometry.dart';
import '../geometry/point.dart';
import '../geometry/rect.dart';

/// Bidirectional list view for two-way collections with a scalar inverse
/// property (matching `bpmn-io/object-refs`).
final class PairedRefList<TOwner extends Object, TItem extends Object>
    extends ListBase<TItem> {
  PairedRefList({
    required this.owner,
    required this.getInverse,
    required this.setInverse,
  });

  final TOwner owner;
  final TOwner? Function(TItem item) getInverse;
  final void Function(TItem item, TOwner? value) setInverse;
  final List<TItem> _items = <TItem>[];
  final Set<TItem> _itemSet = Set<TItem>.identity();

  @override
  int get length => _items.length;

  @override
  set length(int newLength) {
    if (newLength < _items.length) {
      for (var i = _items.length - 1; i >= newLength; i--) {
        removeAt(i);
      }
    } else if (newLength > _items.length) {
      throw UnsupportedError('Cannot grow PairedRefList via length=');
    }
  }

  @override
  TItem operator [](int index) => _items[index];

  @override
  void operator []=(int index, TItem value) {
    final old = _items[index];
    if (identical(old, value)) return;
    _items[index] = value;
    if (!_items.contains(old)) {
      _itemSet.remove(old);
    }
    _itemSet.add(value);
    if (identical(getInverse(old), owner)) {
      setInverse(old, null);
    }
    if (!identical(getInverse(value), owner)) {
      setInverse(value, owner);
    }
  }

  @override
  void add(TItem element) => addAt(element, _items.length);

  void addAt(TItem element, int index) {
    if (_itemSet.contains(element)) {
      final existingIdx = _items.indexOf(element);
      if (existingIdx != -1) {
        if (existingIdx == index) return;
        _items.removeAt(existingIdx);
        final adjusted = existingIdx < index ? index - 1 : index;
        _items.insert(adjusted.clamp(0, _items.length), element);
        return;
      }
    }
    _itemSet.add(element);
    _items.insert(index.clamp(0, _items.length), element);
    if (!identical(getInverse(element), owner)) {
      setInverse(element, owner);
    }
  }

  @override
  void insert(int index, TItem element) => addAt(element, index);

  @override
  bool contains(Object? element) =>
      element is TItem && _itemSet.contains(element);

  @override
  bool remove(Object? element) {
    if (element is! TItem || !_itemSet.contains(element)) return false;
    final idx = _items.indexOf(element);
    if (idx == -1) return false;
    removeAt(idx);
    return true;
  }

  @override
  TItem removeAt(int index) {
    final removed = _items.removeAt(index);
    _itemSet.remove(removed);
    if (identical(getInverse(removed), owner)) {
      setInverse(removed, null);
    }
    return removed;
  }

  void internalAdd(TItem element, [int? index]) {
    if (!_itemSet.add(element)) return;
    if (index != null) {
      _items.insert(index.clamp(0, _items.length), element);
    } else {
      _items.add(element);
    }
  }

  void internalRemove(TItem element) {
    if (!_itemSet.remove(element)) return;
    _items.remove(element);
  }
}

/// Base graphical element in a diagram graph (root, shape, label, or
/// connection).
abstract class DiagramElement {
  DiagramElement({
    required this.id,
    this.type = '',
    this.businessObject,
    this.di,
    this.hidden = false,
    this.isFrame = false,
    Map<String, Object?>? metadata,
  }) : metadata = metadata ?? <String, Object?>{} {
    labels = PairedRefList<DiagramElement, DiagramLabel>(
      owner: this,
      getInverse: (l) => l.labelTarget,
      setInverse: (l, target) => l.labelTarget = target,
    );
    outgoing = PairedRefList<DiagramElement, DiagramConnection>(
      owner: this,
      getInverse: (c) => c.source,
      setInverse: (c, src) => c.source = src,
    );
    incoming = PairedRefList<DiagramElement, DiagramConnection>(
      owner: this,
      getInverse: (c) => c.target,
      setInverse: (c, tgt) => c.target = tgt,
    );
  }

  String id;
  String type;
  Object? businessObject;
  Object? di;
  bool hidden;
  bool isFrame;
  final Map<String, Object?> metadata;

  DiagramContainer? _parent;
  late final PairedRefList<DiagramElement, DiagramLabel> labels;
  late final PairedRefList<DiagramElement, DiagramConnection> outgoing;
  late final PairedRefList<DiagramElement, DiagramConnection> incoming;

  DiagramContainer? get parent => _parent;

  set parent(DiagramContainer? newParent) {
    if (identical(_parent, newParent)) return;
    final oldParent = _parent;
    _parent = newParent;
    if (oldParent != null) {
      oldParent.children.internalRemove(this);
    }
    if (newParent != null) {
      newParent.children.internalAdd(this);
    }
  }

  /// Sets [parent] inserting at [index] inside [newParent.children].
  void setParentAt(DiagramContainer? newParent, [int? index]) {
    if (identical(_parent, newParent) && index == null) return;
    final oldParent = _parent;
    var targetIndex = index;
    if (identical(oldParent, newParent) &&
        oldParent != null &&
        targetIndex != null) {
      final oldIdx = oldParent.children.indexOf(this);
      if (oldIdx == targetIndex) return;
      if (oldIdx != -1 && oldIdx < targetIndex) {
        targetIndex -= 1;
      }
    }
    _parent = newParent;
    if (oldParent != null) {
      oldParent.children.internalRemove(this);
    }
    if (newParent != null) {
      newParent.children.internalAdd(this, targetIndex);
    }
  }

  /// Primary label convenience accessor matching `diagram-js` `element.label`.
  DiagramLabel? get label => labels.isEmpty ? null : labels.first;

  set label(DiagramLabel? newLabel) {
    final existing = label;
    if (newLabel == null) {
      if (existing != null) {
        labels.remove(existing);
      }
    } else {
      if (existing != null && !identical(existing, newLabel)) {
        labels.remove(existing);
      }
      labels.addAt(newLabel, 0);
    }
  }

  /// Axis-aligned bounding box of this element in diagram coordinates.
  DiagramRect get bounds;

  /// Center point of this element.
  DiagramPoint get mid => getBoundsMid(bounds);

  bool get isShape => this is DiagramShape;
  bool get isConnection => this is DiagramConnection;
  bool get isLabel => this is DiagramLabel;
  bool get isRoot => this is DiagramRoot;

  @override
  String toString() => '$runtimeType($id${type.isNotEmpty ? ' [$type]' : ''})';
}

/// Mixin interface for elements that own [children] (roots and shapes).
abstract interface class DiagramContainer {
  PairedRefList<DiagramContainer, DiagramElement> get children;
}

/// Rectangular graphical node (tasks, events, gateways, pools, lanes, etc.).
class DiagramShape extends DiagramElement implements DiagramContainer {
  DiagramShape({
    required super.id,
    super.type = '',
    this.x = 0,
    this.y = 0,
    this.width = 0,
    this.height = 0,
    this.collapsed = false,
    super.businessObject,
    super.di,
    super.hidden,
    super.isFrame,
    super.metadata,
  }) {
    children = PairedRefList<DiagramContainer, DiagramElement>(
      owner: this,
      getInverse: (e) => e.parent,
      setInverse: (e, p) => e.parent = p,
    );
    attachers = PairedRefList<DiagramShape, DiagramShape>(
      owner: this,
      getInverse: (a) => a.host,
      setInverse: (a, h) => a.host = h,
    );
  }

  double x;
  double y;
  double width;
  double height;
  bool collapsed;

  @override
  late final PairedRefList<DiagramContainer, DiagramElement> children;

  DiagramShape? _host;
  late final PairedRefList<DiagramShape, DiagramShape> attachers;

  DiagramShape? get host => _host;

  set host(DiagramShape? newHost) {
    if (identical(_host, newHost)) return;
    final oldHost = _host;
    _host = newHost;
    if (oldHost != null) {
      oldHost.attachers.internalRemove(this);
    }
    if (newHost != null) {
      newHost.attachers.internalAdd(this);
    }
  }

  @override
  DiagramRect get bounds => DiagramRect(x, y, width, height);

  void setBounds(DiagramRect rect) {
    x = rect.x;
    y = rect.y;
    width = rect.width;
    height = rect.height;
  }
}

/// Root diagram plane element.
class DiagramRoot extends DiagramShape {
  DiagramRoot({
    required super.id,
    super.type = 'root',
    super.businessObject,
    super.di,
    super.metadata,
  });
}

/// Graphical text label attached to a [labelTarget] element.
class DiagramLabel extends DiagramShape {
  DiagramLabel({
    required super.id,
    super.type = 'label',
    super.x,
    super.y,
    super.width,
    super.height,
    super.businessObject,
    super.di,
    super.hidden,
    super.metadata,
    DiagramElement? labelTarget,
  }) {
    if (labelTarget != null) {
      this.labelTarget = labelTarget;
    }
  }

  DiagramElement? _labelTarget;

  DiagramElement? get labelTarget => _labelTarget;

  set labelTarget(DiagramElement? newTarget) {
    if (identical(_labelTarget, newTarget)) return;
    final oldTarget = _labelTarget;
    _labelTarget = newTarget;
    if (oldTarget != null) {
      oldTarget.labels.internalRemove(this);
    }
    if (newTarget != null) {
      newTarget.labels.internalAdd(this);
    }
  }
}

/// Polyline graphical connection between [source] and [target].
class DiagramConnection extends DiagramElement {
  DiagramConnection({
    required super.id,
    super.type = '',
    List<DiagramPoint>? waypoints,
    DiagramElement? source,
    DiagramElement? target,
    super.businessObject,
    super.di,
    super.hidden,
    super.metadata,
  }) : waypoints = waypoints != null
            ? List<DiagramPoint>.from(waypoints)
            : <DiagramPoint>[] {
    if (source != null) this.source = source;
    if (target != null) this.target = target;
  }

  List<DiagramPoint> waypoints;
  DiagramElement? _source;
  DiagramElement? _target;

  DiagramElement? get source => _source;

  set source(DiagramElement? newSource) {
    if (identical(_source, newSource)) return;
    final oldSource = _source;
    _source = newSource;
    if (oldSource != null) {
      oldSource.outgoing.internalRemove(this);
    }
    if (newSource != null) {
      newSource.outgoing.internalAdd(this);
    }
  }

  DiagramElement? get target => _target;

  set target(DiagramElement? newTarget) {
    if (identical(_target, newTarget)) return;
    final oldTarget = _target;
    _target = newTarget;
    if (oldTarget != null) {
      oldTarget.incoming.internalRemove(this);
    }
    if (newTarget != null) {
      newTarget.incoming.internalAdd(this);
    }
  }

  @override
  DiagramRect get bounds {
    if (waypoints.isEmpty) return DiagramRect.zero;
    var minX = waypoints.first.x;
    var minY = waypoints.first.y;
    var maxX = minX;
    var maxY = minY;
    for (var i = 1; i < waypoints.length; i++) {
      final pt = waypoints[i];
      if (pt.x < minX) minX = pt.x;
      if (pt.y < minY) minY = pt.y;
      if (pt.x > maxX) maxX = pt.x;
      if (pt.y > maxY) maxY = pt.y;
    }
    return DiagramRect.fromLTRB(minX, minY, maxX, maxY);
  }

  @override
  DiagramPoint get mid => getConnectionMid(waypoints);
}

/// Factory for creating diagram graph elements with automatic unique IDs.
class DiagramElementFactory {
  int _uid = 1;

  String nextId([String prefix = 'element_']) => '$prefix${_uid++}';

  DiagramRoot createRoot({
    String? id,
    String type = 'root',
    Object? businessObject,
    Object? di,
    Map<String, Object?>? metadata,
  }) {
    return DiagramRoot(
      id: id ?? nextId('root_'),
      type: type,
      businessObject: businessObject,
      di: di,
      metadata: metadata,
    );
  }

  DiagramShape createShape({
    String? id,
    String type = 'shape',
    double x = 0,
    double y = 0,
    double width = 0,
    double height = 0,
    bool collapsed = false,
    bool isFrame = false,
    Object? businessObject,
    Object? di,
    Map<String, Object?>? metadata,
  }) {
    return DiagramShape(
      id: id ?? nextId('shape_'),
      type: type,
      x: x,
      y: y,
      width: width,
      height: height,
      collapsed: collapsed,
      isFrame: isFrame,
      businessObject: businessObject,
      di: di,
      metadata: metadata,
    );
  }

  DiagramLabel createLabel({
    String? id,
    String type = 'label',
    double x = 0,
    double y = 0,
    double width = 0,
    double height = 0,
    DiagramElement? labelTarget,
    Object? businessObject,
    Object? di,
    Map<String, Object?>? metadata,
  }) {
    return DiagramLabel(
      id: id ?? nextId('label_'),
      type: type,
      x: x,
      y: y,
      width: width,
      height: height,
      labelTarget: labelTarget,
      businessObject: businessObject,
      di: di,
      metadata: metadata,
    );
  }

  DiagramConnection createConnection({
    String? id,
    String type = 'connection',
    List<DiagramPoint>? waypoints,
    DiagramElement? source,
    DiagramElement? target,
    Object? businessObject,
    Object? di,
    Map<String, Object?>? metadata,
  }) {
    return DiagramConnection(
      id: id ?? nextId('connection_'),
      type: type,
      waypoints: waypoints,
      source: source,
      target: target,
      businessObject: businessObject,
      di: di,
      metadata: metadata,
    );
  }
}
