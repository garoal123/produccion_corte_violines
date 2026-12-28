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

/// Datos propios de la tableta: nombre, servidor y clave.
class TabletService extends GetxService {
  TabletService(this._store,
      {this.secrets = const DeviceSecretStore(), SimulatedApi? simulated, this.connect = HttpApi.new})
      : simulated = simulated ?? SimulatedApi();

  final LocalStore _store;
  final SecretStore secrets;
  final SimulatedApi simulated;

  /// Cómo se llega a la plataforma; las pruebas usan otra.
  final ProductionApi Function(String server, Future<String> Function() key) connect;

  final name = ''.obs;
  final server = ''.obs;

  Future<TabletService> load() async {
    final prefs = await _store.preferences();
    name.value = prefs[Pref.tabletName] ?? '';
    server.value = prefs[Pref.server] ?? '';
    return this;
  }

  bool get isConfigured => name.value.isNotEmpty && server.value.isNotEmpty;
  bool get isSimulated => server.value == simulatedServer;

  /// ¿[other] es el servidor que ya está configurado?
  bool isCurrent(String other) {
    if (isSimulated || other == simulatedServer || server.value.isEmpty) return server.value == other;
    return HttpApi.baseUrl(server.value) == HttpApi.baseUrl(other);
  }

  /// Comprueba que otro servidor contesta y acepta la clave, sin cambiar nada.
  Future<void> check(String server, String key) =>
      (server == simulatedServer ? simulated : connect(server, () async => key)).home();

  ProductionApi? _real;

  /// La plataforma, con [server] y la clave de [secrets], o el simulado.
  ProductionApi get api => isSimulated ? simulated : _real ??= connect(server.value, secrets.read);

  /// [key] null conserva la clave que ya estaba.
  Future<void> save({required String name, required String server, String? key}) async {
    if (key != null) await secrets.write(key);
    await _store.writePreference(Pref.tabletName, name);
    await _store.writePreference(Pref.server, server);
    this.name.value = name;
    this.server.value = server;
    _real = null;
  }
}
