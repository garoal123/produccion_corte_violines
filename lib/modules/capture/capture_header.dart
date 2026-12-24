import 'package:flutter/material.dart';

import 'package:production_capture/logic/record_checker.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/modules/capture/capture_controller.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/common.dart';

/// Registro en pantalla, flechas para cambiar y datos del encabezado.
class CaptureHeader extends StatelessWidget {
  const CaptureHeader(this.c, {super.key});
  final CaptureController c;

  bool get _inspection => c.format.isInspection;

  @override
  Widget build(BuildContext context) => Container(
        padding: _inspection
            ? const EdgeInsets.symmetric(horizontal: 16, vertical: 12)
            : const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration:
            BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16), boxShadow: AppShadows.card),
        child: Row(children: [
          _arrow(Icons.chevron_left_rounded, 'Registro anterior', c.previousRecord),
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
          _arrow(Icons.chevron_right_rounded, 'Registro siguiente', c.nextRecord),
          SizedBox(width: _inspection ? 16 : 24),
          Expanded(
            child: MediaQuery.sizeOf(context).width > 1100
                ? Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: _inspection ? 12 : 16, children: [
                    for (final (i, h) in c.format.header.indexed)
                      Expanded(flex: _inspection ? const [135, 70, 110, 110][i % 4] : 1, child: _item(h)),
                  ])
                : AutoGrid(minWidth: 130, children: [for (final h in c.format.header) _item(h)]),
          ),
        ]),
      );

  Widget _arrow(IconData icon, String label, VoidCallback onTap) => Tappable(
        onTap: onTap,
        label: label,
        color: AppColors.card,
        border: const BorderSide(color: AppColors.borderStrong, width: 2),
        child: SizedBox.square(dimension: 48, child: Icon(icon, size: 28, color: AppColors.navy)),
      );

  Widget _item(HeaderItem h) {
    final options = switch (h.source) {
      HeaderSource.equipment => c.equipmentOptions,
      HeaderSource.group => c.configuration.groups,
      _ => null,
    };
    final value = c.headerValue(h);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 4, children: [
      Text(h.label.toUpperCase(),
          style: appText(11, 14, weight: w700, color: AppColors.navy).copyWith(letterSpacing: .4)),
      if (h.editable)
        _editable(h, value)
      else if (options == null)
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Row(spacing: 4, children: [
            const Icon(Icons.lock_outline_rounded, size: 14, color: AppColors.inkMuted),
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
          padding: const EdgeInsets.only(left: 12, right: 4),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.borderStrong, width: 2),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              isDense: false,
              icon: const Icon(Icons.expand_more_rounded, size: 20, color: AppColors.navy),
              borderRadius: BorderRadius.circular(12),
              style: appText(15, 20, weight: w600, color: AppColors.navy).copyWith(fontFamily: 'Nunito Sans'),
              items: [
                for (final o in options)
                  DropdownMenuItem(value: o, child: Text(o, maxLines: 1, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => c.setHeader(h.source, v!),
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
      border: BorderSide(color: on ? AppColors.violet : AppColors.borderStrong, width: 2),
      shadow: on ? AppShadows.focusSmall : null,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Row(spacing: 4, children: [
        Expanded(
          child: Text(value.isEmpty ? 'Capturar' : _breakable(value),
              style: appText(15, 20, weight: w600, color: AppColors.navy)),
        ),
        const Icon(Icons.edit_outlined, size: 14, color: AppColors.ink),
      ]),
    );
  }
}
