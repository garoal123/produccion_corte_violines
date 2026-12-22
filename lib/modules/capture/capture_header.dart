import 'package:flutter/material.dart';

import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/modules/capture/capture_controller.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/common.dart';

/// Registro en pantalla, flechas para cambiar y datos del encabezado.
class CaptureHeader extends StatelessWidget {
  const CaptureHeader(this.c, {super.key});
  final CaptureController c;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration:
            BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16), boxShadow: AppShadows.card),
        child: Row(children: [
          _arrow(Icons.chevron_left_rounded, 'Registro anterior', c.previousRecord),
          const SizedBox(width: 8),
          SizedBox(
            width: 150,
            child: Column(spacing: 4, children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(c.nameOf(c.record, c.index), style: appText(22, 28, weight: w700, color: AppColors.navy)),
              ),
              c.isNew
                  ? const StatusBadge('EN CAPTURA', BadgeTone.warning)
                  : StatusBadge('EDITANDO · ${c.record.time}', BadgeTone.ok),
            ]),
          ),
          const SizedBox(width: 8),
          _arrow(Icons.chevron_right_rounded, 'Registro siguiente', c.nextRecord),
          const SizedBox(width: 16),
          Expanded(
            child: MediaQuery.sizeOf(context).width > 1100
                ? Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
                    for (final h in c.format.header)
                      Expanded(
                        flex: switch (h.source) {
                          HeaderSource.equipment => 140,
                          HeaderSource.group => 72,
                          _ => 112,
                        },
                        child: _item(h),
                      ),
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
      if (options == null)
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Row(spacing: 6, children: [
            const Icon(Icons.lock_outline_rounded, size: 14, color: AppColors.inkMuted),
            Expanded(child: Text(value, style: appText(15, 19, weight: w600, color: AppColors.navy))),
          ]),
        )
      else
        Container(
          height: kTouch,
          padding: const EdgeInsets.only(left: 8, right: 2),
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
              style: appText(14, 20, weight: w600, color: AppColors.navy).copyWith(fontFamily: 'Nunito Sans'),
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
}
