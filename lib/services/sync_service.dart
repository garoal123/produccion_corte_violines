import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:get/get.dart';

import 'package:production_capture/data/local_database.dart' show OperationType;
import 'package:production_capture/data/local_store.dart';
import 'package:production_capture/logic/dates.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/services/shift_service.dart';
import 'package:production_capture/services/tablet_service.dart';
import 'package:production_capture/sync/home_adapter.dart' show homeReaderVersion;
import 'package:production_capture/sync/network_monitor.dart';
import 'package:production_capture/sync/production_api.dart';
import 'package:production_capture/theme/app_theme.dart';

enum ConnectionStatus {
  online('En línea'),
  offline('Sin conexión'),

  /// Hay red, pero el servidor falla (5xx).
  serverDown('Servidor sin respuesta'),

  /// El servidor no acepta a la tableta: clave equivocada o desactivada.
  refused('Conexión rechazada');

  const ConnectionStatus(this.label);
  final String label;

  /// Color del punto de estado sobre fondo azul.
  Color get onNavy => switch (this) {
        online => AppColors.onNavyOk,
        refused => AppColors.onNavyError,
        _ => AppColors.onNavyWarning,
      };
}

/// Lleva a la plataforma cada registro, corrección y cierre, en orden, y trae
/// configuración, usuarios y lo que capturaron las demás tabletas.
/// Trabaja aparte: ninguna pantalla de captura lo espera.
class SyncService extends GetxService {
  SyncService(this._shift, this._tablet, this._network);

  final ShiftService _shift;
  final TabletService _tablet;
  final NetworkMonitor _network;
  LocalStore get _store => _shift.store;

  final status = ConnectionStatus.offline.obs;

  /// Por qué no se pudo la última vez; vacío si salió bien.
  final problem = ''.obs;
  final lastSync = Rxn<DateTime>();

  /// La última vez que se revisó la configuración; un envío solo no cuenta.
  final lastDownload = Rxn<DateTime>();
  final syncing = false.obs;

  /// El reloj de la tableta no coincide con el del servidor; vacío si va bien.
  final clockProblem = ''.obs;

  /// Lo que la plataforma contestó y hay que decirle a quien captura, por turno o
  /// registro. Se quita al leerlo.
  final notices = <String, String>{}.obs;

  /// Turnos con algo por enviar y los terminados que siguen en la tableta.
  final outbox = <OutboxItem>[].obs;

  static const _tick = Duration(seconds: 30);

  /// Cada cuánto se busca configuración nueva si no hay nada que enviar.
  static const _refreshEvery = Duration(minutes: 5);

  /// Cada cuánto se vuelve a intentar lo que no se pudo enviar.
  static const _retryEvery = Duration(minutes: 1);
  static const _maxBatch = 500;
  static const _clockTolerance = Duration(minutes: 2);

  Timer? _timer;
  StreamSubscription<bool>? _networkChanges;
  Future<void>? _running;
  bool _again = false, _againDownload = false;
  DateTime? _lastAttempt, _lastDownload;
  int _batchSize = _maxBatch;
  Worker? _queued;

  List<OutboxItem> get pending => [for (final o in outbox) if (o.status == OutboxStatus.pending) o];
  List<OutboxItem> get rejected => [for (final o in outbox) if (o.status == OutboxStatus.rejected) o];

  /// Registros y cierres que faltan por enviar.
  int get unsent => outbox.fold(0, (n, o) => n + o.unsent);

  /// En qué va el envío de un registro.
  QueuedOperation? operationOf(String recordId) {
    final own = [for (final o in outbox) for (final x in o.operations) if (x.recordId == recordId) x];
    return own.where((x) => x.isRejected).firstOrNull ?? own.firstOrNull;
  }

  OutboxItem? itemOf(CaptureFormat f) {
    final run = _shift.runOf(f);
    return run == null ? null : itemOfRun(run.id);
  }

  OutboxItem? itemOfRun(String runId) => outbox.where((o) => o.runId == runId).firstOrNull;

  Future<SyncService> load() async {
    final saved = await _store.preferences();
    DateTime? read(String key) => switch (saved[key]) { null => null, final v => DateTime.parse(v).toLocal() };
    lastSync.value = read(Pref.lastSync);
    lastDownload.value = read(Pref.lastDownload);
    await _reloadOutbox();
    return this;
  }

  /// Empieza a sincronizar solo: ahora, al volver la red y cada cierto tiempo.
  void start() {
    _networkChanges ??= _network.changes.listen((up) => up ? sync(force: true) : _setStatus(ConnectionStatus.offline));
    _timer ??= Timer.periodic(_tick, (_) {
      _shift.revision.value++; // el inicio cambia de turno con el reloj
      final now = _shift.now;
      bool passed(DateTime? last, Duration every) => last == null || !now.isBefore(last.add(every));
      // Si no acepta a la tableta, no se insiste con los envíos.
      final refused = status.value == ConnectionStatus.refused;
      final waiting = !refused && (status.value != ConnectionStatus.online || pending.isNotEmpty);
      if (passed(_lastDownload, _refreshEvery) && passed(_lastAttempt, _retryEvery)) {
        sync();
      } else if (waiting && passed(_lastAttempt, _retryEvery)) {
        sync(download: status.value != ConnectionStatus.online);
      }
    });
    _queued ??= ever(_shift.queued, (_) async {
      await refreshOutbox();
      if (status.value != ConnectionStatus.refused) await sync(download: false);
    });
    sync(force: true);
  }

  @override
  void onClose() {
    _timer?.cancel();
    _networkChanges?.cancel();
    _queued?.dispose();
    super.onClose();
  }

  /// Envía lo pendiente y, con [download], trae lo nuevo. Nunca hay dos a la
  /// vez: si ya hay una en curso se hace otra al terminar.
  Future<void> sync({bool force = false, bool download = true}) async {
    if (_running != null) {
      if (force || !download) {
        _again = true;
        _againDownload = _againDownload || download;
      }
      return _running;
    }
    syncing.value = true;
    _running = _loop(download);
    try {
      await _running;
    } finally {
      _running = null;
      syncing.value = false;
    }
  }

  /// Espera a que termine la que esté en curso.
  Future<void> settled() async => _running;

  Future<void> _loop(bool download) async {
    do {
      _again = _againDownload = false;
      await _sync(download);
      download = _againDownload;
    } while (_again);
  }

  Future<void> _sync(bool download) async {
    _lastAttempt = _shift.now;
    try {
      if (!await _network.isUp()) throw const ApiError('La tableta no tiene red');
      var notice = '';
      // Si la última vez no aceptó a la tableta, primero se comprueba que ya sí.
      final check = download && status.value == ConnectionStatus.refused;
      if (check) notice = await _download();
      // Una falla al enviar no impide actualizar la configuración, ni al revés.
      ApiError? failure;
      try {
        await _send();
      } on ApiError catch (e) {
        failure = e;
      }
      if (download && !check && !(failure?.refused ?? false)) notice = await _download();
      if (failure != null) throw failure;
      if (download) {
        await _purge();
        problem.value = notice;
      } else if (status.value != ConnectionStatus.online) {
        problem.value = '';
      }
      lastSync.value = _shift.now;
      await _store.writePreference(Pref.lastSync, lastSync.value!.toUtc().toIso8601String());
      _setStatus(ConnectionStatus.online);
    } on ApiError catch (e) {
      problem.value = '$e'.replaceFirst(RegExp(r'\.$'), '');
      _setStatus(e.status == 0
          ? ConnectionStatus.offline
          : e.refused
              ? ConnectionStatus.refused
              : ConnectionStatus.serverDown);
    } catch (e, s) {
      // Una respuesta que no se entiende no debe detener la captura.
      debugPrint('Error al sincronizar: $e\n$s');
      problem.value = 'La respuesta del servidor no se pudo leer';
      _setStatus(ConnectionStatus.serverDown);
    } finally {
      await _reloadOutbox();
    }
  }

  void _setStatus(ConnectionStatus s) => status.value = s;

  /// Regresa un aviso, si hay algo que decir aunque la conexión sirva.
  Future<String> _download() async {
    // Lo que bajó una versión anterior de la app se leyó de otra forma.
    final known = switch ((await _store.preferences())[Pref.etag]?.split(' ')) {
      ['$homeReaderVersion', ...final etag] => etag.join(' '),
      _ => null,
    };
    final home = await _tablet.api.home(etag: _shift.isReady ? known : null);
    _checkClock(home.serverTime);
    if (home.data case final data?) {
      await _shift.applyConfiguration(data.configuration);
      if (data.users.isEmpty) {
        return 'La plataforma no tiene personas con nómina registrada. Regístralas allá para poder entrar';
      }
      await _shift.applyUsers(data.users);
      final complete = await _shift.applyShared(data);
      // Lo que quedó sin aplicar se vuelve a pedir completo.
      await _store.writePreference(Pref.etag, complete && home.etag != null ? '$homeReaderVersion ${home.etag}' : null);
    }
    _lastDownload = lastDownload.value = _shift.now;
    await _store.writePreference(Pref.lastDownload, _lastDownload!.toUtc().toIso8601String());
    return '';
  }

  /// De la hora de la tableta depende a qué turno pertenece cada registro.
  void _checkClock(DateTime? server) {
    if (server == null) return;
    final off = _shift.now.difference(server);
    clockProblem.value = off.abs() <= _clockTolerance
        ? ''
        : 'El reloj de la tableta va ${off.abs().inMinutes} min ${off.isNegative ? 'atrasado' : 'adelantado'}. '
            'Corrígelo: de esa hora depende el turno de cada registro.';
  }

  /// Envía la cola en orden. Cada vuelta quita algo de ella o lo cambia una sola
  /// vez, así que termina.
  Future<void> _send() async {
    // Solo se envía lo que ya está en disco.
    if (!await _store.writes.flush()) return;
    final waiting = <int>{}, repeated = <String>{};
    while (true) {
      final queue = [for (final o in await _store.pendingOperations()) if (!waiting.contains(o.seq)) o];
      if (queue.isEmpty) return;
      final batch = queue.take(_batchSize).toList();
      final List<OperationResult> results;
      try {
        results = await _tablet.api.sync([for (final o in batch) o.payload]);
      } on ApiError catch (e) {
        if (e.status != 413 || batch.length == 1) rethrow;
        _batchSize = batch.length ~/ 2;
        continue;
      }
      _batchSize = _maxBatch;
      for (final (i, o) in batch.indexed) {
        await _apply(o, results[i], waiting, repeated);
      }
    }
  }

  Future<void> _apply(QueuedOperation o, OperationResult r, Set<int> waiting, Set<String> repeated) async {
    final closes = o.recordId == null;
    if (r.accepted || (closes && r.reason == 'run_closed')) {
      await _store.confirm(o, folio: r.folio, at: _shift.now);
      _shift.noteSent(o.runId, folio: r.folio, closed: closes);
      if (r.warnings.isNotEmpty) notices[o.recordId ?? o.runId] = r.warnings.join(' ');
      return;
    }
    switch (r.reason) {
      case 'records_pending':
        // El cierre sale cuando ya se mandó todo: a la plataforma le falta algo
        // que la tableta daba por enviado. Se repite una vez.
        if (!repeated.add(o.runId) || !await _store.resendRun(o, _shift.now)) waiting.add(o.seq);
      case 'units_pending':
        // El formato pide todas sus unidades: el turno se abre otra vez.
        await _shift.reopen(o.runId, select: false);
        notices[o.runId] = r.detail;
        waiting.add(o.seq);
      case 'record_not_found' when o.type == OperationType.updateRecord:
        await _store.sendAsNew(o);
      case 'user_not_allowed' when _newHash(o) != null:
        await _store.replaceHash(o, _newHash(o)!);
      default:
        await _store.reject(o, r.reason.isEmpty ? 'invalid' : r.reason,
            r.detail.isEmpty ? 'La plataforma no lo aceptó.' : r.detail);
    }
  }

  /// La huella actual de quien capturó, si es otra que la que se mandó.
  String? _newHash(QueuedOperation o) {
    final author = _shift.recordById(o.recordId ?? '')?.capturedById;
    final hash = author == null ? null : _shift.currentHash(author);
    return hash == o.payload['user_hash'] ? null : hash;
  }

  /// Reintenta todo lo que falta, incluso lo rechazado.
  Future<void> retryAll() async {
    await _store.requeue();
    await sync(force: true);
  }

  /// Quita el aviso de lo que llegó después de cerrar el turno.
  Future<void> dismissTooLate(String runId) async {
    await _store.dismissTooLate(runId);
    await _reloadOutbox();
  }

  Future<void> _purge() async {
    final c = _shift.configuration;
    await _store.purge(
      before: _shift.now.subtract(Duration(days: c.settings.retentionDays)),
      currentVersion: c.version,
    );
  }

  /// Relee la cola después de terminar un turno, aunque no haya red.
  Future<void> refreshOutbox() async {
    await _store.writes.flush();
    await _reloadOutbox();
  }

  Future<void> _reloadOutbox() async => outbox.value = await _store.outbox();

  String get lastSyncText => _moment(lastSync.value);
  String get lastDownloadText => _moment(lastDownload.value);
  String _moment(DateTime? d) => d == null ? 'Nunca' : momentText(d, _shift.now);
}
