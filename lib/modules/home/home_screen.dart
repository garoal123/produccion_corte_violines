import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/modules/home/home_controller.dart';
import 'package:production_capture/services/shift_service.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/common.dart';
import 'package:production_capture/widgets/top_bar.dart';

/// Inicio: centro de trabajo, una tarjeta por formato activo y resumen.
class HomeScreen extends GetView<HomeController> {
  const HomeScreen({super.key});

  ShiftService get _shift => controller.shift;

  @override
  Widget build(BuildContext context) => Obx(() {
        _shift.revision.value; // se redibuja al guardar o terminar
        final formats = _shift.formats;
        return Scaffold(
          appBar: TopBar(
            title: 'Producción · ${_shift.workCenter.name}',
            subtitle: 'Captura por turno · ${_shift.plant}',
          ),
          body: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 24, children: [
                _hello(),
                if (formats.isEmpty) const _NoFormats() else _FormatCards(formats),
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
          Text('${greeting(_shift.now)}, ${_shift.user.value!.firstName}',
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
              child: Tappable(
                onTap: () => _shift.workCenterId.value = c.id,
                selected: c.id == _shift.workCenterId.value,
                color: c.id == _shift.workCenterId.value ? AppColors.navy : AppColors.card,
                border: const BorderSide(color: AppColors.navy),
                child: Center(
                  child: Text(c.name,
                      style: appText(14, 20,
                          weight: w700, color: c.id == _shift.workCenterId.value ? Colors.white : AppColors.navy)),
                ),
              ),
            ),
        ]),
      ),
    ]);
  }

  Widget _summary() => AutoGrid(minWidth: 240, gap: 16, children: [
        _Summary(Icons.check_rounded, '${_shift.savedCount}', 'Registros guardados'),
        _Summary(Icons.error_outline_rounded, '${_shift.alertCount}', 'Con alerta de regla'),
        _Summary(Icons.schedule_rounded, _shift.lastSaved, 'Último registro guardado'),
        // Dato de ejemplo, como en el prototipo: aún no hay sincronización.
        _Summary(Icons.sync_rounded, _shift.shift.start, 'Configuración sincronizada'),
      ]);
}

class _NoFormats extends StatelessWidget {
  const _NoFormats();

  @override
  Widget build(BuildContext context) => CustomPaint(
        foregroundPainter: const DashedBorderPainter(BorderSide(color: AppColors.borderStrong, width: 2), 14),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(spacing: 4, children: [
            Text('No hay formatos activos para este centro.',
                textAlign: TextAlign.center, style: appText(17, 24, weight: w700, color: AppColors.navy)),
            Text('Producción los activa en la plataforma, en Configuración › Formatos y campos.',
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
    final compact = formats.length > 3;
    return LayoutBuilder(builder: (context, box) {
      // Todas en una fila si caben, como en el prototipo.
      final minWidth = box.maxWidth / formats.length >= 260 ? box.maxWidth / formats.length - 24 : 260.0;
      return AutoGrid(
        minWidth: minWidth,
        gap: compact ? 16 : 24,
        children: [for (final f in formats) _FormatCard(f, compact: compact)],
      );
    });
  }
}

class _FormatCard extends GetView<HomeController> {
  const _FormatCard(this.format, {required this.compact});
  final CaptureFormat format;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final f = format, shift = controller.shift;
    final saved = shift.recordsOf(f), alerts = shift.alertsOf(f), closed = shift.isFinished(f);
    final draft = shift.draftOf(f) != null;
    final meta = f.isInspection
        ? 'cada ${shift.configuration.settings.number(f.inspection!.intervalSetting)} min'
        : 'por ${f.noun.singular.toLowerCase()}';
    return Container(
      constraints: const BoxConstraints(minHeight: 280),
      padding: EdgeInsets.all(compact ? 16 : 24),
      decoration:
          BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16), boxShadow: AppShadows.card),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          if (!compact) ...[
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.muted,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(Icons.description_outlined, size: 30, color: AppColors.navy),
            ),
            const SizedBox(width: 16),
          ],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(f.shortName,
                  style: compact
                      ? appText(20, 26, weight: w700, color: AppColors.navy)
                      : appText(24, 30, weight: w700, color: AppColors.navy)),
              Text('${shift.codeOf(f)} · $meta', style: appText(14, 20)),
            ]),
          ),
        ]),
        const SizedBox(height: 16),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: compact ? 8 : 12, children: [
            _Stat('${saved.length}', f.noun.plural, compact),
            _Stat('$alerts', 'Con alerta', compact, bad: alerts > 0),
            _Stat('${f.sections.fold(0, (n, s) => n + s.fields.length)}', 'Campos activos', compact),
          ]),
        ),
        const SizedBox(height: 16),
        Text(
          closed
              ? 'Turno terminado'
              : draft
                  ? '${f.noun.singular} en captura sin guardar'
                  : saved.isEmpty
                      ? 'Turno sin registros'
                      : 'Último registro ${saved.last.time}',
          style: appText(14, 20),
        ),
        const SizedBox(height: 16),
        const Spacer(),
        AppButton(
          closed ? 'Turno terminado' : (saved.isEmpty && !draft ? 'Iniciar captura' : 'Continuar captura'),
          key: ValueKey('open-${f.id}'),
          height: 56,
          fontSize: compact ? 17 : 18,
          expand: true,
          tone: closed ? ButtonTone.outline : ButtonTone.navy,
          trailing: closed ? null : Icons.chevron_right_rounded,
          onTap: closed ? null : () => controller.open(f),
        ),
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label, this.compact, {this.bad = false});
  final String value;
  final String label;
  final bool compact;
  final bool bad;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: EdgeInsets.all(compact ? 8 : 12),
          decoration: BoxDecoration(color: AppColors.muted, borderRadius: BorderRadius.circular(10)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2, children: [
            Text(value, style: appText(22, 28, weight: w700, color: bad ? AppColors.error : AppColors.navy)),
            Text(label, style: appText(12, 16, weight: w600)),
          ]),
        ),
      );
}

class _Summary extends StatelessWidget {
  const _Summary(this.icon, this.value, this.label);
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration:
            BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), boxShadow: AppShadows.card),
        child: Row(spacing: 16, children: [
          Icon(icon, size: 28, color: AppColors.navy),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(value, style: appText(26, 32, weight: w700, color: AppColors.navy)),
              Text(label, style: appText(13, 18, weight: w600)),
            ]),
          ),
        ]),
      );
}
