import 'package:flutter/material.dart';

import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/modules/capture/capture_controller.dart';
import 'package:production_capture/modules/capture/side_panel_header.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/common.dart';

/// Lee la etiqueta de un rollo y confirma los datos antes de usarlos.
///
/// Pendiente: la cámara y la lectura real. Hoy muestra una etiqueta dibujada y
/// devuelve siempre los mismos datos de ejemplo.
class LabelScanner extends StatelessWidget {
  const LabelScanner(this.c, {super.key});
  final CaptureController c;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: AppColors.keyboard,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
            SidePanelHeader('Escanear etiqueta', onClose: () => c.setScan(ScanStep.closed)),
            ...c.scan == ScanStep.camera ? _camera() : _result(),
          ]),
        ),
      );

  List<Widget> _camera() => [
        Expanded(
          child: Column(children: [
            Flexible(
              child: AspectRatio(
                aspectRatio: 1,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: CustomPaint(
                    foregroundPainter: const _FramePainter(),
                    child: ColoredBox(
                      color: const Color(0xFF14151C),
                      child: FractionallySizedBox(widthFactor: .86, heightFactor: .6, child: _SampleLabel(c.label)),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text('Acerca la etiqueta del rollo hasta que llene el recuadro.',
                textAlign: TextAlign.center, style: appText(15, 21, color: AppColors.navy)),
          ]),
        ),
        AppButton('Leer etiqueta', tone: ButtonTone.success, expand: true, onTap: () => c.setScan(ScanStep.read)),
        AppButton('Capturar a mano',
            tone: ButtonTone.outline, expand: true, onTap: () => c.setScan(ScanStep.closed)),
      ];

  List<Widget> _result() {
    final l = c.label;
    return [
      Expanded(
        child: Container(
          decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(14)),
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Text('${l['code']} · ${l['description']}',
                style: appText(17, 23, weight: w700, color: AppColors.navy)),
            Text('Confirma los datos antes de usarlos', style: appText(14, 20)),
            const SizedBox(height: 8),
            for (final f in c.labelFields)
              if (f.type != FieldType.sap) ...[
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.border))),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    spacing: 12,
                    children: [
                      Expanded(child: Text(f.label, style: appText(14, 24))),
                      Text(c.labelText(f), style: appText(20, 26, weight: w700, color: AppColors.navy)),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                'Orden de origen ${l['order']} · Máquina ${l['machine']} · P.B. ${l['gross_weight']} kg · '
                'Tara ${l['tare']} kg',
                style: appText(13, 19),
              ),
            ),
            for (final w in c.labelWarnings) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(color: AppColors.warningSoft, borderRadius: BorderRadius.circular(10)),
                child: Text(w, style: appText(14, 20, color: AppColors.navy)),
              ),
            ],
          ]),
        ),
      ),
      AppButton('Usar estos datos', tone: ButtonTone.success, expand: true, onTap: c.useLabel),
      AppButton('Volver a leer', tone: ButtonTone.outline, expand: true, onTap: () => c.setScan(ScanStep.camera)),
    ];
  }
}

/// Etiqueta dibujada con los datos de ejemplo, en lugar de la cámara.
class _SampleLabel extends StatelessWidget {
  const _SampleLabel(this.label);
  final RollLabel label;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: const Color(0xFFF4F1E8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FittedBox(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final (name, key) in const [('CÓDIGO', 'code'), ('LOTE', 'lot'), ('ORDEN', 'order')]) ...[
                Text('$name  ${label[key]}', style: appText(14, 20, weight: w700, color: Colors.black)),
                const SizedBox(width: 230, height: 22, child: CustomPaint(painter: _BarsPainter())),
                const SizedBox(height: 6),
              ],
              Text('P.N. ${label['net_weight']} kg    ${label['length_yards']} ${label['unit']}',
                  style: appText(14, 20, weight: w700, color: Colors.black)),
            ]),
          ),
        ),
      );
}

class _BarsPainter extends CustomPainter {
  const _BarsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const widths = <double>[2, 1, 3, 1, 1, 2, 1, 3, 2, 1];
    final paint = Paint()..color = Colors.black;
    var x = 0.0;
    for (var i = 0; x < size.width; i++) {
      final w = widths[(i * 7 + i ~/ 3) % widths.length];
      if (i.isEven) canvas.drawRect(Rect.fromLTWH(x, 0, w, size.height), paint);
      x += w + 1;
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) => false;
}

/// Recuadro blanco con lo demás oscurecido y la línea de lectura.
class _FramePainter extends CustomPainter {
  const _FramePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final frame = RRect.fromLTRBR(size.width * .03, size.height * .15, size.width * .97, size.height * .85,
        const Radius.circular(12));
    canvas
      ..drawPath(
          Path.combine(PathOperation.difference, Path()..addRect(Offset.zero & size), Path()..addRRect(frame)),
          Paint()..color = const Color(0x610A0A1E))
      ..drawRRect(
          frame.deflate(1.5),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = Colors.white)
      ..drawRect(Rect.fromLTWH(size.width * .1, size.height * .5, size.width * .8, 2),
          Paint()..color = AppColors.error);
  }

  @override
  bool shouldRepaint(_FramePainter old) => false;
}
