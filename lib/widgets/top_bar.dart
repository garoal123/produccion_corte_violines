import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:production_capture/modules/user/user_dialog.dart';
import 'package:production_capture/services/shift_service.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/app_icon.dart';
import 'package:production_capture/widgets/common.dart';

/// Barra azul: título, lado del teclado, conexión y persona que captura.
class TopBar extends StatelessWidget implements PreferredSizeWidget {
  const TopBar({super.key, required this.title, required this.subtitle, this.onHome, this.keyboardToggle = false});

  final String title;
  final String subtitle;
  final VoidCallback? onHome;
  final bool keyboardToggle;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.navy,
        child: SafeArea(
          bottom: false,
          child: Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(spacing: 16, children: [
              if (onHome != null)
                Tappable(
                  onTap: onHome,
                  label: 'Volver al inicio',
                  color: AppColors.onNavySoft,
                  child: const SizedBox.square(
                      dimension: kTouch, child: Center(child: AppIcon(AppIcons.home, size: 22, color: Colors.white))),
                ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: appText(20, 26, weight: w700, color: Colors.white)),
                    Text(subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: appText(13, 18, color: AppColors.inkNav)),
                  ],
                ),
              ),
              if (keyboardToggle) const _KeyboardSide(),
              const _ConnectionPill(),
              const _UserButton(),
            ]),
          ),
        ),
      );
}

/// Fijo en «En línea», como en el prototipo. Los estados sin conexión y de
/// sincronización faltan por diseñar.
class _ConnectionPill extends StatelessWidget {
  const _ConnectionPill();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(color: AppColors.onNavySoft, borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: MainAxisSize.min, spacing: 8, children: [
          Container(
              width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFF6FD39B), shape: BoxShape.circle)),
          Text('En línea', style: appText(14, 20, weight: w600, color: Colors.white)),
        ]),
      );
}

class _UserButton extends StatelessWidget {
  const _UserButton();

  @override
  Widget build(BuildContext context) => Obx(() {
        final user = Get.find<ShiftService>().user.value!;
        return Tappable(
          onTap: () => UserDialog.show(),
          label: 'Cambiar de usuario. Captura ${user.name}',
          color: AppColors.onNavySoft,
          padding: const EdgeInsets.fromLTRB(4, 4, 16, 4),
          child: Row(mainAxisSize: MainAxisSize.min, spacing: 12, children: [
            Avatar(user.initials),
            Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(user.name, style: appText(14, 18, weight: w700, color: Colors.white)),
              Text(user.role, style: appText(12, 16, color: AppColors.inkNav)),
            ]),
          ]),
        );
      });
}

/// «Izquierda / Derecha»: dónde se abre el teclado.
class _KeyboardSide extends StatelessWidget {
  const _KeyboardSide();

  @override
  Widget build(BuildContext context) => Obx(() {
        final side = Get.find<ShiftService>().keyboardOnLeft;
        Widget option(String label, bool left) {
          final on = side.value == left;
          final fg = on ? AppColors.navy : AppColors.inkNav;
          return Tappable(
            onTap: () => side.value = left,
            selected: on,
            label: 'Teclado a la ${label.toLowerCase()}',
            color: on ? AppColors.card : Colors.transparent,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
              AppIcon(AppIcons.keyboard, size: 16, color: fg),
              Text(label, style: appText(13, 18, weight: w700, color: fg)),
            ]),
          );
        }

        return Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(color: AppColors.onNavySoft, borderRadius: BorderRadius.circular(999)),
          child: Row(mainAxisSize: MainAxisSize.min, spacing: 2, children: [
            option('Izquierda', true),
            option('Derecha', false),
          ]),
        );
      });
}
