import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import 'package:production_capture/data/local_store.dart';
import 'package:production_capture/logic/inspection_schedule.dart';
import 'package:production_capture/logic/payroll_hash.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/services/sync_service.dart';

import 'fake_platform.dart';
import 'helpers.dart';

const anaHash = '804fa45017afdc27a7388bf767a588bd743ea3054c1955b783bf7044348c2b77';

/// El primer rollo de la guía (07:42).
CaptureRecord roll([String folio = 'R-24117']) => CaptureRecord()
  ..equipment = 'Cortadora 1'
  ..header.addAll({'h-orden': 'OP-48213', 'h-comp': 'Cuerpo 42 pulg'})
  ..values.addAll({
    'c-folio': folio,
    'c-sap': '3000010845',
    'c-kgEnt': '182.5',
    'c-ydsRollo': '1450',
    'c-ydsReal': '1438',
    'c-largo': '42',
    'c-cortes': '620',
  })
  ..dirty = true;

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  late FakePlatform p;
  late TestTablet t;
  late CaptureFormat cutting;

  setUp(() async {
    p = FakePlatform();
    t = await platformTablet(p);
    t.shift.selectWorkCenter('corte');
    cutting = formatOf(t.shift, '1-corte');
  });

  String catalog(CaptureFormat f, String field) =>
      f.sections.expand((s) => s.catalogs).firstWhere((c) => Catalog.fieldId(c) == field);

  CaptureRecord save(CaptureRecord r) {
    t.shift
      ..openCapture(cutting)
      ..save(cutting, r)
      ..closeCapture(cutting);
    return r;
  }

  void finish() => t.shift
    ..openCapture(cutting)
    ..finishShift(cutting)
    ..closeCapture(cutting);

  void correct(CaptureRecord old, void Function(CaptureRecord) change) {
    final r = old.copy();
    change(r);
    t.shift
      ..openCapture(cutting)
      ..save(cutting, r, replaces: old)
      ..closeCapture(cutting);
  }

  CaptureRecord only() => t.shift.recordsOf(cutting).single;

  group('Lo que se envía', () {
    test('un rollo es el de la guía', () async {
      t.clock.now = DateTime(2026, 12, 18, 7, 42, 10);
      save(roll()
        ..keys[catalog(cutting, 'k-desp')] = {'02': '2.0', '01': '3.1'}
        ..keys[catalog(cutting, 'k-rech')] = {'01': '1.9'});
      await t.sync.sync();
      expect(t.sync.problem.value, '');
      final sent = p.records.values.single;
      expect(sent['values'], {
        'h-orden': 'OP-48213', 'h-comp': 'Cuerpo 42 pulg', 'h-tela': '3000010845', 'h-fecha': '18/12 · Turno 1', //
        'c-folio': 'R-24117', 'c-sap': '3000010845', 'c-kgEnt': '182.5', 'c-ydsRollo': '1450', 'c-ydsReal': '1438',
        'c-largo': '42', 'c-cortes': '620', 'c-folioDev': 'R-24117',
      });
      expect(sent['keys'], {
        'k-desp': [{'key': '01', 'quantity': '3.1'}, {'key': '02', 'quantity': '2.0'}],
        'k-rech': [{'key': '01', 'quantity': '1.9'}],
      });
      expect(sent['captured_at'], startsWith('2026-12-18T07:42:10'));
      expect([sent['type'], sent['format'], sent['format_version'], sent['center']], ['record', 1, 2, 'corte']);
      expect([sent['equipment'], sent['identifier'], sent['user_hash']], ['Cortadora 1', '', anaHash]);
      expect([sent['disposition'], sent['alerts'], sent['alert_fields'], sent['label']], [null, isEmpty, isEmpty, null]);
      expect(t.shift.runOf(cutting)!.folio, 'T-1017');
    });

    test('la alerta de desperdicio, igual que en la guía', () async {
      save(roll()
        ..values['c-kgEnt'] = '132'
        ..keys[catalog(cutting, 'k-desp')] = {'02': '6.3'}
        ..notes = 'Empalmes al final del rollo');
      await t.sync.sync();
      final sent = p.records.values.single;
      expect(sent['alerts'], ['Desperdicio de 4.77 % (máximo 3 %)']);
      expect(sent['alert_fields'], ['k-desp']);
    });

    test('limpieza: solo los puntos de ese equipo', () async {
      final f = formatOf(t.shift, '5-corte');
      final r = CaptureRecord(slot: 'Cortadora 1')
        ..equipment = 'Cortadora 1'
        ..group = 'A'
        ..notes = 'Falta aspiradora industrial';
      for (var i = 1; i <= 6; i++) {
        r.points['c-l$i'] =
            i == 3 ? PointAnswer.nonconforming : i == 6 ? PointAnswer.notApplicable : PointAnswer.conforming;
      }
      t.shift
        ..openCapture(f)
        ..save(f, r);
      await t.sync.sync();
      final sent = p.records[r.id]!;
      expect(sent['identifier'], 'Cortadora 1');
      expect(sent['values'], {
        'h-area': 'Corte e impresión', 'h-grupo': 'A', 'h-fecha': '18/12 · Turno 1', //
        'c-l1': 'Realizada', 'c-l2': 'Realizada', 'c-l3': 'No realizada', 'c-l4': 'Realizada', 'c-l5': 'Realizada',
        'c-l6': 'N/A',
      }..remove(f.header.any((h) => h.id == 'h-area') ? '' : 'h-area'));
      expect((sent['alerts'] as List).single, endsWith('no realizada'));
      expect(sent['alert_fields'], ['c-l3']);
    });

    test('impresión: la revisión de inicio, y un paro sin captura', () async {
      final f = formatOf(t.shift, '4-corte');
      t.shift.openCapture(f);
      final slot = InspectionSchedule(f, t.shift.shift).slots.firstWhere((s) => s.id != initialSlotId).id;
      final stop = CaptureRecord(slot: slot)
        ..equipment = 'Impresora 1'
        ..disposition = 'Paro de producción'
        ..notes = 'Sin tinta';
      t.shift.save(f, stop);
      await t.sync.sync();
      expect(p.records[stop.id]!['disposition'], 'd-2');
      expect(p.records[stop.id]!['values'], isEmpty);
      expect(p.records[stop.id]!['identifier'], 'Revisión 08:00');
    });

    test('la nómina no sale de la tableta', () async {
      final ana = await findByPayroll('20481', t.shift.authorizedUsers);
      expect(ana!.name, 'Ana Torres');
      save(roll());
      await t.sync.sync();
      expect(p.requests.any((r) => r.url.path.contains('access')), isFalse);
      expect(p.syncs.map((r) => r.body).join(), isNot(contains('20481')));
    });
  });

  group('La cola', () {
    test('sin red se junta; al volver sale en orden y una sola vez', () async {
      t.network.up = false;
      save(roll());
      correct(only(), (r) => r.values['c-cortes'] = '621');
      finish();
      await t.sync.sync();
      expect(t.sync.status.value, ConnectionStatus.offline);
      expect(p.syncs, isEmpty);

      t.network.up = true;
      p.loseAnswers = true;
      await t.sync.sync(force: true);
      expect(p.records, hasLength(1));
      expect(t.sync.unsent, 2);

      p.loseAnswers = false;
      await t.restart();
      await t.sync.sync(force: true);
      expect(t.sync.unsent, 0);
      expect(p.records, hasLength(1));
      expect((p.records.values.single['values'] as Json)['c-cortes'], '621');
      expect(p.closed, hasLength(1));
      expect(p.syncs.map((r) => p.operationsOf(r).map((o) => o['type']).join(' ')),
          ['record update_record', 'record update_record', 'close_run']);
      expect(t.sync.outbox.single.folio, 'T-1017');
    });

    test('corregir uno ya enviado manda update_record', () async {
      save(roll());
      await t.sync.sync();
      correct(only(), (r) => r.values['c-cortes'] = '621');
      await t.sync.sync();
      expect(p.corrected, {only().id});
      expect(t.sync.unsent, 0);
    });

    test('lo rechazado detiene el cierre; se corrige y el turno se cierra', () async {
      save(roll()..values['c-kgEnt'] = 'x');
      finish();
      await t.sync.sync();
      final item = t.sync.outbox.single;
      expect(item.status, OutboxStatus.rejected);
      expect(item.rejected, hasLength(1));
      expect(p.records, isEmpty);
      expect(p.closed, isEmpty);

      await t.shift.reopen(item.runId);
      correct(only(), (r) => r.values['c-kgEnt'] = '182.5');
      finish();
      await t.sync.sync();
      expect(t.sync.unsent, 0);
      expect(p.records, hasLength(1));
      expect(p.corrected, isEmpty); // llegó como nuevo
      expect(p.closed, hasLength(1));
    });

    test('un registro que la plataforma perdió se vuelve a mandar', () async {
      save(roll());
      await t.sync.sync();
      p.records.clear();
      finish();
      await t.sync.sync();
      expect(p.records, hasLength(1));
      expect(p.closed, hasLength(1));

      expect(t.sync.unsent, 0);
    });

    test('corregir uno que la plataforma no tiene lo manda como nuevo', () async {
      save(roll());
      await t.sync.sync();
      p.records.clear();
      correct(only(), (r) => r.values['c-cortes'] = '621');
      await t.sync.sync();
      expect(p.records.values.single['type'], 'record');
      expect(t.sync.unsent, 0);
    });

    test('si el turno ya se cerró, avisa y conserva el registro', () async {
      save(roll());
      await t.sync.sync();
      p.closed.add(t.shift.runOf(cutting)!.id);
      save(roll('R-2'));
      await t.sync.sync();
      final late_ = t.sync.outbox.single.rejected.single;
      expect(late_.isTooLate, isTrue);
      await t.sync.retryAll();
      expect(t.sync.rejected, hasLength(1));
      await t.sync.dismissTooLate(late_.runId);
      expect(t.sync.unsent, 0);
      await t.restart();
      expect(t.shift.recordsOf(cutting), hasLength(2));
    });

    test('más de lo que acepta el servidor va en partes', () async {
      for (var i = 0; i < 5; i++) {
        save(roll('R-$i'));
      }
      p.maxOperations = 2;
      await t.sync.sync();
      expect(p.records, hasLength(5));
      expect(t.sync.unsent, 0);
    });

    test('clave equivocada o tableta desactivada: se sigue capturando', () async {
      p.active = false;
      save(roll());
      await t.sync.sync();
      expect(t.sync.status.value, ConnectionStatus.refused);
      expect(t.sync.problem.value, contains('desactivada'));
      expect(t.sync.unsent, 1);
      p.active = true;
      p.validKey = 'OTRA';
      await t.sync.sync(force: true);
      expect(t.sync.status.value, ConnectionStatus.refused);
      p.validKey = FakePlatform.key;
      await t.sync.sync(force: true);
      expect(t.sync.status.value, ConnectionStatus.online);
      expect(p.records, hasLength(1));
    });

    test('si le cambian la nómina, va con la huella nueva', () async {
      t.network.up = false;
      save(roll());
      final entry = ((p.home['users'] as Json)['entries'] as List).cast<Json>().first;
      entry['hash'] = 'a' * 64;
      t.network.up = true;
      await t.sync.sync(force: true);
      await t.sync.retryAll();
      expect(t.sync.unsent, 0);
      expect(p.records.values.single['user_hash'], 'a' * 64);
    });
  });

  group('Varias tabletas', () {
    Json openRun() {
      final sent = p.records.values.single;
      return {
        'client_id': (sent['run'] as Json)['client_id'], 'folio': 'T-1017', 'status': 'abierta', 'shift': 'Turno 1', //
        'shift_date': '2026-12-18', 'format': 1, 'code': 'FCD-00198', 'center': 'corte',
        'last_record_at': sent['captured_at'],
        'records': [
          {
            for (final k in ['client_id', 'captured_at', 'equipment', 'identifier', 'values', 'order_values', 'keys', //
              'disposition', 'observations', 'alerts', 'alert_fields', 'label', 'format_version']) k: sent[k],
            'number': 1, 'corrected_at': null, 'user': {'id': 7, 'full_name': 'Ana Torres'},
          },
        ],
      };
    }

    test('otra tableta continúa el turno y lo cierra completo', () async {
      save(roll()..keys[catalog(cutting, 'k-desp')] = {'01': '3.1'});
      await t.sync.sync();
      final first = only().id, runId = t.shift.runOf(cutting)!.id;
      p.home['runs'] = [openRun()];

      t = await platformTablet(p);
      t.shift.selectWorkCenter('corte');
      cutting = formatOf(t.shift, '1-corte');
      expect(only().id, first);
      expect(only().capturedBy, 'Ana Torres');
      expect(only().keys.values.single, {'01': '3.1'});
      expect(t.sync.unsent, 0);

      save(roll('R-2'));
      finish();
      await t.sync.sync();
      expect(p.records, hasLength(2));
      expect(p.records.values.map((r) => (r['run'] as Json)['client_id']).toSet(), {runId});
      expect(p.closed, {runId});
      expect((p.operationsOf(p.syncs.last).last['record_ids'] as List), hasLength(2));
    });

    test('un turno que ya empezó aquí no se mezcla con otro', () async {
      save(roll());
      await t.sync.sync();
      p.home['runs'] = [openRun()..['client_id'] = newId()];
      await t.sync.sync();
      expect(t.shift.recordsOf(cutting), hasLength(1));
    });
  });

  group('Lo que se baja', () {
    test('todos los formatos por centro, con sus códigos SAP y medidas', () {
      final c = t.shift.configuration;
      expect(c.formats, hasLength(13));
      expect(c.workCenters.map((x) => x.id), ['corte', 'violines', 'costura']);
      expect([for (final f in c.activeFormats('corte')) f.codes['corte']], [
        'FCD-00198', 'FCD-00377', 'FCD-00236', 'FCD-00214', 'FCD-00247', 'FCD-00329', 'FCD-00299', 'FCD-00297', //
      ]);
      expect(c.workCenters.last.equipment.take(5), ['Módulo 1', 'Módulo 2', 'Módulo 3', 'Módulo 4', 'Línea 1']);
      expect(t.shift.sap.specification(formatOf(t.shift, '6-violines'), '1000014825')!.values['c-ancho'], '39');
    });

    test('sin personas registradas lo dice', () async {
      final empty = FakePlatform();
      (empty.home['users'] as Json)['entries'] = <Json>[];
      final other = TestTablet(platform: empty);
      await other.start();
      await other.sync.sync();
      expect(other.shift.isReady, isFalse);
      expect(other.sync.problem.value, contains('no tiene personas'));
    });

    test('avisa si el reloj de la tableta está mal', () async {
      p.clock = t.clock.now.add(const Duration(minutes: 20)).toUtc();
      await t.sync.sync();
      expect(t.sync.clockProblem.value, contains('20 min atrasado'));
      p.clock = t.clock.now.toUtc();
      await t.sync.sync();
      expect(t.sync.clockProblem.value, isEmpty);
    });

    test('304: nada cambió y no se toca nada', () async {
      final version = t.shift.configurationVersion;
      await t.sync.sync();
      expect(p.requests.last.headers['If-None-Match'], isNotNull);
      expect(t.shift.configurationVersion, version);
      expect(t.sync.status.value, ConnectionStatus.online);
    });
  });

  test('la clave no queda en la base local', () async {
    save(roll());
    await t.store.writes.flush();
    final rows = <String>[];
    for (final table in t.db.allTables) {
      rows.addAll((await t.db.customSelect('SELECT * FROM ${table.actualTableName}').get()).map((r) => jsonEncode('${r.data}')));
    }
    expect(rows.join(), isNot(contains(FakePlatform.key)));
    expect(rows.join(), isNot(contains('20481')));
  });
}
