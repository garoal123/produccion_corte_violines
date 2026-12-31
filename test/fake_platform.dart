import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'package:production_capture/models/configuration.dart';

/// La plataforma según la guía: entrega `home/` y revisa lo que llega a
/// `sync/` con las mismas reglas (lo obligatorio, los tipos y los estados).
class FakePlatform {
  static const key = 'CLAVE-DE-PRUEBA';

  Json home = jsonDecode(File('test/fixtures/home.json').readAsStringSync()) as Json;
  String validKey = key;
  bool active = true;

  /// Guarda lo que llega, pero la respuesta se pierde.
  bool loseAnswers = false;
  int? maxOperations;
  DateTime? clock;

  final requests = <http.Request>[];
  final records = <String, Json>{};
  final corrected = <String>{};
  final folios = <String, String>{};
  final closed = <String>{};

  /// Equipo de cada turno, en los formatos que llevan uno por módulo.
  final modules = <String, String>{};

  List<Json> get formats => (home['formats'] as List).cast();
  List<Json> operationsOf(http.Request r) => ((jsonDecode(r.body) as Json)['operations'] as List).cast();
  Iterable<http.Request> get syncs => requests.where((r) => r.url.path.endsWith('/sync/'));

  Future<http.Response> handle(http.Request r) async {
    requests.add(r);
    if (r.headers['X-Api-Key'] != validKey) return _reply({'detail': 'La clave de la tableta no es válida.'}, 401);
    if (!active) return _reply({'detail': 'Esta tableta está desactivada.'}, 403);
    if (r.url.path == '/api/app/home/') {
      final etag = '"${jsonEncode(home).hashCode}"';
      return r.headers['If-None-Match'] == etag
          ? http.Response('', 304, headers: _headers(etag))
          : _reply(home, 200, _headers(etag));
    }
    final operations = operationsOf(r);
    if (operations.length > (maxOperations ?? 500)) return _reply({'detail': 'Demasiado grande.'}, 413);
    final results = [for (final (i, o) in operations.indexed) {'index': i, 'type': o['type'], ..._receive(o)}];
    if (loseAnswers) throw http.ClientException('se cortó la red');
    return _reply({'results': results}, 200, _headers(null));
  }

  Map<String, String> _headers(String? etag) => {
        'etag': ?etag,
        if (clock case final d?) 'date': HttpDate.format(d),
      };

  static http.Response _reply(Object body, int status, [Map<String, String> headers = const {}]) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), status,
          headers: {'content-type': 'application/json; charset=utf-8', ...headers});

  static Json _reject(String reason, String detail, [Json more = const {}]) =>
      {'status': 'rejected', 'reason': reason, 'detail': detail, ...more};

  Json _receive(Json o) {
    if (o['type'] == 'close_run') {
      final run = o['run'] as String;
      if ((o['record_ids'] as List).any((id) => !records.containsKey(id))) return _reject('records_pending', 'Faltan.');
      final units = _missingUnits(run);
      if (units.isNotEmpty) {
        return _reject('units_pending', 'Para terminar el turno falta: ${units.join(', ')}.', {'missing_units': units});
      }
      closed.add(run);
      return {'status': 'accepted', 'run': {'client_id': run, 'folio': folios[run], 'status': 'cerrada'}};
    }
    final id = o['client_id'] as String, run = (o['run'] as Json)['client_id'] as String;
    final update = o['type'] == 'update_record', known = records.containsKey(id);
    Json ok(String status) =>
        {'status': status, 'number': 1, 'run': {'client_id': run, 'folio': folios[run], 'status': 'abierta'}};
    if (known && !update) return ok('duplicate');
    if (!known && update) return _reject('record_not_found', 'El registro no ha llegado.');
    if (closed.contains(run)) return _reject('run_closed', 'El turno ${folios[run]} ya está cerrado.');
    final users = ((home['users'] as Json)['entries'] as List).cast<Json>();
    if (!users.any((u) => u['hash'] == o['user_hash'])) return _reject('user_not_allowed', 'Vuelve a entrar.');
    final problem = check(o);
    if (problem != null) return problem;
    folios[run] ??= 'T-${1017 + folios.length}';
    records[id] = o;
    if (update) corrected.add(id);
    return ok('accepted');
  }

  List<String> _missingUnits(String run) {
    final own = [for (final r in records.values) if ((r['run'] as Json)['client_id'] == run) r];
    final f = formats.where((f) => f['id'] == own.firstOrNull?['format'] && f['center'] == own.first['center']).firstOrNull;
    if (f?['require_all_units'] != true || f!['capture_unit'] != 'maquina') return const [];
    return [
      for (final e in (f['equipment'] as List).cast<Json>())
        if (own.any((r) => r['equipment'] == e['name']))
          for (final m in e['machines'] as List)
            if (!own.any((r) => r['equipment'] == e['name'] && r['identifier'] == m)) '${e['name']} · $m',
    ];
  }

  /// Lo que revisa el servidor de un registro; null si está bien.
  Json? check(Json o) {
    final f = formats.where((f) => f['id'] == o['format'] && f['center'] == o['center']).firstOrNull;
    if (f == null) return _reject('invalid', 'El formato no existe.');
    if (!RegExp(r'^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d[+-]\d\d:\d\d$').hasMatch(o['captured_at'] as String)) {
      return _reject('invalid', 'captured_at');
    }
    if (f['run_per_equipment'] == true) {
      final run = (o['run'] as Json)['client_id'] as String, own = o['equipment'] as String;
      if ((modules[run] ??= own) != own) return _reject('invalid', 'Ese turno es de ${modules[run]}.');
    }
    final tables = o['tables'] as Json? ?? const {};
    final dispositions = (f['dispositions'] as List).cast<Json>();
    final disposition = dispositions.where((d) => d['id'] == o['disposition']).firstOrNull;
    if (dispositions.isNotEmpty && disposition == null) return _reject('missing_fields', 'Disposición');
    final values = o['values'] as Json, order = o['order_values'] as Json, keys = o['keys'] as Json;
    if (disposition?['without_capture'] == true) {
      return values.isEmpty && keys.isEmpty && tables.isEmpty ? null : _reject('invalid', 'Sin captura no lleva datos.');
    }
    final start = o['identifier'] == 'Inicio';
    if (f['capture_unit'] != 'libre' && o['identifier'] == '') return _reject('missing_fields', 'identifier');
    final missing = <String>[], errors = <Json>[], known = <String>{};
    for (final s in (f['sections'] as List).cast<Json>()) {
      if (s['type'] == 'tabla') {
        _checkTable(s, (tables[s['id']] as List? ?? const []).cast(), dispositions, missing, errors);
        continue;
      }
      final fields = [
        for (final x in (s['fields'] as List).cast<Json>())
          if ((x['applies_to'] as List).isEmpty || (x['applies_to'] as List).contains(o['equipment'])) x,
      ];
      known.addAll([for (final x in fields) x['id'] as String]);
      if (start && s['skip_on_start'] == true) continue;
      if (s['filled'] == 'semana' && !fields.any((x) => values.containsKey(x['id']))) continue;
      for (final x in fields) {
        final id = x['id'], name = x['name'] as String;
        if (x['type'] == 'clave') {
          for (final k in (keys[id] as List? ?? const []).cast<Json>()) {
            if ((double.tryParse('${k['quantity']}') ?? 0) <= 0) missing.add('$name: cantidad de ${k['key']}');
          }
          continue;
        }
        final v = values[id];
        if (v == null) {
          if (x['is_required'] == true) missing.add(name);
          continue;
        }
        if (!_valid(x, v as String, (f['answers'] as List).cast())) {
          errors.add({'field': 'values.$id', 'message': '$name: no es válido.'});
        }
        if (v == 'N/A' && x['allows_not_applicable'] == true) continue;
        if (x['criterion'] == 'tolerancia' && x['target'] == '' && !order.containsKey(id)) missing.add('$name: medida');
      }
    }
    for (final id in [...values.keys, ...order.keys, ...keys.keys]) {
      if (!known.contains(id)) errors.add({'field': 'values.$id', 'message': '$id no es de este formato.'});
    }
    if (errors.isNotEmpty) return _reject('invalid', 'Hay datos que no son válidos.', {'errors': errors});
    if (missing.isNotEmpty) {
      return _reject('missing_fields', 'Faltan datos obligatorios.', {'missing_fields': missing});
    }
    return null;
  }

  static void _checkTable(Json s, List<Json> rows, List<Json> dispositions, List<String> missing, List<Json> errors) {
    if (rows.isEmpty && s['can_be_empty'] != true) missing.add('${s['name']}: ${s['row_name']}');
    for (final (i, row) in rows.indexed) {
      final values = row['values'] as Json, name = '${s['row_name']} ${i + 1}';
      final d = dispositions.where((d) => d['id'] == row['disposition']).firstOrNull;
      if (s['row_disposition'] == true && d == null) missing.add('$name: Disposición');
      if (values.isEmpty) errors.add({'field': 'tables.${s['id']}', 'message': '$name está vacío.'});
      final fields = (s['fields'] as List).cast<Json>();
      for (final x in fields) {
        final v = values[x['id']], asked = d?['without_capture'] != true || x['carry_over'] == true;
        if (v == null) {
          if (asked && x['is_required'] == true) missing.add('$name: ${x['name']}');
        } else if (!asked || !_valid(x, v as String, const [])) {
          errors.add({'field': 'tables.${x['id']}', 'message': '$name: ${x['name']}'});
        }
      }
      for (final id in values.keys) {
        if (!fields.any((x) => x['id'] == id)) errors.add({'field': 'tables.$id', 'message': '$id no es una columna.'});
      }
    }
  }

  static bool _valid(Json x, String v, List<String> answers) => switch (x['type']) {
        'entero' => int.tryParse(v) != null,
        'decimal' => double.tryParse(v) != null,
        'fraccion' when v == 'N/A' => x['allows_not_applicable'] == true,
        'fraccion' => RegExp(r'^(\d+(\.\d+)?|\d+/\d+|\d+ \d+/\d+)$').hasMatch(v),
        'hora' => RegExp(r'^\d\d:\d\d$').hasMatch(v),
        'fecha' => RegExp(r'^\d\d/\d\d/\d{4}$').hasMatch(v),
        'seleccion' => (x['options'] as List).contains(v),
        'conforme' => answers.contains(v),
        _ => v.isNotEmpty,
      };
}
