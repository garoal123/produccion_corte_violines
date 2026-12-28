import 'package:flutter/material.dart';

/// Trazo de un icono del prototipo, con los comandos de un `path` de SVG.
class IconShape {
  const IconShape(this.path, this.stroke, {this.box = 24});
  final String path;

  /// Grosor de la línea, en unidades del dibujo.
  final double stroke;

  /// Lado del cuadro en que está dibujado.
  final double box;

  IconShape withStroke(double stroke) => IconShape(path, stroke, box: box);
}

/// Los iconos de la app de tableta, tal como están en el prototipo.
abstract final class AppIcons {
  static const home = IconShape('M4 11.5 12 5l8 6.5V20h-5.5v-5h-5v5H4z', 2);
  static const keyboard = IconShape(
      'M5 6h14a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2z'
      'M7 10h2M11 10h2M15 10h2M8 14h8',
      2);
  static const format = IconShape(
      'M9 4h14a2 2 0 0 1 2 2v20a2 2 0 0 1-2 2H9a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2z'
      'M11 10h10M11 15h10M11 20h6',
      1.6,
      box: 32);
  static const factory = IconShape('M3 20V9l5 3V9l5 3V5h4l1 7h3v8zM7 16h2M12 16h2M17 16h1', 1.8);
  static const next = IconShape('m9 6 6 6-6 6', 2.2);
  static const previous = IconShape('m15 6-6 6 6 6', 2.2);
  static const down = IconShape('M3 8l9 9 9-9', 3.6);
  static const done = IconShape('M5 12l4 4 10-10', 2.2);
  static const check = IconShape('m5 12 5 5 9-10', 2.2);
  static const alert = IconShape('M3.5 12a8.5 8.5 0 1 1 17 0a8.5 8.5 0 1 1-17 0zM12 7.5v5.5M12 15.5v1.8', 2);
  static const clock = IconShape('M3.5 12a8.5 8.5 0 1 1 17 0a8.5 8.5 0 1 1-17 0zM12 7v5l3 2', 1.8);
  static const sync = IconShape('M4 12a8 8 0 0 1 14-5.3M20 12a8 8 0 0 1-14 5.3M18 3v4h-4M6 21v-4h4', 1.8);
  static const upload = IconShape('M12 16V5M7.5 9.5 12 5l4.5 4.5M5 19h14', 1.8);
  static const add = IconShape('M12 5v14M5 12h14', 2.2);
  static const swap = IconShape('M7 7h11l-3-3M17 17H6l3 3', 2);
  static const close = IconShape('M6 6l12 12M18 6 6 18', 2);
  static const lock = IconShape(
      'M7 11h10a2 2 0 0 1 2 2v5a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2v-5a2 2 0 0 1 2-2z'
      'M8 11V8a4 4 0 0 1 8 0v3',
      2);
  static const edit = IconShape('M4 20h4L19 9l-4-4L4 16z', 2);
  static const scan = IconShape(
      'M4 8V5a1 1 0 0 1 1-1h3M16 4h3a1 1 0 0 1 1 1v3M20 16v3a1 1 0 0 1-1 1h-3M8 20H5a1 1 0 0 1-1-1v-3'
      'M8 8v8M11 8v8M14 8v8M16.5 8v8',
      2.4);
  static const history = IconShape('M4 12a8 8 0 1 0 3-6.2M4 4v4h4', 2.4);

  // Las teclas que en el prototipo son letras de otra fuente.
  static const shift = IconShape('M12 4l8 8h-4v7H8v-7H4z', 1.8);
  static const backspace = IconShape('M9 6h12v12H9L3 12zM12 9.5l5 5M17 9.5l-5 5', 1.8);
}

class AppIcon extends StatelessWidget {
  const AppIcon(this.shape, {super.key, required this.size, required this.color});
  final IconShape shape;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _IconPainter(shape, color));
}

class _IconPainter extends CustomPainter {
  const _IconPainter(this.shape, this.color);
  final IconShape shape;
  final Color color;

  static final _paths = <String, Path>{};

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / shape.box);
    canvas.drawPath(
      _paths[shape.path] ??= parseIconPath(shape.path),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = shape.stroke,
    );
  }

  @override
  bool shouldRepaint(_IconPainter old) => old.shape != shape || old.color != color;
}

/// Convierte los comandos M, L, H, V, A y Z (absolutos o relativos) en un
/// [Path]. Es lo único que usan los iconos.
Path parseIconPath(String source) {
  final tokens = [
    for (final m in RegExp(r'[A-Za-z]|-?(?:\d+\.?\d*|\.\d+)').allMatches(source)) m[0]!,
  ];
  final path = Path();
  var i = 0, command = '';
  var at = Offset.zero, start = Offset.zero;
  double number() => double.parse(tokens[i++]);
  while (i < tokens.length) {
    if (RegExp('[A-Za-z]').hasMatch(tokens[i])) command = tokens[i++];
    final relative = command == command.toLowerCase();
    final origin = relative ? at : Offset.zero;
    switch (command.toUpperCase()) {
      case 'M':
        at = start = origin + Offset(number(), number());
        path.moveTo(at.dx, at.dy);
        command = relative ? 'l' : 'L'; // los puntos que siguen son líneas
      case 'L':
        at = origin + Offset(number(), number());
        path.lineTo(at.dx, at.dy);
      case 'H':
        at = Offset(origin.dx + number(), at.dy);
        path.lineTo(at.dx, at.dy);
      case 'V':
        at = Offset(at.dx, origin.dy + number());
        path.lineTo(at.dx, at.dy);
      case 'A':
        final radius = Radius.elliptical(number(), number());
        final rotation = number(), large = number() == 1, clockwise = number() == 1;
        at = origin + Offset(number(), number());
        path.arcToPoint(at, radius: radius, rotation: rotation, largeArc: large, clockwise: clockwise);
      case 'Z':
        path.close();
        at = start;
      default:
        throw FormatException('Comando de icono no soportado', source);
    }
  }
  return path;
}
