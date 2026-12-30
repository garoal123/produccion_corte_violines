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

  test('de la 0.7.0: no se pierde ningún turno, registro, borrador ni envío pendiente', () async {
    const at = '2026-12-18T07:42:10.000Z';
    final db = LocalDatabase(NativeDatabase.memory(setup: (raw) => raw.execute('''
      CREATE TABLE "configurations" ("version" TEXT NOT NULL, "payload" TEXT NOT NULL, "downloaded_at" TEXT NOT NULL, PRIMARY KEY ("version"));
      CREATE TABLE "authorized_users" ("id" TEXT NOT NULL, "payroll_hash" TEXT NOT NULL, "name" TEXT NOT NULL, "role" TEXT NOT NULL, "work_group" TEXT NOT NULL, PRIMARY KEY ("id"));
      CREATE TABLE "shift_runs" ("id" TEXT NOT NULL, "work_center_id" TEXT NOT NULL, "format_id" TEXT NOT NULL, "shift_id" TEXT NOT NULL, "shift_date" TEXT NOT NULL, "configuration_version" TEXT NOT NULL REFERENCES configurations (version), "started_at" TEXT NOT NULL, "finished_at" TEXT NULL, "finished_by" TEXT NULL, "folio" TEXT NULL, "closed_at" TEXT NULL, "adopted" INTEGER NOT NULL DEFAULT 0 CHECK ("adopted" IN (0, 1)), PRIMARY KEY ("id"), UNIQUE ("work_center_id", "format_id", "shift_date", "shift_id"));
      CREATE TABLE "saved_records" ("id" TEXT NOT NULL, "run_id" TEXT NOT NULL REFERENCES shift_runs (id) ON DELETE CASCADE, "payload" TEXT NOT NULL, "sent_body" TEXT NULL, "created_at" TEXT NOT NULL, "updated_at" TEXT NOT NULL, PRIMARY KEY ("id"));
      CREATE TABLE "drafts" ("run_id" TEXT NOT NULL REFERENCES shift_runs (id) ON DELETE CASCADE, "correction" INTEGER NOT NULL CHECK ("correction" IN (0, 1)), "payload" TEXT NOT NULL, "section_id" TEXT NOT NULL, "updated_at" TEXT NOT NULL, PRIMARY KEY ("run_id", "correction"));
      CREATE TABLE "operations" ("seq" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "run_id" TEXT NOT NULL REFERENCES shift_runs (id) ON DELETE CASCADE, "record_id" TEXT NULL, "type" TEXT NOT NULL, "payload" TEXT NOT NULL, "queued_at" TEXT NOT NULL, "reason" TEXT NULL, "detail" TEXT NULL);
      CREATE TABLE "order_memories" ("format_id" TEXT NOT NULL, "order_number" TEXT NOT NULL, "payload" TEXT NOT NULL, "updated_at" TEXT NOT NULL, PRIMARY KEY ("format_id", "order_number"));
      CREATE TABLE "sap_memories" ("format_id" TEXT NOT NULL, "sap_code" TEXT NOT NULL, "payload" TEXT NOT NULL, "captured_on" TEXT NOT NULL, PRIMARY KEY ("format_id", "sap_code"));
      CREATE TABLE "learned_sap_codes" ("code" TEXT NOT NULL, "description" TEXT NOT NULL, "unit" TEXT NOT NULL, PRIMARY KEY ("code"));
      CREATE TABLE "preferences" ("name" TEXT NOT NULL, "value" TEXT NOT NULL, PRIMARY KEY ("name"));
      INSERT INTO configurations VALUES ('v1', '{}', '$at');
      INSERT INTO shift_runs VALUES
        ('r1', 'corte', '1-corte', 'Turno 1', '2026-12-18', 'v1', '$at', NULL, NULL, 'T-7', NULL, 0),
        ('r2', 'corte', '2-corte', 'Turno 1', '2026-12-18', 'v1', '$at', '$at', '7', NULL, NULL, 1);
      INSERT INTO saved_records VALUES ('a', 'r1', '{"x":1}', NULL, '$at', '$at');
      INSERT INTO drafts VALUES ('r1', 0, '{"y":2}', 's', '$at');
      INSERT INTO operations VALUES (5, 'r1', 'a', 'record', '{"z":3}', '$at', NULL, NULL);
      PRAGMA user_version = 2;
    ''')));
    Future<List<Map<String, Object?>>> all(String sql) async =>
        [for (final r in await db.customSelect(sql).get()) r.data];
    expect(await all('SELECT id, folio, finished_by, adopted, equipment FROM shift_runs ORDER BY id'), [
      {'id': 'r1', 'folio': 'T-7', 'finished_by': null, 'adopted': 0, 'equipment': ''},
      {'id': 'r2', 'folio': null, 'finished_by': '7', 'adopted': 1, 'equipment': ''},
    ]);
    expect(await all('SELECT payload FROM saved_records'), [{'payload': '{"x":1}'}]);
    expect(await all('SELECT payload FROM drafts'), [{'payload': '{"y":2}'}]);
    expect(await all('SELECT seq, payload FROM operations'), [{'seq': 5, 'payload': '{"z":3}'}]);
    expect(await all('PRAGMA foreign_key_check'), isEmpty);
    // Las relaciones siguen: borrar un turno se lleva lo suyo.
    await db.customStatement("DELETE FROM shift_runs WHERE id = 'r1'");
    expect(await all('SELECT * FROM saved_records'), isEmpty);
    await db.close();
  });
}
