import 'package:flutter_test/flutter_test.dart';

import 'package:production_capture/logic/inspection_schedule.dart';
import 'package:production_capture/logic/numbers.dart';
import 'package:production_capture/logic/record_checker.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';

import 'helpers.dart';

FormatSection sectionOf(CaptureFormat f, String id) => f.sections.firstWhere((s) => s.id == id);

Future<void> main() async {
  final shift = await demoShift();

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

  test('una actividad del turno 3 puede cruzar la medianoche', () {
    final checker = shift.checkerFor(formatOf(shift, 'team_production'));
    final r = shift.recordsOf(formatOf(shift, 'team_production')).first.copy()
      ..values.addAll({'start_time': '23:30', 'end_time': '00:30'});
    expect(checker.missing(r, []), isEmpty);
    r.values.addAll({'start_time': '00:30', 'end_time': '23:30'});
    expect(checker.missing(r, []).single.target, const InputTarget.value('end_time'));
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
      final s = InspectionSchedule(f, shift.configuration.shifts.last);
      expect(s.slots.first.label, '21:30 a 22:30');
      expect(s.slots.last.label, '05:30 a 06:00');
    });

    test('tolerancia ± y rango fijo', () {
      final f = formatOf(shift, 'printing_check');
      final checker = shift.checkerFor(f);
      final fields = sectionOf(f, 'measures').fields;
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
      s.inherit(r, saved, shift.orders);
      expect(r.values['customer'], 'Cliente de ejemplo');
      expect(r.specification['canvas'], '42');
      expect(s.reason(r, saved), 'Revisión periódica');
      expect(s.done(sectionOf(f, 'startup'), r, saved), isNotNull);
      r.values['order'] = 'P-2';
      s.inherit(r, saved, shift.orders);
      expect(r.values, {'order': 'P-2'});
      expect(s.reason(r, saved), 'Cambio de pedido');
      expect(s.done(sectionOf(f, 'startup'), r, saved), isNull);
    });

    test('los críticos no se piden en la revisión de inicio', () {
      final f = formatOf(shift, 'printing_check');
      final s = shift.checkerFor(f).schedule!;
      expect(s.done(sectionOf(f, 'critical'), CaptureRecord(slot: initialSlotId), [])!.notApplicable, isTrue);
      expect(s.done(sectionOf(f, 'critical'), CaptureRecord(slot: '480'), []), isNull);
    });
  });

  group('Limpieza por máquina', () {
    final f = formatOf(shift, 'cutting_cleaning');
    final checker = shift.checkerFor(f);
    List<String> sections(String unit) => [for (final s in f.sectionsFor(unit)) s.id];

    test('una captura por máquina, cada una con sus actividades', () {
      expect(checker.schedule!.nextSlot([]), 'Cortadora 1');
      expect(checker.schedule!.nextSlot([CaptureRecord(slot: 'Cortadora 1')]), 'Cortadora 2');
      expect(sections('Cortadora 1'), ['machine_area', 'closing']);
      expect(sections('Impresora 1'), contains('printing_annex'));
      expect(sections('Pasillos'), ['aisles', 'closing']);
    });

    test('pide todas las actividades y «No realizada» alerta', () {
      final r = CaptureRecord(slot: 'Pasillos');
      expect(checker.missing(r, []).single.text, '1 punto de Pasillos');
      r.points['c10'] = PointAnswer.nonconforming;
      expect(checker.missing(r, []), isEmpty);
      expect(checker.hasAlert(r, []), isTrue);
    });
  });

  test('con paro de producción se guarda sin captura ni alertas', () {
    final f = formatOf(shift, 'printing_check');
    final checker = shift.checkerFor(f);
    final r = CaptureRecord(slot: '720');
    expect(checker.missing(r, []), isNotEmpty);
    r.disposition = 'Paro de producción';
    expect(checker.missing(r, []), isEmpty);
    expect(checker.evaluate(r, []), isEmpty);
    // Tampoco cuenta como revisión previa.
    expect(checker.schedule!.previous(CaptureRecord(slot: '840'), [r]), isEmpty);
  });

  group('Código SAP', () {
    final f = formatOf(shift, 'violins_inspection');

    test('busca por número o descripción', () async {
      final sap = (await demoShift()).sap;
      expect(sap.search('14832').single.code, '1000014832');
      expect(sap.search('refino').single.code, '1000014749');
      expect(sap.search(''), hasLength(6));
    });

    test('al elegirlo llena la descripción y lo recordado; al cambiarlo, limpia', () async {
      final sap = (await demoShift()).sap;
      final r = CaptureRecord();
      sap.choose(f, r, '1000014832');
      expect(r.values['material'], 'NT09504AC SS 1.85MTS SIN LINER');
      expect(r.specification['length'], '52');
      sap.choose(f, r, '1000014890');
      expect(r.specification['length'], '48');
      sap.choose(f, r, '1000014749');
      expect(r.specification, isEmpty);
    });

    test('recuerda las medidas que se capturaron con un código', () async {
      final sap = (await demoShift()).sap;
      final r = CaptureRecord();
      sap.choose(f, r, '1000014749');
      r.specification['width'] = '7';
      sap.remember(f, r, '18 dic 2026');
      final next = CaptureRecord();
      sap.choose(f, next, '1000014749');
      expect(next.specification['width'], '7');
    });
  });

  group('Costura', () {
    test('el cumplimiento cuenta los puntos que cumplen', () {
      shift.workCenterId.value = 'sewing';
      final r = RecordChecker.compliance(shift.recordsOf(formatOf(shift, 'kit_safety')));
      expect((r.good, r.total), (11, 12));
    });

    test('cada kit de Corte se verifica una sola vez', () async {
      final s = await demoShift();
      final f = formatOf(s, 'kit_safety');
      s.workCenterId.value = 'sewing';
      final first = s.pendingOf(f).first, r = CaptureRecord();
      first.fill(r);
      expect(r.values, containsPair('kit_number', '4'));
      s.recordsOf(f).add(r);
      expect(s.pendingOf(f).map((x) => x.id), isNot(contains(first.id)));
    });

    test('son 26 carros y la rutina va de Inicio a Final', () {
      expect(shift.checkerFor(formatOf(shift, 'cart_cleaning')).schedule!.slots, hasLength(26));
      final s = shift.checkerFor(formatOf(shift, 'kit_cleaning')).schedule!;
      expect(s.nextSlot([]), 'Inicio');
      expect(s.nextSlot([CaptureRecord(slot: 'Inicio')]), 'Final');
    });

    test('la sección semanal no se pide otra vez', () {
      final f = formatOf(shift, 'kit_cleaning');
      shift.workCenterId.value = 'sewing';
      final s = shift.checkerFor(f).schedule!;
      final weekly = f.sections.firstWhere((x) => x.name == 'Semanal');
      expect(s.done(weekly, CaptureRecord(slot: 'Final'), shift.recordsOf(f)), isNotNull);
      expect(s.done(weekly, CaptureRecord(slot: 'Inicio'), []), isNull);
    });
  });

  test('cada formato trae su código por centro', () {
    expect({for (final f in shift.configuration.formats) ...f.codes.values}, {
      'FCD-00198', 'FCD-00377', 'FCD-00247', 'FCD-00236', 'FCD-00214', 'FCD-00477', 'FCD-00220', 'FCD-00221', //
      'FCD-00329', 'FCD-00299', 'FCD-00297', 'FCD-00209', //
    });
    expect(shift.configuration.formats.map((f) => f.kind).where((k) => k == FormatKind.inspection), hasLength(8));
  });
}
