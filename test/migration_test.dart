import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:production_capture/data/local_database.dart';
import 'package:production_capture/data/local_store.dart';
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
}
