import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';

import 'package:production_capture/data/local_store.dart';
import 'package:production_capture/sync/http_api.dart';
import 'package:production_capture/sync/production_api.dart';
import 'package:production_capture/sync/simulated_api.dart';

/// Guarda la clave del servidor en el almacén seguro del sistema.
abstract interface class SecretStore {
  Future<String> read();
  Future<void> write(String value);
}

class DeviceSecretStore implements SecretStore {
  const DeviceSecretStore();
  static const _storage = FlutterSecureStorage();
  static const _name = 'api_key';

  @override
  Future<String> read() async => await _storage.read(key: _name) ?? '';
  @override
  Future<void> write(String value) =>
      value.isEmpty ? _storage.delete(key: _name) : _storage.write(key: _name, value: value);
}

/// Nombre de la tableta y servidor con el que trabaja.
class TabletService extends GetxService {
  TabletService(this._store,
      {this.secrets = const DeviceSecretStore(), SimulatedApi? simulated, this.connect = HttpApi.new})
      : simulated = simulated ?? SimulatedApi();

  final LocalStore _store;
  final SecretStore secrets;
  final SimulatedApi simulated;

  /// Cómo se llega a la plataforma; las pruebas usan otra.
  final ProductionApi Function(String server, Future<String> Function() key) connect;

  /// El del sistema operativo; vacío si no se pudo leer.
  String name = '';
  String _server = simulatedServer;

  /// La app se compiló para otro servidor, pero falta enviar algo al anterior.
  bool isHeld = false;

  /// Toma el servidor con el que se compiló la app; sin dirección o sin clave,
  /// el simulado. Si es otro que el de antes, la tableta empieza de cero, salvo
  /// que tenga capturas sin enviar a una plataforma: entonces sigue con ella
  /// hasta que no quede nada. Va antes de leer el turno de la base local.
  Future<TabletService> load({required String name, String server = '', String key = ''}) async {
    this.name = name;
    final target = server.trim().isEmpty || key.trim().isEmpty ? simulatedServer : server.trim();
    final known = (await _store.preferences())[Pref.server];
    final changes = known != null && _address(known) != _address(target);
    isHeld = changes && known != simulatedServer && await _store.hasUnsentCaptures();
    if (isHeld) {
      _server = known!;
      return this;
    }
    if (changes) await _store.clearServerData();
    if (target != simulatedServer && await secrets.read() != key.trim()) await secrets.write(key.trim());
    if (known != target) await _store.writePreference(Pref.server, target);
    _server = target;
    return this;
  }

  static String _address(String server) {
    if (server == simulatedServer) return server;
    try {
      return '${HttpApi.baseUrl(server)}';
    } on FormatException {
      return server;
    }
  }

  bool get isSimulated => _server == simulatedServer;

  ProductionApi? _real;

  /// La plataforma, con la clave de [secrets], o el simulado.
  ProductionApi get api {
    if (isSimulated) return simulated;
    try {
      return _real ??= connect(_server, secrets.read);
    } on FormatException catch (e) {
      throw ApiError(e.message, status: 404);
    }
  }
}
