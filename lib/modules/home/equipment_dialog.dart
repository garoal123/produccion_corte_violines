import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/services/shift_service.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/common.dart';

/// En los formatos con un turno por módulo o línea, primero se elige cuál.
class EquipmentDialog extends StatelessWidget {
  const EquipmentDialog(this.format, {super.key});
  final CaptureFormat format;

  static Future<String?> show(CaptureFormat f) =>
      Get.dialog<String>(EquipmentDialog(f), barrierColor: AppColors.scrim);

  @override
  Widget build(BuildContext context) {
    final shift = Get.find<ShiftService>();
    return Dialog(
      backgroundColor: AppColors.card,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SizedBox(
        width: 720,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 16, children: [
            Text('¿Dónde capturas ${format.shortName}?', style: appText(22, 28, weight: w700, color: AppColors.navy)),
            Text('Cada módulo o línea lleva su propio turno: se captura y se termina por separado.',
                style: appText(15, 22)),
            AutoGrid(minWidth: 190, children: [for (final e in shift.equipmentFor(format)) _option(shift, e)]),
            Align(
              alignment: Alignment.centerRight,
              child: AppButton('Cancelar', tone: ButtonTone.danger, onTap: () => Get.back<String>()),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _option(ShiftService shift, String name) {
    final run = shift.runOf(format, module: name), done = run?.isFinished ?? false;
    return Tappable(
      key: ValueKey('module-$name'),
      onTap: done ? null : () => Get.back<String>(result: name),
      radius: 12,
      minHeight: 72,
      color: done ? AppColors.muted : AppColors.card,
      border: const BorderSide(color: AppColors.borderStrong, width: 2),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(name, style: appText(17, 24, weight: w700, color: AppColors.navy)),
        Text(
          done
              ? 'Turno terminado'
              : run == null
                  ? 'Sin empezar'
                  : run.records.isEmpty ? 'En captura' : format.noun.savedCount(run.records.length),
          style: appText(13, 18, weight: w600),
        ),
      ]),
    );
  }
}
