import 'package:production_capture/logic/numbers.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';

/// Cuentas de las secciones de tipo tabla. Sin estado ni interfaz.
abstract final class TableRows {
  /// Con qué renglones empieza un registro nuevo: los que se conservan del
  /// anterior, solo con las columnas que pasan de uno a otro.
  static List<RecordRow> start(FormatSection s, CaptureRecord? previous) {
    final rows = [
      for (final r in previous?.tables[s.id] ?? const <RecordRow>[])
        if (s.keepsRows)
          r.copy()
        else if (s.fields.any((f) => f.carryOver && r.value(f.id).isNotEmpty))
          RecordRow(values: {for (final f in s.fields) if (f.carryOver) f.id: r.value(f.id)}),
    ];
    return rows.isEmpty && !s.canBeEmpty ? [RecordRow()] : rows;
  }

  /// Qué columnas se piden: en paro, solo las que pasan al siguiente registro.
  static List<FormatField> asked(CaptureFormat f, FormatSection s, RecordRow row) =>
      s.rowDisposition && f.isIdle(row.disposition) ? [for (final x in s.fields) if (x.carryOver) x] : s.fields;

  static String _key(FormatSection s, RecordRow r) =>
      [for (final f in s.fields) if (f.carryOver) r.value(f.id).trim().toLowerCase()].join('\n');

  /// La suma de una columna en [records]; con [like], solo la de ese mismo
  /// operador, operación y máquina.
  static double sum(CaptureFormat f, FormatSection s, String field, Iterable<CaptureRecord> records, {RecordRow? like}) {
    var total = 0.0;
    for (final r in records) {
      if (f.isIdle(r.disposition)) continue;
      for (final row in r.tables[s.id] ?? const <RecordRow>[]) {
        if (s.rowDisposition && f.isIdle(row.disposition)) continue;
        if (like == null || _key(s, row) == _key(s, like)) total += parseValue(row.value(field)) ?? 0;
      }
    }
    return total;
  }

  /// Lo que lleva el turno, con [record] como está en la pantalla.
  static double shiftTotal(
    CaptureFormat f,
    FormatSection s,
    String field,
    CaptureRecord record,
    List<CaptureRecord> saved, {
    RecordRow? like,
  }) =>
      sum(f, s, field, [for (final r in saved) if (r.id != record.id) r, record], like: like);

  static bool isBelow(CaptureFormat f, FormatField x, RecordRow row, CaptureRecord r) {
    if (x.compareWith.isEmpty) return false;
    final v = parseValue(row.value(x.id)), standard = parseValue(standardOf(f, x, r));
    return v != null && standard != null && v < standard - 1e-9;
  }

  static String standardOf(CaptureFormat f, FormatField x, CaptureRecord r) => x.compareWith.isEmpty
      ? ''
      : f.readRef(r, f.header.any((h) => h.id == x.compareWith) ? '$headerRef${x.compareWith}' : x.compareWith);

  static bool isOut(FormatField f, String v) {
    final n = parseValue(v);
    return f.type.isNumeric && n != null && ((f.min != null && n < f.min!) || (f.max != null && n > f.max!));
  }

  /// Ids de las columnas de un renglón con alerta.
  static List<String> alertsOf(CaptureFormat f, FormatSection s, RecordRow row, CaptureRecord r) => [
        for (final x in asked(f, s, row))
          if (isBelow(f, x, row, r) || (x.blocks == false && isOut(x, row.value(x.id)))) x.id,
      ];

  /// Eventos de la bitácora que siguen abiertos.
  static int open(FormatSection s, CaptureRecord r) => s.endField == null
      ? 0
      : (r.tables[s.id] ?? const <RecordRow>[]).where((x) => !x.isEmpty && x.value(s.endField!.id).isEmpty).length;
}
