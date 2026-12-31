import 'package:flutter/material.dart';

import 'package:production_capture/logic/record_checker.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/modules/capture/capture_controller.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/common.dart';

/// Medida específica contra real, con tolerancia ± o rango fijo.
class MeasuresSection extends StatelessWidget {
  const MeasuresSection(this.c, {super.key});
  final CaptureController c;

  @override
  Widget build(BuildContext context) {
    final failed = {for (final e in c.errors) ?e.target};
    final plan = c.schedule?.plan;
    final head = appText(13, 18, weight: w700, color: Colors.white);
    return Panel(
      title: c.section.name,
      subtitle: c.section.rememberSpecification && c.record.recalledOn.isNotEmpty
          ? 'Medidas específicas de la última captura del código ${c.record.value(c.format.sapField?.id ?? '')} '
              '(${c.record.recalledOn}). Puedes editarlas; se guarda lo último que captures.'
          : 'La medida específica se conserva mientras no cambie '
          '${plan?.orderNounFeminine ?? true ? 'la' : 'el'} ${plan?.orderNoun ?? 'orden'}.',
      children: [
        BorderedList(children: [
          Container(
            color: AppColors.navy,
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: _columns([
              Text('Característica', style: head),
              for (final t in ['Medida específica', 'Medida real', 'Resultado'])
                Text(t, textAlign: TextAlign.center, style: head),
              if (_skips) Text('¿Aplica?', textAlign: TextAlign.center, style: head),
            ]),
          ),
          for (final f in c.section.fields) _row(f, failed),
        ]),
      ],
    );
  }

  bool get _skips => c.section.fields.any((f) => f.allowsNotApplicable);

  Widget _columns(List<Widget> children) => Row(spacing: 12, children: [
        for (final (i, w) in children.indexed) Expanded(flex: const [120, 100, 100, 105, 95][i], child: w),
      ]);

  /// El producto puede no llevar esta medida.
  Widget _skip(FormatField f, bool on) => Tappable(
        key: ValueKey('skip-${f.id}'),
        onTap: () => c.toggleNotApplicable(f),
        selected: on,
        label: 'No aplica ${f.label}',
        radius: 10,
        minHeight: 48,
        color: on ? AppColors.closed : AppColors.card,
        border: BorderSide(color: on ? AppColors.closed : AppColors.borderStrong, width: 2),
        child: Center(
          child: Text('No aplica',
              textAlign: TextAlign.center, style: appText(13, 17, weight: w700, color: on ? Colors.white : AppColors.navy)),
        ),
      );

  Widget _row(FormatField f, Set<InputTarget> failed) {
    final m = c.checker.measure(f, c.record);
    final outside = m.state == MeasureState.outside;
    final (text, tone) = switch (m.state) {
      MeasureState.inside => ('Dentro', BadgeTone.ok),
      MeasureState.outside => (f.fixedRange ? 'Fuera de rango' : 'Fuera ${m.difference}', BadgeTone.error),
      MeasureState.pending => ('Pendiente', BadgeTone.warning),
      MeasureState.notApplicable => ('No aplica', BadgeTone.neutral),
    };
    if (f.allowsNotApplicable && c.record.actual[f.id] == notApplicableText) {
      return Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(spacing: 12, children: [
          Expanded(flex: 120, child: Text(f.label, style: appText(16, 20, weight: w700, color: AppColors.navy))),
          Expanded(
            flex: 212,
            child: Text('Este saco no la lleva', textAlign: TextAlign.center, style: appText(14, 20, weight: w600)),
          ),
          Expanded(flex: 105, child: Center(child: StatusBadge(text, tone))),
          Expanded(flex: 95, child: _skip(f, true)),
        ]),
      );
    }
    return Container(
      color: outside ? AppColors.errorSoft : null,
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: _columns([
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(f.label, style: appText(16, 20, weight: w700, color: AppColors.navy)),
          Text(
            f.fixedRange ? 'Rango fijo' : 'Tolerancia ± ${f.tolerance}${f.unitSuffix}${f.required ? '' : ' · opcional'}',
            style: appText(12, 16, weight: w600),
          ),
        ]),
        if (f.fixedRange)
          Text('${f.rangeText}${f.unitSuffix}',
              textAlign: TextAlign.center, style: appText(18, 24, weight: w700, color: AppColors.navy))
        else if (f.target.isNotEmpty)
          Text('${f.target}${f.unitSuffix}',
              textAlign: TextAlign.center, style: appText(18, 24, weight: w700, color: AppColors.navy))
        else
          _value(f, InputTarget.specification(f.id), 'Medida específica', failed),
        _value(f, InputTarget.actual(f.id), 'Medida real', failed),
        Center(child: StatusBadge(text, tone, solid: outside)),
        if (_skips) f.allowsNotApplicable ? _skip(f, false) : const SizedBox(),
      ]),
    );
  }

  Widget _value(FormatField f, InputTarget t, String what, Set<InputTarget> failed) {
    final v = t.read(c.record);
    final on = c.target == t;
    return Tappable(
      key: ValueKey('${t.kind.name}-${f.id}'),
      onTap: () => c.focus(t),
      label: '$what de ${f.label}: ${v.isEmpty ? 'sin capturar' : '$v${f.unitSuffix}'}',
      radius: 10,
      minHeight: 48,
      color: AppColors.card,
      border: BorderSide(
        color: on ? AppColors.violet : (failed.contains(t) ? AppColors.error : AppColors.borderStrong),
        width: 2,
      ),
      shadow: on ? AppShadows.focusSmall : null,
      child: Center(
        child: Text(
          v.isEmpty ? 'Capturar' : '$v${f.unitSuffix}',
          style: v.isEmpty ? appText(15, 20, weight: w600) : appText(18, 24, weight: w700, color: AppColors.navy),
        ),
      ),
    );
  }
}
