import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:production_capture/data/local_database.dart';
import 'package:production_capture/data/local_store.dart';
import 'package:production_capture/data/write_queue.dart';
import 'package:production_capture/logic/payroll_hash.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/models/shift_run.dart';
import 'package:production_capture/services/shift_service.dart';
import 'package:production_capture/services/sync_service.dart';
import 'package:production_capture/sync/simulated_api.dart';

import 'helpers.dart';

CaptureRecord roll(String folio) => CaptureRecord()
  ..values.addAll({
    'roll_folio': folio,
    'sap_code': '3000010845',
    'input_kg': '100',
    'roll_yards': '1000',
    'actual_yards': '1000',
    'actual_length': '42',
    'total_cuts': '600',
  })
  ..dirty = true;

/// Captura un rollo y termina el turno de corte.
CaptureFormat finishCutting(ShiftService s, {String folio = 'R-1'}) {
  final f = formatOf(s, 'cutting_production');
  s
    ..openCapture(f)
    ..save(f, roll(folio))
    ..finishShift(f)
    ..closeCapture(f);
  return f;
}

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  test('sin red: ingresar, capturar, corregir y terminar; se envía al volver', () async {
    final t = await demoTablet(sampleShift: false);
    t.network.up = false;
    t.api.failure.value = SimulatedFailure.offline;
    await t.restart();
    await t.sync.sync();
    expect(t.sync.status.value, ConnectionStatus.offline);

    t.shift.signIn((await t.shift.userByPayroll('20517'))!);
    final f = formatOf(t.shift, 'cutting_production');
    t.shift
      ..openCapture(f)
      ..save(f, roll('R-1'));
    final first = t.shift.recordsOf(f).single;
    t.shift
      ..save(f, first.copy()..values['input_kg'] = '120', replaces: first)
      ..finishShift(f)
      ..closeCapture(f);
    await t.sync.refreshOutbox();
    await t.sync.sync(force: true);
    expect(t.sync.outbox.single.status, OutboxStatus.pending);
    expect(t.api.records, isEmpty);

    // Se apaga sin haber enviado.
    await t.restart();
    expect(t.shift.isFinished(f), isTrue);
    expect(t.sync.unsent, 2); // el registro y el cierre

    t.api.failure.value = SimulatedFailure.none;
    t.sync.start();
    addTearDown(t.sync.onClose);
    t.network.set(true);
    await pumpEventQueue(times: 200);
    expect(t.sync.status.value, ConnectionStatus.online);
    expect(t.sync.unsent, 0);
    final record = t.api.records[first.id]!;
    expect(t.api.records, hasLength(1));
    expect(t.api.closed, {(record['run'] as Json)['client_id']});
    expect((record['values'] as Json)['input_kg'], '120');
    expect(record['user_hash'], t.shift.authorizedUsers.firstWhere((u) => u.name == 'Raúl Méndez').userHash);
    expect(jsonEncode(record), isNot(contains('20517')));
  });

  test('lo que falla se reintenta cada minuto; lo rechazado espera a corregirse', () async {
    final t = await demoTablet(sampleShift: false);
    finishCutting(t.shift);
    t.api.failure.value = SimulatedFailure.serverError;
    await t.sync.sync();
    expect(t.sync.status.value, ConnectionStatus.serverDown);
    expect(t.sync.outbox.single.status, OutboxStatus.pending);

    t.api.failure.value = SimulatedFailure.rejection;
    await t.sync.sync(force: true);
    expect(t.sync.outbox.single.status, OutboxStatus.rejected);
    expect(t.sync.outbox.single.rejected.single.detail, contains('Rechazo de prueba'));
    expect(t.api.closed, isEmpty);
    t.api.failure.value = SimulatedFailure.none;
    await t.sync.sync(force: true);
    expect(t.sync.rejected, hasLength(1));
    expect(t.api.records, isEmpty);
    await t.sync.retryAll();
    expect(t.sync.unsent, 0);
    expect(t.api.closed, hasLength(1));
  });

  test('un turno iniciado termina con su configuración; el siguiente usa la nueva', () async {
    final t = await demoTablet(sampleShift: false);
    final old = formatOf(t.shift, 'cutting_production');
    t.shift
      ..openCapture(old)
      ..save(old, roll('R-1')..keys['waste'] = {'01': '2.5'});

    final next = readDemo('configuration')..['version'] = 'demo-2';
    final format = (next['formats'] as List).cast<Json>().firstWhere((f) => f['id'] == 'cutting_production');
    format['short_name'] = 'Corte nuevo';
    (format['rules'] as List).cast<Json>().firstWhere((r) => r['catalog'] == 'waste')['limit'] = 1;
    t.configuration = next;
    await t.sync.sync();

    for (var i = 0; i < 2; i++) {
      final f = t.shift.formats.firstWhere((f) => f.id == 'cutting_production');
      expect(t.shift.configuration.version, 'demo-2');
      expect(f.shortName, 'Producción de corte');
      expect(t.shift.alertsOf(f), 0);
      await t.restart(); // también después de apagarse
    }
    final f = t.shift.formats.firstWhere((f) => f.id == 'cutting_production');
    t.shift.finishShift(f);
    await t.sync.sync();
    expect(t.sync.outbox.single.configurationVersion, 'demo-1');
    expect(t.api.closed, hasLength(1));

    t.clock.now = DateTime(2026, 12, 18, 14, 5);
    expect(t.shift.formats.first.shortName, 'Corte nuevo');
  });

  test('lo no confirmado nunca se borra; lo confirmado, al pasar los días configurados', () async {
    final t = await demoTablet(sampleShift: false);
    finishCutting(t.shift);
    t.api.failure.value = SimulatedFailure.rejection;
    await t.sync.sync();
    t.clock.now = t.clock.now.add(const Duration(days: 90));
    await t.sync.sync();
    expect(await t.db.select(t.db.savedRecords).get(), hasLength(1));

    t.api.failure.value = SimulatedFailure.none;
    await t.sync.retryAll();
    t.clock.now = t.clock.now.add(const Duration(days: 29));
    await t.sync.sync();
    expect(await t.db.select(t.db.savedRecords).get(), hasLength(1));
    t.clock.now = t.clock.now.add(const Duration(days: 2));
    await t.sync.sync();
    expect(await t.db.select(t.db.savedRecords).get(), isEmpty);
    expect(t.sync.outbox, isEmpty);
  });

  test('al cambiar de turno, lo abierto sigue en el suyo y lo terminado da paso al nuevo', () async {
    final t = await demoTablet(sampleShift: false);
    final done = finishCutting(t.shift);
    final open = formatOf(t.shift, 'team_production');
    t.shift
      ..openCapture(open)
      ..save(open, CaptureRecord()..values['order'] = 'OP-1');
    t.clock.now = DateTime(2026, 12, 18, 14, 1);
    expect(t.shift.isFinished(done), isFalse);
    expect(t.shift.recordsOf(done), isEmpty);
    expect(t.shift.isOverdue(open), isTrue);
    expect(t.shift.shiftOf(open).id, '1');
    expect(t.shift.recordsOf(open), hasLength(1));
  });

  test('el turno 3 después de medianoche es el del día anterior', () async {
    final t = await demoTablet(sampleShift: false);
    t.clock.now = DateTime(2026, 12, 19, 0, 30);
    final f = formatOf(t.shift, 'cutting_production');
    t.shift.openCapture(f);
    expect(t.shift.runOf(f)!.shiftId, '3');
    expect(t.shift.runOf(f)!.dateKey, '2026-12-18');
  });

  test('una orden y sus medidas se heredan en otro turno, sin red', () async {
    final t = await demoTablet();
    final f = formatOf(t.shift, 'printing_check');
    final last = t.shift.recordsOf(f).last;
    t.shift.save(f, CaptureRecord(slot: '720')
      ..values.addAll(last.values)
      ..specification.addAll({...last.specification, 'canvas': '43'}));
    t.shift.finishShift(f);
    t.clock.now = DateTime(2026, 12, 19, 6, 10);
    t.network.up = false;
    await t.restart();

    t.shift.openCapture(f);
    final r = CaptureRecord()..values['order'] = last.value('order');
    t.shift.checkerFor(f).schedule!.inherit(r, t.shift.recordsOf(f), t.shift.orders);
    expect(r.value('customer'), last.value('customer'));
    expect(r.specification['canvas'], '43');
  });

  test('la sección semanal hecha en otro turno no se pide hasta el lunes', () async {
    final t = await demoTablet(); // viernes
    t.shift.selectWorkCenter('sewing');
    final f = formatOf(t.shift, 'kit_cleaning');
    final weekly = f.sections.firstWhere((s) => s.oncePer == OncePer.week);
    t.shift.finishShift(f);
    bool asked() => t.shift.checkerFor(f).schedule!.done(weekly, CaptureRecord(slot: 'Inicio'), const []) == null;
    t.clock.now = DateTime(2026, 12, 19, 7);
    expect(asked(), isFalse);
    t.clock.now = DateTime(2026, 12, 21, 7);
    expect(asked(), isTrue);
  });

  test('un kit entregado al final de un turno se recibe en el siguiente', () async {
    final t = await demoTablet();
    t.clock.now = DateTime(2026, 12, 18, 14, 10);
    t.shift.selectWorkCenter('sewing');
    final f = formatOf(t.shift, 'kit_safety');
    t.shift.finishShift(f);
    final r = CaptureRecord();
    expect(t.shift.fillLinked(f, r), isTrue);
    expect(r.value('kit_number'), '4');
  });

  test('abrir y salir sin capturar no inicia el turno', () async {
    final t = await demoTablet(sampleShift: false);
    final f = formatOf(t.shift, 'cutting_production');
    t.shift
      ..openCapture(f)
      ..closeCapture(f);
    await t.store.writes.flush();
    expect(await t.db.select(t.db.shiftRuns).get(), isEmpty);
    // Tampoco si la app se cierra con la captura abierta.
    t.shift.openCapture(f);
    await t.restart();
    await t.store.writes.flush();
    expect(await t.db.select(t.db.shiftRuns).get(), isEmpty);
    expect(t.shift.takeInterrupted(), isNull);
  });

  test('una respuesta incompleta no cambia lo que ya había', () async {
    final t = await demoTablet(sampleShift: false);
    await expectLater(t.shift.applyConfiguration({'version': 'demo-9'}), throwsA(anything));
    await t.restart();
    expect(t.shift.configuration.version, 'demo-1');
    expect(t.shift.isReady, isTrue);
  });

  group('Nómina', () {
    final users = [
      for (final u in (readDemo('server')['users'] as List).cast<Json>())
        AppUser(
            id: u['id'] as String,
            payrollHash: u['payroll_hash'] as String,
            name: u['name'] as String,
            role: '',
            group: ''),
    ];

    test('se compara con su huella', () async {
      expect((await findByPayroll('20634', users))!.name, 'Sofía Ramos');
      expect(await findByPayroll('99999', users), isNull);
    });

    test('una huella dañada no impide entrar a los demás', () async {
      AppUser broken(String hash) => AppUser(id: 'x', payrollHash: hash, name: 'x', role: '', group: '');
      final list = [broken(''), broken(r'pbkdf2_sha256$1$zz$0'), ...users];
      expect((await findByPayroll('20481', list))!.name, 'Ana Torres');
    });

    test('ni la base ni los datos de la app traen nóminas en claro', () async {
      final t = await demoTablet();
      for (final table in t.db.allTables) {
        final rows = await t.db.customSelect('SELECT * FROM ${table.actualTableName}').get();
        final text = jsonEncode([for (final r in rows) r.data.map((k, v) => MapEntry(k, '$v'))]);
        if (table.actualTableName != 'saved_records') expect(text, isNot(contains('20481')), reason: text);
      }
      for (final f in Directory('assets/demo').listSync().whereType<File>()) {
        expect(f.readAsStringSync(), isNot(contains('20481')), reason: f.path);
      }
    });
  });

  group('Escrituras', () {
    test('van en orden, y de un borrador solo queda lo último', () async {
      final q = WriteQueue(), done = <String>[];
      Future<void> Function() w(String s) => () async => done.add(s);
      q
        ..add(w('a'))
        ..add(w('b1'), key: 'b')
        ..add(w('b2'), key: 'b')
        ..add(w('c'))
        ..add(w('b3'), key: 'b');
      expect(await q.flush(), isTrue);
      expect(done, ['a', 'b2', 'c', 'b3']);
    });

    test('si falla, avisa, no pierde nada y sigue en orden', () async {
      final q = WriteQueue(), done = <String>[];
      var full = true;
      q
        ..add(() async => full ? throw StateError('sin espacio') : done.add('a'))
        ..add(() async => done.add('b'));
      expect(await q.flush(), isFalse);
      expect(q.failing.value, isTrue);
      full = false;
      expect(await q.flush(), isTrue);
      expect(done, ['a', 'b']);
      expect(q.failing.value, isFalse);
      q.dispose();
    });
  });

  test('en un archivo real, lo guardado sigue ahí al abrirlo otra vez', () async {
    final dir = Directory.systemTemp.createTempSync('captura');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/t.sqlite');
    var store = LocalStore(LocalDatabase(NativeDatabase(file)));
    await store.saveConfiguration('demo-1', readDemo('configuration'), DateTime(2026));
    store.setPreference(Pref.tabletName, 'Corte 1');
    await store.writes.flush();
    await store.close();
    store = LocalStore(LocalDatabase(NativeDatabase(file)));
    expect((await store.configurations()).keys, ['demo-1']);
    expect((await store.preferences())[Pref.tabletName], 'Corte 1');
    await store.close();
  });
}
