import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';

const _header = 'header:';

String _read(CaptureFormat f, CaptureRecord r, String ref) {
  if (!ref.startsWith(_header)) return r.value(ref);
  final id = ref.substring(_header.length);
  return r.header[id] ?? f.header.firstWhere((h) => h.id == id).value;
}

/// Llena [record] con el primer registro de [other] que todavía no está en
/// [saved]. Regresa false si no queda ninguno.
bool fillFromLink(
  CaptureFormat format,
  CaptureRecord record,
  List<CaptureRecord> saved,
  CaptureFormat other,
  List<CaptureRecord> otherRecords,
) {
  final pairs = format.link!.pairs;
  bool same(CaptureRecord mine, CaptureRecord theirs) =>
      pairs.every((p) => _read(format, mine, p.value) == _read(other, theirs, p.other));
  final source = otherRecords.where((o) => !saved.any((r) => same(r, o))).firstOrNull;
  if (source == null) return false;
  for (final p in pairs) {
    final v = _read(other, source, p.other);
    if (p.value.startsWith(_header)) {
      record.header[p.value.substring(_header.length)] = v;
    } else {
      record.values[p.value] = v;
      if (v.isNotEmpty) record.linkedFields[p.value] = other.shortName;
    }
  }
  return true;
}
