import 'package:flutter/material.dart';

import 'package:production_capture/logic/record_checker.dart';
import 'package:production_capture/modules/capture/capture_controller.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/app_icon.dart';
import 'package:production_capture/widgets/common.dart';

/// Cierre del registro: reglas, alertas y observaciones.
class ClosingSection extends StatelessWidget {
  const ClosingSection(this.c, {super.key});
  final CaptureController c;

  @override
  Widget build(BuildContext context) {
    final results = c.checker.evaluate(c.record, c.saved);
    final required = results.any((r) => r.requiresNotes);
    final missing = c.errors.isNotEmpty;
    final notes = c.record.notes;
    final focused = c.target?.kind == TargetKind.notes;
    final failed = c.errors.any((e) => e.target?.kind == TargetKind.notes);
    return Panel(
      title: 'Cierre del registro',
      subtitle: 'Reglas configuradas en la plataforma para este formato y cómo va el registro.',
      children: [
        BorderedList(children: [
          for (final r in results)
            _rule(
                r.name,
                r.detail,
                r.informative
                    ? 'Informativo'
                    : r.alert
                        ? (r.requiresNotes ? 'Pide observación' : 'Revisar')
                        : 'Dentro de regla',
                r.informative ? BadgeTone.neutral : (r.alert ? BadgeTone.warning : BadgeTone.ok)),
          if (results.isEmpty)
            _rule('Campos obligatorios', 'Este formato solo valida campos obligatorios y rangos',
                missing ? 'Revisar' : 'Dentro de regla', missing ? BadgeTone.warning : BadgeTone.ok),
        ]),
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: [
          FieldCaption('Observaciones generales', required ? 'Obligatorias por regla' : 'Opcionales'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final q in c.quickNotes)
              Tappable(
                onTap: () => c.addNote(q),
                color: AppColors.muted,
                dashed: true,
                border: const BorderSide(color: AppColors.navySoft),
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
                child: Text('+ $q', style: appText(13, 18, weight: w600, color: AppColors.navy)),
              ),
          ]),
          Tappable(
            key: const ValueKey('notes'),
            onTap: () => c.focus(const InputTarget.notes()),
            radius: 12,
            minHeight: 96,
            color: failed ? AppColors.errorSoft : AppColors.card,
            border: BorderSide(
                color: focused ? AppColors.violet : (failed ? AppColors.error : AppColors.borderStrong), width: 2),
            shadow: focused ? AppShadows.focus : null,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 20, children: [
              Text(notes.isEmpty ? 'Describe qué pasó y qué se hizo' : notes,
                  style: appText(16, 24, color: notes.isEmpty ? AppColors.inkMuted : AppColors.navy)),
              Row(spacing: 6, children: [
                const AppIcon(AppIcons.keyboard, size: 16, color: AppColors.ink),
                Text('Toca para escribir con el teclado', style: appText(12, 24, weight: w700)),
              ]),
            ]),
          ),
        ]),
      ],
    );
  }

  Widget _rule(String name, String detail, String state, BadgeTone tone) => Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(spacing: 16, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2, children: [
              Text(name, style: appText(15, 24, weight: w700, color: AppColors.navy)),
              Text(detail, style: appText(13, 18)),
            ]),
          ),
          StatusBadge(state, tone, dot: true),
        ]),
      );
}
