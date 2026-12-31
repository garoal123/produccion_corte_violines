import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:production_capture/data/local_store.dart' show OutboxItem, OutboxStatus, QueuedOperation;
import 'package:production_capture/logic/dates.dart';
import 'package:production_capture/services/shift_service.dart';
import 'package:production_capture/services/sync_service.dart';
import 'package:production_capture/services/tablet_service.dart';
import 'package:production_capture/sync/simulated_api.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/app_icon.dart';
import 'package:production_capture/widgets/common.dart';

/// Sincronización: conexión, lo que falta por enviar y lo que se rechazó. No viene en el
/// prototipo.
class SyncDialog extends StatelessWidget {
  const SyncDialog({super.key});

  static Future<void> show() => Get.dialog<void>(const SyncDialog(), barrierColor: AppColors.scrim);

  SyncService get _sync => Get.find();
  ShiftService get _shift => Get.find();
  TabletService get _tablet => Get.find();

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: AppColors.card,
        insetPadding: const EdgeInsets.all(24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: SizedBox(
          width: 760,
          child: Obx(
            () => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(32, 32, 32, 16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 16, children: [
                    _header(),
                    if (_sync.problem.value.isNotEmpty) _problem(),
                    if (_tablet.isHeld)
                      _notice('Falta enviar lo capturado con el servidor anterior. La app usará el nuevo cuando no '
                          'quede nada pendiente y se vuelva a abrir.'),
                    if (_sync.clockProblem.value.isNotEmpty) _notice(_sync.clockProblem.value),
                    for (final n in _sync.notices.entries) _answer(n.key, n.value),
                    _outbox(),
                    if (_tablet.isSimulated) _simulation(),
                  ]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(32, 0, 32, 32),
                child: Wrap(alignment: WrapAlignment.end, spacing: 12, runSpacing: 12, children: [
                  AppButton('Cerrar', tone: ButtonTone.outline, onTap: Get.back<void>),
                  AppButton(
                    _sync.syncing.value ? 'Sincronizando…' : 'Sincronizar ahora',
                    key: const ValueKey('sync-now'),
                    icon: AppIcons.sync,
                    onTap: _sync.syncing.value ? null : _sync.retryAll,
                  ),
                ]),
              ),
            ]),
          ),
        ),
      );

  Widget _header() {
    final status = _sync.status.value;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 16, children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 4, children: [
          Text('Sincronización', style: appText(22, 28, weight: w700, color: AppColors.navy)),
          Text(
            'Última: ${_sync.lastSyncText} · ${_tablet.name.isEmpty ? '' : 'Tableta ${_tablet.name} · '}'
            'Configuración ${_shift.configurationVersion ?? '—'}',
            style: appText(14, 20),
          ),
        ]),
      ),
      StatusBadge(
        status.label,
        switch (status) {
          ConnectionStatus.online => BadgeTone.ok,
          ConnectionStatus.refused => BadgeTone.error,
          _ => BadgeTone.warning,
        },
        dot: true,
      ),
    ]);
  }

  Widget _problem() {
    final refused = _sync.status.value == ConnectionStatus.refused;
    return _notice(
      '${_sync.problem.value}. '
      '${refused ? 'Nada se borra. Avisa a Sistemas para que revise la clave de la tableta.' : 'Puedes seguir capturando: se vuelve a intentar solo.'}',
      refused: refused,
    );
  }

  Widget _notice(String text, {bool refused = false}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
          color: refused ? AppColors.errorSoft : AppColors.warningSoft, borderRadius: BorderRadius.circular(12)),
      child: Text(text, style: appText(14, 20, weight: w600, color: AppColors.navy)),
      );

  /// Algo que contestó la plataforma aunque sí guardó.
  Widget _answer(String id, String text) => Row(spacing: 12, children: [
        Expanded(child: _notice(text)),
        AppButton('Entendido', tone: ButtonTone.outline, onTap: () => _sync.notices.remove(id)),
      ]);

  Widget _outbox() {
    final items = [
      ..._sync.rejected,
      ..._sync.pending,
      ..._sync.outbox.where((o) => o.status == OutboxStatus.confirmed).take(5),
    ];
    if (items.isEmpty) return const Hint('Todo está enviado. Todavía no hay turnos terminados en esta tableta.');
    return BorderedList(children: [for (final o in items) _item(o)]);
  }

  Widget _item(OutboxItem o) {
    final center = _shift.configuration.workCenters.where((c) => c.id == o.workCenterId).firstOrNull?.name ?? '';
    final tooLate = o.rejected.any((x) => x.isTooLate);
    final (text, tone) = switch (o.status) {
      OutboxStatus.pending => ('Pendiente de sincronizar', BadgeTone.warning),
      OutboxStatus.rejected => (tooLate ? 'No se envió completo' : 'Por corregir', BadgeTone.error),
      OutboxStatus.confirmed => (
          o.closedAt == null ? 'Enviado' : 'Enviado ${momentText(o.closedAt!, _shift.now)}',
          BadgeTone.ok
        ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(spacing: 12, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2, children: [
            Text([_shift.formatName(o.configurationVersion, o.formatId), if (o.equipment.isNotEmpty) o.equipment].join(' · '),
                style: appText(16, 22, weight: w700, color: AppColors.navy)),
            Text(
              '$center · ${_shift.shiftName(o.configurationVersion, o.shiftId)} del '
              '${shortDate(DateTime.parse(o.shiftDate))} · ${o.recordCount} '
              '${o.recordCount == 1 ? 'registro' : 'registros'}'
              '${o.unsent == 0 ? '' : ' · ${o.unsent} por enviar'}${o.folio == null ? '' : ' · ${o.folio}'}',
              style: appText(13, 18),
            ),
            for (final x in o.rejected.take(3))
              Text('${_recordName(x)}${x.detail}', style: appText(13, 18, weight: w600, color: AppColors.error)),
            if (o.status == OutboxStatus.rejected)
              Text(
                tooLate
                    ? 'El turno ya estaba cerrado en la plataforma. Avisa a Producción; lo capturado sigue en la tableta.'
                    : o.isFinished
                        ? 'El turno no se cierra hasta corregirlo. Toca «Corregir», ábrelo y termínalo otra vez.'
                        : 'Abre el formato, corrige el registro y guárdalo.',
                style: appText(13, 18),
              ),
          ]),
        ),
        if (tooLate)
          AppButton('Ya avisé', tone: ButtonTone.outline, onTap: () => _sync.dismissTooLate(o.runId))
        // Durante una captura no: habría que salir de ella.
        else if (o.status == OutboxStatus.rejected && o.isFinished && _shift.openFormat == null)
          AppButton('Corregir', key: ValueKey('fix-${o.runId}'), tone: ButtonTone.outline, onTap: () => _fix(o)),
        StatusBadge(text, tone),
      ]),
    );
  }

  /// «Registro de las 09:15: ».
  String _recordName(QueuedOperation x) => switch (_shift.recordById(x.recordId ?? '')) {
        null => '',
        final r => 'Registro de las ${r.time}: ',
      };

  Future<void> _fix(OutboxItem o) async {
    await _shift.reopen(o.runId);
    await _sync.refreshOutbox();
    Get.back<void>();
  }

  /// Solo con el servidor simulado: provoca cada estado para probarlo.
  Widget _simulation() => CustomPaint(
        foregroundPainter: const DashedBorderPainter(BorderSide(color: AppColors.violet, width: 2), 14),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8, children: [
            Text('Servidor simulado', style: appText(15, 20, weight: w700, color: AppColors.violet)),
            Text('Es solo para pruebas: lo que se envía no llega a la plataforma. Elige cómo responde:',
                style: appText(14, 20)),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final f in SimulatedFailure.values)
                ChoiceButton(
                  f.label,
                  key: ValueKey('simulate-${f.name}'),
                  selected: _tablet.simulated.failure.value == f,
                  small: true,
                  onTap: () {
                    _tablet.simulated.failure.value = f;
                    _sync.sync(force: true);
                  },
                ),
            ]),
          ]),
        ),
      );
}
