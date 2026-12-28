import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:production_capture/main.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/services/shift_service.dart';
import 'package:production_capture/widgets/app_icon.dart';
import 'package:production_capture/widgets/toast.dart';

Json readDemo(String name) => jsonDecode(File('assets/demo/$name.json').readAsStringSync()) as Json;

ShiftService demoShift() => ShiftService()..loadFrom(readDemo('configuration'), readDemo('shift'));

CaptureFormat formatOf(ShiftService s, String id) => s.configuration.formats.firstWhere((f) => f.id == id);

/// Con la fuente real, los anchos de texto son los de la tableta.
Future<void> loadFonts() async {
  final loader = FontLoader('Nunito Sans');
  for (final w in [400, 600, 700]) {
    final bytes = File('assets/fonts/NunitoSans-$w.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

/// Abre la app a 1280 x 800, el tamaño del artboard.
Future<ShiftService> pumpApp(WidgetTester tester, {Size size = const Size(1280, 800)}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final shift = Get.put(demoShift());
  Get.put(ToastService());
  await tester.pumpWidget(const ProductionCaptureApp());
  await settle(tester);
  return shift;
}

/// El cursor del teclado parpadea sin fin: no se puede usar pumpAndSettle.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

Future<void> tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f.first);
  await tester.pump();
  await tester.tap(f.first);
  await settle(tester);
}

Finder icon(IconShape shape) => find.byWidgetPredicate((w) => w is AppIcon && w.shape == shape);

Future<void> tapText(WidgetTester tester, String text) => tap(tester, find.text(text));
Future<void> tapKey(WidgetTester tester, String key) => tap(tester, find.byKey(ValueKey(key)));

Future<void> type(WidgetTester tester, String keys) async {
  for (final k in keys.split('')) {
    await tapKey(tester, 'key-${k.toLowerCase()}');
  }
}

/// Inicio, confirmar persona y captura.
Future<void> openFormat(WidgetTester tester, String id, {String user = 'Ana'}) async {
  await tapKey(tester, 'open-$id');
  await tapText(tester, 'Continuar como $user');
}

Future<void> closeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  Get.reset();
  await tester.pump(const Duration(seconds: 5));
}
