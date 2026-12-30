import 'package:production_capture/logic/dates.dart';
import 'package:production_capture/models/capture_record.dart';

/// Persona autorizada para capturar en la tableta.
class AppUser {
  const AppUser({
    required this.id,
    required this.payrollHash,
    required this.name,
    required this.role,
    required this.group,
  });

  final String id;

  /// Huella de la nómina, con su sal (`logic/payroll_hash.dart`). La nómina no
  /// se guarda.
  final String payrollHash;
  final String name;
  final String role;

  /// Grupo en el que trabaja; se propone en cada registro.
  final String group;

  /// Con lo que la plataforma sabe quién capturó.
  String get userHash => payrollHash.split(r'$').last;

  String get firstName => name.split(' ').first;
  String get initials => name.split(' ').take(2).map((p) => p[0]).join().toUpperCase();
}

/// Un registro a medias y la sección en la que iba.
class CaptureDraft {
  const CaptureDraft(this.record, this.sectionId);
  final CaptureRecord record;
  final String sectionId;
}

/// El turno de un formato en un centro: empieza al abrir la captura y acaba
/// con «Terminar turno». Usa de principio a fin la misma configuración.
class ShiftRun {
  ShiftRun({
    required this.id,
    required this.workCenterId,
    required this.formatId,
    required this.shiftId,
    required this.date,
    required this.configurationVersion,
    required this.startedAt,
    this.finishedAt,
    this.finishedBy,
    this.closedAt,
    this.folio,
    this.adopted = false,
    this.openedFor = '',
  });

  final String id;
  final String workCenterId;
  final String formatId;
  final String shiftId;

  /// Día en que empezó el turno.
  final DateTime date;
  final String configurationVersion;
  final DateTime startedAt;
  DateTime? finishedAt;
  String? finishedBy;

  /// Cuándo confirmó la plataforma que está cerrado.
  DateTime? closedAt;

  /// Folio en la plataforma; llega con el primer registro enviado.
  String? folio;

  /// Lo abrió otra tableta y en esta todavía no se captura nada.
  bool adopted;

  /// El equipo con el que se abrió, en los formatos con un turno por equipo.
  final String openedFor;

  /// De qué equipo es, en los formatos con un turno por equipo.
  String get equipment =>
      openedFor.isNotEmpty ? openedFor : records.firstOrNull?.equipment ?? (draft ?? correction)?.record.equipment ?? '';

  final List<CaptureRecord> records = [];

  /// El registro nuevo a medias.
  CaptureDraft? draft;

  /// La corrección a medias de un registro guardado, con su mismo id.
  CaptureDraft? correction;

  bool get isFinished => finishedAt != null;
  bool get isEmpty => records.isEmpty && draft == null && correction == null;
  String get dateKey => dayKey(date);
}
