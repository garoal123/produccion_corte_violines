import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'local_database.g.dart';

/// Configuración descargada, completa y por versión. Se conserva la vigente y
/// las que usan los turnos que siguen en la tableta.
@DataClassName('ConfigurationRow')
class Configurations extends Table {
  TextColumn get version => text()();
  TextColumn get payload => text()();
  DateTimeColumn get downloadedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {version};
}

/// Personas que pueden capturar. Solo la huella de la nómina, nunca la nómina.
@DataClassName('AuthorizedUserRow')
class AuthorizedUsers extends Table {
  TextColumn get id => text()();
  TextColumn get payrollHash => text()();
  TextColumn get name => text()();
  TextColumn get role => text()();
  TextColumn get workGroup => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// El turno de un formato en un centro de trabajo.
@DataClassName('ShiftRunRow')
class ShiftRuns extends Table {
  TextColumn get id => text()();
  TextColumn get workCenterId => text()();
  TextColumn get formatId => text()();
  TextColumn get shiftId => text()();

  /// Día en que empezó el turno, «AAAA-MM-DD».
  TextColumn get shiftDate => text()();

  /// Versión con la que empezó y con la que termina.
  TextColumn get configurationVersion => text().references(Configurations, #version)();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get finishedAt => dateTime().nullable()();
  TextColumn get finishedBy => text().nullable()();

  /// Folio en la plataforma.
  TextColumn get folio => text().nullable()();

  /// Cuándo confirmó la plataforma que está cerrado.
  DateTimeColumn get closedAt => dateTime().nullable()();

  /// Lo abrió otra tableta y en esta no se ha capturado nada.
  BoolColumn get adopted => boolean().withDefault(const Constant(false))();

  /// De qué equipo es, en los formatos con un turno por equipo; vacío en los
  /// demás.
  TextColumn get equipment => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
        {workCenterId, formatId, shiftDate, shiftId, equipment},
      ];
}

/// Registros guardados. El contenido va en JSON porque sus campos dependen del
/// formato.
@DataClassName('SavedRecordRow')
class SavedRecords extends Table {
  TextColumn get id => text()();
  TextColumn get runId => text().references(ShiftRuns, #id, onDelete: KeyAction.cascade)();
  TextColumn get payload => text()();

  /// Lo último que se puso en la cola de envío; null si lo capturó otra tableta.
  TextColumn get sentBody => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Lo que se está capturando: el registro nuevo y la corrección de uno
/// guardado. Como máximo uno de cada uno por turno.
@DataClassName('DraftRow')
class Drafts extends Table {
  TextColumn get runId => text().references(ShiftRuns, #id, onDelete: KeyAction.cascade)();
  BoolColumn get correction => boolean()();
  TextColumn get payload => text()();

  /// Sección que estaba abierta.
  TextColumn get sectionId => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {runId, correction};
}

enum OperationType {
  record('record'),
  updateRecord('update_record'),
  closeRun('close_run');

  const OperationType(this.key);

  /// Como se envía.
  final String key;
}

/// Cola de envío, en el orden en que pasaron las cosas: registros nuevos,
/// correcciones y cierres de turno. Un renglón se quita cuando la plataforma
/// confirma que lo recibió.
@DataClassName('OperationRow')
class Operations extends Table {
  IntColumn get seq => integer().autoIncrement()();
  TextColumn get runId => text().references(ShiftRuns, #id, onDelete: KeyAction.cascade)();

  /// null en un cierre.
  TextColumn get recordId => text().nullable()();
  TextColumn get type => textEnum<OperationType>()();

  /// El JSON que se envía.
  TextColumn get payload => text()();
  DateTimeColumn get queuedAt => dateTime()();

  /// Motivo del rechazo (`missing_fields`, `run_closed`…); null si está por
  /// enviar. Lo rechazado no se reintenta solo.
  TextColumn get reason => text().nullable()();
  TextColumn get detail => text().nullable()();
}

/// Lo último capturado con una orden, para heredarlo en otro turno.
@DataClassName('OrderMemoryRow')
class OrderMemories extends Table {
  TextColumn get formatId => text()();
  TextColumn get orderNumber => text()();
  TextColumn get payload => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {formatId, orderNumber};
}

/// Lo último capturado con un código SAP.
@DataClassName('SapMemoryRow')
class SapMemories extends Table {
  TextColumn get formatId => text()();
  TextColumn get sapCode => text()();
  TextColumn get payload => text()();
  TextColumn get capturedOn => text()();

  @override
  Set<Column> get primaryKey => {formatId, sapCode};
}

/// Códigos SAP que no venían en el catálogo y se conocieron capturando.
@DataClassName('LearnedSapCodeRow')
class LearnedSapCodes extends Table {
  TextColumn get code => text()();
  TextColumn get description => text()();
  TextColumn get unit => text()();

  @override
  Set<Column> get primaryKey => {code};
}

/// Datos sueltos de la tableta: nombre, servidor, centro elegido, última
/// sincronización. La clave del servidor no va aquí.
@DataClassName('PreferenceRow')
class Preferences extends Table {
  TextColumn get name => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {name};
}

/// Base local de la tableta (SQLite). Al cambiar una tabla, sube
/// [schemaVersion] y agrega el paso en [migration]: la tableta trae turnos sin
/// enviar que no se pueden perder.
@DriftDatabase(tables: [
  Configurations,
  AuthorizedUsers,
  ShiftRuns,
  SavedRecords,
  Drafts,
  Operations,
  OrderMemories,
  SapMemories,
  LearnedSapCodes,
  Preferences,
])
class LocalDatabase extends _$LocalDatabase {
  LocalDatabase([QueryExecutor? executor]) : super(executor ?? _open());

  static QueryExecutor _open() => driftDatabase(
        name: 'production_capture',
        web: DriftWebOptions(sqlite3Wasm: Uri.parse('sqlite3.wasm'), driftWorker: Uri.parse('drift_worker.js')),
      );

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, to) async {
          // Sin esto, rehacer una tabla borraría en cascada lo que depende de ella.
          await customStatement('PRAGMA foreign_keys = OFF');
          if (from >= 2) {
            // La 3 permite un turno por equipo. Los turnos de la 2 son reales y
            // pueden estar sin enviar: se copian completos.
            await m.alterTable(TableMigration(shiftRuns, newColumns: [shiftRuns.equipment]));
            return;
          }
          // La versión 1 (hasta la 0.5.1) solo trabajó con el servidor simulado:
          // sus turnos son de ejemplo. Se conservan los datos de la tableta.
          for (final t in [
            'outbox_entries', 'drafts', 'saved_records', 'shift_runs', 'configurations', //
            'authorized_users', 'order_memories', 'sap_memories', 'learned_sap_codes',
          ]) {
            await customStatement('DROP TABLE IF EXISTS $t');
          }
          await m.createAll();
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          // Cada guardado llega al disco antes de darse por hecho: la tableta
          // se puede apagar en cualquier momento.
          await customStatement('PRAGMA synchronous = FULL');
        },
      );
}
