import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';

const _header = 'header:';

String _read(CaptureFormat f, CaptureRecord r, String ref) {
  if (!ref.startsWith(_header)) return r.value(ref);
  final id = ref.substring(_header.length);
  return r.header[id] ?? f.header.firstWhere((h) => h.id == id).value;
}

/// Se teclea a mano en dos formatos: «QA-1» y «Qa-1» son la misma orden.
String _key(CaptureFormat f, CaptureRecord r, String ref) => _read(f, r, ref).trim().toLowerCase();

/// Si [a] y [b], del mismo formato, son el mismo kit. Sin orden o sin número no se sabe.
bool isSameUnit(CaptureFormat format, CaptureRecord a, CaptureRecord b) =>
    format.link!.pairs.where((p) => p.identifies).every((p) {
      final key = _key(format, a, p.value);
      return key.isNotEmpty && key == _key(format, b, p.value);
    });

/// Si [mine] es el mismo kit que [theirs], del formato vinculado.
bool isLinked(CaptureFormat format, CaptureRecord mine, CaptureFormat other, CaptureRecord theirs) => format.link!.pairs
    .where((p) => p.identifies)
    .every((p) => _key(format, mine, p.value) == _key(other, theirs, p.other));

/// Lo que identifica a un registro de [other]: su orden y su número de kit.
String linkKey(CaptureFormat format, CaptureFormat other, CaptureRecord theirs) =>
    [for (final p in format.link!.pairs) if (p.identifies) _key(other, theirs, p.other)].join('\n');

/// Los registros de [other] que todavía no están en [saved].
List<CaptureRecord> pendingLinks(
  CaptureFormat format,
  List<CaptureRecord> saved,
  CaptureFormat other,
  List<CaptureRecord> otherRecords,
) =>
    [for (final o in otherRecords) if (!saved.any((r) => isLinked(format, r, other, o))) o];

/// Llena [record] con lo que ya se capturó en [source].
void fillFromLink(CaptureFormat format, CaptureRecord record, CaptureFormat other, CaptureRecord source) {
  for (final p in format.link!.pairs) {
    final v = _read(other, source, p.other);
    if (p.value.startsWith(_header)) {
      record.header[p.value.substring(_header.length)] = v;
    } else {
      record.values[p.value] = v;
      if (v.isNotEmpty) record.linkedFields[p.value] = other.shortName;
    }
  }
}
