import 'package:flutter/material.dart';

import 'package:production_capture/logic/record_checker.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/modules/capture/capture_controller.dart';
import 'package:production_capture/modules/capture/sections/field_card.dart';
import 'package:production_capture/widgets/common.dart';

/// Claves de catálogo con kg u horas: desperdicio, rechazo y tiempo muerto.
class CatalogSection extends StatelessWidget {
  const CatalogSection(this.c, {super.key});
  final CaptureController c;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 16, children: [
        for (final id in c.section.catalogs) _catalog(c.configuration.catalogs[id]!),
      ]);

  Widget _catalog(Catalog catalog) {
    final amounts = c.record.keys[catalog.id] ?? const <String, String>{};
    final codes = amounts.keys.toList()..sort();
    final failed = {for (final e in c.errors) ?e.target};
    return Panel(
      title: catalog.name,
      subtitle: 'Elige las claves que aplican y captura ${catalog.inHours ? 'las horas' : 'los kilos'} de cada una. '
          'Las claves activas para ${c.workCenterName} vienen de la plataforma.',
      wrapTrailing: true,
      trailing: StatusBadge(c.keyTotalText(catalog),
          c.checker.catalogOverLimit(c.record, catalog.id) ? BadgeTone.warning : BadgeTone.neutral),
      children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final k in c.keysFor(catalog))
            ChoiceButton('${k.code} · ${k.description}',
                selected: amounts.containsKey(k.code), showCheck: true, onTap: () => c.toggleKey(catalog.id, k.code)),
        ]),
        if (codes.isEmpty)
          Hint('Sin ${catalog.name.toLowerCase()} en ${c.noun.pick('este', 'esta')} '
              '${c.noun.singular.toLowerCase()}. Si hubo, toca la clave que aplica.')
        else
          AutoGrid(children: [
            for (final code in codes)
              FieldCard(
                key: ValueKey('amount-${catalog.id}-$code'),
                label: '$code · ${catalog.key(code)?.description ?? ''}',
                value: amounts[code]!,
                unit: catalog.unit,
                typeText: catalog.key(code)?.requiresComment ?? false
                    ? 'Pide comentario en el cierre'
                    : FieldType.decimal.label,
                required: true,
                focused: c.target == InputTarget.key(catalog.id, code),
                error: failed.contains(InputTarget.key(catalog.id, code)),
                onTap: () => c.focus(InputTarget.key(catalog.id, code)),
                actionText: 'Quitar clave',
                onAction: () => c.removeKey(catalog.id, code),
              ),
          ]),
      ],
    );
  }
}
