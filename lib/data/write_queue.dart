import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

typedef WriteTask = Future<void> Function();

/// Escrituras a la base, una tras otra y en el orden en que se hicieron. La
/// pantalla no espera: si una falla se conserva, se reintenta y se avisa.
class WriteQueue {
  final _tasks = <({String? key, WriteTask run})>[];
  Future<void>? _running;
  Timer? _retry;

  /// La última escritura no se pudo hacer (p. ej. la tableta sin espacio).
  final failing = false.obs;

  static const retryAfter = Duration(seconds: 5);

  /// Agrega una escritura. Con la misma [key] que la última en espera, la
  /// reemplaza: de un borrador solo importa lo más reciente.
  void add(WriteTask run, {String? key}) {
    final waiting = _tasks.length > (_running == null ? 0 : 1);
    if (key != null && waiting && _tasks.last.key == key) _tasks.removeLast();
    _tasks.add((key: key, run: run));
    _start();
  }

  void _start() {
    if (_running != null || _tasks.isEmpty) return;
    _retry?.cancel();
    _running = _drain().whenComplete(() {
      _running = null;
      // Lo que se agregó justo al terminar no se queda esperando.
      if (!failing.value) _start();
    });
  }

  Future<void> _drain() async {
    while (_tasks.isNotEmpty) {
      try {
        await _tasks.first.run();
      } catch (e, s) {
        debugPrint('No se pudo guardar en la tableta: $e\n$s');
        failing.value = true;
        _retry?.cancel();
        _retry = Timer(retryAfter, _start);
        return;
      }
      _tasks.removeAt(0);
      failing.value = false;
    }
  }

  /// Espera a que todo lo pendiente quede en disco. Regresa false si no se pudo.
  Future<bool> flush() async {
    _start();
    while (_running != null) {
      await _running;
    }
    return _tasks.isEmpty;
  }

  void dispose() => _retry?.cancel();
}
