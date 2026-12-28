import 'package:flutter/material.dart';

import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/app_icon.dart';
import 'package:production_capture/widgets/common.dart';

enum KeyTone { normal, function, confirm }

/// Tecla de los teclados propios (captura y nómina).
class KeyButton extends StatelessWidget {
  const KeyButton(this.label, this.onTap,
      {super.key, this.tone = KeyTone.normal, this.semantics, this.icon, this.active = false, this.fontSize = 26,
      this.radius = 12, this.iconSize = 22});

  final String label;

  /// null la deja deshabilitada.
  final VoidCallback? onTap;
  final KeyTone tone;
  final String? semantics;
  final IconShape? icon;
  final bool active;
  final double fontSize;
  final double radius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final light = active || tone == KeyTone.confirm;
    final fg = light ? Colors.white : AppColors.navy;
    return Opacity(
      opacity: onTap == null ? .35 : 1,
      child: Tappable(
        onTap: onTap,
        label: semantics ?? label,
        selected: active ? true : null,
        radius: radius,
        minHeight: 0,
        color: active
            ? AppColors.navy
            : switch (tone) {
                KeyTone.normal => AppColors.card,
                KeyTone.function => AppColors.keyFunction,
                KeyTone.confirm => AppColors.success,
              },
        shadow: const [BoxShadow(color: Color(0x2E191862), offset: Offset(0, 1))],
        child: Center(
          child: icon != null
              ? AppIcon(icon!, size: iconSize, color: fg)
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(label, style: appText(fontSize, fontSize * 1.2, weight: w700, color: fg)),
                  ),
                ),
        ),
      ),
    );
  }
}
