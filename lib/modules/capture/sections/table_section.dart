import 'package:flutter/material.dart';

import 'package:production_capture/logic/numbers.dart';
import 'package:production_capture/logic/record_checker.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/modules/capture/capture_controller.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/app_icon.dart';
import 'package:production_capture/widgets/common.dart';

/// Sección con varios renglones: operadores en una tabla o eventos en fichas.
class TableSection extends StatelessWidget {
  const TableSection(this.c, {super.key});
  final CaptureController c;

  FormatSection get _s => c.section;
  String get _row => _s.rowNoun!.singular;

  @override
  Widget build(BuildContext context) {
    final rows = c.rowsOf(_s), failed = {for (final e in c.errors) ...e.fieldIds};
    bool wrong(int i, FormatField f) => failed.contains('${_s.id}/$i/${f.id}');
    return Panel(
      title: _s.name,
      trailing: HelperButton('Agregar ${_row.toLowerCase()}',
          key: const ValueKey('add-row'), icon: AppIcons.add, onTap: c.addRow),
      children: [
        if (rows.isEmpty)
          Hint(_s.canBeEmpty
              ? 'Sin registros en esta ${c.noun.singular.toLowerCase()}. Si hubo un problema, toca «Agregar ${_row.toLowerCase()}».'
              : 'Agrega al menos un ${_row.toLowerCase()} para guardar.')
        else if (_s.rowsAsCards)
          for (final (i, row) in rows.indexed) _card(i, row, wrong)
        else
          _table(rows, wrong),
      ],
    );
  }

  Widget _remove(int i) => Tappable(
        key: ValueKey('remove-row-$i'),
        onTap: () => c.removeRow(i),
        label: 'Quitar ${_row.toLowerCase()} ${i + 1}',
        child: const SizedBox.square(
            dimension: kTouch, child: Center(child: AppIcon(AppIcons.close, size: 18, color: AppColors.ink))),
      );

  // ---- tabla ----

  /// La disposición va después de las columnas que se copian de la hora anterior.
  Widget _line(List<Widget> cells, Widget? disposition, Widget end) {
    final split = _s.fields.where((f) => f.carried).length;
    Widget cell(int i) => Expanded(flex: _flex(_s.fields[i]), child: cells[i]);
    return Row(spacing: 8, children: [
      for (var i = 0; i < split; i++) cell(i),
      if (disposition != null) Expanded(flex: 122, child: disposition),
      for (var i = split; i < cells.length; i++) cell(i),
      end,
    ]);
  }

  /// Un texto de nombre largo, como «Operación», necesita más ancho.
  static int _flex(FormatField f) => f.type == FieldType.text && f.label.length > 6 ? 118 : 84;

  Widget _table(List<RecordRow> rows, bool Function(int, FormatField) wrong) {
    Widget title(String text) => Text(text,
        textAlign: TextAlign.center, style: appText(13, 16, weight: w700, color: Colors.white));
    return BorderedList(children: [
      Container(
        color: AppColors.navy,
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: _line([for (final f in _s.fields) title(f.label)], _s.rowDisposition ? title('Disposición') : null,
            const SizedBox(width: kTouch)),
      ),
      for (final (i, row) in rows.indexed)
        Padding(
          padding: const EdgeInsets.all(8),
          child: _line(
            [for (final f in _s.fields) _cell(i, row, f, wrong(i, f))],
            _s.rowDisposition ? _disposition(i, row) : null,
            _remove(i),
          ),
        ),
      if (_s.fields.any(_hasTotal))
        Container(
          color: AppColors.muted,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: _line(
            [
              for (final (i, f) in _s.fields.indexed)
                if (_hasTotal(f))
                  _amounts(trimNumber(c.sumOf(rows, f)), c.rowTotal(_s, null, f), 17)
                else if (i == 0)
                  Text('Total',
                      textAlign: TextAlign.center, style: appText(17, 24, weight: w700, color: AppColors.navy))
                else
                  const SizedBox(),
            ],
            _s.rowDisposition ? const SizedBox() : null,
            const SizedBox(width: kTouch),
          ),
        ),
    ]);
  }

  static bool _hasTotal(FormatField f) => f.type.isNumeric && !f.carried;

  /// La cantidad y, debajo, lo que va en el turno.
  Widget _amounts(String value, double total, double size) =>
      Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: appText(size, size + 5, weight: w700, color: AppColors.navy))),
        FittedBox(
            fit: BoxFit.scaleDown, child: Text('Turno ${trimNumber(total)}', style: appText(12, 16, weight: w600))),
      ]);

  BoxDecoration _box({bool on = false, bool error = false, bool filled = false, bool low = false}) => BoxDecoration(
        color: error
            ? AppColors.errorSoft
            : low
                ? AppColors.warningSoft
                : (filled ? AppColors.muted : AppColors.card),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
            color: on ? AppColors.violet : (error ? AppColors.error : AppColors.borderStrong), width: 2),
      );

  Widget _cell(int i, RecordRow row, FormatField f, bool error) {
    final value = row.value(f.id), target = InputTarget.cell(_s.id, i, f.id);
    if (f.type == FieldType.select) {
      return _menu(ValueKey('cell-$i-${f.id}'), value, {for (final o in f.options) o: o},
          (v) => c.setCell(i, f, v), error: error);
    }
    final asked = c.checker.columnsOf(_s, row).contains(f);
    final shown = value.isEmpty || !asked ? '—' : value;
    return Semantics(
      button: true,
      label: '$_row ${i + 1}, ${f.label}: ${value.isEmpty ? 'sin capturar' : value}',
      excludeSemantics: true,
      onTap: asked ? () => c.focus(target) : null,
      child: GestureDetector(
        key: ValueKey('cell-$i-${f.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: asked ? () => c.focus(target) : null,
        child: Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: _box(
              on: c.target == target,
              error: error,
              filled: f.carried || !asked,
              low: c.checker.isBelow(f, row, c.record)),
          child: _hasTotal(f)
              ? _amounts(shown, c.rowTotal(_s, row, f), 15)
              : Center(
                  child: f.type == FieldType.text
                      ? Text(shown,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: appText(15, 20, weight: w700, color: AppColors.navy))
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(shown, style: appText(15, 20, weight: w700, color: AppColors.navy))),
                ),
        ),
      ),
    );
  }

  Widget _disposition(int i, RecordRow row) => _menu(
        ValueKey('row-disposition-$i'),
        row.disposition.isEmpty ? c.format.dispositions.first.label : row.disposition,
        {for (final d in c.format.dispositions) d.label: d.shortLabel},
        (v) => c.setRowDisposition(i, v),
        low: c.checker.isRowIdle(row),
      );

  Widget _menu(Key key, String value, Map<String, String> options, ValueChanged<String> onChanged,
          {bool error = false, bool low = false}) =>
      Container(
        height: 54,
        padding: const EdgeInsets.only(left: 8, right: 6),
        decoration: _box(error: error, low: low),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            key: key,
            value: options.containsKey(value) ? value : null,
            isExpanded: true,
            icon: const AppIcon(AppIcons.down, size: 11, color: AppColors.navy),
            borderRadius: BorderRadius.circular(12),
            style: appText(14, 18, weight: w700, color: AppColors.navy).copyWith(fontFamily: 'Nunito Sans'),
            items: [
              for (final MapEntry(key: v, value: text) in options.entries)
                DropdownMenuItem(value: v, child: Text(text, maxLines: 2, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) => onChanged(v!),
          ),
        ),
      );

  // ---- fichas ----
  Widget _card(int i, RecordRow row, bool Function(int, FormatField) wrong) {
    final end = c.endOf(_s);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: [
        Row(spacing: 12, children: [
          Text('$_row ${i + 1}', style: appText(16, 22, weight: w700, color: AppColors.navy)),
          if (end != null)
            row.value(end.id).isEmpty
                ? const StatusBadge('Abierto', BadgeTone.warning)
                : const StatusBadge('Cerrado', BadgeTone.ok),
          const Spacer(),
          if (_s.rowDisposition) SizedBox(width: 180, child: _disposition(i, row)),
          Tappable(
            key: ValueKey('remove-row-$i'),
            onTap: () => c.removeRow(i),
            color: AppColors.muted,
            border: const BorderSide(color: AppColors.borderStrong),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text('Quitar ${_row.toLowerCase()}',
                  style: appText(13, 18, weight: w700, color: AppColors.navy)),
            ),
          ),
        ]),
        AutoGrid(minWidth: 164, children: [
          for (final f in c.checker.columnsOf(_s, row)) _cardField(i, row, f, wrong(i, f)),
        ]),
      ]),
    );
  }

  Widget _cardField(int i, RecordRow row, FormatField f, bool error) {
    final value = row.value(f.id), target = InputTarget.cell(_s.id, i, f.id), on = c.target == target;
    final caption = Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 6, children: [
      Expanded(child: Text(f.label, style: appText(13, 16, weight: w700, color: AppColors.navy))),
      if (f.required) Text('Obligatorio', style: appText(12, 16, weight: w700, color: AppColors.error)),
    ]);
    if (f.type == FieldType.select) {
      return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: [caption, _cell(i, row, f, error)]);
    }
    return Tappable(
      key: ValueKey('cell-$i-${f.id}'),
      onTap: () => c.focus(target),
      radius: 12,
      minHeight: 88,
      color: error ? AppColors.errorSoft : AppColors.card,
      border: BorderSide(
          color: error ? AppColors.error : (on ? AppColors.violet : AppColors.borderStrong), width: 2),
      shadow: on ? AppShadows.focus : null,
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 4, children: [
        caption,
        value.isEmpty
            ? Text('Toca para capturar', style: appText(14, 20, weight: w600, color: AppColors.inkMuted))
            : Text('$value${f.unitSuffix}', style: appText(16, 22, weight: w700, color: AppColors.navy)),
      ]),
    );
  }
}
