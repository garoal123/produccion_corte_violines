import 'package:uuid/uuid.dart';

import 'package:production_capture/models/configuration.dart';

/// Id de un registro o un turno. Se crea en la tableta (UUID v4) para que un
/// reintento de envío no lo duplique.
String newId() => const Uuid().v4();

enum PointAnswer {
  conforming,
  nonconforming,
  notApplicable;

  String label(AnswerSet set) => switch (this) {
        conforming => set.good,
        nonconforming => set.bad,
        notApplicable => set.skip,
      };
}

/// Datos de la etiqueta de un rollo.
class RollLabel {
  RollLabel.fromJson(Json j) : _data = j.cast();
  final Map<String, String> _data;

  String operator [](String key) => _data[key] ?? '';
  Json toJson() => {..._data};
}

/// Un renglón de una sección de tabla: un operador o un evento.
class RecordRow {
  RecordRow({this.disposition = ''});

  RecordRow.fromJson(Json j) : disposition = j['disposition'] as String? ?? '' {
    values.addAll((j['values'] as Json).cast());
  }

  final Map<String, String> values = {};

  /// Como la del registro: vacía es la primera.
  String disposition;

  String value(String id) => values[id] ?? '';
  Json toJson() => {'values': {...values}, 'disposition': disposition};
  RecordRow copy() => RecordRow(disposition: disposition)..values.addAll(values);
}

/// Un registro del turno: un rollo, una actividad, un kit o una revisión.
/// Los valores se guardan como texto, tal como se teclearon.
class CaptureRecord {
  CaptureRecord({this.slot = '', String? id}) : id = id ?? newId();

  CaptureRecord.fromJson(Json j)
      : id = j['id'] as String,
        createdAt = _date(j['created_at']),
        updatedAt = _date(j['updated_at']),
        slot = j['slot'] as String,
        time = j['time'] as String,
        notes = j['notes'] as String {
    values.addAll((j['values'] as Json).cast());
    (j['keys'] as Json).forEach((k, v) => keys[k] = (v as Json).cast<String, String>());
    specification.addAll((j['specification'] as Json).cast());
    actual.addAll((j['actual'] as Json).cast());
    header.addAll((j['header'] as Json? ?? const {}).cast());
    (j['points'] as Json).forEach((k, v) => points[k] = PointAnswer.values.byName(v as String));
    (j['tables'] as Json? ?? const {}).forEach(
        (k, v) => tables[k] = [for (final x in v as List) RecordRow.fromJson(x as Json)]);
    equipment = j['equipment'] as String? ?? '';
    group = j['group'] as String? ?? '';
    capturedBy = j['captured_by'] as String? ?? '';
    capturedById = j['captured_by_id'] as String? ?? '';
    capturedByHash = j['captured_by_hash'] as String? ?? '';
    disposition = j['disposition'] as String? ?? '';
    if (j['label'] case final Json l) label = RollLabel.fromJson(l);
    // Solo en los borradores: de dónde salió lo que ya venía lleno.
    if (j['draft'] case final Json d) {
      labelFields.addAll((d['label_fields'] as List).cast());
      linkedFields.addAll((d['linked_fields'] as Json).cast());
      recalledFor = d['recalled_for'] as String;
      recalledOn = d['recalled_on'] as String;
      inheritedFrom = d['inherited_from'] as String?;
      dirty = true;
    }
  }

  static DateTime? _date(dynamic v) => v == null ? null : DateTime.parse(v as String).toLocal();

  /// Lo capturado, con llaves en inglés. [draft] agrega lo que solo sirve para
  /// seguir capturando.
  Json toJson({bool draft = false}) => {
        'id': id,
        'created_at': createdAt?.toUtc().toIso8601String(),
        'updated_at': updatedAt?.toUtc().toIso8601String(),
        'time': time,
        'slot': slot,
        'equipment': equipment,
        'group': group,
        'captured_by': capturedBy,
        'captured_by_id': capturedById,
        'captured_by_hash': capturedByHash,
        'disposition': disposition,
        'values': {...values},
        'keys': {for (final e in keys.entries) e.key: {...e.value}},
        'specification': {...specification},
        'actual': {...actual},
        'points': {for (final e in points.entries) e.key: e.value.name},
        'header': {...header},
        'tables': {for (final e in tables.entries) e.key: [for (final x in e.value) x.toJson()]},
        'label': label?.toJson(),
        'notes': notes,
        if (draft)
          'draft': {
            'label_fields': [...labelFields],
            'linked_fields': {...linkedFields},
            'recalled_for': recalledFor,
            'recalled_on': recalledOn,
            'inherited_from': inheritedFrom,
          },
      };

  final String id;

  /// Cuándo se guardó y cuándo se corrigió por última vez; null en captura.
  DateTime? createdAt;
  DateTime? updatedAt;

  /// Hora en que se guardó («HH:mm»); vacía mientras está en captura.
  String time = '';

  /// Franja de la revisión dentro del turno (solo inspecciones).
  String slot;
  String notes = '';
  String equipment = '';
  String group = '';

  /// Nombre de quien lo capturó. Nunca la nómina.
  String capturedBy = '';
  String capturedById = '';

  /// Huella de su nómina: así lo reconoce la plataforma.
  String capturedByHash = '';

  final Map<String, String> values = {};

  /// Cantidades por catálogo y clave: `{'waste': {'01': '3.1'}}`.
  final Map<String, Map<String, String>> keys = {};
  final Map<String, String> specification = {};
  final Map<String, String> actual = {};
  final Map<String, PointAnswer> points = {};

  /// Datos del encabezado que se corrigen por registro.
  final Map<String, String> header = {};

  /// Renglones por sección de tabla.
  final Map<String, List<RecordRow>> tables = {};

  /// Disposición elegida; vacía es la primera (producción en curso).
  String disposition = '';

  /// Etiqueta escaneada y campos que se llenaron con ella.
  RollLabel? label;
  final Set<String> labelFields = {};

  /// Campos que se llenaron desde otro formato, con el nombre de ese formato.
  final Map<String, String> linkedFields = {};

  /// Lo que se teclea para buscar un código SAP.
  String sapQuery = '';

  /// Código SAP cuyas especificaciones ya se aplicaron y fecha de la captura
  /// de la que salieron (vacía si no se llenó nada).
  String recalledFor = '';
  String recalledOn = '';

  /// Orden de la que se heredaron los datos.
  String? inheritedFrom;

  /// Tiene cambios sin guardar.
  bool dirty = false;

  String value(String id) => values[id] ?? '';

  bool get hasContent =>
      values.values.any((v) => v.trim().isNotEmpty) || keys.values.any((k) => k.isNotEmpty) ||
      tables.values.any((t) => t.isNotEmpty) ||
      notes.trim().isNotEmpty;

  CaptureRecord copy() {
    final r = CaptureRecord(slot: slot, id: id)
      ..createdAt = createdAt
      ..updatedAt = updatedAt
      ..time = time
      ..notes = notes
      ..equipment = equipment
      ..group = group
      ..capturedBy = capturedBy
      ..capturedById = capturedById
      ..capturedByHash = capturedByHash
      ..disposition = disposition
      ..label = label
      ..recalledFor = recalledFor
      ..recalledOn = recalledOn
      ..inheritedFrom = inheritedFrom
      ..dirty = dirty;
    r.values.addAll(values);
    keys.forEach((k, v) => r.keys[k] = {...v});
    r.specification.addAll(specification);
    r.actual.addAll(actual);
    r.points.addAll(points);
    r.header.addAll(header);
    tables.forEach((k, v) => r.tables[k] = [for (final x in v) x.copy()]);
    r.labelFields.addAll(labelFields);
    r.linkedFields.addAll(linkedFields);
    return r;
  }
}

/// Lo que toca llenar en un registro.
extension RecordSections on CaptureFormat {
  /// La máquina o área del registro.
  String equipmentOf(CaptureRecord r) =>
      byUnit && inspection!.unitsAreEquipment ? r.slot : r.equipment;

  List<FormatSection> sectionsOf(CaptureRecord r) => sectionsFor(
        equipmentOf(r),
        value: (id) => switch (r.points[id]) {
          null => r.values[id] ?? r.header[id] ?? r.actual[id] ?? '',
          final a => a.label(answers),
        },
      );
}
