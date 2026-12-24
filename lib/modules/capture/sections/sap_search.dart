import 'package:flutter/material.dart';

import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/modules/capture/capture_controller.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/common.dart';

/// Códigos SAP que coinciden con lo tecleado, por número o descripción.
class SapSearch extends StatelessWidget {
  const SapSearch(this.c, {super.key});
  final CaptureController c;

  static final _newCode = RegExp(r'^\d{7,12}$');

  @override
  Widget build(BuildContext context) {
    final query = c.record.sapQuery.trim(), found = c.sap.search(query);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.violet, width: 2),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
        Row(spacing: 12, children: [
          Expanded(
            child: Text(query.isEmpty ? 'Códigos SAP' : 'Resultados de «$query»',
                style: appText(16, 24, weight: w700, color: AppColors.navy)),
          ),
          Text(found.isEmpty ? 'Ningún código coincide' : 'Toca uno para llenar sus datos', style: appText(14, 24)),
        ]),
        if (found.isNotEmpty) AutoGrid(minWidth: 250, gap: 8, children: [for (final s in found) _option(s)]),
        if (found.isEmpty && _newCode.hasMatch(query))
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton('Usar $query como código nuevo',
                tone: ButtonTone.outline, onTap: () => c.chooseSap(query)),
          ),
      ]),
    );
  }

  Widget _option(SapCode s) {
    final on = c.record.value(c.format.sapField!.id) == s.code;
    final color = on ? Colors.white : AppColors.navy;
    return Tappable(
      key: ValueKey('sap-${s.code}'),
      onTap: () => c.chooseSap(s.code),
      selected: on,
      radius: 12,
      minHeight: 60,
      color: on ? AppColors.navy : AppColors.card,
      border: BorderSide(color: on ? AppColors.navy : AppColors.borderStrong),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 2, children: [
        Row(spacing: 8, children: [
          Expanded(child: Text(s.code, style: appText(16, 24, weight: w700, color: color))),
          if (c.sap.specification(c.format, s.code) != null)
            Text('Con especificaciones',
                style: appText(11, 24, weight: w700, color: on ? Colors.white : AppColors.ok)),
        ]),
        Text(s.summary.isEmpty ? 'Sin descripción' : s.summary,
            style: appText(13, 17, color: on ? Colors.white : AppColors.ink)),
      ]),
    );
  }
}
