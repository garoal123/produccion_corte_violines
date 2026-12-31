import 'package:flutter/material.dart';

import 'package:production_capture/logic/record_checker.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/modules/capture/capture_controller.dart';
import 'package:production_capture/modules/capture/sections/field_card.dart';
import 'package:production_capture/modules/capture/sections/sap_search.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/app_icon.dart';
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
      wrapTrailing: true,
      trailing: c.canScan || c.canUsePrevious
          ? Wrap(spacing: 12, runSpacing: 12, children: [
              if (c.canScan)
                HelperButton('Escanear etiqueta',
                    icon: AppIcons.scan, filled: true, onTap: () => c.setScan(ScanStep.camera)),
              if (c.canUsePrevious)
                HelperButton('Usar valores anteriores', icon: AppIcons.history, onTap: c.usePreviousValues),
            ])
          : null,
      children: [
        if (c.searchingSap)
          Padding(padding: const EdgeInsets.only(bottom: 12), child: SapSearch(c))
        else if (c.record.recalledOn.isNotEmpty && fields.any((f) => f.type == FieldType.sap))
          _recalled(),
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
                for (final o in c.fieldOptions(f))
                  ChoiceButton(o, selected: c.record.value(f.id) == o, onTap: () => c.selectOption(f, o)),
              ]),
            ]),
      ],
    );
  }

  Widget _recalled() => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: AppColors.okSoft, borderRadius: BorderRadius.circular(10)),
        child: Row(spacing: 8, children: [
          AppIcon(AppIcons.check.withStroke(2.4), size: 18, color: AppColors.ok),
          Expanded(
            child: Text(
                'Se llenó con lo último capturado para este código (${c.record.recalledOn}). Puedes editarlo.',
                style: appText(14, 20, color: AppColors.navy)),
          ),
        ]),
      );

  Widget _card(FormatField f, bool error) {
    final value = c.record.value(f.id), sap = f.type == FieldType.sap;
    final fromLabel = value.isNotEmpty && c.record.labelFields.contains(f.id);
    final previous = sap || fromLabel ? '' : c.previousValue(f);
    final target = sap ? InputTarget.sap(f.id) : InputTarget.value(f.id);
    return FieldCard(
      key: ValueKey('field-${f.id}'),
      label: f.label,
      value: value,
      unit: f.unit,
      typeText: _footer(f, value, fromLabel),
      plainType: sap,
      placeholder: f.automatic ? 'Se llena solo' : 'Toca para capturar',
      automatic: f.automatic,
      valueSize: sap ? 24 : (f.type == FieldType.text ? FieldCard.sizeFor(value) : 32),
      required: f.required,
      focused: c.target == target,
      error: error,
      onTap: () => c.focus(target),
      actionText: previous.isEmpty ? null : 'Anterior: $previous${f.unitSuffix}',
      onAction: () => c.usePreviousValue(f),
    );
  }

  /// Por qué dato lleva la cuenta: «Orden de producción».
  String _countOf(FormatField f) {
    final id = f.resetsBy.replaceFirst(headerRef, '');
    return (c.format.header.where((h) => h.id == id).firstOrNull?.label ?? c.format.fieldLabel(id)).toLowerCase();
  }

  String _footer(FormatField f, String value, bool fromLabel) {
    if (f.type == FieldType.sap) {
      if (value.isEmpty) return 'Busca por código o descripción';
      final code = c.sap.find(value);
      return code == null || code.description.isEmpty ? 'Código nuevo, sin descripción' : code.summary;
    }
    if (fromLabel) return 'Leído de la etiqueta';
    if (c.record.linkedFields[f.id] case final from? when value.isNotEmpty) return 'Viene de $from · editable';
    if (f.sameAs case final from?) return 'Se toma de ${c.format.fieldLabel(from)}';
    if (f.sequence) return 'Consecutivo de ${_countOf(f)} · editable';
    if (f.automatic) return f.formula == null ? 'Se llena solo' : 'Se calcula solo';
    return '${f.type.label}${f.type.isNumeric && (f.min != null || f.max != null) ? ' · ${f.rangeText}' : ''}';
  }
}
