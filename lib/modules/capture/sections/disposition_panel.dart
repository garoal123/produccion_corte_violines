import 'package:flutter/material.dart';

import 'package:production_capture/logic/machine_disposition.dart';
import 'package:production_capture/modules/capture/capture_controller.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/common.dart';

/// Si la máquina está parada o no hay orden, la revisión se guarda sin captura.
class DispositionPanel extends StatelessWidget {
  const DispositionPanel(this.c, {super.key});
  final CaptureController c;

  /// Lo que dicen las horas del otro formato, si la disposición sale de ahí.
  (String, bool) _help() {
    final f = c.format, noun = c.noun, name = '${noun.pick('Este', 'Esta')} ${noun.singular.toLowerCase()}';
    if (f.dispositionFrom != null) {
      final from = c.originName;
      if (c.machineHours case final MachineDisposition h) {
        return c.isIdle && h.produced
            ? (
                'Revisa: $from tiene producción de esta máquina en ${h.hours - h.stoppedHours} de ${h.hours} horas '
                    'capturadas.',
                true
              )
            : (
                'Según $from: en paro ${h.stoppedHours} de ${h.hours} horas capturadas.'
                    '${c.isIdle ? ' Se guarda sin captura.' : ''}',
                false
              );
      }
      return ('$from todavía no tiene horas de esta máquina: elígela tú.', false);
    }
    if (c.isIdle) return ('$name se guarda sin captura y no afecta los indicadores.', false);
    return (
      f.dispositionPerRow
          ? 'Aplica a todas las máquinas. Si solo paró una, márcala en su renglón.'
          : 'Si la máquina está parada o no hay orden, elígelo y guarda la revisión sin capturar lo demás.',
      false
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = c.format.dispositionTitle;
    final (text, warn) = _help();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppShadows.card,
        border: c.isIdle ? Border.all(color: AppColors.warning, width: 2) : null,
      ),
      child: LayoutBuilder(builder: (context, box) {
        final options = Wrap(spacing: 8, runSpacing: 8, children: [
          for (final d in c.format.dispositions)
            ChoiceButton(d.label,
                key: ValueKey('disposition-${d.label}'),
                selected: c.isDisposition(d),
                small: true,
                onTap: () => c.setDisposition(d)),
        ]);
        final help = Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2, children: [
          Text(title.isEmpty ? 'Disposición de la línea' : title,
              style: appText(16, 20, weight: w700, color: AppColors.navy)),
          Text(text, style: appText(12, 16, weight: warn ? w700 : FontWeight.w400, color: warn ? AppColors.warning : AppColors.ink)),
        ]);
        return box.maxWidth > 700
            ? Row(spacing: 16, children: [
                Expanded(child: help),
                // Si no caben junto a la ayuda, bajan de renglón.
                ConstrainedBox(constraints: BoxConstraints(maxWidth: box.maxWidth - 260), child: options),
              ])
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [help, options]);
      }),
    );
  }
}
