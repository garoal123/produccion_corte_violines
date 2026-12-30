import 'dart:convert';

import 'package:get/get.dart';

import 'package:production_capture/data/local_store.dart';
import 'package:production_capture/logic/auto_values.dart';
import 'package:production_capture/logic/dates.dart';
import 'package:production_capture/logic/format_link.dart';
import 'package:production_capture/logic/inspection_schedule.dart';
import 'package:production_capture/logic/order_memory.dart';
import 'package:production_capture/logic/payroll_hash.dart';
import 'package:production_capture/logic/record_body.dart';
import 'package:production_capture/logic/record_checker.dart';
import 'package:production_capture/logic/sap_memory.dart';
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
/// Lo que dice el formato por hora de una máquina: [disposition] vacía si
/// trabajó, y en cuántas de las [hours] paró (null si no se sabe).
typedef MachineStatus = ({String disposition, int? idle, int hours});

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

  /// El equipo o la línea que se eligió en el inicio; vacío, todos.
  final equipment = ''.obs;

  /// El del turno que está en la pantalla de captura.
  String _openEquipment = '';

  /// Cambia cada vez que se guarda, se corrige o se termina algo.
  final revision = 0.obs;

  /// Cambia cuando hay algo nuevo por enviar.
  final queued = 0.obs;

  /// Lo que comparten las tabletas: secciones semanales y registros de formatos
  /// vinculados.
  List<Json> _weekly = const [], _linked = const [], _interpreted = const [];

  /// Turnos de la última semana y los que siguen abiertos.
  final List<ShiftRun> _runs = [];

  /// Formato abierto en la pantalla de captura.
  CaptureFormat? openFormat;

  /// «centro:formato» que estaba abierto cuando se cerró la app.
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
    _interpreted = (shared['interpreted'] as List? ?? const []).cast();
  }

  /// Guarda lo que trajo `home/` de las demás tabletas. false si algo no se
  /// pudo aplicar todavía, porque ese turno está abierto en la pantalla.
  Future<bool> applyShared(HomeData home) async {
    final shared = jsonEncode({
      'weekly': home.weeklyCaptures,
      'linked': home.linkedCaptures,
      'interpreted': home.interpretedDispositions,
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
      final own = _runs.where((r) =>
          r.workCenterId == center &&
          r.formatId == format.id &&
          (!format.runPerEquipment || r.equipment == records.first['equipment']));
      if (own.any((r) => _isOpen(r) || (r.shiftId == p.shift.id && r.dateKey == dayKey(p.date)))) return true;
      run = ShiftRun(
        id: id,
        workCenterId: center,
        formatId: format.id,
        shiftId: p.shift.id,
        date: p.date,
        configurationVersion: configuration.version,
        startedAt: DateTime.parse(records.first['captured_at'] as String).toLocal(),
        adopted: true,
        openedFor: format.runPerEquipment ? records.first['equipment'] as String : '',
      );
    } else if (openFormat != null && run.formatId == openFormat!.id && run.workCenterId == workCenterId.value) {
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
    equipment.value = '';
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
    return list;
  }

  CaptureFormat _formatInUse(CaptureFormat f) => switch (runOf(f)) { null => f, final r => _formatOf(r) };
  CaptureFormat _formatOf(ShiftRun r) =>
      _configurations[r.configurationVersion]!.formats.firstWhere((f) => f.id == r.formatId);

  /// La configuración de la que salió [f].
  Configuration configurationOf(CaptureFormat f) =>
      _configurations.values.firstWhere((c) => c.formats.contains(f), orElse: () => configuration);

  WorkCenter _centerOf(CaptureFormat f, String id) =>
      configurationOf(f).workCenters.firstWhere((c) => c.id == id);

  List<String> equipmentFor(CaptureFormat f) =>
      f.equipment.isNotEmpty ? f.equipment : _centerOf(f, workCenterId.value).equipment;

  String codeOf(CaptureFormat f) => f.codes[workCenterId.value] ?? '';

  // ---- turnos por formato ----

  /// El que dejó abierto otra tableta solo cuenta durante su turno.
  bool _isOpen(ShiftRun r) {
    if (r.isFinished) return false;
    final p = _present;
    return !r.adopted || (r.shiftId == p.shift.id && r.dateKey == dayKey(p.date));
  }

  /// El turno del formato: el que sigue abierto, aunque sea de un turno
  /// anterior, o el de ahora si ya se terminó.
  /// Con un turno por equipo, el de [of] o el de [equipmentInUse].
  ShiftRun? runOf(CaptureFormat f, {String? of}) {
    final only = f.runPerEquipment ? of ?? equipmentInUse(f) : null;
    final own = _runs.where((r) =>
        r.workCenterId == workCenterId.value && r.formatId == f.id && (only == null || r.equipment == only));
    final open = own.where(_isOpen).firstOrNull;
    if (open != null) return open;
    final p = _present;
    return own.where((r) => r.shiftId == p.shift.id && r.dateKey == dayKey(p.date)).firstOrNull;
  }

  /// El equipo con el que se abre un formato: el que está en captura o el
  /// elegido en el inicio. Sin elegir, con un turno por equipo, primero el que
  /// quedó abierto y luego el primero que falte por terminar.
  String equipmentInUse(CaptureFormat f) {
    if (openFormat?.id == f.id && _openEquipment.isNotEmpty) return _openEquipment;
    final options = equipmentFor(f);
    if (options.contains(equipment.value)) return equipment.value;
    if (!f.runPerEquipment) return options.first;
    final open = [
      for (final r in _runs)
        if (r.workCenterId == workCenterId.value && r.formatId == f.id && _isOpen(r) && options.contains(r.equipment)) r,
    ]..sort((a, b) => a.startedAt.compareTo(b.startedAt));
    return open.firstOrNull?.equipment ??
        options.where((e) => !(runOf(f, of: e)?.isFinished ?? false)).firstOrNull ??
        options.first;
  }

  Shift shiftOf(CaptureFormat f) {
    final r = runOf(f);
    if (r == null) return shiftAt(configurationOf(f).shifts, now).shift;
    return _configurations[r.configurationVersion]!.shifts.firstWhere((s) => s.id == r.shiftId);
  }

  DateTime dateOf(CaptureFormat f) => runOf(f)?.date ?? shiftAt(configurationOf(f).shifts, now).date;

  /// Quedó sin terminar de un turno anterior.
  bool isOverdue(CaptureFormat f) {
    final r = runOf(f), p = _present;
    return r != null && !r.isFinished && !(r.shiftId == p.shift.id && r.dateKey == dayKey(p.date));
  }

  /// Abre la captura de un formato; si no tiene turno, lo empieza con la
  /// configuración vigente.
  void openCapture(CaptureFormat f) {
    final equipment = f.runPerEquipment ? equipmentInUse(f) : '';
    var run = runOf(f);
    if (run == null) {
      final p = _present;
      run = ShiftRun(
        id: newId(),
        workCenterId: workCenterId.value,
        formatId: f.id,
        shiftId: p.shift.id,
        date: p.date,
        configurationVersion: configuration.version,
        startedAt: now,
        openedFor: equipment,
      );
      _runs.add(run);
      store.startRun(run);
    }
    openFormat = _formatOf(run);
    _openEquipment = equipment;
    store.setPreference(
        Pref.openCapture, [workCenterId.value, f.id, if (equipment.isNotEmpty) equipment].join(':'));
  }

  /// Sale de la captura. Un turno sin nada capturado no cuenta como iniciado.
  void closeCapture(CaptureFormat f) {
    final run = runOf(f);
    if (run != null && !run.isFinished && run.isEmpty && run.folio == null) _discard(run);
    openFormat = null;
    _openEquipment = '';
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
            r.formatId == parts[1] &&
            (parts.length < 3 || r.equipment == parts[2]))
        .firstOrNull;
    if (run == null || !configuration.workCenters.any((c) => c.id == run.workCenterId)) return null;
    workCenterId.value = run.workCenterId;
    if (parts.length > 2) equipment.value = parts[2];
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

  /// Registros de un formato en cualquier centro, del último día. Un kit que
  /// se entregó al final de un turno se recibe en el siguiente.
  List<CaptureRecord> _recent(CaptureFormat f, {String? center}) {
    final from = now.subtract(const Duration(days: 1));
    return [
      for (final r in _runs)
        if (r.formatId == f.id && (center == null || r.workCenterId == center) && r.startedAt.isAfter(from)) ...r.records,
    ];
  }

  /// Toma los datos del formato vinculado, aunque sea de otro centro: los de
  /// [source] o los del primero que falte. Regresa false si no queda ninguno.
  bool fillLinked(CaptureFormat f, CaptureRecord record, [CaptureRecord? source]) {
    final from = source ?? pendingLinked(f).firstOrNull;
    if (from == null) return false;
    fillFromLink(f, record, _linkedTo(f)!, from);
    return true;
  }

  /// Los registros del formato vinculado que faltan por capturar aquí.
  List<CaptureRecord> pendingLinked(CaptureFormat f) {
    final other = _linkedTo(f);
    return other == null ? const [] : pendingLinks(f, _ownOf(f), other, _linkedRecords(f, other));
  }

  /// Si otro registro, de esta tableta o de otra, ya es del mismo kit que [record].
  bool isRepeated(CaptureFormat f, CaptureRecord record) =>
      _linkedTo(f) != null && _ownOf(f).any((r) => r.id != record.id && isSameUnit(f, record, r));

  /// El registro del formato vinculado que corresponde a [record].
  CaptureRecord? linkedOf(CaptureFormat f, CaptureRecord record) {
    final other = _linkedTo(f);
    return other == null ? null : _linkedRecords(f, other).where((x) => isLinked(f, record, other, x)).firstOrNull;
  }

  bool isLinkedTo(CaptureFormat f, CaptureRecord record, CaptureRecord linked) =>
      isLinked(f, record, _linkedTo(f)!, linked);

  /// El folio de un registro del formato vinculado, si lo lleva.
  String linkedFolio(CaptureFormat f, CaptureRecord linked) => linked.value(_linkedTo(f)?.noun.nameField ?? '');

  /// Uno de esta tableta también puede venir en lo que comparte la plataforma,
  /// sin su id: vale el de aquí, que está completo.
  List<CaptureRecord> _linkedRecords(CaptureFormat f, CaptureFormat other) =>
      {for (final r in [..._linkedFrom(other), ..._recent(other)]) linkKey(f, other, r): r}.values.toList()
        ..sort((a, b) => a.createdAt!.compareTo(b.createdAt!));

  CaptureFormat? _linkedTo(CaptureFormat f) =>
      configurationOf(f).formats.where((x) => x.id == f.link?.formatId && x.active).firstOrNull;

  /// Los de aquí y los que ya capturó otra tableta.
  List<CaptureRecord> _ownOf(CaptureFormat f) =>
      {...recordsOf(f), ..._recent(f, center: workCenterId.value), ..._linkedFrom(f)}.toList();

  /// Lo que otras tabletas capturaron en un formato con vínculo.
  List<CaptureRecord> _linkedFrom(CaptureFormat other) {
    final from = now.subtract(const Duration(days: 1)), decoder = _bodyFor(other);
    return [
      for (final j in _linked)
        if (j['format'] == other.remoteId)
          if (decoder.decode(j) case final r when r.createdAt!.isAfter(from)) r,
    ];
  }

  /// Cómo estuvo una máquina en el turno según el formato por hora. Solo es un
  /// paro si no trabajó en ninguna de las horas capturadas.
  MachineStatus? machineStatus(CaptureFormat f, String equipment, String machine) {
    final from = configurationOf(f).formats.where((x) => x.id == f.dispositionFormat).firstOrNull;
    if (from == null) return null;
    // En el formato por hora se teclea «4»; aquí se llama «Máquina 4».
    String key(String name) => RegExp(r'\d+$').stringMatch(name.trim()) ?? name.trim().toLowerCase();
    final shift = shiftOf(f).id, date = dayKey(dateOf(f)), checker = checkerFor(from);
    final hours = <String>[]; // la disposición de cada hora; vacía si trabajó
    for (final run in _runs.where((r) =>
        r.workCenterId == workCenterId.value &&
        r.formatId == from.id &&
        r.shiftId == shift &&
        r.dateKey == date)) {
      for (final r in run.records.where((r) => r.equipment == equipment)) {
        if (checker.isIdle(r)) {
          hours.add(r.disposition);
          continue;
        }
        final rows = [
          for (final row in r.tables.values.expand((x) => x))
            if (row.values.containsKey(f.dispositionColumn) && key(row.value(f.dispositionColumn!)) == key(machine)) row,
        ];
        if (rows.isEmpty) continue;
        hours.add(rows.every(checker.isRowIdle) ? rows.last.disposition : '');
      }
    }
    if (hours.isNotEmpty) {
      final idle = hours.where((d) => d.isNotEmpty).length;
      return (disposition: idle == hours.length ? hours.last : '', idle: idle, hours: hours.length);
    }
    // De un turno que se cerró en otra tableta solo llega el resultado.
    final known = [
      for (final j in _interpreted)
        if (j['format'] == f.remoteId &&
            j['center'] == workCenterId.value &&
            j['shift'] == shift &&
            j['date'] == date &&
            j['equipment'] == equipment &&
            key('${j['machine']}') == key(machine)) j,
    ]..sort((a, b) => (b['hours'] as int).compareTo(a['hours'] as int));
    if (known.isEmpty) return null;
    final d = f.dispositions.where((d) => d.id == known.first['disposition']).firstOrNull;
    final n = known.first['hours'] as int;
    return d == null ? null : (disposition: d.captures ? '' : d.label, idle: d.captures ? null : n, hours: n);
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
            ? InspectionSchedule(f, shiftOf(f), earlierThisWeek: _earlierThisWeek(f), weekly: _weeklyCaptures(f))
            : null,
      );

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
      RecordChecker(format: f, configuration: c, schedule: f.isInspection ? InspectionSchedule(f, shift) : null),
      AutoValues(
        format: f,
        shift: shift,
        date: run.date,
        workCenter: c.workCenters.firstWhere((x) => x.id == run.workCenterId).name,
      ),
      run,
    );
  }

  RecordBody _bodyFor(CaptureFormat f) => _bodyOf(ShiftRun(
        id: '',
        workCenterId: f.codes.keys.first,
        formatId: f.id,
        shiftId: _present.shift.id,
        date: _present.date,
        configurationVersion: configurationOf(f).version,
        startedAt: now,
      ));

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

  int alertsOf(CaptureFormat f) {
    final saved = recordsOf(f), checker = checkerFor(f);
    return saved.where((r) => checker.hasAlert(r, saved)).length;
  }

  /// Guarda un registro nuevo ([replaces] null) o corrige uno del turno.
  void save(CaptureFormat f, CaptureRecord record, {CaptureRecord? replaces}) {
    final run = runOf(f)!, list = run.records, correction = replaces != null;
    record
      ..dirty = false
      ..updatedAt = now;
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
    final schedule = InspectionSchedule(f, c.shifts.firstWhere((s) => s.id == run.shiftId));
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
  Future<void> reopen(String runId) async {
    final run = _runs.where((r) => r.id == runId).firstOrNull;
    if (run == null || !run.isFinished || run.closedAt != null) return;
    run
      ..finishedAt = null
      ..finishedBy = null;
    store.reopenRun(runId);
    selectWorkCenter(run.workCenterId);
    if (_formatOf(run).runPerEquipment) equipment.value = run.equipment;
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
  int get savedCount => formats.fold(0, (n, f) => n + recordsOf(f).length);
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
