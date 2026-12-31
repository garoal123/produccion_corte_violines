import 'package:flutter/material.dart';

import 'package:production_capture/logic/record_checker.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/modules/capture/capture_controller.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/app_icon.dart';
import 'package:production_capture/widgets/common.dart';

/// Registro en pantalla, flechas para cambiar y datos del encabezado.
class CaptureHeader extends StatelessWidget {
  const CaptureHeader(this.c, {super.key});
  final CaptureController c;

  bool get _inspection => c.format.isInspection;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(horizontal: _inspection ? 16 : 24, vertical: _inspection ? 12 : 16),
        decoration:
            BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16), boxShadow: AppShadows.card),
        child: Row(children: [
          _arrow(AppIcons.previous, 'Registro anterior', c.previousRecord),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: BoxConstraints(minWidth: _inspection ? 158 : 150, maxWidth: 230),
            child: Column(children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(c.nameOf(c.record, c.index), style: appText(22, 30, weight: w700, color: AppColors.navy)),
              ),
              c.isNew
                  ? const StatusBadge('EN CAPTURA', BadgeTone.warning, strong: true)
                  : StatusBadge(
                      '${c.noun.pick('Guardado', 'Guardada')} ${c.record.time} · editando'.toUpperCase(), BadgeTone.ok,
                      strong: true),
            ]),
          ),
          const SizedBox(width: 8),
          _arrow(AppIcons.next, 'Registro siguiente', c.nextRecord),
          SizedBox(width: _inspection ? 16 : 24),
          Expanded(
            child: MediaQuery.sizeOf(context).width > 1100
                ? c.format.header.length > 4
                    ? _rows()
                    : Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: _inspection ? 12 : 16, children: [
                    for (final (i, h) in c.format.header.indexed)
                      Expanded(
                        flex: _inspection
                            ? const [135, 70, 110, 110][i % 4]
                            : switch (h.source) { HeaderSource.equipment => 135, HeaderSource.group => 75, _ => 100 },
                        child: _item(h),
                      ),
                  ])
                : AutoGrid(minWidth: 130, children: [for (final h in c.format.header) _item(h)]),
          ),
        ]),
      );

  /// Con muchos datos van en dos filas.
  Widget _rows() {
    final items = c.format.header, half = (items.length + 1) ~/ 2;
    Widget row(List<HeaderItem> list) => Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
          for (final h in list) Expanded(child: _item(h)),
          for (var i = list.length; i < half; i++) const Expanded(child: SizedBox()),
        ]);
    return Column(spacing: 8, children: [row(items.sublist(0, half)), row(items.sublist(half))]);
  }

  Widget _arrow(IconShape icon, String label, VoidCallback onTap) => Tappable(
        onTap: onTap,
        label: label,
        color: AppColors.card,
        border: const BorderSide(color: AppColors.borderStrong, width: 2),
        child: SizedBox.square(dimension: 48, child: Center(child: AppIcon(icon.withStroke(2.4), size: 22, color: AppColors.navy))),
      );

  Widget _item(HeaderItem h) {
    final options = c.optionsOf(h);
    final failed = c.errors.any((e) => e.fieldIds.contains(h.id));
    final value = c.headerValue(h);
    // Lo que se toca mide 44 px y no 40: la diferencia sale del espacio.
    final spacing = h.editable || options != null ? 0.0 : 4.0;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: spacing, children: [
      Text(h.label.toUpperCase(),
          style: appText(11, 14, weight: w700, color: AppColors.navy).copyWith(letterSpacing: .4)),
      if (h.editable && options == null)
        _editable(h, value)
      else if (options == null)
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Row(spacing: 4, children: [
            const AppIcon(AppIcons.lock, size: 14, color: AppColors.inkMuted),
            // Un código no se parte: se encoge si no cabe.
            Expanded(
              child: value.contains(' ')
                  ? Text(value, style: appText(13, 18, weight: w600, color: AppColors.navy))
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(value, style: appText(13, 18, weight: w600, color: AppColors.navy)),
                    ),
            ),
          ]),
        )
      else
        Container(
          height: kTouch,
          padding: const EdgeInsets.only(left: 12, right: 10),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: failed ? AppColors.error : AppColors.borderStrong, width: 2),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              key: ValueKey('choice-${h.id}'),
              value: value.isEmpty ? null : value,
              hint: FittedBox(fit: BoxFit.scaleDown, child: Text(options.isEmpty ? 'Sin líderes' : 'Elegir', maxLines: 1)),
              isExpanded: true,
              isDense: false,
              icon: const Padding(
                padding: EdgeInsets.only(left: 6),
                child: AppIcon(AppIcons.down, size: 13, color: AppColors.navy),
              ),
              borderRadius: BorderRadius.circular(12),
              style: appText(15, 20, weight: w600, color: AppColors.navy).copyWith(fontFamily: 'Nunito Sans'),
              items: [
                // Lo ya elegido se ve aunque haya salido de la lista.
                for (final o in {...options, if (value.isNotEmpty) value})
                  DropdownMenuItem(value: o, child: FittedBox(fit: BoxFit.scaleDown, child: Text(o, maxLines: 1))),
              ],
              onChanged: (v) => c.setHeader(h, v!),
            ),
          ),
        ),
    ]);
  }

  /// Permite cortar «OP-48190» después del guion.
  static String _breakable(String v) => v.replaceAll('-', '-\u200b');

  /// Dato de la orden que se corrige con el teclado.
  Widget _editable(HeaderItem h, String value) {
    final target = InputTarget.header(h.id);
    final on = c.target == target;
    return Tappable(
      key: ValueKey('header-${h.id}'),
      onTap: () => c.focus(target),
      label: 'Editar ${h.label}: $value',
      radius: 10,
      color: AppColors.card,
      border: BorderSide(
          color: on
              ? AppColors.violet
              : c.errors.any((e) => e.target == target)
                  ? AppColors.error
                  : AppColors.borderStrong,
          width: 2),
      shadow: on ? AppShadows.focusSmall : null,
      padding: const EdgeInsets.only(left: 10, right: 6),
      child: Row(spacing: 2, children: [
        Expanded(
          child: Text(value.isEmpty ? 'Capturar' : _breakable(value),
              style: appText(15, 20, weight: w600, color: AppColors.navy)),
        ),
        const AppIcon(AppIcons.edit, size: 14, color: AppColors.ink),
      ]),
    );
  }
}
