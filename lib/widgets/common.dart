import 'package:flutter/material.dart';

import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/app_icon.dart';

/// Superficie que se toca: color, borde y forma en un solo lugar.
class Tappable extends StatelessWidget {
  const Tappable({
    super.key,
    required this.onTap,
    required this.child,
    this.color = Colors.transparent,
    this.radius = 999,
    this.border,
    this.shadow,
    this.selected,
    this.label,
    this.padding = EdgeInsets.zero,
    this.minHeight = kTouch,
    this.dashed = false,
  });

  final VoidCallback? onTap;
  final Widget child;
  final Color color;
  final double radius;
  final BorderSide? border;
  final List<BoxShadow>? shadow;

  /// Para lectores de pantalla, en controles que quedan elegidos.
  final bool? selected;
  final String? label;
  final EdgeInsets padding;
  final double minHeight;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    Widget body = Material(
      color: color,
      shape: RoundedRectangleBorder(borderRadius: r, side: dashed ? BorderSide.none : border ?? BorderSide.none),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
    if (dashed && border != null) {
      body = CustomPaint(foregroundPainter: DashedBorderPainter(border!, radius), child: body);
    }
    if (shadow != null) body = DecoratedBox(decoration: BoxDecoration(borderRadius: r, boxShadow: shadow), child: body);
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: selected,
      label: label,
      excludeSemantics: label != null,
      onTap: label != null ? onTap : null,
      child: body,
    );
  }
}

class DashedBorderPainter extends CustomPainter {
  const DashedBorderPainter(this.side, this.radius);
  final BorderSide side;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = side.toPaint()..style = PaintingStyle.stroke;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(side.width / 2), Radius.circular(radius - side.width / 2)));
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 9) {
        canvas.drawPath(m.extractPath(d, d + 5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(DashedBorderPainter old) => old.side != side || old.radius != radius;
}

enum ButtonTone { success, navy, danger, outline }

/// Botón principal de 52 px.
class AppButton extends StatelessWidget {
  const AppButton(this.label,
      {super.key, required this.onTap, this.tone = ButtonTone.navy, this.icon, this.trailing, this.expand = false,
      this.height = 52, this.fontSize = 16});

  final String label;
  final VoidCallback? onTap;
  final ButtonTone tone;
  final IconShape? icon;
  final IconShape? trailing;
  final bool expand;
  final double height;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final outline = tone == ButtonTone.outline;
    final fg = outline ? AppColors.navy : Colors.white;
    return Tappable(
      onTap: onTap,
      minHeight: height,
      color: switch (tone) {
        ButtonTone.success => AppColors.success,
        ButtonTone.navy => AppColors.navy,
        ButtonTone.danger => AppColors.danger,
        ButtonTone.outline => AppColors.card,
      },
      border: outline ? const BorderSide(color: AppColors.navy, width: 2) : null,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: SizedBox(
        height: height,
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[AppIcon(icon!, size: 20, color: fg), const SizedBox(width: 8)],
            Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: appText(fontSize, fontSize * 1.4, weight: w700, color: fg)),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), AppIcon(trailing!, size: 20, color: fg)],
          ],
        ),
      ),
    );
  }
}

enum BadgeTone { ok, warning, error, neutral }

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.text, this.tone, {super.key, this.dot = false, this.solid = false, this.strong = false});
  final String text;
  final BadgeTone tone;
  final bool dot;
  final bool solid;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = switch (tone) {
      BadgeTone.ok => (AppColors.ok, AppColors.okSoft),
      BadgeTone.warning => (AppColors.warning, AppColors.warningSoft),
      BadgeTone.error => (AppColors.error, AppColors.errorSoft),
      BadgeTone.neutral => (AppColors.closed, AppColors.closedSoft),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(color: solid ? fg : bg, borderRadius: BorderRadius.circular(4)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (dot) ...[
          Container(width: 8, height: 8, decoration: BoxDecoration(color: fg, shape: BoxShape.circle)),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: appText(12, 16, weight: strong ? w700 : w600, color: solid ? Colors.white : fg)
                  .copyWith(letterSpacing: strong ? .5 : 0)),
        ),
      ]),
    );
  }
}

/// Tarjeta blanca con título, ayuda y algo a la derecha.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.title, this.subtitle = '', required this.children, this.trailing,
      this.wrapTrailing = false});
  final String title;
  final String subtitle;
  final Widget? trailing;

  /// Va en su propia fila, para no quitarle ancho a la ayuda.
  final bool wrapTrailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(24),
        decoration:
            BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16), boxShadow: AppShadows.card),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 16, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
            Row(spacing: 12, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2, children: [
                  Text(title, style: appText(20, 26, weight: w700, color: AppColors.navy)),
                  if (subtitle.isNotEmpty) Text(subtitle, style: appText(14, 24)),
                ]),
              ),
              if (!wrapTrailing) ?trailing,
            ]),
            if (wrapTrailing) ?trailing,
          ]),
          ...children,
        ]),
      );
}

/// Nota gris dentro de un panel.
class Hint extends StatelessWidget {
  const Hint(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(color: AppColors.muted, borderRadius: BorderRadius.circular(12)),
        child: Text(text, style: appText(14, 20)),
      );
}

/// Lista con borde y divisiones entre filas.
class BorderedList extends StatelessWidget {
  const BorderedList({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        foregroundDecoration:
            BoxDecoration(border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.all(1),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (i, c) in children.indexed) ...[
              if (i > 0) const Divider(height: 1, thickness: 1, color: AppColors.border),
              c,
            ],
          ]),
        ),
      );
}

/// Rejilla de columnas iguales: tantas como quepan con [minWidth].
class AutoGrid extends StatelessWidget {
  const AutoGrid({super.key, required this.children, this.minWidth = 230, this.gap = 12});
  final List<Widget> children;
  final double minWidth;
  final double gap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final columns = ((box.maxWidth + gap) / (minWidth + gap)).floor().clamp(1, 12);
        return Column(spacing: gap, children: [
          for (var i = 0; i < children.length; i += columns)
            IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: gap, children: [
                for (var c = 0; c < columns; c++)
                  Expanded(child: i + c < children.length ? children[i + c] : const SizedBox()),
              ]),
            ),
        ]);
      });
}

/// Opción en forma de pastilla (claves de catálogo y campos de selección).
class ChoiceButton extends StatelessWidget {
  const ChoiceButton(this.label, {super.key, required this.selected, required this.onTap, this.showCheck = false,
      this.small = false});
  final String label;
  final bool selected;
  final bool showCheck;

  /// 44 px, para una fila de opciones dentro de otra pantalla.
  final bool small;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tappable(
        onTap: onTap,
        selected: selected,
        minHeight: small ? kTouch : 48,
        color: selected ? AppColors.navy : AppColors.card,
        border: BorderSide(color: selected ? AppColors.navy : AppColors.borderStrong, width: 2),
        padding: EdgeInsets.symmetric(horizontal: small ? 16 : 20, vertical: 10),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (selected && showCheck) ...[
            AppIcon(AppIcons.check.withStroke(2.6), size: 16, color: Colors.white),
            const SizedBox(width: 8),
          ],
          Flexible(
            child:
                Text(label, style: appText(small ? 14 : 15, 22, weight: w700, color: selected ? Colors.white : AppColors.navy)),
          ),
        ]),
      );
}

/// Etiqueta en mayúsculas con una nota a la derecha.
class FieldCaption extends StatelessWidget {
  const FieldCaption(this.label, this.note, {super.key, this.error = false});
  final String label;
  final String note;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final style = appText(13, 16, weight: w700, color: error ? AppColors.error : AppColors.navy)
        .copyWith(letterSpacing: .5);
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Flexible(child: Text(label.toUpperCase(), style: style)),
      const SizedBox(width: 12),
      Text(note.toUpperCase(), style: style),
    ]);
  }
}

class Avatar extends StatelessWidget {
  const Avatar(this.initials, {super.key, this.size = 36, this.color = AppColors.violet, this.fontSize = 14});
  final String initials;
  final double size;
  final double fontSize;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Text(initials, style: appText(fontSize, fontSize * 1.3, weight: w700, color: Colors.white)),
      );
}

/// Botón de 44 px para una ayuda de captura, con borde o relleno.
class HelperButton extends StatelessWidget {
  const HelperButton(this.label, {super.key, required this.icon, required this.onTap, this.filled = false});
  final String label;
  final IconShape icon;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = filled ? Colors.white : AppColors.success;
    return Tappable(
      onTap: onTap,
      color: filled ? AppColors.success : AppColors.card,
      border: const BorderSide(color: AppColors.success, width: 2),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(mainAxisSize: MainAxisSize.min, spacing: 8, children: [
        AppIcon(icon, size: 18, color: fg),
        Text(label, style: appText(15, 20, weight: w700, color: fg)),
      ]),
    );
  }
}
