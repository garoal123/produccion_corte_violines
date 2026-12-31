import 'dart:convert';

import 'package:drift/drift.dart';

import 'package:production_capture/data/local_database.dart';
import 'package:production_capture/data/write_queue.dart';
import 'package:production_capture/logic/order_memory.dart';
import 'package:production_capture/logic/sap_memory.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/models/shift_run.dart';

/// Nombres de los datos sueltos de la tableta.
abstract final class Pref {
  static const server = 'server';
  static const configurationVersion = 'configuration_version';
  static const lastSync = 'last_sync';
  static const lastDownload = 'last_download';

  /// Versión de lo último que se bajó, y lo que comparten las tabletas.
  static const etag = 'etag';
  static const shared = 'shared';
  static const workCenter = 'work_center';
  static const keyboardSide = 'keyboard_side';

  /// Captura abierta, para retomarla si la app se cierra: «centro:formato:módulo».
  static const openCapture = 'open_capture';
}

/// Algo por enviar, o que la plataforma rechazó.
class QueuedOperation {
  const QueuedOperation({
    required this.seq,
    required this.runId,
    required this.recordId,
    required this.type,
    required this.payload,
    this.reason,
    this.detail = '',
  });

  final int seq;
  final String runId;
  final String? recordId;
  final OperationType type;
  final Json payload;
  final String? reason;
  final String detail;

  bool get isRejected => reason != null;

  /// El turno se cerró sin esto: ya no se puede enviar.
  bool get isTooLate => reason == 'run_closed';
}

enum OutboxStatus {
  /// Falta enviar algo.
  pending,

  /// La plataforma rechazó algo.
  rejected,

  /// La plataforma tiene el turno completo y cerrado.
  confirmed,
}

/// Un turno con algo por enviar, o ya terminado.
class OutboxItem {
  const OutboxItem({
    required this.runId,
    required this.workCenterId,
    required this.formatId,
    required this.equipment,
    required this.shiftId,
    required this.shiftDate,
    required this.configurationVersion,
    required this.isFinished,
    required this.recordCount,
    required this.operations,
    this.closedAt,
    this.folio,
  });

  final String runId;
  final String workCenterId;
  final String formatId;
  final String equipment;
  final String shiftId;
  final String shiftDate;
  final String configurationVersion;
  final bool isFinished;
  final int recordCount;
  final List<QueuedOperation> operations;
  final DateTime? closedAt;
  final String? folio;

  List<QueuedOperation> get rejected => [for (final o in operations) if (o.isRejected) o];
  OutboxStatus get status => operations.isEmpty
      ? OutboxStatus.confirmed
      : rejected.isEmpty ? OutboxStatus.pending : OutboxStatus.rejected;

  /// Registros por enviar, más el cierre.
  int get unsent => {for (final o in operations) o.recordId}.length;
}

/// Todo lo que la app lee y guarda en la base local. Los cambios de la captura
/// pasan por [writes] para que la pantalla no espere; lo que llega del servidor
/// se espera, porque no hay nadie capturándolo.
class LocalStore {
  LocalStore(this.db);

  final LocalDatabase db;
  final writes = WriteQueue();

  Future<void> close() async {
    writes.dispose();
    await db.close();
  }

  // ---- datos sueltos ----
  Future<Map<String, String>> preferences() async =>
      {for (final p in await db.select(db.preferences).get()) p.name: p.value};

  Future<void> writePreference(String name, String? value) => value == null
      ? (db.delete(db.preferences)..where((p) => p.name.equals(name))).go()
      : db.into(db.preferences).insertOnConflictUpdate(PreferencesCompanion.insert(name: name, value: value));

  void setPreference(String name, String? value) => writes.add(() => writePreference(name, value));

  // ---- configuración y usuarios ----
  Future<Map<String, Configuration>> configurations() async => {
        for (final c in await db.select(db.configurations).get())
          c.version: Configuration.fromJson(jsonDecode(c.payload) as Json),
      };

  /// Guarda una versión y la deja como vigente.
  Future<void> saveConfiguration(String version, Json payload, DateTime at) => db.transaction(() async {
        // Una versión ya guardada no se reescribe: puede haber turnos usándola.
        await db.into(db.configurations).insert(
            ConfigurationsCompanion.insert(version: version, payload: jsonEncode(payload), downloadedAt: at),
            mode: InsertMode.insertOrIgnore);
        await writePreference(Pref.configurationVersion, version);
      });

  Future<List<AppUser>> users() async => [
        for (final u in await (db.select(db.authorizedUsers)..orderBy([(u) => OrderingTerm(expression: u.name)])).get())
          AppUser(id: u.id, payrollHash: u.payrollHash, name: u.name, role: u.role, group: u.workGroup),
      ];

  Future<void> replaceUsers(List<AppUser> users) => db.transaction(() async {
        await db.delete(db.authorizedUsers).go();
        await db.batch((b) => b.insertAll(db.authorizedUsers, [
              for (final u in users)
                AuthorizedUsersCompanion.insert(
                    id: u.id, payrollHash: u.payrollHash, name: u.name, role: u.role, workGroup: u.group),
            ]));
      });

  // ---- turnos ----

  /// Los turnos abiertos y los terminados desde [since], con sus registros.
  Future<List<ShiftRun>> runs({required DateTime since}) async {
    final rows = await (db.select(db.shiftRuns)
          ..where((r) => r.finishedAt.isNull() | r.finishedAt.isBiggerOrEqualValue(since))
          ..orderBy([(r) => OrderingTerm(expression: r.startedAt)]))
        .get();
    final runs = {for (final r in rows) r.id: _run(r)};
    final records = await (db.select(db.savedRecords)
          ..where((r) => r.runId.isIn(runs.keys))
          ..orderBy([(r) => OrderingTerm(expression: r.createdAt)]))
        .get();
    for (final r in records) {
      runs[r.runId]!.records.add(_record(r.payload, runs[r.runId]!));
    }
    for (final d in await db.select(db.drafts).get()) {
      final run = runs[d.runId]!;
      final draft = CaptureDraft(_record(d.payload, run), d.sectionId);
      d.correction ? run.correction = draft : run.draft = draft;
    }
    return runs.values.toList();
  }

  /// Hubo otra 0.8.0 que nombraba las máquinas con su línea («Línea 2 · Máquina
  /// 1») y podía juntar varias en un turno: ese sigue como el de la primera.
  static CaptureRecord _record(String payload, ShiftRun run) {
    final r = CaptureRecord.fromJson(jsonDecode(payload) as Json), line = '${r.equipment} · ';
    if (r.equipment.isEmpty || !r.slot.startsWith(line)) return r;
    if (run.equipment.isEmpty) run.equipment = r.equipment;
    return run.equipment == r.equipment ? (r..slot = r.slot.substring(line.length)) : r;
  }

  static ShiftRun _run(ShiftRunRow r) => ShiftRun(
        id: r.id,
        workCenterId: r.workCenterId,
        formatId: r.formatId,
        equipment: r.equipment,
        shiftId: r.shiftId,
        date: DateTime.parse(r.shiftDate),
        configurationVersion: r.configurationVersion,
        startedAt: r.startedAt.toLocal(),
        finishedAt: r.finishedAt?.toLocal(),
        finishedBy: r.finishedBy,
        folio: r.folio,
        closedAt: r.closedAt?.toLocal(),
        adopted: r.adopted,
      );

  void startRun(ShiftRun run) {
    final row = ShiftRunsCompanion.insert(
      id: run.id,
      workCenterId: run.workCenterId,
      formatId: run.formatId,
      equipment: Value(run.equipment),
      shiftId: run.shiftId,
      shiftDate: run.dateKey,
      configurationVersion: run.configurationVersion,
      startedAt: run.startedAt,
      folio: Value(run.folio),
      adopted: Value(run.adopted),
    );
    writes.add(() => db.into(db.shiftRuns).insert(row));
  }

  /// Quita un turno que se abrió y quedó sin nada capturado.
  void discardRun(String runId) => writes.add(() => (db.delete(db.shiftRuns)..where((r) => r.id.equals(runId))).go());

  void saveDraft(String runId, CaptureDraft? draft, {required bool correction, required DateTime at}) {
    final key = 'draft:$runId:$correction';
    if (draft == null) return writes.add(() => _deleteDraft(runId, correction), key: key);
    final row = DraftsCompanion.insert(
      runId: runId,
      correction: correction,
      payload: jsonEncode(draft.record.toJson(draft: true)),
      sectionId: draft.sectionId,
      updatedAt: at,
    );
    writes.add(() => db.into(db.drafts).insertOnConflictUpdate(row), key: key);
  }

  Future<void> _deleteDraft(String runId, bool correction) =>
      (db.delete(db.drafts)..where((d) => d.runId.equals(runId) & d.correction.equals(correction))).go();

  /// Guarda un registro nuevo o corregido, quita su borrador y pone en la cola
  /// lo que se envía ([body]), todo o nada.
  void saveRecord(String runId, CaptureRecord r, {required bool correction, Json? body}) {
    final row = SavedRecordsCompanion.insert(
      id: r.id,
      runId: runId,
      payload: jsonEncode(r.toJson()),
      sentBody: body == null ? const Value.absent() : Value(jsonEncode(body)),
      createdAt: r.createdAt!,
      updatedAt: r.updatedAt!,
    );
    final at = r.updatedAt!;
    writes.add(() => db.transaction(() async {
          await db.into(db.savedRecords).insertOnConflictUpdate(row);
          await _deleteDraft(runId, correction);
          await (db.update(db.shiftRuns)..where((x) => x.id.equals(runId)))
              .write(const ShiftRunsCompanion(adopted: Value(false)));
          if (body != null) await _queueRecord(runId, r.id, body, at, correction: correction);
        }));
  }

  /// Vuelve a mandar un registro que cambió porque se corrigió otro.
  void resendRecord(String runId, String recordId, Json body, DateTime at) => writes.add(() => db.transaction(() async {
        await (db.update(db.savedRecords)..where((r) => r.id.equals(recordId)))
            .write(SavedRecordsCompanion(sentBody: Value(jsonEncode(body))));
        await _queueRecord(runId, recordId, body, at, correction: true);
      }));

  /// Una corrección va después de lo que ya estaba en la cola. Si lo anterior
  /// se rechazó, lo reemplaza: la plataforma todavía no lo tiene.
  Future<void> _queueRecord(String runId, String recordId, Json body, DateTime at, {required bool correction}) async {
    final own = await (db.select(db.operations)..where((o) => o.recordId.equals(recordId))).get();
    var type = correction ? OperationType.updateRecord : OperationType.record;
    if (own.any((o) => o.reason != null)) {
      if (own.any((o) => o.type == OperationType.record)) type = OperationType.record;
      await (db.delete(db.operations)..where((o) => o.recordId.equals(recordId))).go();
    }
    await _queue(runId, recordId, type, body, at);
  }

  Future<void> _queue(String runId, String? recordId, OperationType type, Json payload, DateTime at) =>
      db.into(db.operations).insert(OperationsCompanion.insert(
          runId: runId, recordId: Value(recordId), type: type, payload: jsonEncode(payload), queuedAt: at));

  /// Termina el turno y pone su cierre en la cola, todo o nada. Uno sin
  /// registros no se envía.
  void finishRun(ShiftRun run) {
    final id = run.id, at = run.finishedAt!, by = run.finishedBy;
    final ids = [for (final r in run.records) r.id];
    writes.add(() => db.transaction(() async {
          await (db.update(db.shiftRuns)..where((r) => r.id.equals(id))).write(ShiftRunsCompanion(
              finishedAt: Value(at), finishedBy: Value(by), closedAt: ids.isEmpty ? Value(at) : const Value.absent()));
          await (db.delete(db.drafts)..where((d) => d.runId.equals(id))).go();
          if (ids.isNotEmpty) {
            await _queue(id, null, OperationType.closeRun, {'run': id, 'record_ids': ids}, at);
          }
        }));
  }

  /// Un turno terminado que la plataforma no cerró vuelve a abrirse para
  /// corregir lo que rechazó.
  void reopenRun(String runId) => writes.add(() => db.transaction(() async {
        await (db.update(db.shiftRuns)..where((r) => r.id.equals(runId)))
            .write(const ShiftRunsCompanion(finishedAt: Value(null), finishedBy: Value(null)));
        await (db.delete(db.operations)..where((o) => o.runId.equals(runId) & o.recordId.isNull())).go();
      }));

  /// Lo que trajo la plataforma de un turno de otra tableta, o que comparte con
  /// esta.
  Future<void> mergeRun(ShiftRun run, List<CaptureRecord> records) async {
    if (!await writes.flush()) throw StateError('Hay cambios sin guardar en la tableta');
    await db.transaction(() async {
      await db.into(db.shiftRuns).insertOnConflictUpdate(ShiftRunsCompanion.insert(
            id: run.id,
            workCenterId: run.workCenterId,
            formatId: run.formatId,
            equipment: Value(run.equipment),
            shiftId: run.shiftId,
            shiftDate: run.dateKey,
            configurationVersion: run.configurationVersion,
            startedAt: run.startedAt,
            finishedAt: Value(run.finishedAt),
            finishedBy: Value(run.finishedBy),
            folio: Value(run.folio),
            closedAt: Value(run.closedAt),
            adopted: Value(run.adopted),
          ));
      for (final r in records) {
        await db.into(db.savedRecords).insertOnConflictUpdate(SavedRecordsCompanion.insert(
              id: r.id,
              runId: run.id,
              payload: jsonEncode(r.toJson()),
              createdAt: r.createdAt!,
              updatedAt: r.updatedAt!,
            ));
      }
    });
  }

  // ---- memoria de órdenes y códigos SAP ----
  Future<List<OrderData>> orders() async => [
        for (final o in await db.select(db.orderMemories).get())
          OrderData.fromJson(o.formatId, o.orderNumber, jsonDecode(o.payload) as Json),
      ];

  void rememberOrder(OrderData o, DateTime at) {
    final row = OrderMemoriesCompanion.insert(
        formatId: o.formatId, orderNumber: o.order, payload: jsonEncode(o.toJson()), updatedAt: at);
    writes.add(() => db.into(db.orderMemories).insertOnConflictUpdate(row));
  }

  Future<List<SapSpecification>> specifications() async => [
        for (final s in await db.select(db.sapMemories).get())
          SapSpecification(
            formatId: s.formatId,
            sapCode: s.sapCode,
            values: (jsonDecode(s.payload) as Json).cast(),
            capturedOn: s.capturedOn,
          ),
      ];

  void rememberSpecification(SapSpecification s) {
    final row = SapMemoriesCompanion.insert(
        formatId: s.formatId, sapCode: s.sapCode, payload: jsonEncode(s.values), capturedOn: s.capturedOn);
    writes.add(() => db.into(db.sapMemories).insertOnConflictUpdate(row));
  }

  Future<List<SapCode>> learnedCodes() async => [
        for (final c in await db.select(db.learnedSapCodes).get()) SapCode(c.code, c.description, c.unit),
      ];

  void learnCode(SapCode c) {
    final row = LearnedSapCodesCompanion.insert(code: c.code, description: c.description, unit: c.unit);
    writes.add(() => db.into(db.learnedSapCodes).insertOnConflictUpdate(row));
  }

  // ---- cola de envío ----
  static QueuedOperation _operation(OperationRow o) => QueuedOperation(
        seq: o.seq,
        runId: o.runId,
        recordId: o.recordId,
        type: o.type,
        payload: {'type': o.type.key, ...jsonDecode(o.payload) as Json},
        reason: o.reason,
        detail: o.detail ?? '',
      );

  Future<List<QueuedOperation>> _operations() async => [
        for (final o in await (db.select(db.operations)..orderBy([(o) => OrderingTerm(expression: o.seq)])).get())
          _operation(o),
      ];

  /// Lo que toca enviar, en orden. El cierre de un turno espera a que lleguen
  /// todos sus registros: si fueran juntos y se perdiera la respuesta, al
  /// repetirlos la plataforma diría que el turno ya está cerrado.
  Future<List<QueuedOperation>> pendingOperations() async {
    final all = await _operations();
    final held = {for (final o in all) if (o.recordId != null && !o.isTooLate) o.runId};
    return [
      for (final o in all)
        if (!o.isRejected && !(o.type == OperationType.closeRun && held.contains(o.runId))) o,
    ];
  }

  Future<Set<String>> queuedRecordIds() async => {for (final o in await _operations()) ?o.recordId};

  /// ¿Hay capturas que solo están en la tableta? Cuentan los registros a medias;
  /// lo que llegó tarde a un turno cerrado ya no se puede enviar.
  Future<bool> hasUnsentCaptures() async =>
      (await _operations()).any((o) => !o.isTooLate) || (await db.select(db.drafts).get()).isNotEmpty;

  /// Los turnos con algo por enviar y los terminados que siguen en la tableta,
  /// del más reciente al más antiguo.
  Future<List<OutboxItem>> outbox() async {
    final count = db.savedRecords.id.count();
    final counts = {
      for (final r in await (db.selectOnly(db.savedRecords)
            ..addColumns([db.savedRecords.runId, count])
            ..groupBy([db.savedRecords.runId]))
          .get())
        r.read(db.savedRecords.runId)!: r.read(count)!,
    };
    final operations = <String, List<QueuedOperation>>{};
    for (final o in await _operations()) {
      (operations[o.runId] ??= []).add(o);
    }
    final rows = await (db.select(db.shiftRuns)..orderBy([(r) => OrderingTerm.desc(r.startedAt)])).get();
    return [
      for (final r in rows)
        if (operations.containsKey(r.id) || (r.finishedAt != null && counts.containsKey(r.id)))
          OutboxItem(
            runId: r.id,
            workCenterId: r.workCenterId,
            formatId: r.formatId,
            equipment: r.equipment,
            shiftId: r.shiftId,
            shiftDate: r.shiftDate,
            configurationVersion: r.configurationVersion,
            isFinished: r.finishedAt != null,
            recordCount: counts[r.id] ?? 0,
            operations: operations[r.id] ?? const [],
            closedAt: r.closedAt?.toLocal(),
            folio: r.folio,
          ),
    ];
  }

  /// La plataforma lo recibió: sale de la cola.
  Future<void> confirm(QueuedOperation o, {String? folio, required DateTime at}) => db.transaction(() async {
        await (db.delete(db.operations)..where((x) => x.seq.equals(o.seq))).go();
        await (db.update(db.shiftRuns)..where((r) => r.id.equals(o.runId))).write(ShiftRunsCompanion(
          folio: folio == null ? const Value.absent() : Value(folio),
          closedAt: o.type == OperationType.closeRun ? Value(at) : const Value.absent(),
        ));
      });

  Future<void> reject(QueuedOperation o, String reason, String detail) =>
      (db.update(db.operations)..where((x) => x.seq.equals(o.seq)))
          .write(OperationsCompanion(reason: Value(reason), detail: Value(detail)));

  /// La plataforma no tiene el registro que se quiso corregir: se manda como
  /// nuevo, en lugar del que rechazó.
  Future<void> sendAsNew(QueuedOperation o) => db.transaction(() async {
        await (db.delete(db.operations)
              ..where((x) => x.recordId.equals(o.recordId!) & x.type.equalsValue(OperationType.record)))
            .go();
        await (db.update(db.operations)..where((x) => x.seq.equals(o.seq)))
            .write(const OperationsCompanion(type: Value(OperationType.record)));
      });

  /// A la persona le cambiaron la nómina: va con su huella nueva.
  Future<void> replaceHash(QueuedOperation o, String hash) => (db.update(db.operations)
        ..where((x) => x.seq.equals(o.seq)))
      .write(OperationsCompanion(payload: Value(jsonEncode({...o.payload, 'user_hash': hash}..remove('type')))));

  /// Repite el envío de los registros de un turno que la plataforma dice no
  /// tener completos. Los que ya tenga regresan como duplicados.
  Future<bool> resendRun(QueuedOperation close, DateTime at) => db.transaction(() async {
        final rows = await (db.select(db.savedRecords)
              ..where((r) => r.runId.equals(close.runId) & r.sentBody.isNotNull())
              ..orderBy([(r) => OrderingTerm(expression: r.createdAt)]))
            .get();
        for (final r in rows) {
          await _queue(close.runId, r.id, OperationType.record, jsonDecode(r.sentBody!) as Json, at);
        }
        return rows.isNotEmpty;
      });

  /// Vuelve a poner en la cola lo rechazado, menos lo que llegó tarde.
  Future<void> requeue() => (db.update(db.operations)..where((o) => o.reason.equals('run_closed').not()))
      .write(const OperationsCompanion(reason: Value(null), detail: Value(null)));

  /// Quita de la cola lo que ya no se puede enviar de un turno cerrado. Los
  /// registros siguen en la tableta los días configurados.
  Future<void> dismissTooLate(String runId) => (db.delete(db.operations)
        ..where((o) => o.runId.equals(runId) & o.reason.equals('run_closed')))
      .go();

  /// Borra los turnos que la plataforma cerró antes de [before], los de otras
  /// tabletas que nadie continuó aquí y las configuraciones que ya nadie usa. Lo
  /// que tiene algo por enviar no se toca.
  Future<void> purge({required DateTime before, required String currentVersion}) => db.transaction(() async {
        final queued = db.selectOnly(db.operations)..addColumns([db.operations.runId]);
        await (db.delete(db.shiftRuns)
              ..where((r) =>
                  r.id.isNotInQuery(queued) &
                  (r.closedAt.isSmallerThanValue(before) | (r.adopted & r.startedAt.isSmallerThanValue(before)))))
            .go();
        final used = db.selectOnly(db.shiftRuns)..addColumns([db.shiftRuns.configurationVersion]);
        await (db.delete(db.configurations)
              ..where((c) => c.version.equals(currentVersion).not() & c.version.isNotInQuery(used)))
            .go();
      });

  /// Al cambiar de servidor: nada de lo que se capturó o se bajó de uno sirve
  /// en otro. Queda el lado del teclado.
  Future<void> clearServerData() async {
    await writes.flush();
    await db.transaction(() async {
      for (final t in <TableInfo<Table, dynamic>>[
        db.operations, db.drafts, db.savedRecords, db.shiftRuns, db.configurations, //
        db.authorizedUsers, db.orderMemories, db.sapMemories, db.learnedSapCodes,
      ]) {
        await db.delete(t).go();
      }
      await (db.delete(db.preferences)..where((p) => p.name.isNotIn([Pref.server, Pref.keyboardSide])))
          .go();
    });
  }
}
