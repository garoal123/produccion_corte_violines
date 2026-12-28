import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:production_capture/config/environment.dart';

const _channel = MethodChannel('produccion/device');

/// Nombre que tiene la tableta en Ajustes › Acerca del dispositivo, igual que en
/// Auditorías integrales, salvo que se fije al compilar. Solo es para mostrarlo.
/// Vacío si no se puede leer (web, pruebas).
Future<String> deviceName() async {
  if (Environment.deviceName.isNotEmpty) return Environment.deviceName;
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return '';
  try {
    return (await _channel.invokeMethod<String>('name'))?.trim() ?? '';
  } catch (_) {
    return '';
  }
}
