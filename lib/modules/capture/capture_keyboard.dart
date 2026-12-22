import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:production_capture/logic/record_checker.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/modules/capture/capture_controller.dart';
import 'package:production_capture/services/shift_service.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/common.dart';
import 'package:production_capture/widgets/key_button.dart';

/// Teclado propio en el tercio lateral: numérico (entero, decimal, fracción y
/// hora) o de texto, según el campo.
class CaptureKeyboard extends StatelessWidget {
  const CaptureKeyboard(this.c, {super.key});
  final CaptureController c;

  @override
  Widget build(BuildContext context) {
    final field = c.keyboardField;
    return ColoredBox(
      color: AppColors.keyboard,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
          _tools(field),
          _display(field),
          Expanded(child: field.isText ? _TextKeys(c) : _NumberKeys(c, field.type)),
        ]),
      ),
    );
  }

  Widget _tools(KeyboardField field) {
    final side = Get.find<ShiftService>().keyboardOnLeft;
    Widget tool(IconData icon, String label, VoidCallback onTap) => Tappable(
          onTap: onTap,
          color: AppColors.card,
          border: const BorderSide(color: AppColors.navy),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
            Icon(icon, size: 18, color: AppColors.navy),
            Text(label, style: appText(13, 18, weight: w700, color: AppColors.navy)),
          ]),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8, children: [
      Text(field.isText ? 'TECLADO ALFANUMÉRICO' : 'TECLADO NUMÉRICO',
          style: appText(13, 18, weight: w700, color: AppColors.navy).copyWith(letterSpacing: .5)),
      Wrap(spacing: 8, runSpacing: 8, children: [
        Obx(() => tool(Icons.swap_horiz_rounded, side.value ? 'Pasar a la derecha' : 'Pasar a la izquierda',
            () => side.value = !side.value)),
        tool(Icons.close_rounded, 'Ocultar', c.closeKeyboard),
      ]),
    ]);
  }

  Widget _display(KeyboardField field) {
    final hint = switch (field.type) {
      FieldType.fraction => 'Pulgadas: entero y fracción, por ejemplo 42 ½',
      FieldType.decimal => 'Número con decimales, por ejemplo 182.5',
      FieldType.time => 'Hora en formato de 24 h, por ejemplo 09:30',
      FieldType.text => 'Teclado de texto: ⇧ mayúscula, ´ acentúa la siguiente vocal',
      _ => 'Solo números enteros',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.violet, width: 2),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(field.label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: appText(13, 17, weight: w700, color: AppColors.navy)),
        if (field.isText)
          SizedBox(
            height: 72,
            child: SingleChildScrollView(
              reverse: true, // siempre se ve lo último que se escribió
              child: Container(
                constraints: const BoxConstraints(minHeight: 72),
                alignment: Alignment.topLeft,
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(text: c.typed),
                    const WidgetSpan(alignment: PlaceholderAlignment.middle, child: _Caret()),
                  ]),
                  style: appText(17, 24, color: AppColors.navy),
                ),
              ),
            ),
          )
        else
          Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(c.typed.isEmpty ? '—' : c.typed,
                    key: const ValueKey('kb-value'), style: appText(34, 44, weight: w700, color: AppColors.navy)),
              ),
            ),
            Text(field.unit, style: appText(16, 22, weight: w700)),
          ]),
        Text(hint, style: appText(12, 16)),
      ]),
    );
  }
}

class _Caret extends StatefulWidget {
  const _Caret();

  @override
  State<_Caret> createState() => _CaretState();
}

class _CaretState extends State<_Caret> with SingleTickerProviderStateMixin {
  late final _blink = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat();

  @override
  void dispose() {
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _blink.drive(CurveTween(curve: const Threshold(.5))).drive(Tween(begin: 1, end: 0)),
        child: Container(width: 2, height: 20, margin: const EdgeInsets.only(left: 2), color: AppColors.violet),
      );
}

/// Teclas cuadradas: el lado sale del espacio disponible, con tope de 96 px.
class _NumberKeys extends StatelessWidget {
  const _NumberKeys(this.c, this.type);
  final CaptureController c;
  final FieldType type;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        const gap = 8.0;
        final k = math.min(math.min((box.maxWidth - 3 * gap) / 4, (box.maxHeight - 4 * gap) / 5), 96.0);
        final fraction = type == FieldType.fraction, time = type == FieldType.time;
        Widget key(String label, VoidCallback? onTap,
                {KeyTone tone = KeyTone.normal, String? say, IconData? icon, double size = 26, int span = 1}) =>
            SizedBox(
              width: k * span + gap * (span - 1),
              height: k,
              child: KeyButton(label, onTap,
                  key: ValueKey('key-$label'), tone: tone, semantics: say, icon: icon, fontSize: size),
            );
        Widget digit(String d) => key(d, () => c.typeDigit(d));
        Widget part(String label, String value, String say) =>
            key(label, fraction ? () => c.typeFraction(value) : null, say: say, size: 22);
        final rows = [
          [
            digit('7'), digit('8'), digit('9'), //
            key('⌫', c.backspace, tone: KeyTone.function, say: 'Borrar', icon: Icons.backspace_outlined),
          ],
          [
            digit('4'), digit('5'), digit('6'), //
            time
                ? key(':', c.typeColon, say: 'Dos puntos', size: 22)
                : key('/', fraction ? c.typeSlash : null, say: 'Diagonal', size: 22),
          ],
          [digit('1'), digit('2'), digit('3'), part('½', '1/2', 'Un medio')],
          [
            key('.', type == FieldType.decimal ? c.typePoint : null, say: 'Punto decimal'),
            digit('0'),
            part('¼', '1/4', 'Un cuarto'),
            part('¾', '3/4', 'Tres cuartos'),
          ],
          [
            key('Limpiar', c.clear, tone: KeyTone.function, size: 16),
            key('Espacio', fraction ? c.typeSpace : null, tone: KeyTone.function, size: 16),
            key('Siguiente →', c.nextField, tone: KeyTone.confirm, say: 'Siguiente', size: 18, span: 2),
          ],
        ];
        return Center(
          child: Column(mainAxisSize: MainAxisSize.min, spacing: gap, children: [
            for (final r in rows) Row(mainAxisSize: MainAxisSize.min, spacing: gap, children: r),
          ]),
        );
      });
}

/// Teclado de texto. Diez teclas no caben a 44 px de ancho en un tercio de la
/// pantalla, así que se compensa con más alto.
class _TextKeys extends StatelessWidget {
  const _TextKeys(this.c);
  final CaptureController c;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        const gap = 5.0;
        final h = math.min((box.maxHeight - 4 * gap) / 5, 60.0);
        final upper = c.upperCase;
        Widget slot(Widget key, [int flex = 1]) => Expanded(flex: flex, child: SizedBox(height: h, child: key));
        Widget letter(String ch) {
          final label = upper ? ch.toUpperCase() : ch;
          return slot(KeyButton(label, () => c.typeText(ch), key: ValueKey('key-$ch'), fontSize: 19, radius: 8));
        }

        Widget fn(String label, VoidCallback onTap, String say, {bool active = false, IconData? icon, int flex = 1}) =>
            slot(
              KeyButton(label, onTap,
                  key: ValueKey('key-$say'),
                  tone: KeyTone.function,
                  semantics: say,
                  active: active,
                  icon: icon,
                  fontSize: 16,
                  radius: 8),
              flex,
            );
        final rows = [
          for (final r in ['1234567890', 'qwertyuiop', 'asdfghjklñ']) [for (final ch in r.split('')) letter(ch)],
          [
            fn('⇧', c.toggleShift, 'Mayúscula', active: upper, icon: Icons.arrow_upward_rounded),
            for (final ch in 'zxcvbnm'.split('')) letter(ch),
            fn('´', c.toggleAccent, 'Acento', active: c.accentKey),
            fn('⌫', c.backspace, 'Borrar', icon: Icons.backspace_outlined),
          ],
          [
            letter(','), letter('.'), letter('-'), //
            fn('Espacio', () => c.typeText(' '), 'Espacio', flex: 4),
            slot(
              KeyButton(c.target?.kind == TargetKind.notes ? 'Listo' : 'Siguiente', c.nextField,
                  key: const ValueKey('key-next'), tone: KeyTone.confirm, fontSize: 17, radius: 8),
              3,
            ),
          ],
        ];
        return Center(
          child: Column(mainAxisSize: MainAxisSize.min, spacing: gap, children: [
            for (final r in rows) Row(spacing: gap, children: r),
          ]),
        );
      });
}
