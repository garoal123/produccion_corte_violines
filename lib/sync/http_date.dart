const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
final _format = RegExp(r'^\w{3}, (\d{2}) (\w{3}) (\d{4}) (\d{2}):(\d{2}):(\d{2}) GMT$');

/// Encabezado `Date`: «Fri, 18 Dec 2026 11:55:00 GMT». Dart solo lo lee en
/// `dart:io`, que no existe en la web.
DateTime? parseHttpDate(String? text) {
  final m = _format.firstMatch(text ?? '');
  if (m == null || !_months.contains(m[2])) return null;
  int n(int i) => int.parse(m[i]!);
  return DateTime.utc(n(3), _months.indexOf(m[2]!) + 1, n(1), n(4), n(5), n(6));
}
