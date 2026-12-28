import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart' show compute;

import 'package:production_capture/models/shift_run.dart';

/// Dígitos de una nómina.
const payrollLength = 5;

/// Busca a quién corresponde una nómina comparándola con las huellas que manda
/// la plataforma (`pbkdf2_sha256$iteraciones$sal$huella`, en hexadecimal).
///
/// Es lento a propósito: se calcula fuera del hilo de la pantalla y una sola
/// vez por cada sal distinta. La plataforma usa la misma para todos.
Future<AppUser?> findByPayroll(String payroll, List<AppUser> users) async {
  final i = await compute(_find, (payroll: payroll, hashes: [for (final u in users) u.payrollHash]));
  return i < 0 ? null : users[i];
}

Future<int> _find(({String payroll, List<String> hashes}) input) async {
  final computed = <String, String>{};
  for (final (i, encoded) in input.hashes.indexed) {
    final parts = encoded.split(r'$');
    if (parts.length != 4 || parts[0] != 'pbkdf2_sha256') continue;
    final [_, iterations, salt, expected] = parts;
    try {
      if ((computed['$iterations\$$salt'] ??= await _derive(input.payroll, int.parse(iterations), salt)) == expected) {
        return i;
      }
    } on FormatException {
      continue; // una huella dañada no impide entrar a los demás
    }
  }
  return -1;
}

Future<String> _derive(String payroll, int iterations, String salt) async {
  final algorithm = Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: iterations, bits: 256);
  final key = await algorithm.deriveKey(secretKey: SecretKey(utf8.encode(payroll)), nonce: _bytes(salt));
  return [for (final b in await key.extractBytes()) b.toRadixString(16).padLeft(2, '0')].join();
}

List<int> _bytes(String hex) {
  if (hex.length.isOdd) throw const FormatException('Sal no válida');
  return [for (var i = 0; i < hex.length; i += 2) int.parse(hex.substring(i, i + 2), radix: 16)];
}
