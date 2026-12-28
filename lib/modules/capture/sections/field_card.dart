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
    this.placeholder = 'Toca para capturar',
    this.plainType = false,
    this.automatic = false,
    this.valueSize = 32,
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
  final String placeholder;

  /// El texto del pie va como se escribe, sin mayúsculas (descripción SAP).
  final bool plainType;

  /// Se llena solo: no se toca.
  final bool automatic;
  final double valueSize;

  /// Tamaño para que un texto largo quepa sin encogerse.
  static double sizeFor(String text) => text.length > 12 ? 18 : (text.length > 8 ? 24 : 32);

  @override
  Widget build(BuildContext context) => Tappable(
        onTap: automatic ? null : onTap,
        radius: 14,
        minHeight: 112,
        color: error ? AppColors.errorSoft : (automatic ? AppColors.muted : AppColors.card),
        dashed: automatic,
        border: BorderSide(
            color: error ? AppColors.error : (focused ? AppColors.violet : AppColors.borderStrong), width: 2),
        shadow: focused ? AppShadows.focus : null,
        child: Stack(fit: StackFit.passthrough, children: [
          Padding(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14), child: _content()),
          // La pastilla mide 28 px, pero se toca en 44.
          if (actionText != null)
            Positioned(
              right: 18,
              bottom: 14 - (kTouch - 28) / 2,
              child: Semantics(
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onAction,
                  child: SizedBox(height: kTouch, child: Center(widthFactor: 1, child: _action())),
                ),
              ),
            ),
        ]),
      );

  Widget _content() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8, children: [
            Expanded(child: Text(label, style: appText(13, 16, weight: w700, color: AppColors.navy))),
            if (required) Text('Obligatorio', style: appText(13, 16, weight: w700, color: AppColors.error)),
          ]),
          const SizedBox(height: 4),
          ConstrainedBox(constraints: const BoxConstraints(minHeight: 40), child: _value()),
          const SizedBox(height: 4),
          const Spacer(),
          Row(spacing: 8, children: [
            Expanded(
              child: Text(plainType ? typeText : typeText.toUpperCase(),
                  style: plainType
                      ? appText(12, 15, weight: w700)
                      : appText(11, 24, weight: w700).copyWith(letterSpacing: .44)),
            ),
            // El lugar que ocupa la pastilla.
            if (actionText != null)
              Visibility.maintain(visible: false, child: ExcludeSemantics(child: _action())),
          ]),
        ]);

  Widget _value() => value.isEmpty
      ? Text(placeholder, style: appText(16, 24, weight: w600, color: AppColors.inkMuted))
      : Text.rich(
          TextSpan(children: [
            TextSpan(text: value),
            if (unit.isNotEmpty) TextSpan(text: '  $unit', style: appText(14, 20, weight: w700)),
          ]),
          style: appText(valueSize, valueSize == 18 ? 24 : valueSize + 8, weight: w700, color: AppColors.navy),
        );

  Widget _action() => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 134),
        child: FittedBox(
          fit: BoxFit.scaleDown,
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
              child: Text(actionText!, maxLines: 1, style: appText(12, 16, weight: w700, color: AppColors.navy)),
            ),
          ),
        ),
      );
}
