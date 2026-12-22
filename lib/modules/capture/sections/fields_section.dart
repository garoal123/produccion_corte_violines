import 'package:flutter/material.dart';

import 'package:production_capture/logic/record_checker.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/modules/capture/capture_controller.dart';
import 'package:production_capture/modules/capture/sections/field_card.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/common.dart';

/// Campos de número, fracción, hora, texto y selección.
class FieldsSection extends StatelessWidget {
  const FieldsSection(this.c, {super.key});
  final CaptureController c;

  @override
  Widget build(BuildContext context) {
    final fields = c.section.fields;
    final failed = {for (final e in c.errors) ...e.fieldIds, for (final e in c.errors) ?e.target?.id};
    return Panel(
      title: c.section.name,
      subtitle: 'Toca un campo para capturarlo con el teclado lateral; «Siguiente» avanza al próximo campo.',
      trailing: c.canUsePrevious
          ? Tappable(
              onTap: c.usePreviousValues,
              color: AppColors.card,
              border: const BorderSide(color: AppColors.success, width: 2),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(mainAxisSize: MainAxisSize.min, spacing: 8, children: [
                const Icon(Icons.history_rounded, size: 20, color: AppColors.success),
                Text('Usar valores anteriores', style: appText(15, 20, weight: w700, color: AppColors.success)),
              ]),
            )
          : null,
      children: [
        if (fields.any((f) => f.type != FieldType.select))
          AutoGrid(children: [
            for (final f in fields)
              if (f.type != FieldType.select) _card(f, failed.contains(f.id)),
          ]),
        for (final f in fields)
          if (f.type == FieldType.select)
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: [
              FieldCaption(f.label, f.required ? 'Obligatorio' : 'Opcional', error: failed.contains(f.id)),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final o in f.options)
                  ChoiceButton(o, selected: c.record.value(f.id) == o, onTap: () => c.selectOption(f, o)),
              ]),
            ]),
      ],
    );
  }

  Widget _card(FormatField f, bool error) {
    final previous = c.previousValue(f);
    final range = f.type.isNumeric && (f.min != null || f.max != null) ? ' · ${f.rangeText}' : '';
    return FieldCard(
      key: ValueKey('field-${f.id}'),
      label: f.label,
      value: c.record.value(f.id),
      unit: f.unit,
      typeText: '${f.type.label}$range',
      required: f.required,
      focused: c.target == InputTarget.value(f.id),
      error: error,
      onTap: () => c.focus(InputTarget.value(f.id)),
      actionText: previous.isEmpty ? null : 'Anterior: $previous${f.unitSuffix}',
      onAction: () => c.usePreviousValue(f),
    );
  }
}
