import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:production_capture/logic/dates.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/modules/capture/capture_controller.dart';
import 'package:production_capture/services/shift_service.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/app_icon.dart';
import 'package:production_capture/widgets/common.dart';

/// Lista de registros del turno, «Nuevo» y «Terminar turno».
class RecordsPanel extends StatelessWidget {
  const RecordsPanel(this.c, {super.key});
  final CaptureController c;

  @override
  Widget build(BuildContext context) {
    final noun = c.noun, saved = c.saved;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.border))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
          Row(children: [
            Expanded(
              child: Text('${noun.plural} del turno',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: appText(15, 20, weight: w700, color: AppColors.navy)),
            ),
            Text(noun.savedCount(saved.length), style: appText(14, 20, weight: w700, color: AppColors.navy)),
          ]),
          if (c.canStartNew)
            AppButton('${noun.pick('Nuevo', 'Nueva')} ${noun.singular.toLowerCase()}',
              tone: ButtonTone.outline, icon: AppIcons.add, expand: true, onTap: c.startNew),
        ]),
      ),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          children: [
            // Cambia solo cuando el envío avanza.
            for (final (i, r) in saved.indexed) Obx(() => _record(r, i)),
            if (c.canStartNew)
              _Row(
              name: c.nameOf(c.pendingRecord, saved.length),
              detail: 'En captura',
              badge: StatusBadge(noun.pick('Nuevo', 'Nueva'), BadgeTone.neutral),
              current: c.isNew,
              dashed: true,
              onTap: () => c.openRecord(saved.length),
            ),
            for (final x in c.pending)
              _Row(
                key: ValueKey('pending-${x.id}'),
                name: x.name,
                detail: '${c.format.byUnit ? 'Entregado a Costura' : 'De ${x.from} ·'} ${momentText(x.at, Get.find<ShiftService>().now)}',
                badge: const StatusBadge('Por verificar', BadgeTone.neutral),
                current: false,
                dashed: true,
                onTap: () => c.openPending(x),
              ),
          ],
        ),
      ),
      Container(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.border))),
        child: AppButton('Terminar turno',
            tone: ButtonTone.outline, icon: AppIcons.done, expand: true, onTap: c.finish),
      ),
    ]);
  }

  Widget _record(CaptureRecord r, int i) {
    final noun = c.noun, sending = c.operationOf(r);
    final saved = '${noun.pick('Guardado', 'Guardada')} ${r.time}';
    return _Row(
      name: c.nameOf(r, i),
      detail: switch (sending) {
        null => saved,
        final o when o.isRejected => o.detail,
        _ => '$saved · por enviar',
      },
      badge: sending?.isRejected ?? false
          ? StatusBadge(sending!.isTooLate ? 'No se envió' : 'Por corregir', BadgeTone.error)
          : c.idleOf(r)
              ? StatusBadge(r.disposition, BadgeTone.neutral)
              : c.alertOf(r)
                  ? const StatusBadge('Con alerta', BadgeTone.warning)
                  : StatusBadge(noun.pick('Completo', 'Completa'), BadgeTone.ok),
      current: i == c.index,
      onTap: () => c.openRecord(i),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.name,
    required this.detail,
    required this.badge,
    required this.current,
    required this.onTap,
    this.dashed = false,
  });

  final String name;
  final String detail;
  final Widget badge;
  final bool current;
  final bool dashed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Tappable(
          onTap: onTap,
          selected: current,
          radius: 12,
          minHeight: 64,
          color: AppColors.card,
          dashed: dashed && !current,
          border: BorderSide(color: current ? AppColors.violet : AppColors.borderStrong, width: 2),
          shadow: current ? AppShadows.focus : null,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Row(spacing: 12, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2, children: [
                Text(name, style: appText(16, 22, weight: w700, color: AppColors.navy)),
                Text(detail, style: appText(13, 18)),
              ]),
            ),
            badge,
          ]),
        ),
      );
}
