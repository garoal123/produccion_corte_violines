import 'package:flutter_test/flutter_test.dart';

import 'package:production_capture/logic/inspection_schedule.dart';
import 'package:production_capture/logic/numbers.dart';
import 'package:production_capture/logic/record_checker.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';

import 'helpers.dart';

void main() {
  final shift = demoShift();

  test('lee enteros, decimales, fracciones y horas', () {
    expect(parseValue('42 1/2'), 42.5);
    expect(parseValue('3/4'), .75);
    expect(parseValue('182.5'), 182.5);
    expect(parseValue('09:30'), 570);
    for (final bad in ['', '42 1/', '1/0', '25:00', '09:75']) {
      expect(parseValue(bad), isNull, reason: bad);
    }
  });

  group('Producción de corte', () {
    final f = formatOf(shift, 'cutting_production');
    final checker = shift.checkerFor(f);
    CaptureRecord base() => CaptureRecord()
      ..values.addAll({
        'roll_folio': 'R-1',
        'input_kg': '100',
        'roll_yards': '1000',
        'actual_yards': '980',
        'actual_length': '42 1/2',
        'total_cuts': '600',
      });

    test('en el límite no hay alerta; arriba pide observación', () {
      final r = base()..keys['waste'] = {'01': '3'};
      expect(checker.hasAlert(r, []), isFalse);
      r.keys['waste'] = {'01': '3.1'};
      expect(checker.missing(r, []).single.target, const InputTarget.notes());
      r.notes = 'Se ajustó';
      expect(checker.missing(r, []), isEmpty);
    });

    test('yardas arriba de 2 % y clave con comentario alertan', () {
      expect(checker.hasAlert(base()..values['actual_yards'] = '979', []), isTrue);
      expect(checker.hasAlert(base()..keys['waste'] = {'06': '0.1'}, []), isTrue);
    });

    test('bloquea vacíos, fuera de rango e incompletos', () {
      String first(String id, String v) => checker.missing(base()..values[id] = v, []).first.text;
      expect(first('roll_folio', ''), 'Folio de rollo');
      expect(first('input_kg', '401'), contains('fuera de rango'));
      expect(first('actual_length', '42 1/'), contains('incompleto'));
      expect(checker.missing(base()..keys['waste'] = {'01': ''}, []).first.text, 'Desperdicio 01 sin cantidad');
    });
  });

  test('la hora de término no posterior al inicio bloquea', () {
    final checker = shift.checkerFor(formatOf(shift, 'team_production'));
    final r = shift.recordsOf(formatOf(shift, 'team_production')).first.copy()..values['end_time'] = '07:00';
    expect(checker.missing(r, []).single.target, const InputTarget.value('end_time'));
    r.values['end_time'] = '07:01';
    expect(checker.missing(r, []), isEmpty);
  });

  group('Inspecciones', () {
    test('franjas del turno por formato', () {
      List<String> labels(String id) => [for (final s in shift.checkerFor(formatOf(shift, id)).schedule!.slots) s.label];
      expect(labels('violins_inspection'),
          ['06 a 07', '07 a 08', '08 a 09', '09 a 10', '10 a 11', '11 a 12', '12 a 13', '13 a 14']);
      expect(labels('printing_check'), ['Inicio', '08:00', '10:00', '12:00', '14:00']);
    });

    test('el turno 3 cruza la medianoche', () {
      final f = formatOf(shift, 'violins_inspection');
      final s = InspectionSchedule(f, shift.configuration.shifts.last, shift.configuration.settings);
      expect(s.slots.first.label, '21:30');
      expect(s.slots.last.label, '05:30');
    });

    test('tolerancia ± y rango fijo', () {
      final f = formatOf(shift, 'printing_check');
      final checker = shift.checkerFor(f);
      final fields = f.section('measures').fields;
      MeasureResult m(int i, String actual) =>
          checker.measure(fields[i], CaptureRecord()..specification['canvas'] = '42'..actual[fields[i].id] = actual);
      expect(m(0, '42 1/2').state, MeasureState.inside);
      expect(m(0, '42 3/4').difference, '+0.75 pulg');
      expect(m(1, '22').state, MeasureState.inside);
      expect(m(1, '27').difference, 'arriba de 26');
    });

    test('hereda la orden, y al cambiarla se limpia y se pide de nuevo', () {
      final f = formatOf(shift, 'printing_check');
      shift.workCenterId.value = 'cutting';
      final saved = shift.recordsOf(f), s = shift.checkerFor(f).schedule!;
      final r = CaptureRecord(slot: s.nextSlot(saved))..values['order'] = 'P-10482';
      expect(r.slot, '720');
      s.inherit(r, saved);
      expect(r.values['customer'], 'Cliente de ejemplo');
      expect(r.specification['canvas'], '42');
      expect(s.reason(r, saved), 'Revisión periódica');
      expect(s.done(f.section('startup'), r, saved), isNotNull);
      r.values['order'] = 'P-2';
      s.inherit(r, saved);
      expect(r.values, {'order': 'P-2'});
      expect(s.reason(r, saved), 'Cambio de pedido');
      expect(s.done(f.section('startup'), r, saved), isNull);
    });

    test('los críticos no se piden en la revisión de inicio', () {
      final f = formatOf(shift, 'printing_check');
      final s = shift.checkerFor(f).schedule!;
      expect(s.done(f.section('critical'), CaptureRecord(slot: initialSlotId), [])!.notApplicable, isTrue);
      expect(s.done(f.section('critical'), CaptureRecord(slot: '480'), []), isNull);
    });
  });

  test('cada formato trae su código por centro', () {
    expect({for (final f in shift.configuration.formats) ...f.codes.values}, {
      'FCD-00198', 'FCD-00377', 'FCD-00247', 'FCD-00236', 'FCD-00477', 'FCD-00220', 'FCD-00221', //
    });
    expect(shift.configuration.formats.map((f) => f.kind).where((k) => k == FormatKind.inspection), hasLength(3));
  });
}
