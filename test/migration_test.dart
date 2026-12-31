import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:production_capture/data/local_database.dart';
import 'package:production_capture/data/local_store.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/shift_run.dart';
import 'package:production_capture/sync/production_api.dart';

void main() {
  test('de la 0.5.1: quedan los datos de la tableta y la base nueva sirve', () async {
    final db = LocalDatabase(NativeDatabase.memory(setup: (raw) => raw.execute('''
      CREATE TABLE preferences (name TEXT NOT NULL PRIMARY KEY, value TEXT NOT NULL);
      INSERT INTO preferences VALUES ('tablet_name', 'Corte 1'), ('server', 'simulado');
      CREATE TABLE shift_runs (id TEXT NOT NULL PRIMARY KEY);
      INSERT INTO shift_runs VALUES ('r1');
      CREATE TABLE outbox_entries (run_id TEXT NOT NULL PRIMARY KEY REFERENCES shift_runs (id));
      INSERT INTO outbox_entries VALUES ('r1');
      PRAGMA user_version = 1;
    ''')));
    final store = LocalStore(db);
    expect((await store.preferences())[Pref.server], simulatedServer);
    expect(await store.outbox(), isEmpty);
    expect(await store.runs(since: DateTime(2020)), isEmpty);
    await store.close();
  });

  test('de la 0.7.0: los registros capturados se conservan', () async {
    final db = LocalDatabase(NativeDatabase.memory(setup: (raw) => raw.execute(File('test/fixtures/v2.sql').readAsStringSync())));
    final store = LocalStore(db);
    final run = (await store.runs(since: DateTime(2020))).single;
    expect([run.workCenterId, run.equipment, run.records.single.value('c-folio')], ['corte', '', 'R-1']);
    expect(await store.outbox(), hasLength(1));
    // Y ahora cabe un turno por módulo.
    ShiftRun of(String module) => ShiftRun(
        id: newId(), workCenterId: 'costura', formatId: '15-costura', equipment: module, shiftId: '1',
        date: DateTime(2026, 12, 18), configurationVersion: run.configurationVersion, startedAt: DateTime(2026, 12, 18, 6));
    store
      ..startRun(of('Módulo 1'))
      ..startRun(of('Módulo 2'));
    await store.writes.flush();
    expect(await store.runs(since: DateTime(2020)), hasLength(3));
    await store.close();
  });
}
