/// Absolute SVG path command emitted by [parseSvgPath].
enum SvgPathCommandKind { moveTo, lineTo, cubicTo, quadTo, arcTo, close }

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
  ) : kind = SvgPathCommandKind.cubicTo,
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
  }) : kind = SvgPathCommandKind.arcTo,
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
            prevCmd == 'C' ||
            prevCmd == 'c' ||
            prevCmd == 'S' ||
            prevCmd == 's';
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
            prevCmd == 'Q' ||
            prevCmd == 'q' ||
            prevCmd == 'T' ||
            prevCmd == 't';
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
