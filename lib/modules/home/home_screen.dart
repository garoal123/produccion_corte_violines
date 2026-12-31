import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:production_capture/data/local_store.dart' show OutboxStatus;
import 'package:production_capture/logic/dates.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/models/shift_run.dart';
import 'package:production_capture/modules/home/home_controller.dart';
import 'package:production_capture/modules/sync/sync_dialog.dart';
import 'package:production_capture/services/shift_service.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/app_icon.dart';
import 'package:production_capture/widgets/common.dart';
import 'package:production_capture/widgets/top_bar.dart';

/// Inicio: centro de trabajo, una tarjeta por formato activo y resumen.
class HomeScreen extends GetView<HomeController> {
  const HomeScreen({super.key});

  ShiftService get _shift => controller.shift;

  @override
  Widget build(BuildContext context) => Obx(() {
        _shift.revision.value; // se redibuja al guardar o terminar
        controller.sync.outbox.length; // y al cambiar el envío, que las tarjetas muestran
        final equipment = _shift.equipment.value, formats = _shift.formats;
        return Scaffold(
          appBar: TopBar(
            title: 'Producción · ${_shift.workCenter.name}',
            subtitle: [
              'Captura por turno',
              _shift.plant,
              if (controller.tablet.isSimulated) 'Servidor simulado',
            ].join(' · '),
          ),
          body: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 24, children: [
                _hello(),
                _equipment(),
                for (final n in controller.sync.notices.entries)
                  _Notice(n.value, onRead: () => controller.sync.notices.remove(n.key)),
                if (controller.sync.clockProblem.value case final text when text.isNotEmpty) _Notice(text),
                if (formats.isEmpty) _NoFormats(equipment) else _FormatCards(formats),
                _summary(),
              ]),
            ),
          ),
        );
      });

  Widget _hello() {
    final s = _shift.shift;
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 4, children: [
          Text([greeting(_shift.now), ?_shift.user.value?.firstName].join(', '),
              style: appText(30, 38, weight: w700, color: AppColors.navy)),
          Text('${longDate(_shift.now)} · ${s.name} · ${s.start} a ${s.end} · Planta ${_shift.plant}',
              style: appText(16, 24)),
        ]),
      ),
      const SizedBox(width: 16),
      SizedBox(
        height: kTouch,
        child: Center(
          child: Text('CENTRO DE TRABAJO', style: appText(13, 18, weight: w700).copyWith(letterSpacing: .5)),
        ),
      ),
      const SizedBox(width: 16),
      SizedBox(
        width: 320,
        child: Row(spacing: 8, children: [
          for (final c in _shift.configuration.workCenters)
            Expanded(
              child: _choice(c.name, c.id == _shift.workCenterId.value, () => _shift.selectWorkCenter(c.id)),
            ),
        ]),
      ),
    ]);
  }

  /// Deja solo los formatos que se capturan en un equipo o línea.
  Widget _equipment() => Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 16, children: [
        SizedBox(
          height: kTouch,
          child: Center(
            child: Text('EQUIPO O LÍNEA', style: appText(13, 18, weight: w700).copyWith(letterSpacing: .5)),
          ),
        ),
        Expanded(
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final (name, value) in [('Todos', ''), for (final e in _shift.workCenter.equipment) (e, e)])
              _choice(name, _shift.equipment.value == value, () => _shift.equipment.value = value,
                  key: ValueKey('equipment-$value')),
          ]),
        ),
      ]);

  Widget _choice(String text, bool on, VoidCallback onTap, {Key? key}) => Tappable(
        key: key,
        onTap: onTap,
        selected: on,
        color: on ? AppColors.navy : AppColors.card,
        border: const BorderSide(color: AppColors.navy),
        padding: EdgeInsets.symmetric(horizontal: key == null ? 0 : 17),
        child: Center(
          widthFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 56),
            child: Text(text,
                textAlign: TextAlign.center,
                style: appText(14, 20, weight: w700, color: on ? Colors.white : AppColors.navy)),
          ),
        ),
      );

  Widget _summary() => IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 16, children: [
          Expanded(child: _Summary(AppIcons.done.withStroke(1.8), '${_shift.savedCount}', 'Registros guardados')),
          Expanded(child: _Summary(AppIcons.alert.withStroke(1.8), '${_shift.alertCount}', 'Con alerta de regla')),
          Expanded(child: _Summary(AppIcons.clock, _shift.lastSaved, 'Último registro guardado')),
          Expanded(child: _Summary(AppIcons.sync, controller.sync.lastDownloadText, 'Configuración sincronizada', onTap: SyncDialog.show)),
        ]),
      );
}

/// Algo que hay que arreglar en la tableta, sin detener la captura.
class _Notice extends StatelessWidget {
  const _Notice(this.text, {this.onRead});
  final String text;
  final VoidCallback? onRead;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(color: AppColors.warningSoft, borderRadius: BorderRadius.circular(12)),
        child: Row(spacing: 12, children: [
          const AppIcon(AppIcons.alert, size: 22, color: AppColors.warning),
          Expanded(child: Text(text, style: appText(15, 22, weight: w600, color: AppColors.navy))),
          if (onRead != null) AppButton('Entendido', tone: ButtonTone.outline, height: kTouch, onTap: onRead),
        ]),
      );
}

class _NoFormats extends StatelessWidget {
  const _NoFormats(this.equipment);
  final String equipment;

  @override
  Widget build(BuildContext context) => CustomPaint(
        foregroundPainter: const DashedBorderPainter(BorderSide(color: AppColors.borderStrong, width: 2), 14),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(spacing: 4, children: [
            Text('No hay formatos activos para ${equipment.isEmpty ? 'este centro' : equipment}.',
                textAlign: TextAlign.center, style: appText(17, 24, weight: w700, color: AppColors.navy)),
            Text('Producción los activa en la plataforma, en Configuración › Formatos.',
                textAlign: TextAlign.center, style: appText(15, 22)),
          ]),
        ),
      );
}

class _FormatCards extends StatelessWidget {
  const _FormatCards(this.formats);
  final List<CaptureFormat> formats;

  @override
  Widget build(BuildContext context) {
    final n = formats.length;
    final size = n > 4 ? _CardSize.short : (n > 3 ? _CardSize.compact : _CardSize.full);
    final gap = size == _CardSize.full ? 24.0 : 16.0;
    Widget row(List<CaptureFormat> list, [int columns = 0]) => IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: gap, children: [
            for (final f in list) Expanded(child: _FormatCard(f, size)),
            for (var i = list.length; i < columns; i++) const Expanded(child: SizedBox()),
          ]),
        );
    // Hasta cuatro van en una fila; con cinco, tres arriba y dos abajo; desde
    // siete, de cuatro en cuatro si caben.
    return LayoutBuilder(builder: (context, box) {
      final perRow = n > 4 ? (n > 6 && box.maxWidth >= 1100 ? 4 : 3) : (box.maxWidth / n >= 250 ? n : 2);
      return Column(spacing: gap, children: [
        for (var i = 0; i < n; i += perRow)
          row(formats.sublist(i, (i + perRow).clamp(0, n)), n == 5 ? 0 : perRow),
      ]);
    });
  }
}

/// Las tarjetas se compactan según cuántos formatos tiene el centro.
enum _CardSize { full, compact, short }

class _FormatCard extends GetView<HomeController> {
  const _FormatCard(this.format, this.size);
  final CaptureFormat format;
  final _CardSize size;

  @override
  Widget build(BuildContext context) {
    final f = format, shift = controller.shift;
    final full = size == _CardSize.full, short = size == _CardSize.short;
    // Un turno, o uno por cada módulo ya empezado.
    final runs = shift.runsOf(f), alerts = shift.alertsOf(f), pending = shift.pendingOf(f).length;
    final all = f.runPerEquipment && shift.equipment.value.isEmpty ? shift.equipmentFor(f).length : 1;
    final saved = [for (final r in runs) ...r.records]..sort((a, b) => a.createdAt!.compareTo(b.createdAt!));
    final closed = runs.length >= all && runs.every((r) => r.isFinished);
    final draft = runs.any((r) => r.draft != null || r.correction != null);
    final late_ = runs.where(shift.isOverdueRun).firstOrNull, overdue = late_ != null;
    final open = [for (final r in runs) if (!r.isFinished) r.equipment];
    final frequency = f.frequency ??
        switch (f.inspection?.intervalMinutes) {
          null => 'por ${f.noun.singular.toLowerCase()}',
          final minutes => 'cada $minutes min',
        };
    // Donde importa en qué módulo se va a capturar.
    final chosen = shift.equipment.value;
    final place = f.runPerEquipment && chosen.isNotEmpty ? ' · $chosen' : '';
    final gap = short ? 12.0 : 16.0;
    return Container(
      constraints: BoxConstraints(minHeight: short ? 0 : 280),
      padding: short ? const EdgeInsets.symmetric(horizontal: 16, vertical: 12) : EdgeInsets.all(full ? 24 : 16),
      decoration:
          BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16), boxShadow: AppShadows.card),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          if (full) ...[
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.muted,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: const Center(child: AppIcon(AppIcons.format, size: 30, color: AppColors.navy)),
            ),
            const SizedBox(width: 16),
          ],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(f.shortName,
                  style: full
                      ? appText(24, 30, weight: w700, color: AppColors.navy)
                      : appText(20, 26, weight: w700, color: AppColors.navy)),
              Text('${shift.codeOf(f)} · $frequency$place${pending == 0 ? '' : ' · $pending por verificar'}', style: appText(14, 24)),
            ]),
          ),
        ]),
        SizedBox(height: gap),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: full && MediaQuery.sizeOf(context).width >= 1100 ? 12 : 8, children: [
            _Stat('${saved.length}', f.noun.plural, size),
            _Stat('$alerts', 'Con alerta', size, bad: alerts > 0),
            if (!short) _Stat('${f.sections.fold(0, (n, s) => n + s.fields.length)}', 'Campos activos', size),
          ]),
        ),
        SizedBox(height: gap),
        // En las tarjetas bajas solo se avisa si hay algo pendiente.
        if (!short || draft || closed || overdue || f.runPerEquipment) ...[
          Text(
            closed
                ? _sent(runs)
                : overdue
                    ? '${[shift.runShiftName(late_), if (late_.equipment.isNotEmpty) late_.equipment].join(' · ')} del ${shortDate(late_.date)} sin terminar'
                    : f.runPerEquipment && open.isNotEmpty
                        ? 'En captura: ${open.join(', ')}'
                    : draft
                        ? '${f.noun.singular} en captura sin guardar'
                        : saved.isEmpty
                            ? 'Turno sin registros'
                            : 'Último registro ${saved.last.time}',
            style: overdue ? appText(14, 24, weight: w700, color: AppColors.warning) : appText(14, 24),
          ),
          SizedBox(height: gap),
        ],
        const Spacer(),
        AppButton(
          closed
              ? 'Turno terminado'
              : overdue
                  ? 'Continuar ${shift.runShiftName(late_)}'
                  : (saved.isEmpty && !draft ? 'Iniciar captura' : 'Continuar captura'),
          key: ValueKey('open-${f.id}'),
          height: short ? 48 : 56,
          fontSize: 18,
          expand: true,
          tone: closed ? ButtonTone.outline : ButtonTone.navy,
          trailing: AppIcons.next,
          onTap: closed ? null : () => controller.open(f),
        ),
      ]),
    );
  }

  /// En qué va el envío del turno terminado.
  String _sent(List<ShiftRun> runs) {
    final sent = {for (final r in runs) ?controller.sync.itemOfRun(r.id)?.status};
    if (sent.isEmpty) return 'Turno terminado sin registros';
    if (sent.contains(OutboxStatus.rejected)) return 'Hay registros por corregir en Sincronización';
    return sent.contains(OutboxStatus.pending) ? 'Pendiente de sincronizar' : 'Turno enviado';
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label, this.size, {this.bad = false});
  final String value;
  final String label;
  final _CardSize size;
  final bool bad;

  @override
  Widget build(BuildContext context) {
    final number = Text(value, style: appText(22, 28, weight: w700, color: bad ? AppColors.error : AppColors.navy));
    final caption = Text(label, style: appText(12, 16, weight: w600));
    return Expanded(
      child: Container(
        // A 1024 «Actividades» solo cabe entera con menos margen.
        padding: EdgeInsets.all(size == _CardSize.full && MediaQuery.sizeOf(context).width >= 1100 ? 12 : 8),
        decoration: BoxDecoration(color: AppColors.muted, borderRadius: BorderRadius.circular(10)),
        child: size == _CardSize.short
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                spacing: 6,
                children: [number, Expanded(child: caption)],
              )
            : Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2, children: [number, caption]),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.icon, this.value, this.label, {this.onTap});
  final IconShape icon;
  final String value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Tappable(
        onTap: onTap,
        radius: 12,
        color: AppColors.card,
        shadow: AppShadows.card,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(spacing: 12, children: [
          AppIcon(icon, size: 28, color: AppColors.navy),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                height: 32,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(value,
                      style: appText(26, 32, weight: w700, color: AppColors.navy)),
                ),
              ),
              Text(label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: appText(13, 18, weight: w600, color: AppColors.ink)),
            ]),
          ),
        ]),
      );
}
