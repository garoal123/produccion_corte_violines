import 'package:production_capture/logic/numbers.dart';
import 'package:production_capture/models/configuration.dart';

const _months = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', //
  'diciembre',
];
const _days = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];

String longDate(DateTime d) => '${_days[d.weekday - 1]} ${d.day} de ${_months[d.month - 1]} de ${d.year}';
/// «lunes 28 dic 2026».
String weekdayDate(DateTime d) => '${_days[d.weekday - 1].toLowerCase()} ${shortDate(d)} ${d.year}';
String shortDate(DateTime d) => '${d.day} ${_months[d.month - 1].substring(0, 3)}';
String greeting(DateTime d) => d.hour < 12 ? 'Buenos días' : (d.hour < 19 ? 'Buenas tardes' : 'Buenas noches');
String clockOf(DateTime d) => clockText(d.hour * 60 + d.minute);

/// «11:20» si fue hoy; si no, «17 dic, 11:20».
String momentText(DateTime d, DateTime now) =>
    dayKey(d) == dayKey(now) ? clockOf(d) : '${shortDate(d)}, ${clockOf(d)}';

String _two(int n) => n.toString().padLeft(2, '0');

/// «18/12/2026».
String slashDate(DateTime d) => '${_two(d.day)}/${_two(d.month)}/${d.year}';

/// Con la zona de la tableta: «2026-12-18T07:42:10-06:00».
String isoWithZone(DateTime at) {
  final d = at.toLocal(), z = d.timeZoneOffset;
  final zone = '${z.isNegative ? '-' : '+'}${_two(z.inMinutes.abs() ~/ 60)}:${_two(z.inMinutes.abs() % 60)}';
  return '${dayKey(d)}T${_two(d.hour)}:${_two(d.minute)}:${_two(d.second)}$zone';
}

/// «2026-12-18».
String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime mondayOf(DateTime d) => DateTime(d.year, d.month, d.day - (d.weekday - 1));

/// El turno que corre a la hora [now] y el día en que empezó: a las 00:30, el
/// turno 3 es el que empezó ayer.
({Shift shift, DateTime date}) shiftAt(List<Shift> shifts, DateTime now) {
  final m = now.hour * 60 + now.minute;
  for (final s in shifts) {
    final a = parseTime(s.start)!, b = parseTime(s.end)!;
    if (a < b ? m >= a && m < b : m >= a || m < b) {
      return (shift: s, date: DateTime(now.year, now.month, now.day - (a >= b && m < b ? 1 : 0)));
    }
  }
  return (shift: shifts.first, date: DateTime(now.year, now.month, now.day));
}
