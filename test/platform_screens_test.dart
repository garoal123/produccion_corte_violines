import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/modules/capture/capture_controller.dart';
import 'package:production_capture/routes/app_routes.dart';
import 'package:production_capture/sync/production_api.dart';
import 'package:production_capture/widgets/app_icon.dart';

import 'fake_platform.dart';
import 'helpers.dart';

/// Las pantallas con los formatos que manda la plataforma.
void main() {
  setUpAll(loadFonts);
  tearDown(Get.reset);

  for (final size in const [Size(1280, 800), Size(1024, 768)]) {
    testWidgets('los formatos de la plataforma caben a ${size.width}x${size.height}', (tester) async {
      final t = (await tester.runAsync(() => platformTablet(FakePlatform())))!;
      final shift = await pumpApp(tester, size: size, on: t);
      var opened = 0;
      for (final center in shift.configuration.workCenters) {
        await tapText(tester, center.name);
        for (final f in shift.formats) {
          await openFormat(tester, f.id);
          opened++;
          for (final s in Get.find<CaptureController>().sections) {
            await tapKey(tester, 'tab-${s.id}');
          }
          await tap(tester, icon(AppIcons.home));
        }
      }
      expect(opened, 12);
      await closeApp(tester);
    });
  }

  testWidgets('conectar: pide dirección válida y clave; el simulado no se mezcla', (tester) async {
    final p = FakePlatform();
    final t = TestTablet(platform: p);
    await tester.runAsync(() async {
      await t.start();
      await t.tablet.save(name: 'Corte 1', server: simulatedServer);
      await t.sync.sync();
      final s = t.shift..signIn(t.shift.authorizedUsers.first);
      final f = formatOf(s, 'cutting_production');
      s
        ..openCapture(f)
        ..save(f, CaptureRecord())
        ..closeCapture(f);
      await t.sync.refreshOutbox();
    });
    expect(t.sync.unsent, 1);
    await pumpApp(tester, on: t);
    Get.toNamed<void>(Routes.setup);
    await settle(tester);

    Future<void> connect(String server, String key) async {
      await tester.enterText(find.byKey(const ValueKey('setup-server')), server);
      await tester.enterText(find.byKey(const ValueKey('setup-key')), key);
      await tester.runAsync(() async {
        await tapKey(tester, 'setup-start');
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await settle(tester);
    }

    await connect('http://plataforma.ejemplo', 'x');
    expect(find.textContaining('https'), findsWidgets);
    await connect('plataforma.ejemplo', '');
    expect(find.textContaining('Falta la clave'), findsOneWidget);
    await connect('plataforma.ejemplo', 'EQUIVOCADA');
    expect(t.tablet.isSimulated, isTrue); // sigue como estaba
    expect(t.sync.unsent, 1);
    expect(find.textContaining('no es válida.'), findsOneWidget);
    expect(find.textContaining('no es válida..'), findsNothing);

    await connect('plataforma.ejemplo', FakePlatform.key);
    expect(find.text('Teclea tu nómina'), findsOneWidget);
    expect(t.shift.configuration.formats, hasLength(12));
    expect(p.syncs, isEmpty); // lo capturado en el simulado no salió
    expect(t.sync.unsent, 0);

    // Con algo por enviar no se cambia de servidor.
    t.network.up = false;
    await tester.runAsync(() async {
      final s = t.shift..selectWorkCenter('corte');
      s.signIn(s.authorizedUsers.first);
      final f = formatOf(s, '1-corte');
      s
        ..openCapture(f)
        ..save(f, CaptureRecord())
        ..closeCapture(f);
      await t.sync.refreshOutbox();
    });
    Get.toNamed<void>(Routes.setup);
    await settle(tester);
    await connect('otra.ejemplo', 'CLAVE');
    expect(find.textContaining('por enviar al servidor anterior'), findsOneWidget);
    expect(t.tablet.server.value, 'plataforma.ejemplo');
    await closeApp(tester);
  });
}
