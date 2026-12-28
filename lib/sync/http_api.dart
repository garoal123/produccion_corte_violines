import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:http/http.dart' as http;

import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/sync/home_adapter.dart';
import 'package:production_capture/sync/http_date.dart';
import 'package:production_capture/sync/production_api.dart';

/// La plataforma, en `https://SERVIDOR/api/app/`.
class HttpApi implements ProductionApi {
  HttpApi(String server, this._key, {http.Client? client})
      : base = baseUrl(server),
        _client = client ?? http.Client();

  final Uri base;

  /// Se pide en cada llamada: vive solo en el almacén seguro.
  final Future<String> Function() _key;
  final http.Client _client;

  static const _homeLimit = Duration(seconds: 10);
  static const _syncLimit = Duration(seconds: 30);

  /// Acepta la dirección como la escriba quien configura la tableta: con o sin
  /// `https://` y con o sin `/api/app/`. La clave no viaja sin cifrar: `http`
  /// solo se permite en la misma máquina, para desarrollo.
  static Uri baseUrl(String server) {
    var text = server.trim();
    if (!text.contains('://')) text = 'https://$text';
    final uri = Uri.tryParse(text);
    if (uri == null || uri.host.isEmpty || uri.host.contains(' ') || !{'https', 'http'}.contains(uri.scheme)) {
      throw const FormatException('La dirección del servidor no es válida');
    }
    const local = {'localhost', '127.0.0.1', '10.0.2.2'};
    if (uri.scheme == 'http' && !local.contains(uri.host)) {
      throw const FormatException('El servidor debe usar https://');
    }
    final path = uri.path.replaceAll(RegExp(r'/+$'), '');
    return Uri(
      scheme: uri.scheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
      path: path.endsWith('/api/app') ? '$path/' : '$path/api/app/',
    );
  }

  @override
  Future<HomeResponse> home({String? etag}) async {
    final r = await _send('GET', 'home/', _homeLimit, headers: {'If-None-Match': ?etag});
    final HomeData? data;
    try {
      data = r.statusCode == 304 ? null : readHome(_json(r));
    } on ApiError {
      rethrow;
    } catch (e, s) {
      debugPrint('home/ no se pudo leer: $e\n$s');
      throw const ApiError('La configuración que mandó el servidor no se pudo leer', status: 502);
    }
    return HomeResponse(data, etag: r.headers['etag'], serverTime: parseHttpDate(r.headers['date']));
  }

  @override
  Future<List<OperationResult>> sync(List<Json> operations) async {
    final r = await _send('POST', 'sync/', _syncLimit, body: {'operations': operations});
    final results = [for (final x in (_json(r)['results'] as List).cast<Json>()) OperationResult.fromJson(x)];
    if (results.length != operations.length) {
      throw const ApiError('El servidor no contestó por todo lo enviado', status: 502);
    }
    return results;
  }

  Future<http.Response> _send(String method, String path, Duration limit,
      {Map<String, String> headers = const {}, Json? body}) async {
    final request = http.Request(method, base.resolve(path))
      ..followRedirects = false // no llevar la clave a otra dirección
      ..headers.addAll({'X-Api-Key': await _key(), 'Accept': 'application/json', ...headers});
    if (body != null) {
      request
        ..headers['Content-Type'] = 'application/json; charset=utf-8'
        ..bodyBytes = utf8.encode(jsonEncode(body));
    }
    final http.Response r;
    try {
      r = await _client.send(request).then(http.Response.fromStream).timeout(limit);
    } on Exception {
      // Sin red, sin DNS, certificado no válido o sin respuesta a tiempo.
      throw const ApiError('El servidor no respondió');
    }
    if (r.statusCode == 200 || r.statusCode == 201 || r.statusCode == 304) return r;
    throw ApiError(_detail(r), status: r.statusCode);
  }

  static Json _json(http.Response r) {
    try {
      return jsonDecode(utf8.decode(r.bodyBytes)) as Json;
    } catch (_) {
      throw const ApiError('La respuesta del servidor no se pudo leer', status: 502);
    }
  }

  static String _detail(http.Response r) {
    try {
      final detail = (jsonDecode(utf8.decode(r.bodyBytes)) as Json)['detail'];
      if (detail is String && detail.isNotEmpty) return detail;
    } catch (_) {/* no era JSON */}
    return switch (r.statusCode) {
      401 => 'La clave de la tableta no es válida',
      404 => 'La dirección del servidor no corresponde a la plataforma',
      >= 500 => 'El servidor no está disponible',
      final s => 'El servidor contestó con el código $s',
    };
  }
}
