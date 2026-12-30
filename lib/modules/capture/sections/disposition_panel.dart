import 'package:flutter/material.dart';

import 'package:production_capture/modules/capture/capture_controller.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/common.dart';

/// Si la máquina está parada o no hay orden, la revisión se guarda sin captura.
class DispositionPanel extends StatelessWidget {
  const DispositionPanel(this.c, {super.key});
  final CaptureController c;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration:
            BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(16),
                boxShadow: AppShadows.card,
                border: c.isIdle ? Border.all(color: AppColors.warning, width: 2) : null),
        child: LayoutBuilder(builder: (context, box) {
          final options = Wrap(spacing: 8, runSpacing: 8, children: [
            for (final d in c.format.dispositions)
              ChoiceButton(d.label, selected: c.isDisposition(d), small: true, onTap: () => c.setDisposition(d)),
          ]);
          final help = Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2, children: [
            Text(c.format.dispositionTitle.isEmpty ? 'Disposición de la línea' : c.format.dispositionTitle,
                style: appText(16, 20, weight: w700, color: AppColors.navy)),
            Text(
              c.machineStatusText != null
                  ? '${c.machineStatusText}${c.isIdle ? ' Se guarda sin captura.' : ''}'
                  : c.isIdle
                  ? 'Esta revisión se guarda sin captura y no afecta los indicadores.'
                  : c.dispositionPerRow
                      ? 'Aplica a todas las máquinas. Si solo paró una, márcala en su renglón.'
                      : 'Si la máquina está parada o no hay orden, elígelo y guarda la revisión sin capturar lo demás.',
              style: appText(12, 16),
            ),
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
