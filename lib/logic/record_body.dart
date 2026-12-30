import 'package:production_capture/logic/auto_values.dart';
import 'package:production_capture/logic/dates.dart';
import 'package:production_capture/logic/inspection_schedule.dart';
import 'package:production_capture/logic/numbers.dart';
import 'package:production_capture/logic/record_checker.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/models/shift_run.dart';

const _labelKeys = ['code', 'description', 'unit', 'order', 'machine', 'gross_weight', 'tare'];

/// Un registro como lo pide la plataforma (sección 5 de la guía), y de regreso.
class RecordBody {
  const RecordBody(this.checker, this.auto, this.run);

  final RecordChecker checker;
  final AutoValues auto;
  final ShiftRun run;
  CaptureFormat get format => checker.format;
  InspectionSchedule? get _schedule => checker.schedule;

  /// El registro completo. Es igual al enviarlo por primera vez y al corregirlo.
  Json encode(CaptureRecord r, List<CaptureRecord> saved, {required String userHash}) {
    final idle = checker.isIdle(r);
    final values = <String, String>{}, order = <String, String>{}, keys = <String, List<Json>>{};
    final tables = <String, List<Json>>{};
    void put(Map<String, String> to, String id, String? v) {
      if (v != null && v.trim().isNotEmpty) to[id] = v.trim();
    }

    if (!idle) {
      for (final h in format.header) {
        put(values, h.id, h.editable ? r.header[h.id] : h.source == HeaderSource.fixed ? h.value : auto.of(h.source, r));
      }
      for (final s in format.sectionsOf(r)) {
        final from = _sourceOf(s, r, saved);
        if (from == null) continue;
        if (s.type == SectionType.table) {
          tables[s.id] = [for (final row in from.tables[s.id] ?? const <RecordRow>[]) _row(s, row, put)];
          continue;
        }
        for (final f in s.fields) {
          switch (s.type) {
            case SectionType.points:
              put(values, f.id, from.points[f.id]?.label(format.answers));
            case SectionType.measures:
              put(values, f.id, from.actual[f.id]);
              if (!f.fixedRange && f.target.isEmpty) put(order, f.id, from.specification[f.id]);
            default:
              put(values, f.id, auto.field(f, from));
          }
        }
        for (final id in s.catalogs) {
          final amounts = from.keys[id] ?? const <String, String>{};
          if (amounts.isEmpty) continue;
          keys[Catalog.fieldId(id)] = [
            for (final code in amounts.keys.toList()..sort()) {'key': code, 'quantity': amounts[code]},
          ];
        }
      }
    }
    final alerts = [for (final x in checker.evaluate(r, saved)) if (x.alert) x];
    return {
      'client_id': r.id,
      'format': format.remoteId ?? format.id,
      'format_version': format.version,
      'center': run.workCenterId,
      'run': {'client_id': run.id, 'opened_at': isoWithZone(run.startedAt)},
      'user_hash': userHash,
      'captured_at': isoWithZone(r.createdAt!),
      'equipment': format.equipmentOf(r),
      'identifier': identifier(r),
      'values': values,
      'order_values': order,
      'keys': keys,
      if (format.sections.any((s) => s.type == SectionType.table)) 'tables': tables,
      'disposition': _disposition(r.disposition)?.id,
      'observations': r.notes.trim(),
      'alerts': [for (final x in alerts) ...x.alerts],
      'alert_fields': {for (final x in alerts) ...x.alertFields}.toList(),
      'label': r.label == null ? null : {for (final k in _labelKeys) k: r.label![k]},
    };
  }

  Json _row(FormatSection s, RecordRow row, void Function(Map<String, String>, String, String?) put) {
    final values = <String, String>{};
    for (final f in checker.columnsOf(s, row)) {
      put(values, f.id, row.value(f.id));
    }
    return {'values': values, if (s.rowDisposition) 'disposition': _disposition(row.disposition)?.id};
  }

  Disposition? _disposition(String label) =>
      format.dispositions.where((d) => d.label == label).firstOrNull ?? format.dispositions.firstOrNull;
  String _dispositionLabel(dynamic id) => format.dispositions.where((d) => d.id == id).firstOrNull?.label ?? '';

  /// De qué registro sale una sección. Lo que se llena una vez por turno o por
  /// orden se manda en cada registro, copiado de donde se llenó; lo semanal,
  /// solo en el que lo capturó. null si no se pide.
  CaptureRecord? _sourceOf(FormatSection s, CaptureRecord r, List<CaptureRecord> saved) {
    final done = _schedule?.done(s, r, saved);
    if (done == null) return r;
    if (done.notApplicable || s.oncePer == OncePer.week) return null;
    return _schedule!.filledIn(s, r, saved);
  }

  /// Qué distingue al registro: «Kit 41», «Carro 12», «Cortadora 1» o
  /// «Revisión 1 · 06:00 a 07:00». Vacío si el formato es libre.
  String identifier(CaptureRecord r) {
    final plan = format.inspection, noun = format.noun.singular;
    if (plan == null) return '';
    if (plan.unitField case final field?) return '$noun ${r.value(field)}'.trim();
    if (plan.machines.isNotEmpty) return _schedule!.label(r.slot);
    if (plan.byUnit) return plan.numbered ? '${plan.unitPrefix}${r.slot}' : r.slot;
    return _review(r.slot);
  }

  String _review(String slotId) {
    final plan = format.inspection!, noun = format.noun.singular;
    if (slotId == initialSlotId) return '$noun de inicio';
    final timed = [for (final s in _schedule!.slots) if (s.id != initialSlotId) s];
    final i = timed.indexWhere((s) => s.id == slotId);
    if (i < 0) return '$noun extra';
    // La franja se nombra por su inicio o por la hora en que se cumple.
    final from = timed[i].minutes! - (plan.labelAsRange ? 0 : plan.intervalMinutes);
    return '$noun ${i + 1} · ${clockText(from)} a ${clockText(from + plan.intervalMinutes)}';
  }

  /// Un registro que capturó otra tableta, tal como viene en `runs` o en
  /// `linked_captures`.
  CaptureRecord decode(Json j) {
    final values = (j['values'] as Json? ?? const {}).cast<String, String>();
    final at = DateTime.parse(j['captured_at'] as String).toLocal();
    final corrected = j['corrected_at'] as String?;
    final identifier = j['identifier'] as String? ?? '', user = j['user'] as Json?;
    final r = CaptureRecord(id: j['client_id'] as String?, slot: _slotOf(identifier, j['equipment'] as String? ?? ''))
      ..createdAt = at
      ..updatedAt = corrected == null ? at : DateTime.parse(corrected).toLocal()
      ..time = clockOf(at)
      ..equipment = j['equipment'] as String? ?? ''
      ..notes = j['observations'] as String? ?? ''
      ..capturedBy = user?['full_name'] as String? ?? ''
      ..capturedById = '${user?['id'] ?? ''}'
      ..disposition = _dispositionLabel(j['disposition'])
      ..label = j['label'] == null
          ? null
          : RollLabel.fromJson({for (final e in (j['label'] as Json).entries) e.key: '${e.value ?? ''}'});
    r.specification.addAll((j['order_values'] as Json? ?? const {}).cast());
    for (final h in format.header) {
      if (h.editable) r.header[h.id] = values[h.id] ?? '';
      if (h.source == HeaderSource.group) r.group = values[h.id] ?? '';
    }
    final amounts = j['keys'] as Json? ?? const {}, answers = format.answers;
    final tables = j['tables'] as Json? ?? const {};
    for (final s in format.sections) {
      if (s.type == SectionType.table) {
        r.tables[s.id] = [
          for (final x in (tables[s.id] as List? ?? const []).cast<Json>())
            RecordRow(disposition: _dispositionLabel(x['disposition']))..values.addAll((x['values'] as Json).cast()),
        ];
        continue;
      }
      for (final f in s.fields) {
        final v = values[f.id];
        if (v == null) continue;
        switch (s.type) {
          case SectionType.points:
            r.points[f.id] = v == answers.good
                ? PointAnswer.conforming
                : v == answers.bad ? PointAnswer.nonconforming : PointAnswer.notApplicable;
          case SectionType.measures:
            r.actual[f.id] = v;
          default:
            r.values[f.id] = v;
        }
      }
      for (final id in s.catalogs) {
        final list = (amounts[Catalog.fieldId(id)] as List? ?? const []).cast<Json>();
        if (list.isNotEmpty) r.keys[id] = {for (final k in list) k['key'] as String: '${k['quantity']}'};
      }
    }
    return r;
  }

  String _slotOf(String identifier, String equipment) {
    final plan = format.inspection;
    if (plan == null) return '';
    if (plan.unitField != null) return identifier.split(' ').last;
    if (plan.unitsAreEquipment) return equipment;
    if (plan.machines.isNotEmpty) return ReviewSlot.machineId(equipment, identifier);
    if (plan.byUnit) {
      return plan.numbered && identifier.startsWith(plan.unitPrefix)
          ? identifier.substring(plan.unitPrefix.length)
          : identifier;
    }
    return _schedule!.slots.where((s) => _review(s.id) == identifier).firstOrNull?.id ?? '';
  }
}
