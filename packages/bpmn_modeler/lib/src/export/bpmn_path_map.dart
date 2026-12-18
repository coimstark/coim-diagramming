/// Parameterized SVG path template matching `bpmn-js/lib/draw/PathMap.js`.
final class BpmnPathDefinition {
  const BpmnPathDefinition({
    required this.d,
    this.width = 0,
    this.height = 0,
    this.widthElements = const <double>[],
    this.heightElements = const <double>[],
  });

  final String d;
  final double width;
  final double height;
  final List<double> widthElements;
  final List<double> heightElements;
}

/// Absolute SVG path command emitted by [parseSvgPath].
enum SvgPathCommandKind {
  moveTo,
  lineTo,
  cubicTo,
  quadTo,
  arcTo,
  close,
}

/// Normalized absolute path command produced by [parseSvgPath] for shared use
/// between SVG export and Flutter `Canvas` path construction.
final class SvgPathCommand {
  const SvgPathCommand.moveTo(this.x, this.y)
      : kind = SvgPathCommandKind.moveTo,
        x1 = 0,
        y1 = 0,
        x2 = 0,
        y2 = 0,
        rx = 0,
        ry = 0,
        xAxisRotation = 0,
        largeArc = false,
        sweep = false;

  const SvgPathCommand.lineTo(this.x, this.y)
      : kind = SvgPathCommandKind.lineTo,
        x1 = 0,
        y1 = 0,
        x2 = 0,
        y2 = 0,
        rx = 0,
        ry = 0,
        xAxisRotation = 0,
        largeArc = false,
        sweep = false;

  const SvgPathCommand.cubicTo(
    this.x1,
    this.y1,
    this.x2,
    this.y2,
    this.x,
    this.y,
  )   : kind = SvgPathCommandKind.cubicTo,
        rx = 0,
        ry = 0,
        xAxisRotation = 0,
        largeArc = false,
        sweep = false;

  const SvgPathCommand.quadTo(this.x1, this.y1, this.x, this.y)
      : kind = SvgPathCommandKind.quadTo,
        x2 = 0,
        y2 = 0,
        rx = 0,
        ry = 0,
        xAxisRotation = 0,
        largeArc = false,
        sweep = false;

  const SvgPathCommand.arcTo({
    required this.rx,
    required this.ry,
    required this.xAxisRotation,
    required this.largeArc,
    required this.sweep,
    required this.x,
    required this.y,
  })  : kind = SvgPathCommandKind.arcTo,
        x1 = 0,
        y1 = 0,
        x2 = 0,
        y2 = 0;

  const SvgPathCommand.close()
      : kind = SvgPathCommandKind.close,
        x1 = 0,
        y1 = 0,
        x2 = 0,
        y2 = 0,
        x = 0,
        y = 0,
        rx = 0,
        ry = 0,
        xAxisRotation = 0,
        largeArc = false,
        sweep = false;

  final SvgPathCommandKind kind;
  final double x1;
  final double y1;
  final double x2;
  final double y2;
  final double x;
  final double y;
  final double rx;
  final double ry;
  final double xAxisRotation;
  final bool largeArc;
  final bool sweep;
}

final RegExp _numTokenRe = RegExp(
  r'[-+]?(?:\d+\.\d*|\.\d+|\d+)(?:[eE][-+]?\d+)?',
);

/// Parses an SVG path `d` string into normalized absolute [SvgPathCommand]s,
/// following the SVG 1.1 path grammar (including compact `A`/`a` arc flags and
/// concatenated numeric literals such as `.5.5` or `1-2`).
List<SvgPathCommand> parseSvgPath(String d) {
  final commands = <SvgPathCommand>[];
  var pos = 0;
  var cmd = '';
  var curX = 0.0;
  var curY = 0.0;
  var startX = 0.0;
  var startY = 0.0;
  var lastCtrlX = 0.0;
  var lastCtrlY = 0.0;
  var prevCmd = '';

  void skipSeparators() {
    while (pos < d.length) {
      final code = d.codeUnitAt(pos);
      if (code == 0x20 ||
          code == 0x09 ||
          code == 0x0A ||
          code == 0x0D ||
          code == 0x2C) {
        pos++;
      } else {
        break;
      }
    }
  }

  bool isAsciiLetter(int code) =>
      (code >= 0x41 && code <= 0x5A) || (code >= 0x61 && code <= 0x7A);

  double nextNum() {
    skipSeparators();
    final match = _numTokenRe.matchAsPrefix(d, pos);
    if (match == null) {
      throw FormatException('Unexpected SVG path token at $pos in: $d');
    }
    pos = match.end;
    return double.parse(match.group(0)!);
  }

  bool nextFlag() {
    skipSeparators();
    if (pos >= d.length) {
      throw FormatException('Unexpected end of SVG arc flags in: $d');
    }
    final ch = d[pos++];
    if (ch == '0') return false;
    if (ch == '1') return true;
    throw FormatException('Invalid SVG arc flag "$ch" at ${pos - 1} in: $d');
  }

  while (true) {
    skipSeparators();
    if (pos >= d.length) break;

    final code = d.codeUnitAt(pos);
    if (isAsciiLetter(code)) {
      cmd = d[pos++];
    } else if (cmd == 'M') {
      cmd = 'L';
    } else if (cmd == 'm') {
      cmd = 'l';
    } else if (cmd.isEmpty) {
      throw FormatException('Expected SVG path command at $pos in: $d');
    }

    switch (cmd) {
      case 'M':
      case 'm':
        final x = nextNum() + (cmd == 'm' ? curX : 0);
        final y = nextNum() + (cmd == 'm' ? curY : 0);
        curX = x;
        curY = y;
        startX = x;
        startY = y;
        commands.add(SvgPathCommand.moveTo(curX, curY));
        prevCmd = cmd;
      case 'L':
      case 'l':
        final x = nextNum() + (cmd == 'l' ? curX : 0);
        final y = nextNum() + (cmd == 'l' ? curY : 0);
        curX = x;
        curY = y;
        commands.add(SvgPathCommand.lineTo(curX, curY));
        prevCmd = cmd;
      case 'H':
      case 'h':
        final x = nextNum() + (cmd == 'h' ? curX : 0);
        curX = x;
        commands.add(SvgPathCommand.lineTo(curX, curY));
        prevCmd = cmd;
      case 'V':
      case 'v':
        final y = nextNum() + (cmd == 'v' ? curY : 0);
        curY = y;
        commands.add(SvgPathCommand.lineTo(curX, curY));
        prevCmd = cmd;
      case 'C':
      case 'c':
        final rel = cmd == 'c';
        final x1 = nextNum() + (rel ? curX : 0);
        final y1 = nextNum() + (rel ? curY : 0);
        final x2 = nextNum() + (rel ? curX : 0);
        final y2 = nextNum() + (rel ? curY : 0);
        final x = nextNum() + (rel ? curX : 0);
        final y = nextNum() + (rel ? curY : 0);
        curX = x;
        curY = y;
        lastCtrlX = x2;
        lastCtrlY = y2;
        commands.add(SvgPathCommand.cubicTo(x1, y1, x2, y2, x, y));
        prevCmd = cmd;
      case 'S':
      case 's':
        final rel = cmd == 's';
        final hasPrevCubic =
            prevCmd == 'C' || prevCmd == 'c' || prevCmd == 'S' || prevCmd == 's';
        final x1 = hasPrevCubic ? 2 * curX - lastCtrlX : curX;
        final y1 = hasPrevCubic ? 2 * curY - lastCtrlY : curY;
        final x2 = nextNum() + (rel ? curX : 0);
        final y2 = nextNum() + (rel ? curY : 0);
        final x = nextNum() + (rel ? curX : 0);
        final y = nextNum() + (rel ? curY : 0);
        curX = x;
        curY = y;
        lastCtrlX = x2;
        lastCtrlY = y2;
        commands.add(SvgPathCommand.cubicTo(x1, y1, x2, y2, x, y));
        prevCmd = cmd;
      case 'Q':
      case 'q':
        final rel = cmd == 'q';
        final x1 = nextNum() + (rel ? curX : 0);
        final y1 = nextNum() + (rel ? curY : 0);
        final x = nextNum() + (rel ? curX : 0);
        final y = nextNum() + (rel ? curY : 0);
        curX = x;
        curY = y;
        lastCtrlX = x1;
        lastCtrlY = y1;
        commands.add(SvgPathCommand.quadTo(x1, y1, x, y));
        prevCmd = cmd;
      case 'T':
      case 't':
        final rel = cmd == 't';
        final hasPrevQuad =
            prevCmd == 'Q' || prevCmd == 'q' || prevCmd == 'T' || prevCmd == 't';
        final x1 = hasPrevQuad ? 2 * curX - lastCtrlX : curX;
        final y1 = hasPrevQuad ? 2 * curY - lastCtrlY : curY;
        final x = nextNum() + (rel ? curX : 0);
        final y = nextNum() + (rel ? curY : 0);
        curX = x;
        curY = y;
        lastCtrlX = x1;
        lastCtrlY = y1;
        commands.add(SvgPathCommand.quadTo(x1, y1, x, y));
        prevCmd = cmd;
      case 'A':
      case 'a':
        final rel = cmd == 'a';
        final rx = nextNum();
        final ry = nextNum();
        final rot = nextNum();
        final largeArc = nextFlag();
        final sweep = nextFlag();
        final x = nextNum() + (rel ? curX : 0);
        final y = nextNum() + (rel ? curY : 0);
        curX = x;
        curY = y;
        commands.add(
          SvgPathCommand.arcTo(
            rx: rx,
            ry: ry,
            xAxisRotation: rot,
            largeArc: largeArc,
            sweep: sweep,
            x: x,
            y: y,
          ),
        );
        prevCmd = cmd;
      case 'Z':
      case 'z':
        curX = startX;
        curY = startY;
        commands.add(const SvgPathCommand.close());
        prevCmd = cmd;
      default:
        throw FormatException('Unsupported SVG path command "$cmd" in: $d');
    }
  }

  return commands;
}

/// Complete catalog of all 39 parameterized BPMN SVG paths from
/// `bpmn-js/lib/draw/PathMap.js`, usable by both [BpmnSvgExporter] and
/// Flutter's `CustomPainter` renderer.
class BpmnPathMap {
  const BpmnPathMap();

  static const Map<String, BpmnPathDefinition> paths =
      <String, BpmnPathDefinition>{
    'EVENT_MESSAGE': BpmnPathDefinition(
      d: 'm {mx},{my} l 0,{e.y1} l {e.x1},0 l 0,-{e.y1} z l {e.x0},{e.y0} l {e.x0},-{e.y0}',
      height: 36,
      width: 36,
      heightElements: <double>[6, 14],
      widthElements: <double>[10.5, 21],
    ),
    'EVENT_SIGNAL': BpmnPathDefinition(
      d: 'M {mx},{my} l {e.x0},{e.y0} l -{e.x1},0 Z',
      height: 36,
      width: 36,
      heightElements: <double>[18],
      widthElements: <double>[10, 20],
    ),
    'EVENT_ESCALATION': BpmnPathDefinition(
      d: 'M {mx},{my} l {e.x0},{e.y0} l -{e.x0},-{e.y1} l -{e.x0},{e.y1} Z',
      height: 36,
      width: 36,
      heightElements: <double>[20, 7],
      widthElements: <double>[8],
    ),
    'EVENT_CONDITIONAL': BpmnPathDefinition(
      d: 'M {e.x0},{e.y0} l {e.x1},0 l 0,{e.y2} l -{e.x1},0 Z '
          'M {e.x2},{e.y3} l {e.x0},0 '
          'M {e.x2},{e.y4} l {e.x0},0 '
          'M {e.x2},{e.y5} l {e.x0},0 '
          'M {e.x2},{e.y6} l {e.x0},0 '
          'M {e.x2},{e.y7} l {e.x0},0 '
          'M {e.x2},{e.y8} l {e.x0},0 ',
      height: 36,
      width: 36,
      heightElements: <double>[8.5, 14.5, 18, 11.5, 14.5, 17.5, 20.5, 23.5, 26.5],
      widthElements: <double>[10.5, 14.5, 12.5],
    ),
    'EVENT_LINK': BpmnPathDefinition(
      d: 'm {mx},{my} 0,{e.y0} -{e.x1},0 0,{e.y1} {e.x1},0 0,{e.y0} {e.x0},-{e.y2} -{e.x0},-{e.y2} z',
      height: 36,
      width: 36,
      heightElements: <double>[4.4375, 6.75, 7.8125],
      widthElements: <double>[9.84375, 13.5],
    ),
    'EVENT_ERROR': BpmnPathDefinition(
      d: 'm {mx},{my} {e.x0},-{e.y0} {e.x1},-{e.y1} {e.x2},{e.y2} {e.x3},-{e.y3} -{e.x4},{e.y4} -{e.x5},-{e.y5} z',
      height: 36,
      width: 36,
      heightElements: <double>[0.023, 8.737, 8.151, 16.564, 10.591, 8.714],
      widthElements: <double>[0.085, 6.672, 6.97, 4.273, 5.337, 6.636],
    ),
    'EVENT_CANCEL_45': BpmnPathDefinition(
      d: 'm {mx},{my} -{e.x1},0 0,{e.x0} {e.x1},0 0,{e.y1} {e.x0},0 '
          '0,-{e.y1} {e.x1},0 0,-{e.y0} -{e.x1},0 0,-{e.y1} -{e.x0},0 z',
      height: 36,
      width: 36,
      heightElements: <double>[4.75, 8.5],
      widthElements: <double>[4.75, 8.5],
    ),
    'EVENT_COMPENSATION': BpmnPathDefinition(
      d: 'm {mx},{my} {e.x0},-{e.y0} 0,{e.y1} z m {e.x1},-{e.y2} {e.x2},-{e.y3} 0,{e.y1} -{e.x2},-{e.y3} z',
      height: 36,
      width: 36,
      heightElements: <double>[6.5, 13, 0.4, 6.1],
      widthElements: <double>[9, 9.3, 8.7],
    ),
    'EVENT_TIMER_WH': BpmnPathDefinition(
      d: 'M {mx},{my} l {e.x0},-{e.y0} m -{e.x0},{e.y0} l {e.x1},{e.y1} ',
      height: 36,
      width: 36,
      heightElements: <double>[10, 2],
      widthElements: <double>[3, 7],
    ),
    'EVENT_TIMER_LINE': BpmnPathDefinition(
      d: 'M {mx},{my} m {e.x0},{e.y0} l -{e.x1},{e.y1} ',
      height: 36,
      width: 36,
      heightElements: <double>[10, 3],
      widthElements: <double>[0, 0],
    ),
    'EVENT_MULTIPLE': BpmnPathDefinition(
      d: 'm {mx},{my} {e.x1},-{e.y0} {e.x1},{e.y0} -{e.x0},{e.y1} -{e.x2},0 z',
      height: 36,
      width: 36,
      heightElements: <double>[6.28099, 12.56199],
      widthElements: <double>[3.1405, 9.42149, 12.56198],
    ),
    'EVENT_PARALLEL_MULTIPLE': BpmnPathDefinition(
      d: 'm {mx},{my} {e.x0},0 0,{e.y1} {e.x1},0 0,{e.y0} -{e.x1},0 0,{e.y1} '
          '-{e.x0},0 0,-{e.y1} -{e.x1},0 0,-{e.y0} {e.x1},0 z',
      height: 36,
      width: 36,
      heightElements: <double>[2.56228, 7.68683],
      widthElements: <double>[2.56228, 7.68683],
    ),
    'GATEWAY_EXCLUSIVE': BpmnPathDefinition(
      d: 'm {mx},{my} {e.x0},{e.y0} {e.x1},{e.y0} {e.x2},0 {e.x4},{e.y2} '
          '{e.x4},{e.y1} {e.x2},0 {e.x1},{e.y3} {e.x0},{e.y3} '
          '{e.x3},0 {e.x5},{e.y1} {e.x5},{e.y2} {e.x3},0 z',
      height: 17.5,
      width: 17.5,
      heightElements: <double>[8.5, 6.5312, -6.5312, -8.5],
      widthElements: <double>[6.5, -6.5, 3, -3, 5, -5],
    ),
    'GATEWAY_PARALLEL': BpmnPathDefinition(
      d: 'm {mx},{my} 0,{e.y1} -{e.x1},0 0,{e.y0} {e.x1},0 0,{e.y1} {e.x0},0 '
          '0,-{e.y1} {e.x1},0 0,-{e.y0} -{e.x1},0 0,-{e.y1} -{e.x0},0 z',
      height: 30,
      width: 30,
      heightElements: <double>[5, 12.5],
      widthElements: <double>[5, 12.5],
    ),
    'GATEWAY_EVENT_BASED': BpmnPathDefinition(
      d: 'm {mx},{my} {e.x0},{e.y0} {e.x0},{e.y1} {e.x1},{e.y2} {e.x2},0 z',
      height: 11,
      width: 11,
      heightElements: <double>[-6, 6, 12, -12],
      widthElements: <double>[9, -3, -12],
    ),
    'GATEWAY_COMPLEX': BpmnPathDefinition(
      d: 'm {mx},{my} 0,{e.y0} -{e.x0},-{e.y1} -{e.x1},{e.y2} {e.x0},{e.y1} -{e.x2},0 0,{e.y3} '
          '{e.x2},0  -{e.x0},{e.y1} l {e.x1},{e.y2} {e.x0},-{e.y1} 0,{e.y0} {e.x3},0 0,-{e.y0} {e.x0},{e.y1} '
          '{e.x1},-{e.y2} -{e.x0},-{e.y1} {e.x2},0 0,-{e.y3} -{e.x2},0 {e.x0},-{e.y1} -{e.x1},-{e.y2} '
          '-{e.x0},{e.y1} 0,-{e.y0} -{e.x3},0 z',
      height: 17.125,
      width: 17.125,
      heightElements: <double>[4.875, 3.4375, 2.125, 3],
      widthElements: <double>[3.4375, 2.125, 4.875, 3],
    ),
    'DATA_OBJECT_PATH': BpmnPathDefinition(
      d: 'm 0,0 {e.x1},0 {e.x0},{e.y0} 0,{e.y1} -{e.x2},0 0,-{e.y2} {e.x1},0 0,{e.y0} {e.x0},0',
      height: 61,
      width: 51,
      heightElements: <double>[10, 50, 60],
      widthElements: <double>[10, 40, 50, 60],
    ),
    'DATA_OBJECT_COLLECTION_PATH': BpmnPathDefinition(
      d: 'm{mx},{my} m 3,2 l 0,10 m 3,-10 l 0,10 m 3,-10 l 0,10',
      height: 10,
      width: 10,
    ),
    'DATA_ARROW': BpmnPathDefinition(
      d: 'm 5,9 9,0 0,-3 5,5 -5,5 0,-3 -9,0 z',
      height: 61,
      width: 51,
    ),
    'DATA_STORE': BpmnPathDefinition(
      d: 'm  {mx},{my} '
          'l  0,{e.y2} '
          'c  {e.x0},{e.y1} {e.x1},{e.y1}  {e.x2},0 '
          'l  0,-{e.y2} '
          'c -{e.x0},-{e.y1} -{e.x1},-{e.y1} -{e.x2},0'
          'c  {e.x0},{e.y1} {e.x1},{e.y1}  {e.x2},0 '
          'm  -{e.x2},{e.y0}'
          'c  {e.x0},{e.y1} {e.x1},{e.y1} {e.x2},0'
          'm  -{e.x2},{e.y0}'
          'c  {e.x0},{e.y1} {e.x1},{e.y1}  {e.x2},0',
      height: 61,
      width: 61,
      heightElements: <double>[7, 10, 45],
      widthElements: <double>[2, 58, 60],
    ),
    'TEXT_ANNOTATION': BpmnPathDefinition(
      d: 'm {mx}, {my} m 10,0 l -10,0 l 0,{e.y0} l 10,0',
      height: 30,
      width: 10,
      heightElements: <double>[30],
      widthElements: <double>[10],
    ),
    'MARKER_SUB_PROCESS': BpmnPathDefinition(
      d: 'm{mx},{my} m 7,2 l 0,10 m -5,-5 l 10,0',
      height: 10,
      width: 10,
    ),
    'MARKER_PARALLEL': BpmnPathDefinition(
      d: 'm{mx},{my} m 3,2 l 0,10 m 3,-10 l 0,10 m 3,-10 l 0,10',
      height: 10,
      width: 10,
    ),
    'MARKER_SEQUENTIAL': BpmnPathDefinition(
      d: 'm{mx},{my} m 0,3 l 10,0 m -10,3 l 10,0 m -10,3 l 10,0',
      height: 10,
      width: 10,
    ),
    'MARKER_COMPENSATION': BpmnPathDefinition(
      d: 'm {mx},{my} 7,-5 0,10 z m 7.1,-0.3 6.9,-4.7 0,10 -6.9,-4.7 z',
      height: 10,
      width: 21,
    ),
    'MARKER_LOOP': BpmnPathDefinition(
      d: 'm {mx},{my} c 3.526979,0 6.386161,-2.829858 6.386161,-6.320661 0,-3.490806 -2.859182,-6.320661 '
          '-6.386161,-6.320661 -3.526978,0 -6.38616,2.829855 -6.38616,6.320661 0,1.745402 '
          '0.714797,3.325567 1.870463,4.469381 0.577834,0.571908 1.265885,1.034728 2.029916,1.35457 '
          'l -0.718163,-3.909793 m 0.718163,3.909793 -3.885211,0.802902',
      height: 13.9,
      width: 13.7,
    ),
    'MARKER_ADHOC': BpmnPathDefinition(
      d: 'm {mx},{my} m 0.84461,2.64411 c 1.05533,-1.23780996 2.64337,-2.07882 4.29653,-1.97997996 2.05163,0.0805 '
          '3.85579,1.15803 5.76082,1.79107 1.06385,0.34139996 2.24454,0.1438 3.18759,-0.43767 0.61743,-0.33642 '
          '1.2775,-0.64078 1.7542,-1.17511 0,0.56023 0,1.12046 0,1.6807 -0.98706,0.96237996 -2.29792,1.62393996 '
          '-3.6918,1.66181996 -1.24459,0.0927 -2.46671,-0.2491 -3.59505,-0.74812 -1.35789,-0.55965 '
          '-2.75133,-1.33436996 -4.27027,-1.18121996 -1.37741,0.14601 -2.41842,1.13685996 -3.44288,1.96782996 z',
      height: 4,
      width: 15,
    ),
    'TASK_TYPE_SEND': BpmnPathDefinition(
      d: 'm {mx},{my} l 0,{e.y1} l {e.x1},0 l 0,-{e.y1} z l {e.x0},{e.y0} l {e.x0},-{e.y0}',
      height: 14,
      width: 21,
      heightElements: <double>[6, 14],
      widthElements: <double>[10.5, 21],
    ),
    'TASK_TYPE_SCRIPT': BpmnPathDefinition(
      d: 'm {mx},{my} c 9.966553,-6.27276 -8.000926,-7.91932 2.968968,-14.938 l -8.802728,0 '
          'c -10.969894,7.01868 6.997585,8.66524 -2.968967,14.938 z '
          'm -7,-12 l 5,0 m -4.5,3 l 4.5,0 m -3,3 l 5,0 m -4,3 l 5,0',
      height: 15,
      width: 12.6,
      heightElements: <double>[6, 14],
      widthElements: <double>[10.5, 21],
    ),
    'TASK_TYPE_USER_1': BpmnPathDefinition(
      d: 'm {mx},{my} c 0.909,-0.845 1.594,-2.049 1.594,-3.385 0,-2.554 -1.805,-4.62199999 '
          '-4.357,-4.62199999 -2.55199998,0 -4.28799998,2.06799999 -4.28799998,4.62199999 0,1.348 '
          '0.974,2.562 1.89599998,3.405 -0.52899998,0.187 -5.669,2.097 -5.794,4.7560005 v 6.718 '
          'h 17 v -6.718 c 0,-2.2980005 -5.5279996,-4.5950005 -6.0509996,-4.7760005 z'
          'm -8,6 l 0,5.5 m 11,0 l 0,-5',
    ),
    'TASK_TYPE_USER_2': BpmnPathDefinition(
      d: 'm {mx},{my} m 2.162,1.009 c 0,2.4470005 -2.158,4.4310005 -4.821,4.4310005 '
          '-2.66499998,0 -4.822,-1.981 -4.822,-4.4310005 ',
    ),
    'TASK_TYPE_USER_3': BpmnPathDefinition(
      d: 'm {mx},{my} m -6.9,-3.80 c 0,0 2.25099998,-2.358 4.27399998,-1.177 2.024,1.181 4.221,1.537 '
          '4.124,0.965 -0.098,-0.57 -0.117,-3.79099999 -4.191,-4.13599999 -3.57499998,0.001 '
          '-4.20799998,3.36699999 -4.20699998,4.34799999 z',
    ),
    'TASK_TYPE_MANUAL': BpmnPathDefinition(
      d: 'm {mx},{my} c 0.234,-0.01 5.604,0.008 8.029,0.004 0.808,0 1.271,-0.172 1.417,-0.752 0.227,-0.898 '
          '-0.334,-1.314 -1.338,-1.316 -2.467,-0.01 -7.886,-0.004 -8.108,-0.004 -0.014,-0.079 0.016,-0.533 0,-0.61 '
          '0.195,-0.042 8.507,0.006 9.616,0.002 0.877,-0.007 1.35,-0.438 1.353,-1.208 0.003,-0.768 -0.479,-1.09 '
          '-1.35,-1.091 -2.968,-0.002 -9.619,-0.013 -9.619,-0.013 v -0.591 c 0,0 5.052,-0.016 7.225,-0.016 '
          '0.888,-0.002 1.354,-0.416 1.351,-1.193 -0.006,-0.761 -0.492,-1.196 -1.361,-1.196 -3.473,-0.005 '
          '-10.86,-0.003 -11.0829995,-0.003 -0.022,-0.047 -0.045,-0.094 -0.069,-0.139 0.3939995,-0.319 '
          '2.0409995,-1.626 2.4149995,-2.017 0.469,-0.4870005 0.519,-1.1650005 0.162,-1.6040005 -0.414,-0.511 '
          '-0.973,-0.5 -1.48,-0.236 -1.4609995,0.764 -6.5999995,3.6430005 -7.7329995,4.2710005 -0.9,0.499 '
          '-1.516,1.253 -1.882,2.19 -0.37000002,0.95 -0.17,2.01 -0.166,2.979 0.004,0.718 -0.27300002,1.345 '
          '-0.055,2.063 0.629,2.087 2.425,3.312 4.859,3.318 4.6179995,0.014 9.2379995,-0.139 13.8569995,-0.158 '
          '0.755,-0.004 1.171,-0.301 1.182,-1.033 0.012,-0.754 -0.423,-0.969 -1.183,-0.973 -1.778,-0.01 '
          '-5.824,-0.004 -6.04,-0.004 10e-4,-0.084 0.003,-0.586 10e-4,-0.67 z',
    ),
    'TASK_TYPE_INSTANTIATING_SEND': BpmnPathDefinition(
      d: 'm {mx},{my} l 0,8.4 l 12.6,0 l 0,-8.4 z l 6.3,3.6 l 6.3,-3.6',
    ),
    'TASK_TYPE_SERVICE': BpmnPathDefinition(
      d: 'm {mx},{my} v -1.71335 c 0.352326,-0.0705 0.703932,-0.17838 1.047628,-0.32133 '
          '0.344416,-0.14465 0.665822,-0.32133 0.966377,-0.52145 l 1.19431,1.18005 1.567487,-1.57688 '
          '-1.195028,-1.18014 c 0.403376,-0.61394 0.683079,-1.29908 0.825447,-2.01824 l 1.622133,-0.01 '
          'v -2.2196 l -1.636514,0.01 c -0.07333,-0.35153 -0.178319,-0.70024 -0.323564,-1.04372 '
          '-0.145244,-0.34406 -0.321407,-0.6644 -0.522735,-0.96217 l 1.131035,-1.13631 -1.583305,-1.56293 '
          '-1.129598,1.13589 c -0.614052,-0.40108 -1.302883,-0.68093 -2.022633,-0.82247 l 0.0093,-1.61852 '
          'h -2.241173 l 0.0042,1.63124 c -0.353763,0.0736 -0.705369,0.17977 -1.049785,0.32371 -0.344415,0.14437 '
          '-0.665102,0.32092 -0.9635006,0.52046 l -1.1698628,-1.15823 -1.5667691,1.5792 1.1684265,1.15669 '
          'c -0.4026573,0.61283 -0.68308,1.29797 -0.8247287,2.01713 l -1.6588041,0.003 v 2.22174 '
          'l 1.6724648,-0.006 c 0.073327,0.35077 0.1797598,0.70243 0.3242851,1.04472 0.1452428,0.34448 '
          '0.3214064,0.6644 0.5227339,0.96066 l -1.1993431,1.19723 1.5840256,1.56011 1.1964668,-1.19348 '
          'c 0.6140517,0.40346 1.3028827,0.68232 2.0233517,0.82331 l 7.19e-4,1.69892 h 2.226848 z '
          'm 0.221462,-3.9957 c -1.788948,0.7502 -3.8576,-0.0928 -4.6097055,-1.87438 -0.7521065,-1.78321 '
          '0.090598,-3.84627 1.8802645,-4.59604 1.78823,-0.74936 3.856881,0.0929 4.608987,1.87437 '
          '0.752106,1.78165 -0.0906,3.84612 -1.879546,4.59605 z',
    ),
    'TASK_TYPE_SERVICE_FILL': BpmnPathDefinition(
      d: 'm {mx},{my} c -1.788948,0.7502 -3.8576,-0.0928 -4.6097055,-1.87438 -0.7521065,-1.78321 '
          '0.090598,-3.84627 1.8802645,-4.59604 1.78823,-0.74936 3.856881,0.0929 4.608987,1.87437 '
          '0.752106,1.78165 -0.0906,3.84612 -1.879546,4.59605 z',
    ),
    'TASK_TYPE_BUSINESS_RULE_HEADER': BpmnPathDefinition(
      d: 'm {mx},{my} 0,4 20,0 0,-4 z',
    ),
    'TASK_TYPE_BUSINESS_RULE_MAIN': BpmnPathDefinition(
      d: 'm {mx},{my} 0,12 20,0 0,-12 z m 0,8 l 20,0 m -13,-4 l 0,8',
    ),
    'MESSAGE_FLOW_MARKER': BpmnPathDefinition(
      d: 'm {mx},{my} m -10.5,-7 l 0,14 l 21,0 l 0,-14 z l 10.5,6 l 10.5,-6',
    ),
  };

  /// Returns the raw template string for [pathId].
  String getRawPath(String pathId) {
    final def = paths[pathId];
    if (def == null) {
      throw ArgumentError('Unknown BPMN pathId: $pathId');
    }
    return def.d;
  }

  /// Resolves placeholders `{mx}`, `{my}`, `{e.x0}`, `{e.y0}`, ... for
  /// [pathId] given scale factors and position (matching `PathMap.getScaledPath`).
  String getScaledPath(
    String pathId, {
    double containerWidth = 0,
    double containerHeight = 0,
    double xScaleFactor = 1.0,
    double yScaleFactor = 1.0,
    double? absX,
    double? absY,
    double? posMx,
    double? posMy,
  }) {
    final raw = paths[pathId];
    if (raw == null) {
      throw ArgumentError('Unknown BPMN pathId: $pathId');
    }

    final double mx;
    final double my;
    if (absX != null && absY != null) {
      mx = absX;
      my = absY;
    } else {
      mx = containerWidth * (posMx ?? 0);
      my = containerHeight * (posMy ?? 0);
    }

    final coords = <String, double>{};
    if (raw.width > 0 && raw.height > 0) {
      final heightRatio =
          (containerHeight > 0 ? containerHeight / raw.height : 1.0) *
              yScaleFactor;
      final widthRatio =
          (containerWidth > 0 ? containerWidth / raw.width : 1.0) *
              xScaleFactor;
      for (var i = 0; i < raw.heightElements.length; i++) {
        coords['y$i'] = raw.heightElements[i] * heightRatio;
      }
      for (var i = 0; i < raw.widthElements.length; i++) {
        coords['x$i'] = raw.widthElements[i] * widthRatio;
      }
    }

    return raw.d.replaceAllMapped(RegExp(r'\{([^{}]+)\}'), (match) {
      final key = match.group(1)!;
      if (key == 'mx') return _fmt(mx);
      if (key == 'my') return _fmt(my);
      if (key.startsWith('e.')) {
        final sub = key.substring(2);
        final v = coords[sub];
        if (v != null) return _fmt(v);
      }
      return match.group(0)!;
    });
  }

  static String _fmt(double v) {
    final rounded = (v * 1000).round() / 1000;
    if (rounded == rounded.roundToDouble()) {
      return rounded.round().toString();
    }
    return rounded.toString();
  }
}
