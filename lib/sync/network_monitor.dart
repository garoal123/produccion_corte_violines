import 'package:connectivity_plus/connectivity_plus.dart';

/// Si la tableta tiene alguna red. Que haya red no asegura que el servidor
/// responda: eso lo dice cada petición.
abstract interface class NetworkMonitor {
  Future<bool> isUp();
  Stream<bool> get changes;
}

class DeviceNetworkMonitor implements NetworkMonitor {
  final _connectivity = Connectivity();

  static bool _up(List<ConnectivityResult> r) => r.any((x) => x != ConnectivityResult.none);

  @override
  Future<bool> isUp() async => _up(await _connectivity.checkConnectivity());
  @override
  Stream<bool> get changes => _connectivity.onConnectivityChanged.map(_up).distinct();
}
