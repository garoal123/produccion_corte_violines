import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';

/// La disposición de una máquina según las horas capturadas en otro formato.
class MachineDisposition {
  const MachineDisposition({required this.id, required this.hours, required this.stoppedHours});

  /// Id de la opción elegida.
  final String id;

  /// Horas capturadas de esa máquina y en cuántas estuvo parada.
  final int hours;
  final int stoppedHours;
  bool get produced => stoppedHours < hours;

  /// La máquina se teclea como número: «3» es la «Máquina 3» del módulo.
  static bool isMachine(String typed, String machine) {
    final t = typed.trim().toLowerCase(), name = machine.trim().toLowerCase();
    if (t.isEmpty) return false;
    if (t == name) return true;
    final number = int.tryParse(t), last = RegExp(r'(\d+)\D*$').firstMatch(name)?[1];
    return number != null && last != null && number == int.parse(last);
  }

  /// Las mismas reglas de la plataforma, con las horas de la tableta en el orden
  /// en que pasaron. null si no hay ninguna de esa máquina.
  static MachineDisposition? of(CaptureFormat f, String column, String machine, List<CaptureRecord> hours) {
    final section =
        f.sections.where((s) => s.type == SectionType.table && s.fields.any((x) => x.id == column)).firstOrNull;
    if (section == null) return null;
    var count = 0;
    final stops = <String>[];
    for (final h in hours) {
      if (f.isIdle(h.disposition)) {
        // Un paro del módulo cuenta para todas sus máquinas.
        count++;
        stops.add(h.disposition);
        continue;
      }
      final rows = [
        for (final r in h.tables[section.id] ?? const <RecordRow>[]) if (isMachine(r.value(column), machine)) r,
      ];
      if (rows.isEmpty) continue;
      count++;
      if (rows.every((r) => f.isIdle(r.disposition))) stops.add(rows.last.disposition);
    }
    if (count == 0) return null;
    String idOf(String label) => f.dispositions.firstWhere((d) => d.label == label).id;
    var chosen = f.dispositions.where((d) => d.captures).firstOrNull?.id ?? '';
    if (stops.length == count) {
      // La que más se repite; si empatan, la más reciente.
      int times(String x) => stops.where((s) => s == x).length;
      var best = stops.last;
      for (final s in stops.reversed) {
        if (times(s) > times(best)) best = s;
      }
      chosen = idOf(best);
    }
    return MachineDisposition(id: chosen, hours: count, stoppedHours: stops.length);
  }
}
