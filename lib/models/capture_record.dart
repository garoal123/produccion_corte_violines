import 'package:production_capture/models/configuration.dart';

enum PointAnswer {
  conforming,
  nonconforming,
  notApplicable;

  String label(AnswerSet set) => switch (this) {
        conforming => set.good,
        nonconforming => set.bad,
        notApplicable => 'N/A',
      };
}

/// Datos de la etiqueta de un rollo.
class RollLabel {
  RollLabel.fromJson(Json j) : _data = j.cast();
  final Map<String, String> _data;

  String operator [](String key) => _data[key] ?? '';
}

/// Un registro del turno: un rollo, una actividad, un kit o una revisión.
/// Los valores se guardan como texto, tal como se teclearon.
class CaptureRecord {
  CaptureRecord({this.slot = ''});

  CaptureRecord.fromJson(Json j)
      : slot = j['slot'] as String,
        time = j['time'] as String,
        notes = j['notes'] as String {
    values.addAll((j['values'] as Json).cast());
    (j['keys'] as Json).forEach((k, v) => keys[k] = (v as Json).cast<String, String>());
    specification.addAll((j['specification'] as Json).cast());
    actual.addAll((j['actual'] as Json).cast());
    header.addAll((j['header'] as Json? ?? const {}).cast());
    (j['points'] as Json).forEach((k, v) => points[k] = PointAnswer.values.byName(v as String));
  }

  /// Hora en que se guardó («HH:mm»); vacía mientras está en captura.
  String time = '';

  /// Franja de la revisión dentro del turno (solo inspecciones).
  String slot;
  String notes = '';
  String equipment = '';
  String group = '';

  /// Nombre de quien lo capturó. Nunca la nómina.
  String capturedBy = '';

  final Map<String, String> values = {};

  /// Cantidades por catálogo y clave: `{'waste': {'01': '3.1'}}`.
  final Map<String, Map<String, String>> keys = {};
  final Map<String, String> specification = {};
  final Map<String, String> actual = {};
  final Map<String, PointAnswer> points = {};

  /// Datos del encabezado que se corrigen por registro.
  final Map<String, String> header = {};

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
      notes.trim().isNotEmpty;

  CaptureRecord copy() {
    final r = CaptureRecord(slot: slot)
      ..time = time
      ..notes = notes
      ..equipment = equipment
      ..group = group
      ..capturedBy = capturedBy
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
    r.labelFields.addAll(labelFields);
    r.linkedFields.addAll(linkedFields);
    return r;
  }
}
