import 'package:production_capture/models/configuration.dart';

final _mixed = RegExp(r'^(\d+)\s+(\d+)/(\d+)$');
final _fraction = RegExp(r'^(\d+)/(\d+)$');
final _date = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$');
final _time = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$');

/// Convierte lo tecleado a número: «182.5», «42 1/2», «3/4» o «09:30» (en
/// minutos). null si está vacío o incompleto.
double? parseValue(String? text) {
  final v = (text ?? '').trim();
  if (v.isEmpty) return null;
  var m = _mixed.firstMatch(v);
  if (m != null) {
    final d = int.parse(m[3]!);
    return d == 0 ? null : int.parse(m[1]!) + int.parse(m[2]!) / d;
  }
  m = _fraction.firstMatch(v);
  if (m != null) {
    final d = int.parse(m[2]!);
    return d == 0 ? null : int.parse(m[1]!) / d;
  }
  if (v.contains(':')) return parseTime(v)?.toDouble();
  return double.tryParse(v.replaceAll(',', ''));
}

/// Minutos desde medianoche, o null si no es una hora «HH:mm» válida.
int? parseTime(String text) {
  final m = _time.firstMatch(text.trim());
  return m == null ? null : int.parse(m[1]!) * 60 + int.parse(m[2]!);
}

/// ¿Es una fecha «dd/mm/aaaa» que existe?
bool isDate(String text) {
  final m = _date.firstMatch(text.trim());
  if (m == null) return false;
  final d = DateTime(int.parse(m[3]!), int.parse(m[2]!), int.parse(m[1]!));
  return d.day == int.parse(m[1]!) && d.month == int.parse(m[2]!);
}

/// ¿Lo tecleado se puede leer según el tipo del campo?
bool isWellFormed(FieldType type, String text) => switch (type) {
      FieldType.time => parseTime(text) != null,
      FieldType.date => isDate(text),
      FieldType.integer => int.tryParse(text.trim()) != null,
      FieldType.decimal || FieldType.fraction => parseValue(text) != null,
      _ => true,
    };

/// «1,240.5»; «—» sin valor.
String formatNumber(double? n, [int decimals = 0]) {
  if (n == null || !n.isFinite) return '—';
  final parts = n.toStringAsFixed(decimals).split('.');
  parts[0] = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  return parts.join('.');
}

/// Sin ceros de más: 0.75, 1.5, 2.
String trimNumber(double n) => ((n * 1000).round() / 1000).toString().replaceFirst(RegExp(r'\.0$'), '');

String clockText(int minutes) {
  final m = minutes % 1440;
  return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
}
