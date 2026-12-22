import 'package:flutter/material.dart';

import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/common.dart';

/// Tarjeta de un dato: etiqueta, valor grande, tipo y una acción al pie.
class FieldCard extends StatelessWidget {
  const FieldCard({
    super.key,
    required this.label,
    required this.value,
    required this.unit,
    required this.typeText,
    required this.required,
    required this.focused,
    required this.error,
    required this.onTap,
    this.actionText,
    this.onAction,
  });

  final String label;
  final String value;
  final String unit;
  final String typeText;
  final bool required;
  final bool focused;
  final bool error;
  final VoidCallback onTap;
  final String? actionText;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Tappable(
        onTap: onTap,
        radius: 14,
        minHeight: 112,
        color: error ? AppColors.errorSoft : AppColors.card,
        border: BorderSide(
            color: focused ? AppColors.violet : (error ? AppColors.error : AppColors.borderStrong), width: 2),
        shadow: focused ? AppShadows.focus : null,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8, children: [
            Expanded(child: Text(label, style: appText(13, 16, weight: w700, color: AppColors.navy))),
            if (required) Text('Obligatorio', style: appText(13, 16, weight: w700, color: AppColors.error)),
          ]),
          const SizedBox(height: 4),
          SizedBox(
            height: 40,
            child: value.isEmpty
                ? Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Toca para capturar', style: appText(16, 22, weight: w600, color: AppColors.inkMuted)),
                  )
                : FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(text: value),
                        if (unit.isNotEmpty) TextSpan(text: '  $unit', style: appText(14, 20, weight: w700)),
                      ]),
                      style: appText(32, 40, weight: w700, color: AppColors.navy),
                    ),
                  ),
          ),
          const Spacer(),
          Text(typeText.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: appText(11, 14, weight: w700).copyWith(letterSpacing: .3)),
          if (actionText == null)
            const SizedBox(height: 6)
          else
            // La pastilla mide 28 px, pero se toca en 44.
            Semantics(
              button: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onAction,
                child: Container(
                  height: kTouch,
                  alignment: Alignment.centerLeft,
                  child: Container(
                    height: 28,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: AppColors.muted,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.borderStrong),
                    ),
                    child: Center(
                      widthFactor: 1,
                      child: Text(actionText!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: appText(12, 16, weight: w700, color: AppColors.navy)),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      );
}
