import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:production_capture/logic/payroll_hash.dart';
import 'package:production_capture/models/shift_run.dart';
import 'package:production_capture/sync/http_api.dart';
import 'package:production_capture/sync/production_api.dart';

const _json = {'content-type': 'application/json; charset=utf-8'};

HttpApi _api(MockClientHandler handler) => HttpApi('plataforma.ejemplo', () async => 'CLAVE', client: MockClient(handler));

http.Response _reply(Object body, [int status = 200, Map<String, String> headers = const {}]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {..._json, ...headers});

void main() {
  test('la huella de una nómina es la de la guía', () async {
    AppUser user(String name, String hash) =>
        AppUser(id: name, payrollHash: hash, name: name, role: '', group: '');
    const prefix = r'pbkdf2_sha256$120000$bcc923b56423183d4b22f639608657ba$';
    final users = [
      user('dañada', r'pbkdf2_sha256$x$zz$0'),
      user('Jorge Lara', '${prefix}cd2d73bd8854ddf41fe17894759a8b059beb16913c6a7975ce6cb251e202fa66'),
      user('Ana Torres', '${prefix}804fa45017afdc27a7388bf767a588bd743ea3054c1955b783bf7044348c2b77'),
    ];
    final watch = Stopwatch()..start();
    expect((await findByPayroll('20481', users))!.name, 'Ana Torres');
    printOnFailure('${watch.elapsedMilliseconds} ms');
    expect(await findByPayroll('20482', users), isNull);
  });

  test('la dirección se acepta como la escriban, y sin https no', () {
    for (final s in ['a.mx', 'https://a.mx', 'https://a.mx/', ' a.mx/api/app/ ', 'https://a.mx/api/app']) {
      expect('${HttpApi.baseUrl(s)}', 'https://a.mx/api/app/');
    }
    expect('${HttpApi.baseUrl('http://localhost:8010')}', 'http://localhost:8010/api/app/');
    expect(() => HttpApi.baseUrl('http://a.mx'), throwsFormatException);
    expect(() => HttpApi.baseUrl(''), throwsFormatException);
  });

  test('home: manda la clave y el ETag; 304 es que nada cambió', () async {
    late http.Request sent;
    final api = _api((r) async {
      sent = r;
      return r.headers['If-None-Match'] == '"v1"'
          ? http.Response('', 304)
          : _reply(jsonDecode(File('test/fixtures/home.json').readAsStringSync()) as Object, 200, {'etag': '"v1"', 'date': 'Fri, 18 Dec 2026 11:55:00 GMT'});
    });
    final home = await api.home();
    expect('${sent.method} ${sent.url}', 'GET https://plataforma.ejemplo/api/app/home/');
    expect(sent.headers['X-Api-Key'], 'CLAVE');
    expect(home.data!.configuration['formats'], hasLength(12));
    expect(home.data!.users.last.name, 'Raúl Méndez');
    expect(home.serverTime, DateTime.utc(2026, 12, 18, 11, 55));
    expect((await api.home(etag: home.etag)).data, isNull);
  });

  test('sync: un resultado por operación, con el motivo del rechazo', () async {
    final api = _api((r) async => _reply({
          'results': [
            {'index': 0, 'status': 'duplicate', 'number': 3, 'run': {'folio': 'T-1017'}},
            {
              'index': 1,
              'status': 'rejected',
              'reason': 'missing_fields',
              'detail': 'Faltan datos obligatorios.',
              'missing_fields': ['Kg de entrada'],
            },
          ],
        }));
    final [a, b] = await api.sync([{}, {}]);
    expect((a.accepted, a.number, a.folio), (true, 3, 'T-1017'));
    expect((b.accepted, b.reason, b.detail), (false, 'missing_fields', 'Faltan datos obligatorios. Kg de entrada'));
    expect(() => api.sync([{}]), throwsA(isA<ApiError>()));
  });

  test('errores: qué se reintenta y qué se muestra', () async {
    Future<ApiError> fail(MockClientHandler h) async {
      try {
        await _api(h).home();
      } on ApiError catch (e) {
        return e;
      }
      throw StateError('debía fallar');
    }

    final offline = await fail((_) async => throw http.ClientException('sin red'));
    expect((offline.status, offline.retryable), (0, true));
    final down = await fail((_) async => http.Response('<html>', 503));
    expect((down.retryable, '$down'), (true, 'El servidor no está disponible'));
    final key = await fail((_) async => _reply({'detail': 'La clave de la tableta no es válida.'}, 401));
    expect((key.refused, '$key'), (true, 'La clave de la tableta no es válida.'));
    final off = await fail((_) async => _reply({'detail': 'Esta tableta está desactivada.'}, 403));
    expect(off.refused, isTrue);
    expect((await fail((_) async => http.Response('hola', 200))).status, 502);
    // Una redirección no se sigue: la clave no sale a otra dirección.
    expect((await fail((_) async => http.Response('', 302, headers: {'location': 'https://otro'}))).status, 302);
  });
}
