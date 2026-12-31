import 'package:production_capture/logic/auto_values.dart';
import 'package:production_capture/logic/dates.dart';
import 'package:production_capture/logic/inspection_schedule.dart';
import 'package:production_capture/logic/record_checker.dart';
import 'package:production_capture/logic/table_rows.dart';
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
    final tables = <String, List<Json>>{};
    final values = <String, String>{}, order = <String, String>{}, keys = <String, List<Json>>{};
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
          final rows = _rows(s, r);
          if (rows.isNotEmpty) tables[s.id] = rows;
          continue;
        }
        for (final f in s.fields) {
          switch (s.type) {
            case SectionType.points:
              put(values, f.id, from.points[f.id]?.label(format.answers));
            case SectionType.measures:
              put(values, f.id, from.actual[f.id]);
              if (!f.fixedRange && f.target.isEmpty && from.actual[f.id] != notApplicableText) put(order, f.id, from.specification[f.id]);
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
      if (r.dispositionSource.isNotEmpty) 'disposition_source': r.dispositionSource,
      'observations': r.notes.trim(),
      'alerts': [for (final x in alerts) ...x.alerts],
      'alert_fields': {for (final x in alerts) ...x.alertFields}.toList(),
      'label': r.label == null ? null : {for (final k in _labelKeys) k: r.label![k]},
    };
  }

  Disposition? _disposition(String label) =>
      format.dispositions.where((d) => d.label == label).firstOrNull ?? format.dispositions.firstOrNull;

  /// Los renglones con algo, en el orden de la pantalla.
  List<Json> _rows(FormatSection s, CaptureRecord r) => [
        for (final row in r.tables[s.id] ?? const <RecordRow>[])
          if (!row.isEmpty)
            {
              'disposition': s.rowDisposition ? _disposition(row.disposition)?.id : null,
              'values': {
                for (final f in TableRows.asked(format, s, row))
                  if (row.value(f.id).trim().isNotEmpty) f.id: row.value(f.id).trim(),
              },
              'alert_fields': TableRows.alertsOf(format, s, row, r),
            },
      ];

  /// De qué registro sale una sección. Lo que se llena una vez por turno o por
  /// orden se manda en cada registro, copiado de donde se llenó; lo semanal,
  /// solo en el que lo capturó. null si no se pide.
  CaptureRecord? _sourceOf(FormatSection s, CaptureRecord r, List<CaptureRecord> saved) {
    final done = _schedule?.done(s, r, saved);
    if (done == null) return r;
    if (done.notApplicable || s.oncePer == OncePer.week) return null;
    return _schedule!.filledIn(s, r, saved);
  }

  /// Cómo se llama el registro en la plataforma (sección 5 de la guía): «Kit 41 ·
  /// K-3301», «Carro 12», «Máquina 1», «Inicio», «Revisión 06 a 07» o, por hora,
  /// «07:00». Vacío si el formato es libre.
  String identifier(CaptureRecord r) {
    if (format.numberField != null) return format.numberedName(r) ?? '';
    final plan = format.inspection;
    if (plan == null) return '';
    if (plan.byUnit) return plan.numbered ? '${plan.unitPrefix}${r.slot}' : r.slot;
    return _review(r.slot);
  }

  String _review(String slotId) {
    final label = _schedule!.label(slotId);
    return slotId == initialSlotId || format.inspection!.labelAsEnd ? label : '${format.noun.singular} $label';
  }

  /// Un registro que capturó otra tableta, tal como viene en `runs` o en
  /// `linked_captures`.
  CaptureRecord decode(Json j) {
    final values = (j['values'] as Json? ?? const {}).cast<String, String>();
    final at = DateTime.parse(j['captured_at'] as String).toLocal();
    final corrected = j['corrected_at'] as String?;
    final identifier = j['identifier'] as String? ?? '', user = j['user'] as Json?;
    final r = CaptureRecord(id: j['client_id'] as String?, slot: _slotOf(identifier, j['equipment'] as String? ?? '', values))
      ..createdAt = at
      ..updatedAt = corrected == null ? at : DateTime.parse(corrected).toLocal()
      ..time = clockOf(at)
      ..equipment = j['equipment'] as String? ?? ''
      ..notes = j['observations'] as String? ?? ''
      ..capturedBy = user?['full_name'] as String? ?? ''
      ..capturedById = '${user?['id'] ?? ''}'
      ..disposition = _labelOf(j['disposition'])
      ..dispositionSource = j['disposition_source'] as String? ?? ''
      ..linkedFolio = identifier.split(' · ').skip(1).join(' · ')
      ..label = j['label'] == null
          ? null
          : RollLabel.fromJson({for (final e in (j['label'] as Json).entries) e.key: '${e.value ?? ''}'});
    r.specification.addAll((j['order_values'] as Json? ?? const {}).cast());
    for (final h in format.header) {
      final v = values[h.id];
      if (h.editable && v != null) r.header[h.id] = v;
      if (h.source == HeaderSource.group) r.group = v ?? '';
    }
    for (final MapEntry(key: id, value: rows) in (j['tables'] as Json? ?? const {}).entries) {
      r.tables[id] = [
        for (final row in (rows as List).cast<Json>())
          RecordRow(disposition: _labelOf(row['disposition']), values: (row['values'] as Json).cast()),
      ];
    }
    final amounts = j['keys'] as Json? ?? const {}, answers = format.answers;
    for (final s in format.sections.where((s) => s.type != SectionType.table)) {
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

  String _labelOf(Object? id) => format.dispositions.where((d) => d.id == id).firstOrNull?.label ?? '';

  String _slotOf(String identifier, String equipment, Map<String, String> values) {
    final plan = format.inspection;
    if (plan == null) return '';
    if (plan.unitField case final field?) return values[field] ?? '';
    if (plan.unitsAreEquipment) return equipment;
    if (plan.byUnit) {
      return plan.numbered && identifier.startsWith(plan.unitPrefix)
          ? identifier.substring(plan.unitPrefix.length)
          : identifier;
    }
    return _schedule!.slots.where((s) => _review(s.id) == identifier).firstOrNull?.id ?? '';
  }
}
