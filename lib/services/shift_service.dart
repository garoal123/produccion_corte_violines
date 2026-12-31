import 'dart:convert';
import 'dart:math' as math;

import 'package:get/get.dart';

import 'package:production_capture/data/local_store.dart';
import 'package:production_capture/logic/auto_values.dart';
import 'package:production_capture/logic/dates.dart';
import 'package:production_capture/logic/format_link.dart';
import 'package:production_capture/logic/inspection_schedule.dart';
import 'package:production_capture/logic/machine_disposition.dart';
import 'package:production_capture/logic/order_memory.dart';
import 'package:production_capture/logic/payroll_hash.dart';
import 'package:production_capture/logic/record_body.dart';
import 'package:production_capture/logic/record_checker.dart';
import 'package:production_capture/logic/sap_memory.dart';
import 'package:production_capture/logic/table_rows.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/models/shift_run.dart';
import 'package:production_capture/sync/home_adapter.dart' show formatKey;
import 'package:production_capture/sync/production_api.dart' show HomeData;

/// El turno en la tableta: configuración, persona que captura, registros
/// guardados, registros a medias y formatos ya terminados.
///
/// Las pantallas leen de memoria y cada cambio pasa al momento a la base local
/// ([LocalStore]). Aquí no se usa la red: de eso se encarga `SyncService`.
class ShiftService extends GetxService {
  ShiftService(this.store, {DateTime Function()? clock, this.matchPayroll = findByPayroll})
      : _clock = clock ?? DateTime.now;

  final LocalStore store;
  final DateTime Function() _clock;

  /// Busca a la persona de una nómina entre las autorizadas.
  final Future<AppUser?> Function(String payroll, List<AppUser> users) matchPayroll;

  /// Todas las versiones que siguen en la tableta. La vigente es
  /// [configuration]; un turno iniciado usa la suya.
  final Map<String, Configuration> _configurations = {};
  Configuration? _current;
  List<AppUser> _users = const [];

  /// Códigos SAP y lo último capturado con cada uno.
  late SapMemory sap;

  /// Órdenes ya capturadas en la tableta.
  late OrderMemory orders;

  /// Etiqueta de ejemplo: la lectura con la cámara está pendiente.
  late RollLabel sampleLabel;

  final user = Rxn<AppUser>();
  final workCenterId = ''.obs;
  final keyboardOnLeft = true.obs;

  /// Cambia cada vez que se guarda, se corrige o se termina algo.
  final revision = 0.obs;

  /// Cambia cuando hay algo nuevo por enviar.
  final queued = 0.obs;

  /// Equipo o línea con el que se filtran los formatos; vacío son todos.
  final equipment = ''.obs;

  /// Lo que comparten las tabletas: secciones semanales, formatos vinculados,
  /// consecutivos y la disposición de cada máquina.
  List<Json> _weekly = const [], _linked = const [], _pending = const [];
  List<Json> _sequences = const [], _dispositions = const [];

  /// Módulo o línea con el que se trabaja en cada formato que lleva un turno por
  /// cada uno, por «centro:formato».
  final Map<String, String> _modules = {};

  /// Turnos de la última semana y los que siguen abiertos.
  final List<ShiftRun> _runs = [];

  /// Formato abierto en la pantalla de captura.
  CaptureFormat? openFormat;

  /// «centro:formato:módulo» que estaba abierto cuando se cerró la app.
  String? _interrupted;

  // ---- carga ----

  /// Lee la base local. Sin configuración todavía, [isReady] queda en false.
  Future<ShiftService> load() async {
    final prefs = await store.preferences();
    _configurations
      ..clear()
      ..addAll(await store.configurations());
    _current = _configurations[prefs[Pref.configurationVersion]];
    _users = await store.users();
    _specifications = await store.specifications();
    _learned = await store.learnedCodes();
    _readShared(prefs[Pref.shared]);
    orders = OrderMemory(await store.orders(), (o) => store.rememberOrder(o, now));
    _runs
      ..clear()
      ..addAll(await store.runs(since: now.subtract(const Duration(days: 8))));
    // Se abrieron y la app se cerró antes de capturar algo.
    for (final r in _runs.where((r) => !r.isFinished && r.isEmpty).toList()) {
      _discard(r);
    }
    for (final r in _runs) {
      _sort(r);
    }
    _interrupted = prefs[Pref.openCapture];
    _useCurrent();
    final center = prefs[Pref.workCenter];
    if (_current?.workCenters.any((c) => c.id == center) ?? false) workCenterId.value = center!;
    keyboardOnLeft.value = switch (prefs[Pref.keyboardSide]) {
      null => _current?.settings.keyboardOnLeft ?? true,
      final side => side != 'right',
    };
    return this;
  }

  List<SapSpecification> _specifications = [];
  List<SapCode> _learned = [];

  void _useCurrent() {
    final c = _current;
    sap = SapMemory(
      [
        ...?c?.sapCodes,
        for (final l in _learned) if (!(c?.sapCodes.any((x) => x.code == l.code) ?? false)) l,
      ],
      _specifications,
      onLearn: (code) {
        _learned = [..._learned.where((l) => l.code != code.code), code];
        store.learnCode(code);
      },
      onRemember: store.rememberSpecification,
    );
    if (c != null && !c.workCenters.any((x) => x.id == workCenterId.value)) workCenterId.value = c.workCenters.first.id;
  }

  void _readShared(String? text) {
    final shared = text == null ? const <String, dynamic>{} : jsonDecode(text) as Json;
    _weekly = (shared['weekly'] as List? ?? const []).cast();
    _linked = (shared['linked'] as List? ?? const []).cast();
    _pending = (shared['pending'] as List? ?? const []).cast();
    _sequences = (shared['sequences'] as List? ?? const []).cast();
    _dispositions = (shared['dispositions'] ?? shared['interpreted'] as List? ?? const []).cast<Json>();
  }

  /// Guarda lo que trajo `home/` de las demás tabletas. false si algo no se
  /// pudo aplicar todavía, porque ese turno está abierto en la pantalla.
  Future<bool> applyShared(HomeData home) async {
    final shared = jsonEncode({
      'weekly': home.weeklyCaptures,
      'linked': home.linkedCaptures,
      'pending': home.linkedPending,
      'sequences': home.sequences,
      'dispositions': home.interpretedDispositions,
    });
    await store.writePreference(Pref.shared, shared);
    _readShared(shared);
    // Lo que falta por enviar es más nuevo que lo que sabe la plataforma.
    final unsent = await store.queuedRecordIds();
    if (unsent.isEmpty) _applyItemSpecs(home.itemSpecs);
    var complete = unsent.isEmpty;
    for (final r in home.runs) {
      if (!await _applyRun(r, unsent)) complete = false;
    }
    revision.value++;
    return complete;
  }

  void _applyItemSpecs(List<Json> specs) {
    for (final s in specs) {
      final at = DateTime.parse(s['captured_at'] as String).toLocal();
      for (final f in configuration.formats.where((f) => f.remoteId == s['format'])) {
        sap.receive(SapSpecification(
          formatId: f.id,
          sapCode: s['code'] as String,
          values: {for (final e in (s['values'] as Json).entries) e.key: '${e.value}'},
          capturedOn: '${shortDate(at)} ${at.year}',
        ));
      }
    }
  }

  /// Un turno de la plataforma. Si es de otra tableta, sigue abierto y es de
  /// este turno, se puede continuar aquí. Si ya estaba aquí, se completa con lo
  /// que capturaron las demás.
  Future<bool> _applyRun(Json j, Set<String> unsent) async {
    final id = j['client_id'] as String, center = j['center'] as String, open = j['status'] == 'abierta';
    final records = (j['records'] as List?)?.cast<Json>() ?? const <Json>[];
    var run = _runs.where((r) => r.id == id).firstOrNull;
    if (run == null) {
      final p = _present;
      final format = configuration.formats.where((f) => f.id == formatKey(j['format'], center)).firstOrNull;
      if (!open || format == null || records.isEmpty) return true;
      if (j['shift'] != p.shift.id || j['shift_date'] != dayKey(p.date)) return true;
      final named = j['equipment'] as String? ?? '';
      final module = !format.runPerEquipment
          ? ''
          : named.isEmpty ? records.first['equipment'] as String? ?? '' : named;
      final own =
          _runs.where((r) => r.workCenterId == center && r.formatId == format.id && r.equipment == module);
      if (own.any((r) => _isOpen(r) || (r.shiftId == p.shift.id && r.dateKey == dayKey(p.date)))) return true;
      run = ShiftRun(
        id: id,
        workCenterId: center,
        formatId: format.id,
        equipment: module,
        shiftId: p.shift.id,
        date: p.date,
        configurationVersion: configuration.version,
        startedAt: DateTime.parse(records.first['captured_at'] as String).toLocal(),
        adopted: true,
      );
    } else if (openFormat != null && run == runOf(openFormat!)) {
      return false;
    }
    final decoder = _bodyOf(run), changed = <CaptureRecord>[];
    for (final json in records) {
      final r = decoder.decode(json);
      final known = run.records.indexWhere((x) => x.id == r.id);
      if (unsent.contains(r.id)) continue;
      if (known >= 0) {
        // Lo que se corrigió aquí ya está igual allá.
        if (json['corrected_at'] == null || !r.updatedAt!.isAfter(run.records[known].updatedAt!)) continue;
        if (run.correction?.record.id == r.id) continue;
      }
      changed.add(r);
    }
    final hadFolio = run.folio;
    run.folio = j['folio'] as String? ?? run.folio;
    var closed = false;
    if (!open && !run.isFinished && run.draft == null && run.correction == null) {
      final last = j['last_record_at'] as String?;
      run
        ..finishedAt = last == null ? now : DateTime.parse(last).toLocal()
        ..closedAt = now;
      closed = true;
    }
    if (changed.isEmpty && !closed && hadFolio == run.folio) return true;
    await store.mergeRun(run, changed);
    for (final r in changed) {
      run.records
        ..removeWhere((x) => x.id == r.id)
        ..add(r);
    }
    if (!_runs.contains(run)) _runs.add(run);
    _sort(run);
    return true;
  }

  /// Ya se descargó lo indispensable para capturar.
  bool get isReady => hasConfiguration && _users.isNotEmpty;
  bool get hasConfiguration => _current != null;

  /// La configuración vigente: la que usan los turnos que empiecen ahora.
  Configuration get configuration => _current!;
  String? get configurationVersion => _current?.version;
  String get plant => configuration.plant;

  /// Guarda una configuración nueva. Los turnos ya iniciados siguen con la suya.
  Future<void> applyConfiguration(Json json) async {
    final c = Configuration.fromJson(json); // si viene mal, no se toca nada
    await store.saveConfiguration(c.version, json, now);
    // Un turno abierto conserva el objeto con el que está trabajando.
    _current = _configurations[c.version] ??= c;
    _useCurrent();
    revision.value++;
  }

  Future<void> applyUsers(List<AppUser> users) async {
    await store.replaceUsers(users);
    _users = users;
  }

  // ---- reloj y turno ----
  DateTime get now => _clock();
  ({Shift shift, DateTime date}) get _present => shiftAt(configuration.shifts, now);

  /// El turno que corre ahora.
  Shift get shift => _present.shift;

  WorkCenter get workCenter => configuration.workCenters.firstWhere((c) => c.id == workCenterId.value);

  void selectWorkCenter(String id) {
    if (workCenterId.value != id) equipment.value = '';
    workCenterId.value = id;
    store.setPreference(Pref.workCenter, id);
  }

  void setKeyboardOnLeft(bool left) {
    keyboardOnLeft.value = left;
    store.setPreference(Pref.keyboardSide, left ? 'left' : 'right');
  }

  /// Los formatos activos del centro. Uno con turno abierto sale con la versión
  /// con la que empezó, aunque la vigente ya lo haya cambiado o quitado.
  List<CaptureFormat> get formats {
    final list = [for (final f in configuration.activeFormats(workCenterId.value)) _formatInUse(f)];
    for (final r in _runs) {
      if (r.workCenterId == workCenterId.value && _isOpen(r) && !list.any((f) => f.id == r.formatId)) {
        list.add(_formatOf(r));
      }
    }
    if (equipment.value.isEmpty) return list;
    return [for (final f in list) if (equipmentFor(f).contains(equipment.value)) f];
  }

  CaptureFormat _formatInUse(CaptureFormat f) => switch (runOf(f)) { null => f, final r => _formatOf(r) };

  /// El formato como viene en el último `home/`. La plataforma cambia ahí las
  /// máquinas, los líderes y los permisos sin publicar otra versión, así que
  /// valen también en un turno ya empezado.
  CaptureFormat _latest(CaptureFormat f) => configuration.formats.where((x) => x.id == f.id).firstOrNull ?? f;
  CaptureFormat _formatOf(ShiftRun r) =>
      _configurations[r.configurationVersion]!.formats.firstWhere((f) => f.id == r.formatId);

  /// La configuración de la que salió [f].
  Configuration configurationOf(CaptureFormat f) =>
      _configurations.values.firstWhere((c) => c.formats.contains(f), orElse: () => configuration);

  WorkCenter _centerOf(CaptureFormat f, String id) =>
      configurationOf(f).workCenters.firstWhere((c) => c.id == id);

  List<String> equipmentFor(CaptureFormat f) {
    if (f.runPerEquipment) {
      final now = _latest(f).equipment;
      // Si se renombró un módulo, su turno abierto sigue con el nombre anterior.
      return [...now, for (final r in _currentRuns(f)) if (!now.contains(r.equipment)) r.equipment];
    }
    return f.equipment.isNotEmpty ? f.equipment : _centerOf(f, workCenterId.value).equipment;
  }

  /// Las máquinas de un módulo según el último `home/`.
  List<String> machinesOf(CaptureFormat f, String module) =>
      _latest(f).machines[module] ?? f.machines[module] ?? const [];

  /// Los líderes que se pueden elegir en un campo.
  List<String> leadersFor(CaptureFormat f, String field) {
    final latest = _latest(f);
    return latest.header.where((h) => h.id == field).firstOrNull?.options ?? latest.field(field)?.options ?? const [];
  }

  /// ¿Esta persona puede capturar el formato? Sirve con red y sin red.
  bool canCapture(CaptureFormat f, AppUser u) => switch (_latest(f).allowedUsers) { final l => l.isEmpty || l.contains(u.id) };

  String codeOf(CaptureFormat f) => f.codes[workCenterId.value] ?? '';

  // ---- turnos por formato ----

  /// El que dejó abierto otra tableta solo cuenta durante su turno.
  bool _isOpen(ShiftRun r) {
    if (r.isFinished) return false;
    final p = _present;
    return !r.adopted || (r.shiftId == p.shift.id && r.dateKey == dayKey(p.date));
  }

  /// El módulo o línea con el que se trabaja en [f]; vacío si el formato no
  /// lleva un turno por cada uno o todavía no se elige.
  String moduleOf(CaptureFormat f) {
    if (!f.runPerEquipment) return '';
    return _modules['${workCenterId.value}:${f.id}'] ?? '';
  }

  void _chooseModule(CaptureFormat f, String module) => _modules['${workCenterId.value}:${f.id}'] = module;

  /// El turno del formato: el que sigue abierto, aunque sea de un turno
  /// anterior, o el de ahora si ya se terminó.
  ShiftRun? runOf(CaptureFormat f, {String? module}) {
    final of = f.runPerEquipment ? module ?? moduleOf(f) : '';
    if (f.runPerEquipment && of.isEmpty) return null;
    return _currentRuns(f).where((r) => r.equipment == of).firstOrNull;
  }

  /// Los turnos de un formato en este centro: uno, o uno por módulo.
  Iterable<ShiftRun> _currentRuns(CaptureFormat f) {
    final own = [for (final r in _runs) if (r.workCenterId == workCenterId.value && r.formatId == f.id) r];
    final p = _present;
    return [
      for (final m in {for (final r in own) r.equipment})
        ?(own.where((r) => r.equipment == m && _isOpen(r)).firstOrNull ??
            own.where((r) => r.equipment == m && r.shiftId == p.shift.id && r.dateKey == dayKey(p.date)).firstOrNull),
    ];
  }

  /// Lo que se ve de un formato en el inicio: su turno, o los de sus módulos. Con
  /// un equipo elegido, solo el de ese.
  List<ShiftRun> runsOf(CaptureFormat f) => [
        for (final r in _currentRuns(f))
          if (!f.runPerEquipment || equipment.value.isEmpty || r.equipment == equipment.value) r,
      ];

  Shift shiftOf(CaptureFormat f) {
    final r = runOf(f);
    if (r == null) return shiftAt(configurationOf(f).shifts, now).shift;
    return _configurations[r.configurationVersion]!.shifts.firstWhere((s) => s.id == r.shiftId);
  }

  DateTime dateOf(CaptureFormat f) => runOf(f)?.date ?? shiftAt(configurationOf(f).shifts, now).date;

  /// Quedó sin terminar de un turno anterior.
  bool isOverdue(CaptureFormat f) {
    final r = runOf(f);
    return r != null && isOverdueRun(r);
  }

  bool isOverdueRun(ShiftRun r) {
    final p = _present;
    return !r.isFinished && !(r.shiftId == p.shift.id && r.dateKey == dayKey(p.date));
  }

  String runShiftName(ShiftRun r) => shiftName(r.configurationVersion, r.shiftId);

  /// Abre la captura de un formato; si no tiene turno, lo empieza con la
  /// configuración vigente.
  void openCapture(CaptureFormat f, {String module = ''}) {
    if (f.runPerEquipment) _chooseModule(f, module.isEmpty ? equipmentFor(f).first : module);
    var run = runOf(f);
    if (run == null) {
      final p = _present;
      run = ShiftRun(
        id: newId(),
        workCenterId: workCenterId.value,
        formatId: f.id,
        equipment: moduleOf(f),
        shiftId: p.shift.id,
        date: p.date,
        configurationVersion: configuration.version,
        startedAt: now,
      );
      _runs.add(run);
      store.startRun(run);
    }
    openFormat = _formatOf(run);
    store.setPreference(Pref.openCapture, '${workCenterId.value}:${f.id}:${moduleOf(f)}');
  }

  /// Pasa a otro módulo o línea sin salir de la captura.
  void switchModule(CaptureFormat f, String module) {
    final run = runOf(f);
    if (run != null && !run.isFinished && run.isEmpty && run.folio == null) _discard(run);
    openCapture(f, module: module);
    revision.value++;
  }

  /// Sale de la captura. Un turno sin nada capturado no cuenta como iniciado.
  void closeCapture(CaptureFormat f) {
    final run = runOf(f);
    if (run != null && !run.isFinished && run.isEmpty && run.folio == null) _discard(run);
    openFormat = null;
    store.setPreference(Pref.openCapture, null);
    revision.value++;
  }

  void _discard(ShiftRun run) {
    _runs.remove(run);
    store.discardRun(run.id);
  }

  /// El formato que se estaba capturando cuando la app se cerró, una sola vez.
  CaptureFormat? takeInterrupted() {
    final parts = _interrupted?.split(':');
    _interrupted = null;
    if (parts == null) return null;
    store.setPreference(Pref.openCapture, null);
    final run = _runs
        .where((r) =>
            !r.isFinished &&
            r.workCenterId == parts.first &&
            r.formatId == parts.elementAtOrNull(1) &&
            r.equipment == parts.skip(2).join(':'))
        .firstOrNull;
    if (run == null || !configuration.workCenters.any((c) => c.id == run.workCenterId)) return null;
    workCenterId.value = run.workCenterId;
    if (run.equipment.isNotEmpty) _modules['${run.workCenterId}:${run.formatId}'] = run.equipment;
    return _formatOf(run);
  }

  // ---- personas ----

  /// La persona con esa nómina, o null. Lo tecleado no se guarda.
  Future<AppUser?> userByPayroll(String payroll) => matchPayroll(payroll, _users);

  /// Quien está en la tableta puede seguir capturando.
  bool get userAuthorized => _users.any((u) => u.id == user.value?.id);

  List<AppUser> get authorizedUsers => _users;

  /// La sesión vive solo mientras la app está abierta: la tableta se comparte.
  void signIn(AppUser u) => user.value = u;
  void signOut() => user.value = null;

  // ---- registros ----
  List<CaptureRecord> recordsOf(CaptureFormat f) => runOf(f)?.records ?? const [];
  bool isFinished(CaptureFormat f) => runOf(f)?.isFinished ?? false;

  /// Todo lo de un formato que hay en la tableta, en cualquier centro y turno.
  Iterable<CaptureRecord> _allOf(CaptureFormat f) =>
      _runs.where((r) => r.formatId == f.id).expand((r) => r.records).where((r) => !f.isIdle(r.disposition));

  // ---- formatos vinculados ----

  /// Lo capturado en el formato vinculado que falta capturar en este, lo más
  /// antiguo primero. Junta lo que dice la plataforma con lo que hay en la
  /// tableta, así que sirve igual sin red.
  List<LinkedPending> pendingOf(CaptureFormat f) {
    final link = f.link, own = _latest(f);
    final other = configuration.formats.where((x) => x.id == link?.formatId && x.active).firstOrNull;
    if (link == null || other == null) return const [];
    final from = now.subtract(const Duration(days: 7));
    final keys = [for (final p in link.pairs) if (p.identifies) p];
    String raw(Json j, String ref) => '${(j['values'] as Json)[ref.replaceFirst(headerRef, '')] ?? ''}';
    // Los ya capturados aquí, por lo que los identifica.
    final done = {
      for (final j in _linked) if (j['format'] == own.remoteId) linkKey([for (final p in keys) raw(j, p.value)]),
      for (final r in [..._allOf(f), ?runOf(f)?.draft?.record]) linkKey([for (final p in keys) f.readRef(r, p.value)]),
    };
    final names = {for (final j in _linked) j['client_id']: j['identifier'] as String? ?? ''};
    final found = <String, LinkedPending>{};
    void add(String id, String name, DateTime at, String Function(({String value, String other, bool identifies})) read) {
      found[id] = LinkedPending(
          id: id, from: other.shortName, name: name, at: at, values: {for (final p in link.pairs) p.value: read(p)});
    }

    for (final j in _pending) {
      if (j['format'] != own.remoteId) continue;
      final id = j['client_id'] as String, name = names[id] ?? '';
      final number = f.numberField == null ? '' : raw(j, f.numberField!);
      add(id, name.isEmpty ? '${f.noun.singular} $number'.trim() : name,
          DateTime.parse(j['captured_at'] as String).toLocal(), (p) => raw(j, p.value));
    }
    for (final r in _allOf(other)) {
      // Lo de la tableta es lo más nuevo: pudo corregirse sin red.
      found.remove(r.id);
      if (r.createdAt!.isBefore(from)) continue;
      add(r.id, other.numberedName(r) ?? other.noun.singular, r.createdAt!, (p) => other.readRef(r, p.other));
    }
    return [
      for (final x in found.values)
        if (linkKey([for (final p in keys) x.values[p.value]!]) case final key? when !done.contains(key)) x,
    ]..sort((a, b) => a.at.compareTo(b.at));
  }

  /// El folio del registro vinculado, para que los dos se llamen igual.
  /// Si otro registro, de esta tableta o de otra, ya es del mismo kit que
  /// [record]. Un registro que se corrige sin cambiar de kit no cuenta.
  bool isRepeated(CaptureFormat f, CaptureRecord record, [CaptureRecord? original]) {
    final own = _latest(f), keys = [for (final p in own.link?.pairs ?? f.link?.pairs ?? const []) if (p.identifies) p.value as String];
    String? of(CaptureRecord r) => linkKey([for (final k in keys) f.readRef(r, k)]);
    final key = of(record);
    if (key == null || (original != null && of(original) == key)) return false;
    return _allOf(f).any((r) => r.id != record.id && of(r) == key) ||
        _linked.any((j) =>
            j['format'] == own.remoteId &&
            j['client_id'] != record.id &&
            linkKey([for (final k in keys) '${(j['values'] as Json)[k.replaceFirst(headerRef, '')] ?? ''}']) == key);
  }

  String _linkedFolio(CaptureFormat f, CaptureRecord record) {
    final link = f.link;
    final other = configuration.formats.where((x) => x.id == link?.formatId).firstOrNull;
    if (link == null || other == null) return '';
    final keys = [for (final p in link.pairs) if (p.identifies) p];
    final own = linkKey([for (final p in keys) f.readRef(record, p.value)]);
    if (own == null) return '';
    String folio(String name) => name.split(' · ').skip(1).join(' · ');
    for (final r in _allOf(other)) {
      if (linkKey([for (final p in keys) other.readRef(r, p.other)]) == own) return folio(other.numberedName(r) ?? '');
    }
    for (final j in _linked) {
      if (j['format'] != other.remoteId) continue;
      final values = j['values'] as Json;
      if (linkKey([for (final p in keys) '${values[p.other.replaceFirst(headerRef, '')] ?? ''}']) == own) {
        return folio(j['identifier'] as String? ?? '');
      }
    }
    return '';
  }

  /// El número que sigue en un consecutivo para el valor de su cuenta, por
  /// ejemplo la orden. Cuenta también lo que no se ha enviado. Vacío mientras no
  /// se sepa ese valor.
  String nextNumber(CaptureFormat f, FormatField field, CaptureRecord record) {
    String plain(String v) => v.trim().toLowerCase();
    final of = plain(f.readRef(record, field.resetsBy));
    if (of.isEmpty) return '';
    var last = 0;
    for (final j in _sequences) {
      if (j['format'] == f.remoteId && j['field'] == field.id && plain('${j['value']}') == of) {
        last = math.max(last, int.tryParse('${j['last']}') ?? 0);
      }
    }
    for (final r in _allOf(f)) {
      if (r.id != record.id && plain(f.readRef(r, field.resetsBy)) == of) {
        last = math.max(last, int.tryParse(r.value(field.id)) ?? 0);
      }
    }
    return '${last + 1}';
  }

  /// La disposición de una máquina según las horas del otro formato: las de la
  /// tableta, o las que resolvió la plataforma si allá hay más. null si no hay.
  MachineDisposition? machineDisposition(CaptureFormat f, String module, String machine) {
    final origin = f.dispositionFrom;
    if (origin == null || machine.isEmpty) return null;
    final date = dayKey(dateOf(f)), shift = shiftOf(f);
    final runs = [
      for (final r in _runs)
        if (r.workCenterId == workCenterId.value && r.formatId == origin.formatId && r.equipment == module)
          if (r.shiftId == shift.id && r.dateKey == date) r,
    ];
    final own = runs.isEmpty
        ? null
        : MachineDisposition.of(_formatOf(runs.first), origin.column, machine, [for (final r in runs) ...r.records]);
    final j = _dispositions
        .where((d) =>
            d['format'] == f.remoteId &&
            d['center'] == workCenterId.value &&
            d['date'] == date &&
            d['shift'] == shift.id &&
            d['equipment'] == module &&
            d['machine'] == machine)
        .firstOrNull;
    if (j == null || (own != null && own.hours >= (j['hours'] as int))) return own;
    return MachineDisposition(
        id: j['disposition'] as String, hours: j['hours'] as int, stoppedHours: j['stopped_hours'] as int);
  }

  /// Registro nuevo que quedó a medias.
  CaptureDraft? draftOf(CaptureFormat f) => runOf(f)?.draft;

  /// Corrección que quedó a medias.
  CaptureDraft? correctionOf(CaptureFormat f) => runOf(f)?.correction;

  void keepDraft(CaptureFormat f, CaptureDraft? draft) => _keep(f, draft, correction: false);
  void keepCorrection(CaptureFormat f, CaptureDraft? draft) => _keep(f, draft, correction: true);

  void _keep(CaptureFormat f, CaptureDraft? draft, {required bool correction}) {
    final run = runOf(f);
    if (run == null || run.isFinished) return;
    if (draft == null && (correction ? run.correction : run.draft) == null) return;
    correction ? run.correction = draft : run.draft = draft;
    store.saveDraft(run.id, draft, correction: correction, at: now);
  }

  RecordChecker checkerFor(CaptureFormat f) => RecordChecker(
        format: f,
        configuration: configurationOf(f),
        schedule: f.isInspection
            ? InspectionSchedule(f, shiftOf(f),
                earlierThisWeek: _earlierThisWeek(f),
                weekly: _weeklyCaptures(f),
                machines: _units(f, runOf(f), moduleOf(f)))
            : null,
      );

  /// Las máquinas por capturar. Una que ya no viene en `home/` se sigue viendo si
  /// ya se había capturado.
  List<String> _units(CaptureFormat f, ShiftRun? run, String module) {
    if (!(f.inspection?.perMachine ?? false)) return const [];
    final now = machinesOf(f, module);
    return [...now, for (final r in run?.records ?? const <CaptureRecord>[]) if (!now.contains(r.slot)) r.slot];
  }

  AutoValues autoValuesFor(CaptureFormat f) => AutoValues(
        format: f,
        shift: shiftOf(f),
        date: dateOf(f),
        workCenter: _centerOf(f, workCenterId.value).name,
      );

  /// Lee y arma los registros de un turno, aunque no sea del centro elegido.
  RecordBody _bodyOf(ShiftRun run) {
    final f = _formatOf(run), c = _configurations[run.configurationVersion]!;
    final shift = c.shifts.firstWhere((s) => s.id == run.shiftId, orElse: () => c.shifts.first);
    return RecordBody(
      RecordChecker(format: f, configuration: c, schedule: f.isInspection ? InspectionSchedule(f, shift, machines: _units(f, run, run.equipment)) : null),
      AutoValues(
        format: f,
        shift: shift,
        date: run.date,
        workCenter: c.workCenters.firstWhere((x) => x.id == run.workCenterId).name,
      ),
      run,
    );
  }

  List<WeeklyCapture> _weeklyCaptures(CaptureFormat f) {
    if (!f.sections.any((s) => s.oncePer == OncePer.week)) return const [];
    final date = dateOf(f), monday = mondayOf(date);
    return [
      for (final w in _weekly)
        if (w['center'] == workCenterId.value)
          if (DateTime.parse(w['date'] as String) case final d when !d.isBefore(monday) && !d.isAfter(date))
            WeeklyCapture(
              section: w['section'] as String,
              equipment: w['equipment'] as String? ?? '',
              date: d,
              by: w['captured_by'] as String? ?? '',
            ),
    ];
  }

  List<CaptureRecord> _earlierThisWeek(CaptureFormat f) {
    if (!f.sections.any((s) => s.oncePer == OncePer.week)) return const [];
    final date = dateOf(f), monday = mondayOf(date), current = runOf(f);
    return [
      for (final r in _runs)
        if (r != current && r.workCenterId == workCenterId.value && r.formatId == f.id)
          if (!r.date.isBefore(monday) && !r.date.isAfter(date)) ...r.records,
    ];
  }

  int alertsOf(CaptureFormat f) => runsOf(f).fold(0, (n, run) {
        final checker = _bodyOf(run).checker;
        return n + run.records.where((r) => checker.hasAlert(r, run.records)).length;
      });

  /// Con qué renglones empieza cada tabla de un registro nuevo: los operadores
  /// de lo último que se capturó, sin contar los paros.
  void startTables(CaptureFormat f, CaptureRecord record) {
    final previous = recordsOf(f).where((r) => !f.isIdle(r.disposition)).lastOrNull;
    for (final s in f.sections) {
      if (s.type == SectionType.table) record.tables[s.id] = TableRows.start(s, previous);
    }
  }

  /// Guarda un registro nuevo ([replaces] null) o corrige uno del turno.
  void save(CaptureFormat f, CaptureRecord record, {CaptureRecord? replaces}) {
    final run = runOf(f)!, list = run.records, correction = replaces != null;
    record
      ..dirty = false
      ..updatedAt = now;
    if (f.link != null && f.numberField != null && f.noun.nameField == null) {
      record.linkedFolio = _linkedFolio(f, record);
    }
    final bodies = RecordBody(checkerFor(f), autoValuesFor(f), run);
    // Lo que se llena una vez por turno o por orden va copiado en los registros
    // que siguen: al corregirlo, esos se mandan otra vez.
    Map<String, String> others() => {
          for (final r in list)
            if (r.id != record.id && r.capturedByHash.isNotEmpty && r.createdAt!.isAfter(record.createdAt!))
              r.id: jsonEncode(bodies.encode(r, list, userHash: _hashOf(r))),
        };
    var before = const <String, String>{};
    if (correction) {
      before = others();
      list[list.indexOf(replaces)] = record;
      run.correction = null;
    } else {
      record
        ..createdAt = now
        ..time = clockOf(now)
        ..capturedBy = user.value?.name ?? ''
        ..capturedById = user.value?.id ?? ''
        ..capturedByHash = user.value?.userHash ?? '';
      list.add(record);
      run.draft = null;
    }
    run.adopted = false;
    store.saveRecord(run.id, record,
        correction: correction, body: bodies.encode(record, list, userHash: _hashOf(record)));
    if (before.isNotEmpty) {
      others().forEach((id, body) {
        if (body != before[id]) store.resendRecord(run.id, id, jsonDecode(body) as Json, now);
      });
    }
    _remember(f, record, list);
    _sort(run);
    revision.value++;
    queued.value++;
  }

  /// La huella con la que se envía un registro. Si quien lo capturó ya no está
  /// autorizado, va con la de quien lo corrige.
  String _hashOf(CaptureRecord r) =>
      currentHash(r.capturedById) ?? user.value?.userHash ?? r.capturedByHash;

  String? currentHash(String userId) => _users.where((u) => u.id == userId).firstOrNull?.userHash;

  /// Deja para otros turnos lo último capturado con la orden y con el código
  /// SAP. Una corrección cuenta solo si nadie los ha usado después.
  void _remember(CaptureFormat f, CaptureRecord record, List<CaptureRecord> saved) {
    if (checkerFor(f).isIdle(record)) return;
    bool isLatest(String? field) =>
        field != null &&
        !saved.any((r) => r.value(field) == record.value(field) && r.createdAt!.isAfter(record.createdAt!));
    if (isLatest(f.orderField)) orders.remember(f, record);
    if (isLatest(f.sapField?.id)) sap.remember(f, record, '${shortDate(now)} ${now.year}');
  }

  /// Las inspecciones van por franja; lo demás, por hora de captura.
  void _sort(ShiftRun run) {
    final f = _formatOf(run);
    if (!f.isInspection) return;
    final c = _configurations[run.configurationVersion]!;
    final schedule = InspectionSchedule(f, c.shifts.firstWhere((s) => s.id == run.shiftId),
        machines: _units(f, run, run.equipment));
    if (schedule.slots.isEmpty) return;
    run.records.sort((a, b) {
      final bySlot = schedule.position(a.slot).compareTo(schedule.position(b.slot));
      return bySlot != 0 ? bySlot : a.createdAt!.compareTo(b.createdAt!);
    });
  }

  /// Termina el turno del formato y lo pone en la cola de envío.
  void finishShift(CaptureFormat f) {
    final run = runOf(f)!
      ..finishedAt = now
      ..finishedBy = user.value?.id
      ..draft = null
      ..correction = null;
    if (run.records.isEmpty) run.closedAt = now;
    store.finishRun(run);
    revision.value++;
    queued.value++;
  }

  /// Abre otra vez un turno terminado para corregir lo que la plataforma le
  /// rechazó. Mientras tanto no se cierra allá.
  Future<void> reopen(String runId, {bool select = true}) async {
    final run = _runs.where((r) => r.id == runId).firstOrNull;
    if (run == null || !run.isFinished || run.closedAt != null) return;
    run
      ..finishedAt = null
      ..finishedBy = null;
    store.reopenRun(runId);
    if (select) selectWorkCenter(run.workCenterId);
    revision.value++;
    await store.writes.flush();
  }

  /// Anota lo que contestó la plataforma de un turno.
  void noteSent(String runId, {String? folio, bool closed = false}) {
    final run = _runs.where((r) => r.id == runId).firstOrNull;
    if (run == null) return;
    run.folio = folio ?? run.folio;
    if (closed) run.closedAt = now;
  }

  /// Un registro de la tableta, por su id.
  CaptureRecord? recordById(String id) => _runs.expand((r) => r.records).where((r) => r.id == id).firstOrNull;

  // ---- resumen del inicio ----
  int get savedCount => formats.fold(0, (n, f) => n + runsOf(f).fold(0, (n, r) => n + r.records.length));
  int get alertCount => formats.fold(0, (n, f) => n + alertsOf(f));

  /// El último registro guardado en la tableta, de cualquier centro.
  String get lastSaved {
    DateTime? last;
    for (final run in _runs) {
      for (final r in run.records) {
        if (last == null || r.createdAt!.isAfter(last)) last = r.createdAt;
      }
    }
    return last == null ? '—' : momentText(last, now);
  }

  String shiftName(String version, String shiftId) =>
      (_configurations[version] ?? configuration).shifts.where((s) => s.id == shiftId).firstOrNull?.name ?? '';

  /// Nombre de un formato en la versión con la que se capturó.
  String formatName(String version, String formatId) =>
      (_configurations[version] ?? configuration).formats.where((f) => f.id == formatId).firstOrNull?.shortName ??
      formatId;
}
