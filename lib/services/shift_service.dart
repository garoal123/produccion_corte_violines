import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:get/get.dart';

import 'package:production_capture/logic/format_link.dart';
import 'package:production_capture/logic/inspection_schedule.dart';
import 'package:production_capture/logic/numbers.dart';
import 'package:production_capture/logic/record_checker.dart';
import 'package:production_capture/logic/sap_memory.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';

class AppUser {
  const AppUser({required this.payroll, required this.name, required this.role, required this.group});

  /// Solo para comparar lo tecleado en modo de ejemplo. No se muestra.
  final String payroll;
  final String name;
  final String role;

  /// Grupo en el que trabaja; se propone en cada registro.
  final String group;

  String get firstName => name.split(' ').first;
  String get initials => name.split(' ').take(2).map((p) => p[0]).join().toUpperCase();
}

/// El turno en la tableta: configuración, persona que captura, registros
/// guardados, registros a medias y formatos ya terminados.
///
/// Todo vive en memoria y arranca con los datos de `assets/demo/`. El back está
/// pendiente: al conectar la API se cambian [load], [validPayroll] y
/// [finishShift]; las pantallas no cambian.
class ShiftService extends GetxService {
  late final Configuration configuration;
  late final List<AppUser> _users;
  late final String plant;

  /// Códigos SAP y lo último capturado con cada uno.
  late final SapMemory sap;

  /// Etiqueta de ejemplo: la lectura con la cámara está pendiente.
  late final RollLabel sampleLabel;

  /// Reloj de ejemplo. Avanza 4 minutos con cada registro nuevo.
  late DateTime _now;

  final user = Rxn<AppUser>();
  final workCenterId = ''.obs;
  final keyboardOnLeft = true.obs;

  /// Cambia cada vez que se guarda, se corrige o se termina algo.
  final revision = 0.obs;

  final Map<String, List<CaptureRecord>> _records = {};
  final Map<String, CaptureRecord> _drafts = {};
  final Set<String> _closed = {};

  /// Formato abierto en la pantalla de captura.
  CaptureFormat? openFormat;

  Future<ShiftService> load() async {
    Future<Json> read(String name) async => jsonDecode(await rootBundle.loadString('assets/demo/$name.json')) as Json;
    loadFrom(await read('configuration'), await read('shift'));
    return this;
  }

  void loadFrom(Json configurationJson, Json shiftJson) {
    configuration = Configuration.fromJson(configurationJson);
    plant = shiftJson['plant'] as String;
    _now = DateTime.parse(shiftJson['now'] as String);
    _users = [
      for (final u in (shiftJson['users'] as List).cast<Json>())
        AppUser(
          payroll: u['payroll'] as String,
          name: u['name'] as String,
          role: u['role'] as String,
          group: u['group'] as String,
        ),
    ];
    sap = SapMemory(configuration.sapCodes, [
      for (final s in (shiftJson['specifications'] as List).cast<Json>()) SapSpecification.fromJson(s),
    ]);
    sampleLabel = RollLabel.fromJson(shiftJson['sample_label'] as Json);
    user.value = _users.first;
    workCenterId.value = configuration.workCenters.first.id;
    keyboardOnLeft.value = configuration.settings.keyboardOnLeft;
    (shiftJson['records'] as Json).forEach((center, formats) {
      (formats as Json).forEach((formatId, list) {
        final format = configuration.formats.firstWhere((f) => f.id == formatId);
        _records['$center:$formatId'] = [
          for (final r in (list as List).cast<Json>())
            CaptureRecord.fromJson(r)
              ..equipment = equipmentFor(format, center).first
              ..group = configuration.groups.first,
        ];
      });
    });
  }

  // ---- turno ----
  DateTime get now => _now;

  Shift get shift {
    final m = _now.hour * 60 + _now.minute;
    return configuration.shifts.firstWhere((s) {
      final a = parseTime(s.start)!, b = parseTime(s.end)!;
      return a < b ? m >= a && m < b : m >= a || m < b;
    }, orElse: () => configuration.shifts.first);
  }

  WorkCenter get workCenter => configuration.workCenters.firstWhere((c) => c.id == workCenterId.value);
  List<CaptureFormat> get formats => configuration.activeFormats(workCenterId.value);

  List<String> equipmentFor(CaptureFormat f, [String? centerId]) => f.equipment.isNotEmpty
      ? f.equipment
      : configuration.workCenters.firstWhere((c) => c.id == (centerId ?? workCenterId.value)).equipment;

  String codeOf(CaptureFormat f) => f.codes[workCenterId.value] ?? '';

  // ---- personas ----

  /// La persona con esa nómina, o null. Lo tecleado no se guarda.
  AppUser? validPayroll(String payroll) => _users.where((u) => u.payroll == payroll).firstOrNull;

  // ---- registros ----
  String _key(CaptureFormat f) => '${workCenterId.value}:${f.id}';

  List<CaptureRecord> recordsOf(CaptureFormat f) => _records[_key(f)] ??= [];
  bool isFinished(CaptureFormat f) => _closed.contains(_key(f));

  /// Toma los datos del formato vinculado, aunque sea de otro centro.
  bool fillLinked(CaptureFormat f, CaptureRecord record) {
    final other = configuration.formats.where((x) => x.id == f.link?.formatId && x.active).firstOrNull;
    if (other == null) return false;
    return fillFromLink(f, record, recordsOf(f), other, [
      for (final center in other.codes.keys) ...?_records['$center:${other.id}'],
    ]);
  }

  /// Registro nuevo que quedó a medias al salir de la captura.
  CaptureRecord? draftOf(CaptureFormat f) => _drafts[_key(f)];
  void keepDraft(CaptureFormat f, CaptureRecord? r) => r == null ? _drafts.remove(_key(f)) : _drafts[_key(f)] = r;

  RecordChecker checkerFor(CaptureFormat f) => RecordChecker(
        format: f,
        configuration: configuration,
        schedule: f.isInspection ? InspectionSchedule(f, shift) : null,
      );

  int alertsOf(CaptureFormat f) {
    final saved = recordsOf(f), checker = checkerFor(f);
    return saved.where((r) => checker.hasAlert(r, saved)).length;
  }

  /// Guarda un registro nuevo ([replaces] null) o corrige uno del turno.
  void save(CaptureFormat f, CaptureRecord record, {CaptureRecord? replaces, InspectionSchedule? schedule}) {
    final list = recordsOf(f);
    record.dirty = false;
    if (replaces != null) {
      list[list.indexOf(replaces)] = record;
    } else {
      record
        ..time = clockText(_now.hour * 60 + _now.minute)
        ..capturedBy = user.value?.name ?? '';
      list.add(record);
      sap.remember(f, record, '${shortDate(_now)} ${_now.year}');
      _now = _now.add(const Duration(minutes: 4));
      keepDraft(f, null);
    }
    if (schedule != null && schedule.slots.isNotEmpty) list.sort((a, b) => schedule.position(a.slot).compareTo(schedule.position(b.slot)));
    revision.value++;
  }

  /// Termina el turno del formato en esta tableta. Pendiente: enviarlo a la
  /// plataforma con estado «Cerrado».
  void finishShift(CaptureFormat f) {
    _closed.add(_key(f));
    keepDraft(f, null);
    revision.value++;
  }

  // ---- resumen del inicio ----
  int get savedCount => formats.fold(0, (n, f) => n + recordsOf(f).length);
  int get alertCount => formats.fold(0, (n, f) => n + alertsOf(f));

  /// La hora del último registro de la tableta, de cualquier centro.
  String get lastSaved {
    final start = parseTime(shift.start)!;
    // Desde el inicio del turno, para que 00:30 vaya después de 23:00.
    int elapsed(String t) => (parseTime(t)! - start) % 1440;
    final times = [for (final list in _records.values) for (final r in list) r.time]
      ..sort((a, b) => elapsed(a).compareTo(elapsed(b)));
    return times.isEmpty ? '—' : times.last;
  }
}

const _months = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', //
  'diciembre',
];
const _days = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];

String longDate(DateTime d) => '${_days[d.weekday - 1]} ${d.day} de ${_months[d.month - 1]} de ${d.year}';
String shortDate(DateTime d) => '${d.day} ${_months[d.month - 1].substring(0, 3)}';
String greeting(DateTime d) => d.hour < 12 ? 'Buenos días' : (d.hour < 19 ? 'Buenas tardes' : 'Buenas noches');
