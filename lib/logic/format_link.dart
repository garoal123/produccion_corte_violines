import 'package:production_capture/models/capture_record.dart';

/// Un registro de un formato que falta capturar en su vinculado: un kit que
/// Corte ya entregó y nadie ha verificado.
class LinkedPending {
  const LinkedPending({required this.id, required this.from, required this.name, required this.at, required this.values});

  /// El id del registro del que sale.
  final String id;

  /// Nombre corto del formato del que viene.
  final String from;

  /// «Kit 41 · K-3301».
  final String name;
  final DateTime at;

  /// Lo que se copia, por referencia en el formato propio.
  final Map<String, String> values;

  String get folio => name.split(' · ').skip(1).join(' · ');

  /// Pone los datos en un registro nuevo; todos se pueden editar.
  void fill(CaptureRecord r) {
    values.forEach((ref, v) {
      if (v.isEmpty) return;
      if (ref.startsWith(headerRef)) {
        r.header[ref.substring(headerRef.length)] = v;
      } else {
        r.values[ref] = v;
        r.linkedFields[ref] = from;
      }
    });
    r.linkedFolio = folio;
  }
}

/// Lo que identifica a un registro, sin distinguir mayúsculas. null si le falta
/// un dato: así no se puede saber con cuál se vincula.
String? linkKey(Iterable<String> values) {
  final list = [for (final v in values) v.trim().toLowerCase()];
  return list.isEmpty || list.any((v) => v.isEmpty) ? null : list.join('\n');
}
