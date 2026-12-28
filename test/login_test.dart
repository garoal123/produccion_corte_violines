import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:production_capture/services/sync_service.dart';

import 'fake_platform.dart';
import 'helpers.dart';

const _offline = 'Sin conexión: esta nómina no está guardada en la tableta. '
    'Conecta la tableta a la red para ingresar por primera vez.';

/// La tableta lista y sin nadie dentro.
Future<TestTablet> _openLogin(WidgetTester tester, {bool online = true, Size size = const Size(1280, 800)}) async {
  final t = (await tester.runAsync(demoTablet))!;
  t.shift.signOut();
  t.network.up = online;
  await tester.runAsync(t.sync.sync);
  await pumpApp(tester, on: t, size: size);
  return t;
}

void main() {
  setUpAll(loadFonts);

  testWidgets('ingresa sin red y no muestra lo tecleado', (tester) async {
    final t = await _openLogin(tester, online: false);
    expect(find.text('Sin conexión'), findsOneWidget);
    expect(find.text('Turno 1 · 06:00–14:00'), findsOneWidget);
    expect(find.text('viernes 18 dic 2026 · 11:24'), findsOneWidget);
    for (final d in '20517'.split('')) {
      await tapKey(tester, 'login-$d');
    }
    expect(find.textContaining('20517'), findsNothing);
    expect(find.byKey(const ValueKey('login-dot-4')), findsOneWidget);
    await tapKey(tester, 'login-enter');
    await settle(tester);
    expect(t.shift.user.value!.name, 'Raúl Méndez');
    expect(find.text('Buenos días, Raúl'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('una nómina que no está explica por qué, con red y sin ella', (tester) async {
    final t = await _openLogin(tester);
    await logIn(tester, '20418');
    expect(find.text('No encontramos esa nómina. Revísala e inténtalo de nuevo.'), findsOneWidget);
    expect(t.shift.user.value, isNull);

    // Al teclear se quita el aviso.
    await tapKey(tester, 'login-back');
    expect(find.textContaining('No encontramos'), findsNothing);

    t.network.up = false;
    await tester.runAsync(t.sync.sync);
    await settle(tester);
    await logIn(tester, '8');
    expect(find.text(_offline), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('con red, encuentra a quien se dio de alta después de la descarga', (tester) async {
    final t = await _openLogin(tester);
    final users = t.shift.authorizedUsers;
    await tester.runAsync(() => t.shift.applyUsers([for (final u in users) if (u.name != 'Raúl Méndez') u]));
    expect(t.sync.status.value, ConnectionStatus.online);
    await logIn(tester, '20517');
    expect(find.text('Buenos días, Raúl'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('la nómina es de 5 dígitos: con menos no entra y no acepta más', (tester) async {
    final t = await _openLogin(tester);
    await logIn(tester, '2048');
    expect(t.shift.user.value, isNull);
    expect(find.textContaining('No encontramos'), findsNothing);
    await tapKey(tester, 'login-1');
    await tapKey(tester, 'login-9');
    expect(find.byKey(const ValueKey('login-dot-4')), findsOneWidget);
    expect(find.byKey(const ValueKey('login-dot-5')), findsNothing);
    await tapKey(tester, 'login-enter');
    await settle(tester);
    expect(find.text('Buenos días, Ana'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('cerrar sesión regresa al ingreso; durante una captura no se ofrece', (tester) async {
    final shift = await pumpApp(tester);
    await openFormat(tester, 'cutting_production');
    await tapText(tester, 'Ocultar');
    await tapText(tester, 'Ana Torres');
    expect(find.text('Usuario de la tableta'), findsOneWidget);
    expect(find.text('Cerrar sesión'), findsNothing);
    await tapText(tester, 'Cancelar');
    await tester.binding.handlePopRoute();
    await settle(tester);

    await tapText(tester, 'Ana Torres');
    await tapText(tester, 'Cerrar sesión');
    await settle(tester);
    expect(shift.user.value, isNull);
    expect(find.text('Teclea tu nómina'), findsOneWidget);
    expect(shift.recordsOf(formatOf(shift, 'cutting_production')), hasLength(2));
    await closeApp(tester);
  });

  testWidgets('las nóminas de ejemplo solo salen con el servidor simulado', (tester) async {
    await _openLogin(tester);
    expect(find.text('Modo demostración:'), findsOneWidget);
    await tapKey(tester, 'demo-20481');
    expect(find.byKey(const ValueKey('login-dot-4')), findsOneWidget);
    await closeApp(tester);

    final real = (await tester.runAsync(() => platformTablet(FakePlatform())))!;
    real.shift.signOut();
    await pumpApp(tester, on: real);
    expect(find.text('Teclea tu nómina'), findsOneWidget);
    expect(find.text('Modo demostración:'), findsNothing);
    await closeApp(tester);
  });

  testWidgets('cabe a 1024 x 768', (tester) async {
    await _openLogin(tester, size: const Size(1024, 768));
    await logIn(tester, '20481');
    expect(find.text('Buenos días, Ana'), findsOneWidget);
    await closeApp(tester);
  });
}

