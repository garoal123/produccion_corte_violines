import 'package:production_capture/logic/dates.dart';
import 'package:production_capture/logic/numbers.dart';
import 'package:production_capture/logic/order_memory.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';

const initialSlotId = 'initial';

/// Franja de revisión dentro del turno.
class ReviewSlot {
  const ReviewSlot(this.id, this.minutes, this.label, {this.equipment = ''});
  final String id;

  /// Minutos desde la medianoche del día en que empezó el turno; null si la
  /// franja es una unidad.
  final int? minutes;
  final String label;

  /// La línea o el módulo de la máquina; vacío si la franja no es una máquina.
  final String equipment;

  /// «Máquina 1» se repite en cada línea.
  static String machineId(String equipment, String machine) => '$equipment · $machine';
}

/// Reparte el turno en revisiones según la frecuencia configurada, o en una
/// captura por unidad. Vacía si las unidades no se conocen de antemano.
List<ReviewSlot> buildSlots(InspectionPlan plan, Shift shift) {
  if (plan.byUnit) {
    return [
      for (final u in plan.units) ReviewSlot(u, null, u),
      for (final MapEntry(key: line, value: machines) in plan.machines.entries)
        for (final m in machines) ReviewSlot(ReviewSlot.machineId(line, m), null, m, equipment: line),
    ];
  }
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

/// Una sección semanal que ya se capturó en otra tableta.
class WeeklyCapture {
  const WeeklyCapture({required this.section, required this.equipment, required this.date, required this.by});
  final String section;
  final String equipment;
  final DateTime date;
  final String by;
}

/// Lógica de las inspecciones: franjas, motivo, datos heredados y secciones
/// que se llenan una sola vez.
class InspectionSchedule {
  InspectionSchedule(this.format, Shift shift, {this.earlierThisWeek = const [], this.weekly = const []})
      : plan = format.inspection!,
        slots = buildSlots(format.inspection!, shift);

  final CaptureFormat format;
  final InspectionPlan plan;
  final List<ReviewSlot> slots;

  /// Registros de los turnos anteriores de la semana.
  final List<CaptureRecord> earlierThisWeek;

  /// Lo que otras tabletas ya capturaron esta semana.
  final List<WeeklyCapture> weekly;

  int position(String slotId) {
    final i = slots.indexWhere((s) => s.id == slotId);
    return i < 0 ? slots.length : i;
  }

  String label(String slotId) => slots.where((s) => s.id == slotId).firstOrNull?.label ?? 'extra';

  /// La siguiente franja libre después de la última revisión guardada. Por
  /// unidad, la primera que falte, de preferencia en la línea [equipment].
  /// Vacía si ya no quedan.
  String nextSlot(List<CaptureRecord> saved, {String equipment = ''}) {
    if (plan.unitField != null) return '${saved.length + 1}';
    final used = {for (final r in saved) r.slot};
    final free = [for (final s in slots) if (!used.contains(s.id)) s];
    if (free.isEmpty) return '';
    if (format.byUnit) return (free.where((s) => s.equipment == equipment).firstOrNull ?? free.first).id;
    final last = saved.isEmpty ? -1 : position(saved.last.slot);
    return (free.where((s) => position(s.id) > last).firstOrNull ?? free.first).id;
  }

  /// Las franjas sin capturar; de las máquinas, solo las de líneas empezadas.
  List<ReviewSlot> open(List<CaptureRecord> saved) => [
        for (final s in slots)
          if (!saved.any((r) => r.slot == s.id) &&
              (s.equipment.isEmpty || saved.any((r) => r.equipment == s.equipment)))
            s,
      ];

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
  /// no cambie, del turno o de lo último que se capturó con ella en la tableta;
  /// si cambia, limpia lo heredado.
  void inherit(CaptureRecord record, List<CaptureRecord> saved, OrderMemory orders) {
    final orderField = format.orderField;
    if (orderField == null) return;
    final order = _order(record);
    final prev = saved.where((r) => _order(r) == order && !isIdle(r)).lastOrNull;
    final known = prev == null ? orders.find(format, record) : OrderData.of(format, prev);
    if (known != null) {
      record.values.addAll(known.values);
      record.specification
        ..clear()
        ..addAll(known.specification);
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

  bool _sameEquipment(CaptureRecord a, String equipment) {
    final own = format.equipmentOf(a);
    return own.isEmpty || equipment.isEmpty || own == equipment;
  }

  /// El registro del turno donde se llenó una sección que se llena una vez.
  CaptureRecord? filledIn(FormatSection s, CaptureRecord record, List<CaptureRecord> saved) =>
      s.oncePer == null ? null : previous(record, saved).where((r) => switch (s.oncePer!) {
            OncePer.order => _order(r) == _order(record),
            OncePer.week => _sameEquipment(record, format.equipmentOf(r)),
            OncePer.shift => true,
          } && !(s.skipOnInitialReview && r.slot == initialSlotId)).firstOrNull;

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
    final first = filledIn(s, record, saved);
    if (once == OncePer.week && first == null) {
      final earlier =
          earlierThisWeek.where((r) => !isIdle(r) && _sameEquipment(record, format.equipmentOf(r))).firstOrNull;
      if (earlier == null) {
        final other = weekly
            .where((w) => w.section == s.id.split('~').first && _sameEquipment(record, w.equipment))
            .firstOrNull;
        if (other == null) return null;
        return SectionDone(
          notApplicable: false,
          title: 'Se llena una vez por semana',
          text: 'Ya se capturó el ${shortDate(other.date)} (${other.by}). Se vuelve a pedir la siguiente semana.',
        );
      }
      final day = earlier.createdAt == null ? '' : ' el ${shortDate(earlier.createdAt!)}';
      return SectionDone(
        notApplicable: false,
        title: 'Se llena una vez por semana',
        text: 'Ya se capturó$day (${earlier.time}). Se vuelve a pedir la siguiente semana.',
      );
    }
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
