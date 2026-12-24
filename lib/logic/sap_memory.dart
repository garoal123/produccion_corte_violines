import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';

/// Lo último que se capturó con un código SAP en un formato: medidas
/// específicas y campos que se recuerdan.
class SapSpecification {
  const SapSpecification({
    required this.formatId,
    required this.sapCode,
    required this.values,
    required this.capturedOn,
  });

  SapSpecification.fromJson(Json j)
      : this(
          formatId: j['format'] as String,
          sapCode: j['sap_code'] as String,
          values: (j['values'] as Json).cast(),
          capturedOn: j['captured_on'] as String,
        );

  final String formatId;
  final String sapCode;
  final Map<String, String> values;

  /// Fecha como se muestra: «18 dic 2026».
  final String capturedOn;
}

/// Códigos SAP: buscar, llenar los datos de un código y recordar lo último que
/// se capturó con él.
class SapMemory {
  SapMemory(this.codes, this._specifications);

  final List<SapCode> codes;
  final List<SapSpecification> _specifications;

  SapCode? find(String code) => codes.where((c) => c.code == code).firstOrNull;

  /// Los primeros códigos que coinciden por número o descripción.
  List<SapCode> search(String query, {int max = 6}) {
    final q = query.trim().toLowerCase();
    return codes.where((c) => '${c.code} ${c.description}'.toLowerCase().contains(q)).take(max).toList();
  }

  SapSpecification? specification(CaptureFormat f, String code) =>
      _specifications.where((s) => s.formatId == f.id && s.sapCode == code).firstOrNull;

  /// Agrega el código o actualiza su descripción y unidad.
  void learn(SapCode code) {
    final i = codes.indexWhere((c) => c.code == code.code);
    i < 0 ? codes.add(code) : codes[i] = code;
  }

  /// Elige un código: pone su descripción en el campo que la pide.
  void choose(CaptureFormat f, CaptureRecord r, String code) {
    r.values[f.sapField!.id] = code;
    r.sapQuery = '';
    for (final field in f.sections.expand((s) => s.fields)) {
      if (field.sapDescription) r.values[field.id] = find(code)?.description ?? '';
    }
    recall(f, r);
  }

  /// Un registro nuevo conserva el código del último; si el formato tiene
  /// orden, solo el de la misma orden.
  void keepLast(CaptureFormat f, CaptureRecord r, List<CaptureRecord> saved) {
    final sap = f.sapField?.id;
    if (sap == null || r.value(sap).isNotEmpty) return;
    final order = f.orderField;
    if (order != null && r.value(order).isEmpty) return;
    final last = saved
        .where((x) => x.value(sap).isNotEmpty && (order == null || x.value(order) == r.value(order)))
        .lastOrNull;
    if (last == null) return;
    r.values[sap] = last.value(sap);
    recall(f, r);
  }

  /// Llena lo recordado para el código del registro. Al cambiar de código se
  /// limpia lo que venía del anterior.
  void recall(CaptureFormat f, CaptureRecord r) {
    final code = r.value(f.sapField?.id ?? '');
    if (f.sapField == null || code == r.recalledFor) return;
    final known = specification(f, code)?.values ?? const <String, String>{};
    final changed = r.recalledFor.isNotEmpty;
    var filled = false;
    for (final s in f.sections) {
      for (final field in s.fields) {
        final v = known[field.id] ?? '';
        if (s.type == SectionType.measures && s.rememberSpecification && !field.fixedRange) {
          if (v.isNotEmpty) {
            r.specification[field.id] = v;
            filled = true;
          } else if (changed || known.isNotEmpty) {
            r.specification.remove(field.id);
          }
        } else if (field.remembered) {
          if (v.isNotEmpty && (changed || r.value(field.id).isEmpty)) {
            r.values[field.id] = v;
            filled = true;
          } else if (changed && v.isEmpty) {
            r.values[field.id] = '';
          }
        }
      }
    }
    r
      ..recalledFor = code
      ..recalledOn = filled ? specification(f, code)!.capturedOn : '';
  }

  /// Recuerda lo capturado en un registro nuevo para su código SAP.
  void remember(CaptureFormat f, CaptureRecord r, String date) {
    final code = r.value(f.sapField?.id ?? '');
    if (code.isEmpty) return;
    final values = <String, String>{};
    var description = '';
    for (final s in f.sections) {
      for (final field in s.fields) {
        final spec = r.specification[field.id] ?? '';
        if (s.rememberSpecification && !field.fixedRange && spec.isNotEmpty) values[field.id] = spec;
        if (field.remembered && r.value(field.id).isNotEmpty) values[field.id] = r.value(field.id);
        if (field.sapDescription) description = r.value(field.id);
      }
    }
    if (find(code) == null) learn(SapCode(code, description, ''));
    if (values.isEmpty) return;
    _specifications
      ..removeWhere((s) => s.formatId == f.id && s.sapCode == code)
      ..add(SapSpecification(formatId: f.id, sapCode: code, values: values, capturedOn: date));
  }
}
