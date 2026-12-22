import 'package:production_capture/models/configuration.dart';

enum PointAnswer {
  conforming('Conforme'),
  nonconforming('No conforme'),
  notApplicable('N/A');

  const PointAnswer(this.label);
  final String label;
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

  /// Orden de la que se heredaron los datos.
  String? inheritedFrom;

  /// Tiene cambios sin guardar.
  bool dirty = false;

  String value(String id) => values[id] ?? '';

  bool get hasContent =>
      values.values.any((v) => v.trim().isNotEmpty) || keys.values.any((k) => k.isNotEmpty) || notes.trim().isNotEmpty;

  CaptureRecord copy() {
    final r = CaptureRecord(slot: slot)
      ..time = time
      ..notes = notes
      ..equipment = equipment
      ..group = group
      ..capturedBy = capturedBy
      ..inheritedFrom = inheritedFrom
      ..dirty = dirty;
    r.values.addAll(values);
    keys.forEach((k, v) => r.keys[k] = {...v});
    r.specification.addAll(specification);
    r.actual.addAll(actual);
    r.points.addAll(points);
    return r;
  }
}
