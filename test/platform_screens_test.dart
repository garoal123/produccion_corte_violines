import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:production_capture/modules/capture/capture_controller.dart';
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
}
