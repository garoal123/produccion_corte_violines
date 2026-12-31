import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:production_capture/services/shift_service.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/app_icon.dart';
import 'package:production_capture/widgets/common.dart';

/// Título del panel lateral (teclado o etiqueta), con cambiar de lado y
/// ocultar.
class SidePanelHeader extends StatelessWidget {
  const SidePanelHeader(this.title, {super.key, required this.onClose});
  final String title;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final left = Get.find<ShiftService>().keyboardOnLeft;
    return Row(spacing: 6, children: [
      Expanded(
        child: Text(title.toUpperCase(),
            style: appText(13, 24, weight: w700, color: AppColors.navy)),
      ),
      SizedBox(
        width: 106,
        child: Obx(() => _tool(AppIcons.swap, left.value ? 'Pasar a la derecha' : 'Pasar a la izquierda',
            () => left.value = !left.value)),
      ),
      _tool(AppIcons.close, 'Ocultar', onClose),
    ]);
  }

  Widget _tool(IconShape icon, String label, VoidCallback onTap) => Tappable(
        onTap: onTap,
        color: AppColors.card,
        border: const BorderSide(color: AppColors.navy),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
          AppIcon(icon, size: 16, color: AppColors.navy),
          Flexible(
            child: Text(label,
                textAlign: TextAlign.center, style: appText(13, 16, weight: w700, color: AppColors.navy)),
          ),
        ]),
      );
}
