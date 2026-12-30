import 'package:production_capture/logic/dates.dart';
import 'package:production_capture/logic/inspection_schedule.dart';
import 'package:production_capture/logic/numbers.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';

/// Lo que se llena solo en un registro: datos del turno, copias y cálculos. Es
/// el texto que se envía a la plataforma.
class AutoValues {
  const AutoValues({required this.format, required this.shift, required this.date, required this.workCenter});

  final CaptureFormat format;
  final Shift shift;

  /// Día en que empezó el turno.
  final DateTime date;
  final String workCenter;

  String of(HeaderSource source, CaptureRecord r) => switch (source) {
        HeaderSource.equipment || HeaderSource.unit => format.equipmentOf(r),
        HeaderSource.workCenter => workCenter,
        HeaderSource.group => r.group,
        HeaderSource.shiftName => shift.name,
        HeaderSource.shift => '${slashDate(date).substring(0, 5)} · ${shift.name}',
        HeaderSource.reviewReason => switch (format.inspection) {
            _ when r.slot == initialSlotId => 'Revisión de inicio',
            InspectionPlan(:final intervalMinutes) when intervalMinutes > 0 => 'Cada $intervalMinutes minutos',
            _ => '',
          },
        HeaderSource.sapCode => r.value(format.sapField?.id ?? ''),
        // Cambian con cada registro: la plataforma saca sus propias cuentas.
        HeaderSource.progress || HeaderSource.compliance || HeaderSource.fixed => '',
      };

  String field(FormatField f, CaptureRecord r) {
    if (f.sameAs case final id?) return r.value(id);
    if (f.fixedValue case final text?) return text;
    if (f.auto case final source?) return of(source, r);
    if (f.formula case final formula?) return calculate(formula, r);
    return r.value(f.id);
  }

  /// Pone en el registro los campos que se llenan solos.
  void fill(CaptureRecord r) {
    for (final f in format.sections.where((s) => s.type != SectionType.table).expand((s) => s.fields)) {
      if (f.automatic) r.values[f.id] = field(f, r);
    }
  }

  /// Con 3 decimales como máximo; vacío si falta un dato. En una suma lo vacío
  /// no cuenta.
  static String calculate(Formula formula, CaptureRecord r) {
    final all = [for (final id in formula.fields) parseValue(r.values[id] ?? r.actual[id])];
    final known = all.nonNulls.toList();
    if (known.isEmpty || (formula.operation != 'suma' && (known.length < all.length || all.length < 2))) return '';
    final [first, ...rest] = known;
    double minutes() => (known.last - first) % 1440;
    final result = switch (formula.operation) {
      'suma' => known.fold<double>(0, (a, b) => a + b),
      'resta' => rest.fold(first, (a, b) => a - b),
      'multiplicacion' => rest.fold(first, (a, b) => a * b),
      'division' => rest.fold(first, (a, b) => a / b),
      'porcentaje' => first / known.last * 100,
      'minutos' => minutes(),
      'horas' => minutes() / 60,
      _ => double.nan,
    };
    return result.isFinite ? trimNumber(result) : '';
  }
}
