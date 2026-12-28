import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:production_capture/modules/capture/capture_controller.dart';
import 'package:production_capture/services/sync_service.dart';
import 'package:production_capture/sync/simulated_api.dart';

import 'helpers.dart';

/// Apaga la tableta sin salir de la pantalla y la vuelve a prender.
Future<void> powerCycle(WidgetTester tester, TestTablet t) async {
  await tester.runAsync(t.store.writes.flush);
  await closeApp(tester);
  await tester.runAsync(t.start);
  await pumpApp(tester, on: t);
}

void main() {
  setUpAll(loadFonts);

  testWidgets('se apaga a media captura y retoma en el mismo dato', (tester) async {
    final t = (await tester.runAsync(demoTablet))!;
    await pumpApp(tester, on: t);
    await openFormat(tester, 'cutting_production');
    await type(tester, 'R-7');
    await tapText(tester, 'Ocultar');
    await tapKey(tester, 'tab-production');
    final id = Get.find<CaptureController>().record.id;

    await powerCycle(tester, t);
    expect(find.text('Teclea tu nómina'), findsOneWidget);
    await logIn(tester, '20481');
    final c = Get.find<CaptureController>();
    expect(c.record.id, id);
    expect(c.record.value('roll_folio'), 'R-7');
    expect(c.sectionId, 'production');
    await closeApp(tester);
  });

  testWidgets('también retoma una corrección a medias', (tester) async {
    final t = (await tester.runAsync(demoTablet))!;
    await pumpApp(tester, on: t);
    await openFormat(tester, 'cutting_production');
    await tapText(tester, 'Ocultar');
    await tapText(tester, 'Rollo R-24117');
    await tapKey(tester, 'field-input_kg');
    await type(tester, '1');

    await powerCycle(tester, t);
    await logIn(tester, '20481');
    final c = Get.find<CaptureController>();
    expect(c.isNew, isFalse);
    expect(c.record.value('input_kg'), '182.51');
    expect(c.saved.first.value('input_kg'), '182.5');
    await tapText(tester, 'Descartar');
    expect(c.record.value('input_kg'), '182.5');
    expect(t.shift.correctionOf(c.format), isNull);
    await closeApp(tester);
  });

  testWidgets('primera vez: sin red avisa; con red descarga y pide entrar', (tester) async {
    final t = TestTablet()..api.failure.value = SimulatedFailure.offline;
    await tester.runAsync(t.start);
    await pumpApp(tester, on: t);
    expect(find.text('Prepara esta tableta'), findsOneWidget);
    await tapKey(tester, 'setup-start');
    expect(find.textContaining('Falta el nombre'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('setup-name')), 'Corte 1');
    await tapKey(tester, 'setup-start');
    await settle(tester);
    expect(find.textContaining('Sin conexión con el servidor'), findsOneWidget);

    t.api.failure.value = SimulatedFailure.none;
    await tapKey(tester, 'setup-start');
    await settle(tester);
    expect(find.text('Teclea tu nómina'), findsOneWidget);
    await logIn(tester, '20481');
    expect(find.text('Buenos días, Ana'), findsOneWidget);
    expect(find.textContaining('Corte 1 · Atlacomulco · Servidor simulado'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('terminar sin red queda pendiente y el inicio lo muestra', (tester) async {
    final t = (await tester.runAsync(demoTablet))!;
    t.network.up = false;
    await tester.runAsync(t.sync.sync);
    await pumpApp(tester, on: t);
    expect(find.text('Sin conexión'), findsOneWidget);
    expect(find.text('11:24'), findsOneWidget); // última sincronización
    await openFormat(tester, 'cutting_production');
    await tapText(tester, 'Ocultar');
    await tapText(tester, 'Terminar turno');
    expect(find.textContaining('se envía solo cuando vuelva'), findsOneWidget);
    await tapText(tester, 'Terminar y enviar a la plataforma');
    await settle(tester);
    expect(find.text('Pendiente de sincronizar'), findsOneWidget);
    expect(find.text('Sin conexión · 1 por enviar'), findsOneWidget);

    await tapKey(tester, 'connection');
    expect(find.textContaining('Turno 1 del 18 dic · 2 registros'), findsOneWidget);
    t.network.up = true;
    await tapKey(tester, 'simulate-serverError');
    await settle(tester);
    expect(find.textContaining('El servidor no está disponible'), findsOneWidget);
    await tapKey(tester, 'simulate-none');
    await tapKey(tester, 'sync-now');
    await settle(tester);
    expect(find.textContaining('Enviado 11:24'), findsOneWidget);
    expect(t.sync.status.value, ConnectionStatus.online);
    await closeApp(tester);
  });

  testWidgets('un turno anterior sin terminar se avisa en su tarjeta', (tester) async {
    final t = (await tester.runAsync(demoTablet))!;
    t.clock.now = DateTime(2026, 12, 18, 14, 30);
    await pumpApp(tester, on: t);
    expect(find.text('Turno 1 del 18 dic sin terminar'), findsWidgets);
    await openFormat(tester, 'cutting_production');
    expect(find.textContaining('Turno 1 del 18 dic · 2 rollos'), findsOneWidget);
    await closeApp(tester);
  });

  for (final size in const [Size(1280, 800), Size(1024, 768)]) {
    testWidgets('las pantallas nuevas caben a ${size.width}x${size.height}', (tester) async {
      final t = (await tester.runAsync(demoTablet))!;
      t.network.up = false;
      await tester.runAsync(t.sync.sync);
      await pumpApp(tester, on: t, size: size);
      await openFormat(tester, 'cutting_production');
      await tapText(tester, 'Ocultar');
      await tapText(tester, 'Terminar turno');
      await tapText(tester, 'Terminar y enviar a la plataforma');
      await tapKey(tester, 'connection');
      await tapText(tester, 'Configurar tableta');
      await settle(tester);
      expect(find.text('Datos de la tableta'), findsOneWidget);
      await tapText(tester, 'Cancelar');
      await closeApp(tester);
    });
  }
}
