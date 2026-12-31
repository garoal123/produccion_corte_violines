import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/models/shift_run.dart';

/// Lo que se escribe en «Servidor» para trabajar sin plataforma.
const simulatedServer = 'simulado';

/// Lo que la tableta necesita de la plataforma, según la «Guía de la API para
/// la app de la tableta» (30 de diciembre de 2026).
///
/// De sus seis llamadas se usan dos. `sync/` recibe lo mismo que `records/` y
/// `runs/close/`, con el mismo resultado; y la nómina siempre se comprueba en
/// la tableta, así que nunca sale de ella (`access/`).
abstract interface class ProductionApi {
  /// `GET home/`, traducido a lo que usa la app.
  Future<HomeResponse> home({String? etag});

  /// `POST sync/`: un resultado por operación, en el mismo orden.
  Future<List<OperationResult>> sync(List<Json> operations);
}

class HomeResponse {
  const HomeResponse(this.data, {this.etag, this.serverTime});

  /// null si no ha cambiado desde el `etag` que se mandó.
  final HomeData? data;
  final String? etag;

  /// Hora del servidor, para avisar si el reloj de la tableta está mal.
  final DateTime? serverTime;
}

/// Lo que trae `home/`. Lo que comparten las tabletas viene como lo manda la
/// plataforma y se interpreta con el formato de cada registro.
class HomeData {
  const HomeData({
    required this.configuration,
    required this.users,
    this.itemSpecs = const [],
    this.weeklyCaptures = const [],
    this.linkedCaptures = const [],
    this.linkedPending = const [],
    this.sequences = const [],
    this.interpretedDispositions = const [],
    this.runs = const [],
  });

  /// Como la lee [Configuration.fromJson].
  final Json configuration;
  final List<AppUser> users;
  final List<Json> itemSpecs;
  final List<Json> weeklyCaptures;
  final List<Json> linkedCaptures;

  /// Lo que falta capturar en un formato vinculado, el último número de cada
  /// consecutivo y la disposición de cada máquina según otro formato.
  final List<Json> linkedPending;
  final List<Json> sequences;
  final List<Json> interpretedDispositions;
  final List<Json> runs;
}

/// Lo que pasó con una operación.
class OperationResult {
  OperationResult.fromJson(Json j)
      : accepted = j['status'] == 'accepted' || j['status'] == 'duplicate',
        number = j['number'] as int?,
        folio = (j['run'] is Json ? (j['run'] as Json)['folio'] : null) as String?,
        reason = j['reason'] as String? ?? '',
        warnings = [for (final w in j['warnings'] as List? ?? const []) '$w'],
        detail = _describe(j);

  /// Se guardó, ahora o en un intento anterior.
  final bool accepted;

  /// Consecutivo del registro en el turno.
  final int? number;
  final String? folio;

  /// Código fijo del rechazo: `run_closed`, `missing_fields`…
  final String reason;

  /// Se guardó, pero hay algo que decirle a quien captura.
  final List<String> warnings;

  /// El rechazo en español, con los campos que hay que revisar.
  final String detail;

  static String _describe(Json j) => [
        j['detail'] as String? ?? '',
        if (j['missing_fields'] case final List l when l.isNotEmpty) l.join(', '),
        for (final e in (j['errors'] as List? ?? const []).cast<Json>()) e['message'] as String? ?? '',
      ].where((s) => s.isNotEmpty).join(' ');
}

/// Falla de una petición. [status] es 0 si no hubo respuesta.
class ApiError implements Exception {
  const ApiError(this.message, {this.status = 0});
  final String message;
  final int status;

  /// Sin respuesta, 5xx, 408 o 429: se vuelve a intentar solo.
  bool get retryable => status == 0 || status == 408 || status == 429 || status >= 500;

  /// La clave no existe o se generó otra (401), la tableta está desactivada
  /// (403) o la petición no se acepta por otra razón.
  bool get refused => !retryable;

  @override
  String toString() => message;
}
