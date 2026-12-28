/// Con qué servidor se compiló la app. Se elige con un archivo de env/ (ver
/// env/README.md):
///   flutter run --dart-define-from-file=env/dev.local.json
///
/// Sin dirección o sin clave, la app usa el servidor simulado.
abstract final class Environment {
  static const baseUrl = String.fromEnvironment('PCV_BASE_URL');

  /// Nunca se escribe en el código ni en un archivo que se suba a Git.
  static const apiKey = String.fromEnvironment('PCV_API_KEY');

  /// Nombre fijo de la tableta (opcional). Sin él se usa el de Ajustes.
  static const deviceName = String.fromEnvironment('PCV_DEVICE');
}
