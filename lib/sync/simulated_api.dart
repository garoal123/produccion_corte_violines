import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:get/get.dart';

import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/models/shift_run.dart';
import 'package:production_capture/sync/production_api.dart';

/// Fallas que se pueden provocar para ver cómo responde la app.
enum SimulatedFailure {
  none('Responde bien'),
  offline('Sin conexión'),
  serverError('Falla del servidor (503)'),
  rejection('Rechaza los registros');

  const SimulatedFailure(this.label);
  final String label;
}

/// SERVIDOR SIMULADO. Vive dentro de la app y entrega los datos de ejemplo de
/// `assets/demo/`. Lo que «recibe» no llega a ninguna parte.
class SimulatedApi implements ProductionApi {
  SimulatedApi({Future<Json> Function(String name)? read, this.delay = const Duration(milliseconds: 400)})
      : _read = read ?? _readAsset;

  /// Nóminas de ejemplo que ofrece la pantalla de ingreso.
  static const examples = [('20481', 'Ana'), ('20634', 'Sofía')];

  final Future<Json> Function(String name) _read;
  final Duration delay;
  final failure = SimulatedFailure.none.obs;

  /// Registros recibidos, por id: el mismo id dos veces cuenta una sola.
  final records = <String, Json>{};

  /// Turnos que ya se cerraron.
  final closed = <String>{};
  final _folios = <String, String>{};

  static Future<Json> _readAsset(String name) async =>
      jsonDecode(await rootBundle.loadString('assets/demo/$name.json')) as Json;

  Future<void> _respond() async {
    await Future<void>.delayed(delay);
    switch (failure.value) {
      case SimulatedFailure.offline:
        throw const ApiError('Sin conexión con el servidor');
      case SimulatedFailure.serverError:
        throw const ApiError('El servidor no está disponible', status: 503);
      case SimulatedFailure.none || SimulatedFailure.rejection:
        break;
    }
  }

  @override
  Future<HomeResponse> home({String? etag}) async {
    await _respond();
    final json = await _read('configuration');
    return HomeResponse(HomeData(
      configuration: json,
      users: [
        for (final u in ((await _read('server'))['users'] as List).cast<Json>())
          AppUser(
            id: u['id'] as String,
            payrollHash: u['payroll_hash'] as String,
            name: u['name'] as String,
            role: u['role'] as String,
            group: u['group'] as String,
          ),
      ],
    ));
  }

  @override
  Future<List<OperationResult>> sync(List<Json> operations) async {
    await _respond();
    return [for (final o in operations) OperationResult.fromJson(_receive(o))];
  }

  static Json _rejected(String reason, String detail) => {'status': 'rejected', 'reason': reason, 'detail': detail};

  /// Contesta como la plataforma.
  Json _receive(Json o) {
    final type = o['type'];
    if (type == 'close_run') {
      final run = o['run'] as String;
      final missing = (o['record_ids'] as List).where((id) => !records.containsKey(id)).length;
      if (missing > 0) return _rejected('records_pending', 'Falta recibir $missing registro(s) del turno.');
      closed.add(run);
      return {'status': 'accepted', 'run': {'folio': _folios[run], 'status': 'cerrada'}};
    }
    final id = o['client_id'] as String, run = (o['run'] as Json)['client_id'] as String;
    if (failure.value == SimulatedFailure.rejection) {
      return _rejected('invalid', 'Rechazo de prueba del servidor simulado.');
    }
    final known = records.containsKey(id);
    if (type == 'update_record' && !known) return _rejected('record_not_found', 'El registro no ha llegado.');
    final duplicate = type == 'record' && known;
    if (closed.contains(run) && !duplicate) return _rejected('run_closed', 'El turno ya está cerrado.');
    if (!duplicate) records[id] = o;
    return {
      'status': duplicate ? 'duplicate' : 'accepted',
      'run': {'folio': _folios[run] ??= 'SIM-${_folios.length + 1}', 'status': 'abierta'},
    };
  }
}
