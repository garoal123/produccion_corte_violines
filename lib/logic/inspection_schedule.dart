import 'package:production_capture/logic/numbers.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';

const initialSlotId = 'initial';

/// Franja de revisión dentro del turno.
class ReviewSlot {
  const ReviewSlot(this.id, this.minutes, this.label);
  final String id;

  /// Minutos desde la medianoche del día en que empezó el turno; null si la
  /// franja es una unidad.
  final int? minutes;
  final String label;
}

/// Reparte el turno en revisiones según la frecuencia configurada, o en una
/// captura por unidad. Vacía si las unidades no se conocen de antemano.
List<ReviewSlot> buildSlots(InspectionPlan plan, Shift shift) {
  if (plan.byUnit) return [for (final u in plan.units) ReviewSlot(u, null, u)];
  final start = parseTime(shift.start)!;
  var end = parseTime(shift.end)!;
  if (end <= start) end += 1440;
  final step = plan.intervalMinutes;
  if (step <= 0) return const [];
  String hour(int m) => clockText(m).substring(0, 2);
  return [
    if (plan.initialReview) ReviewSlot(initialSlotId, start, 'Inicio'),
    if (plan.labelAsRange)
      for (var t = start; t < end; t += step)
        ReviewSlot('$t', t, step == 60 && t % 60 == 0 ? '${hour(t)} a ${hour(t + 60)}' : clockText(t))
    else
      for (var t = start + step; t <= end; t += step) ReviewSlot('$t', t, clockText(t)),
  ];
}

/// Por qué una sección no se pide en esta revisión.
class SectionDone {
  const SectionDone({required this.notApplicable, required this.title, required this.text});
  final bool notApplicable;
  final String title;
  final String text;
}

/// Lógica de las inspecciones: franjas, motivo, datos heredados y secciones
/// que se llenan una sola vez.
class InspectionSchedule {
  InspectionSchedule(this.format, Shift shift)
      : plan = format.inspection!,
        slots = buildSlots(format.inspection!, shift);

  final CaptureFormat format;
  final InspectionPlan plan;
  final List<ReviewSlot> slots;

  int position(String slotId) {
    final i = slots.indexWhere((s) => s.id == slotId);
    return i < 0 ? slots.length : i;
  }

  String label(String slotId) => slots.where((s) => s.id == slotId).firstOrNull?.label ?? 'extra';

  /// La siguiente franja libre después de la última revisión guardada. Por
  /// unidad, la primera que falte. Vacía si ya no quedan.
  String nextSlot(List<CaptureRecord> saved) {
    if (plan.unitField != null) return '${saved.length + 1}';
    final used = {for (final r in saved) r.slot};
    final free = [for (final s in slots) if (!used.contains(s.id)) s];
    if (free.isEmpty) return '';
    if (format.byUnit) return free.first.id;
    final last = saved.isEmpty ? -1 : position(saved.last.slot);
    return (free.where((s) => position(s.id) > last).firstOrNull ?? free.first).id;
  }

  /// Sin producción: la revisión se guarda sin captura.
  bool isIdle(CaptureRecord r) => format.dispositions.any((d) => d.label == r.disposition && !d.captures);

  /// Revisiones anteriores a [record] en el turno, sin contar los paros.
  List<CaptureRecord> previous(CaptureRecord record, List<CaptureRecord> saved) {
    final i = record.time.isEmpty ? -1 : saved.indexWhere((r) => r.slot == record.slot && r.time == record.time);
    return [for (final r in i < 0 ? saved : saved.sublist(0, i)) if (!isIdle(r)) r];
  }

  String _order(CaptureRecord r) => format.orderField == null ? '' : r.value(format.orderField!);

  String reason(CaptureRecord record, List<CaptureRecord> saved) {
    final before = previous(record, saved);
    if (before.isEmpty) return 'Inicio de turno';
    return before.any((r) => _order(r) == _order(record)) ? 'Revisión periódica' : 'Cambio de ${plan.orderNoun}';
  }

  /// Copia los datos de la orden y las medidas específicas mientras la orden
  /// no cambie; si cambia, limpia lo heredado.
  void inherit(CaptureRecord record, List<CaptureRecord> saved) {
    final orderField = format.orderField;
    if (orderField == null) return;
    final order = _order(record);
    final prev = saved.where((r) => _order(r) == order && !isIdle(r)).lastOrNull;
    if (prev != null) {
      final section = format.sections
          .firstWhere((s) => s.type == SectionType.fields && s.fields.any((f) => f.id == orderField));
      for (final f in section.fields) {
        if (f.id != orderField) record.values[f.id] = prev.value(f.id);
      }
      record.specification
        ..clear()
        ..addAll(prev.specification);
      record
        ..recalledFor = record.value(format.sapField?.id ?? '')
        ..recalledOn = ''
        ..inheritedFrom = order;
    } else if (record.inheritedFrom != null) {
      record.values
        ..clear()
        ..[orderField] = order;
      record.specification.clear();
      record.actual.clear();
      record.points.clear();
      record
        ..recalledFor = ''
        ..recalledOn = ''
        ..inheritedFrom = null;
    }
  }

  /// null si la sección se debe llenar en esta revisión.
  SectionDone? done(FormatSection s, CaptureRecord record, List<CaptureRecord> saved) {
    if (s.type != SectionType.closing && isIdle(record)) {
      return SectionDone(
        notApplicable: true,
        title: 'No se pide con esta disposición',
        text: 'Disposición: ${record.disposition}. La revisión se guarda sin captura y no cuenta en los indicadores.',
      );
    }
    if (s.skipOnInitialReview && record.slot == initialSlotId) {
      return SectionDone(
        notApplicable: true,
        title: 'No se pide en la revisión de inicio',
        text: 'Estos puntos se revisan cada ${plan.intervalMinutes} minutos a partir de la siguiente '
            'revisión.',
      );
    }
    final once = s.oncePer;
    if (once == null) return null;
    final first = previous(record, saved)
        .where((r) => once != OncePer.order || _order(r) == _order(record))
        .firstOrNull;
    if (first == null) return null;
    final (per, again) = switch (once) {
      OncePer.shift => ('turno', 'en el siguiente turno'),
      OncePer.week => ('semana', 'la siguiente semana'),
      OncePer.order => (
          plan.orderNoun,
          'si cambia ${plan.orderNounFeminine ? 'la' : 'el'} ${plan.orderNoun}',
        ),
    };
    final where = format.byUnit ? '${format.noun.singular.toLowerCase()} de' : 'revisión';
    return SectionDone(
      notApplicable: false,
      title: 'Se llena una vez por $per',
      text: 'Ya se capturó en la $where ${label(first.slot)} (${first.time}). Se vuelve a pedir $again.',
    );
  }
}
