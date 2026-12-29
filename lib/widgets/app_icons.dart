import 'package:flutter/material.dart';

/// The interface icons: 24x24 outlines drawn with a round stroke.
enum AppIcons {
  code('M8 7l-5 5 5 5M16 7l5 5-5 5M13.5 5l-3 14'),
  design('M4 20l1-4L16 5l3 3L8 19zM13.5 7.5l3 3M14 20h6'),
  work('M4 8h16v11H4zM9 8V5h6v3M4 13h16'),
  camp('M4 10v4h3l9 4V6l-9 4zM8 14l1 5h2l-1-4M19.5 10a3 3 0 0 1 0 4'),
  bank('M4 9l 8-5 8 5zM6 9v8M10 9v8M14 9v8M18 9v8M4 20h16'),
  people('M5.8 8a3.2 3.2 0 1 0 6.4 0a3.2 3.2 0 1 0 -6.4 0zM3 19c.4-3.6 2.7-5.5 6-5.5s5.600 1.900 6 5.500M15.500 5.200a3 3 0 0 1 0 5.600M17.500 14c2 .7 3.200 2.400 3.500 5'),
  user('M8.2 8a3.8 3.8 0 1 0 7.6 0a3.8 3.8 0 1 0 -7.6 0zM4.500 20c.5-4.200 3.300-6.500 7.500-6.500s7 2.300 7.500 6.500'),
  help('M3 12a9 9 0 1 0 18 0a9 9 0 1 0 -18 0zM9.500 9.500a2.500 2.500 0 1 1 3.700 2.200c-.8.4-1.200.9-1.200 1.800M12 16.700v.1'),
  theme('M20 14.500A8.500 8.500 0 0 1 9.500 4 8.500 8.500 0 1 0 20 14.500z'),
  search('M4.5 11a6.5 6.5 0 1 0 13 0a6.5 6.5 0 1 0 -13 0zM16 16l 4.500 4.500'),
  next('M9 5l 7 7-7 7'),
  down('M5 9l 7 7 7-7'),
  close('M6 6l12 12M18 6 6 18'),
  check('M5 12.500l 4.500 4.500L19 7.500'),
  warn('M3 12a9 9 0 1 0 18 0a9 9 0 1 0 -18 0zM12 7.500v5.500M12 16.300v.1'),
  clock('M3 12a9 9 0 1 0 18 0a9 9 0 1 0 -18 0zM12 7v5.300l3.500 2'),
  eye('M2.500 12S6 5.500 12 5.500 21.500 12 21.500 12 18 18.500 12 18.500 2.500 12 2.500 12zM9 12a3 3 0 1 0 6 0a3 3 0 1 0 -6 0z'),
  mic('M12 3h0a3 3 0 0 1 3 3v5a3 3 0 0 1 -3 3h0a3 3 0 0 1 -3 -3v-5a3 3 0 0 1 3 -3zM5.500 11.500a6.500 6.500 0 0 0 13 0M12 18v3'),
  text('M5 6h14M5 11h14M5 16h8'),
  cam('M3 7h12v10H3zM15 11l6-3v8l-6-3'),
  dot('M9 12a3 3 0 1 0 6 0a3 3 0 1 0 -6 0z'),
  pdf('M6 3h8l4 4v14H6zM14 3v4h4M9 12h6M9 16h6'),
  stop('M8 6h8a2 2 0 0 1 2 2v8a2 2 0 0 1 -2 2h-8a2 2 0 0 1 -2 -2v-8a2 2 0 0 1 2 -2z'),
  swap('M9 5.500 10.200 4h3.600L15 5.500h4.500a1.500 1.500 0 0 1 1.500 1.500v11a1.500 1.500 0 0 1-1.500 1.500h-15A1.500 1.500 0 0 1 3 18V7a1.500 1.500 0 0 1 1.500-1.500zM8 11.500h7.500L13.500 9.500M16 14.500H8.500l2 2'),
  camoff('M8 7h7v7M15 11l6-3v8l-3-1.500M12 17H3V7M3 3l18 18'),
  back('M19 12H5M11 6l-6 6 6 6'),
  sun('M8.2 12a3.8 3.8 0 1 0 7.6 0a3.8 3.8 0 1 0 -7.6 0zM12 3.500v1.500M12 19v1.500M3.500 12H5M19 12h1.500M6 6l1 1M17 17l1 1M18 6l-1 1M7 17l-1 1'),
  out('M14 4H5v16h9M10 12h10M16.500 8.500 20 12l-3.500 3.500'),
  pause('M9 6.500v11M15 6.500v11'),
  play('M8 5.500v13l10.500-6.500z'),
  target('M3.5 12a8.5 8.5 0 1 0 17 0a8.5 8.5 0 1 0 -17 0zM8 12a4 4 0 1 0 8 0a4 4 0 1 0 -8 0zM12 12v.1'),
  link('M3.5 6a2.5 2.5 0 1 0 5 0a2.5 2.5 0 1 0 -5 0zM15.5 18a2.5 2.5 0 1 0 5 0a2.5 2.5 0 1 0 -5 0zM8.500 6H15a3 3 0 0 1 3 3v6.500'),
  bars('M5 19v-6M10 19V9M15 19v-8M20 19V5'),
  zoom('M4.5 11a6.5 6.5 0 1 0 13 0a6.5 6.5 0 1 0 -13 0zM16 16l 4.500 4.500M8.500 11h5M11 8.500v5'),
  book('M12 6.500C10 5 7 4.500 4 5v13c3-.5 6 0 8 1.500 2-1.500 5-2 8-1.500V5c-3-.5-6 0-8 1.500zM12 6.500v13'),
  shield('M12 3.500 5 6v5.500c0 4.500 3 7.500 7 9 4-1.500 7-4.500 7-9V6z'),
  wave('M4 11v2M8 8v8M12 5v14M16 8v8M20 11v2'),
  split('M12 3.500a8.500 8.500 0 1 0 8.500 8.500H12zM15.500 4.300a8.500 8.500 0 0 1 4.200 4.200h-4.200z'),
  peak('M3 18c4 0 5-11 9-11s5 11 9 11'),
  bal('M3 12h4l2-3 3 6 3-6 2 3h4'),
  frame('M4 8V4h4M16 4h4v4M20 16v4h-4M8 20H4v-4'),
  talk('M5 5h14v10h-8l-4 4v-4H5z');

  const AppIcons(this.data);

  /// The icon of a job category, by a word of its name; the first that matches wins.
  static AppIcons forCategory(String name) {
    final plain = plainText(name);
    for (final (words, icon) in _categoryWords) {
      if (words.any(plain.contains)) return icon;
    }
    return work;
  }

  static const _categoryWords = [
    (['software', 'enginy', 'desenvolup', 'devops', 'cloud'], code),
    (['disseny', 'ux'], design),
    (['marketing', 'marqueting', 'vend', 'comercial'], camp),
    (['financ', 'comptab'], bank),
    (['recurs', 'humans', 'projecte', 'client'], people),
    (['ciberseg', 'seguretat'], shield),
    (['dades'], bars),
    (['legal', 'compliance', 'assessor'], bal),
    (['logist', 'operacions'], swap),
  ];

  /// SVG path data (commands M L H V C S A Z, absolute and relative).
  final String data;
}

const _accented = {'à': 'a', 'á': 'a', 'è': 'e', 'é': 'e', 'í': 'i', 'ï': 'i', 'ò': 'o', 'ó': 'o', 'ú': 'u', 'ü': 'u', 'ç': 'c'};

/// Lower case without the accents of Catalan, to match what people type: also accents sent as separate marks.
String plainText(String text) => text
    .toLowerCase()
    .replaceAll(RegExp('[\u0300-\u036f]'), '')
    .replaceAllMapped(RegExp('[${_accented.keys.join()}]'), (m) => _accented[m[0]]!);

class AppIcon extends StatelessWidget {
  final AppIcons icon;
  final double size;
  final double stroke;
  final Color? color;

  const AppIcon(this.icon, {super.key, this.size = 20, this.stroke = 1.6, this.color});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        // Keeps its size in a parent that stretches it.
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: CustomPaint(
            size: Size.square(size),
            painter: _IconPainter(icon, stroke, color ?? IconTheme.of(context).color!),
          ),
        ),
      );
}

class _IconPainter extends CustomPainter {
  final AppIcons icon;
  final double stroke;
  final Color color;

  const _IconPainter(this.icon, this.stroke, this.color);

  static final _paths = <AppIcons, Path>{};

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    canvas.drawPath(
      _paths.putIfAbsent(icon, () => parseSvgPath(icon.data)),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_IconPainter old) => old.icon != icon || old.stroke != stroke || old.color != color;
}

/// Parses the subset of SVG path data used by [AppIcons].
Path parseSvgPath(String data) {
  final path = Path();
  final tokens = RegExp(r'[a-zA-Z]|-?(?:\d+\.?\d*|\.\d+)').allMatches(data).map((m) => m[0]!).toList();
  var i = 0;
  var cmd = '';
  var at = Offset.zero, start = Offset.zero, control = Offset.zero;
  double next() => double.parse(tokens[i++]);
  while (i < tokens.length) {
    if (RegExp('[a-zA-Z]').hasMatch(tokens[i])) cmd = tokens[i++];
    final rel = cmd == cmd.toLowerCase();
    Offset point() => Offset(next(), next()) + (rel ? at : Offset.zero);
    switch (cmd.toUpperCase()) {
      case 'M':
        at = start = point();
        path.moveTo(at.dx, at.dy);
        cmd = rel ? 'l' : 'L'; // further pairs are lines
      case 'L':
        at = point();
        path.lineTo(at.dx, at.dy);
      case 'H':
        at = Offset(next() + (rel ? at.dx : 0), at.dy);
        path.lineTo(at.dx, at.dy);
      case 'V':
        at = Offset(at.dx, next() + (rel ? at.dy : 0));
        path.lineTo(at.dx, at.dy);
      case 'C' || 'S':
        final a = cmd.toUpperCase() == 'C' ? point() : at * 2 - control;
        final b = point();
        final to = point();
        path.cubicTo(a.dx, a.dy, b.dx, b.dy, to.dx, to.dy);
        control = b;
        at = to;
      case 'A':
        final radius = Radius.elliptical(next(), next());
        final rotation = next();
        final large = next() == 1;
        final sweep = next() == 1;
        at = point();
        path.arcToPoint(at, radius: radius, rotation: rotation, largeArc: large, clockwise: sweep);
      case 'Z':
        path.close();
        at = start;
      default:
        throw FormatException('Unsupported path command', cmd);
    }
    if (!'CS'.contains(cmd.toUpperCase())) control = at;
  }
  return path;
}
