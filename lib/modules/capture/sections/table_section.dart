import 'package:flutter/material.dart';

import 'package:production_capture/logic/record_checker.dart';
import 'package:production_capture/logic/table_rows.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/modules/capture/capture_controller.dart';
import 'package:production_capture/modules/capture/sections/field_card.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/app_icon.dart';
import 'package:production_capture/widgets/common.dart';

/// Varios renglones con las mismas columnas: una tabla de operadores o una ficha
/// por evento.
class TableSection extends StatelessWidget {
  const TableSection(this.c, {super.key});
  final CaptureController c;

  FormatSection get s => c.section;
  Set<InputTarget> get _failed => {for (final e in c.errors) ?e.target};

  @override
  Widget build(BuildContext context) {
    final name = s.rowName.toLowerCase(), rows = c.rowsOf(s);
    final standards = [
      for (final f in s.fields)
        if (TableRows.standardOf(c.format, f, c.record) case final v when v.isNotEmpty) '${f.label}: el estándar es $v${f.unitSuffix}.',
    ];
    return Panel(
      title: s.name,
      subtitle: s.asCards
          ? 'Una ficha por $name. Lo que falte se completa después, corrigiendo este registro.'
          : 'Un renglón por $name. ${standards.join(' ')}',
      trailing: HelperButton('Agregar $name', key: ValueKey('add-${s.id}'), icon: AppIcons.add, onTap: () => c.addRow(s)),
      children: [
        if (rows.isEmpty) Hint(s.canBeEmpty
              ? 'Sin registros en esta ${c.noun.singular.toLowerCase()}. Si hubo un problema, toca «Agregar $name».'
              : 'Agrega al menos un $name para guardar.'),
        if (s.asCards)
          for (final (i, r) in rows.indexed) _card(i, r)
        else if (rows.isNotEmpty)
          _grid(rows),
      ],
    );
  }

  // ---- tabla ----
  static int _flex(FormatField f) => f.type == FieldType.text ? 112 : 78;

  Widget _line(List<Widget> cells, Widget? disposition, Widget end) => Row(spacing: 6, children: [
        for (final (i, f) in s.fields.indexed) ...[
          // La disposición va entre lo que se conserva y lo que se captura.
          if (disposition != null && i == _dispositionAt) Expanded(flex: 118, child: disposition),
          Expanded(flex: _flex(f), child: cells[i]),
        ],
        if (disposition != null && _dispositionAt == s.fields.length) Expanded(flex: 118, child: disposition),
        SizedBox(width: 40, child: end),
      ]);

  int get _dispositionAt => switch (s.fields.indexWhere((f) => !f.carryOver)) { -1 => s.fields.length, final i => i };

  Widget _grid(List<RecordRow> rows) {
    final head = appText(12, 15, weight: w700, color: Colors.white);
    Widget title(String t) => Text(t, textAlign: TextAlign.center, style: head);
    final totals = s.fields.any((f) => f.showTotal);
    return BorderedList(children: [
      Container(
        color: AppColors.navy,
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: _line([for (final f in s.fields) title(f.label)], s.rowDisposition ? title('Disposición') : null,
            const SizedBox()),
      ),
      for (final (i, r) in rows.indexed)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: _line([for (final f in s.fields) _cell(i, r, f)], s.rowDisposition ? _disposition(i, r) : null,
              _remove(i)),
        ),
      if (totals)
        Container(
          color: AppColors.muted,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: _line([
            for (final (i, f) in s.fields.indexed)
              if (f.showTotal)
                _two(c.hourTotal(s, f), 'Turno ${c.shiftTotal(s, f)}', key: ValueKey('total-${f.id}'))
              else
                Text(i == 0 ? 'Total' : '', style: appText(15, 20, weight: w700, color: AppColors.navy)),
          ], s.rowDisposition ? const SizedBox() : null, const SizedBox()),
        ),
    ]);
  }

  Widget _two(String value, String below, {Key? key, Color color = AppColors.navy}) => Column(
        key: key,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: appText(17, 22, weight: w700, color: color))),
          FittedBox(fit: BoxFit.scaleDown, child: Text(below, style: appText(11, 14, weight: w600))),
        ],
      );

  Widget _cell(int i, RecordRow r, FormatField f) {
    final target = InputTarget.cell(s.id, i, f.id), v = r.value(f.id), on = c.target == target;
    final asked = TableRows.asked(c.format, s, r).contains(f);
    final failed = _failed.contains(target);
    final alert = asked && TableRows.alertsOf(c.format, s, r, c.record).contains(f.id);
    if (f.type == FieldType.select) {
      return _choice(ValueKey('cell-${s.id}-$i-${f.id}'), v.isEmpty ? '—' : v, c.fieldOptions(f), failed,
          (o) => c.setCell(target, o));
    }
    final total = f.showTotal ? 'Turno ${c.shiftTotal(s, f, r)}' : '';
    final color = failed ? AppColors.error : alert ? AppColors.warning : AppColors.navy;
    return Tappable(
      key: ValueKey('cell-${s.id}-$i-${f.id}'),
      onTap: asked ? () => c.focus(target) : null,
      label: '${s.rowName} ${i + 1}, ${f.label}: ${!asked ? 'no se pide' : v.isEmpty ? 'sin capturar' : '$v${f.unitSuffix}'}'
          '${alert ? ', con alerta' : ''}${total.isEmpty ? '' : ', $total'}',
      radius: 10,
      minHeight: 52,
      dashed: !asked,
      color: failed ? AppColors.errorSoft : alert ? AppColors.warningSoft : asked && !f.carryOver ? AppColors.card : AppColors.muted,
      border: BorderSide(
          color: on
              ? AppColors.violet
              : failed ? AppColors.error : alert ? AppColors.warning : AppColors.borderStrong,
          width: 2),
      shadow: on ? AppShadows.focusSmall : null,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: total.isNotEmpty
          ? _two(asked && v.isNotEmpty ? v : '—', total, color: color)
          : Center(
              child: Text(v.isEmpty ? '—' : v,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: f.type == FieldType.text
                      ? appText(13, 17, weight: w700, color: color)
                      : appText(16, 20, weight: w700, color: color)),
            ),
    );
  }

  Widget _disposition(int i, RecordRow r) {
    final all = c.format.dispositions, idle = c.format.isIdle(r.disposition);
    final label = (all.where((d) => d.label == r.disposition).firstOrNull ?? all.firstOrNull)?.shortLabel ?? '';
    return _choice(ValueKey('disposition-${s.id}-$i'), label, [for (final d in all) d.shortLabel], false,
        (o) => c.setRowDisposition(s, i, all.firstWhere((d) => d.shortLabel == o)),
        idle: idle);
  }

  Widget _choice(Key key, String label, List<String> options, bool failed, ValueChanged<String> onChosen,
          {bool idle = false}) =>
      PopupMenuButton<String>(
        key: key,
        tooltip: '',
        onSelected: onChosen,
        color: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        itemBuilder: (_) => [
          for (final o in options)
            PopupMenuItem(value: o, child: Text(o, style: appText(15, 20, weight: w600, color: AppColors.navy))),
        ],
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 5),
          decoration: BoxDecoration(
            color: failed ? AppColors.errorSoft : idle ? AppColors.warningSoft : AppColors.card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: failed ? AppColors.error : idle ? AppColors.warning : AppColors.borderStrong, width: 2),
          ),
          child: Row(spacing: 4, children: [
            Expanded(
              child: Text(label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: appText(11, 14, weight: w700, color: AppColors.navy)),
            ),
            const AppIcon(AppIcons.down, size: 10, color: AppColors.navy),
          ]),
        ),
      );

  Widget _remove(int i) => Tappable(
        key: ValueKey('remove-${s.id}-$i'),
        onTap: () => c.removeRow(s, i),
        label: 'Quitar ${s.rowName.toLowerCase()} ${i + 1}',
        child: const Center(child: AppIcon(AppIcons.close, size: 18, color: AppColors.navy)),
      );

  // ---- fichas ----
  Widget _card(int i, RecordRow r) {
    final end = s.endField, name = s.rowName.toLowerCase();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border, width: 2),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
        Row(spacing: 12, children: [
          Text('${s.rowName} ${i + 1}', style: appText(16, 22, weight: w700, color: AppColors.navy)),
          if (end != null)
            r.value(end.id).isEmpty
                ? const StatusBadge('Abierto', BadgeTone.warning)
                : const StatusBadge('Cerrado', BadgeTone.ok),
          const Spacer(),
          if (s.rowDisposition) SizedBox(width: 170, child: _disposition(i, r)),
          AppButton('Quitar $name',
              key: ValueKey('remove-${s.id}-$i'),
              tone: ButtonTone.outline, height: kTouch, fontSize: 14, onTap: () => c.removeRow(s, i)),
        ]),
        AutoGrid(minWidth: 200, children: [
          for (final f in TableRows.asked(c.format, s, r)) _field(InputTarget.cell(s.id, i, f.id), f, r),
        ]),
      ]),
    );
  }

  Widget _field(InputTarget t, FormatField f, RecordRow r) {
    final v = r.value(f.id), failed = _failed.contains(t);
    if (f.type == FieldType.select) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: [
        FieldCaption(f.label, f.required ? 'Obligatorio' : 'Opcional', error: failed),
        _choice(ValueKey('cell-${s.id}-${t.row}-${f.id}'), v.isEmpty ? 'Elegir' : v, c.fieldOptions(f), failed,
            (o) => c.setCell(t, o)),
      ]);
    }
    return FieldCard(
      key: ValueKey('cell-${s.id}-${t.row}-${f.id}'),
      label: f.label,
      value: v,
      unit: f.unit,
      typeText: f.type.label,
      required: f.required,
      focused: c.target == t,
      error: failed,
      valueSize: f.type == FieldType.text ? FieldCard.sizeFor(v) : 24,
      onTap: () => c.focus(t),
    );
  }
}
