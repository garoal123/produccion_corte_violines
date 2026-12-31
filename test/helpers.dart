import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/testing.dart';

import 'package:production_capture/data/local_database.dart';
import 'package:production_capture/data/local_store.dart';
import 'package:production_capture/logic/numbers.dart';
import 'package:production_capture/logic/sap_memory.dart';
import 'package:production_capture/main.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/models/shift_run.dart';
import 'package:production_capture/services/shift_service.dart';
import 'package:production_capture/services/sync_service.dart';
import 'package:production_capture/services/tablet_service.dart';
import 'package:production_capture/sync/http_api.dart';
import 'package:production_capture/sync/network_monitor.dart';
import 'package:production_capture/sync/simulated_api.dart';
import 'package:production_capture/widgets/app_icon.dart';
import 'package:production_capture/widgets/toast.dart';

import 'fake_platform.dart';

Json readDemo(String name) => jsonDecode(File('assets/demo/$name.json').readAsStringSync()) as Json;

/// Hora de la tableta en las pruebas; avanza solo cuando la prueba lo pide.
class TestClock {
  DateTime now = DateTime(2026, 12, 18, 11, 24);
  DateTime call() => now;
}

class FakeNetwork implements NetworkMonitor {
  bool up = true;
  final _changes = StreamController<bool>.broadcast();

  @override
  Future<bool> isUp() async => up;
  @override
  Stream<bool> get changes => _changes.stream;

  void set(bool value) {
    up = value;
    _changes.add(value);
  }
}

class MemorySecrets implements SecretStore {
  String value = '';
  @override
  Future<String> read() async => value;
  @override
  Future<void> write(String v) async => value = v;
}

/// Una tableta de prueba: la base, el servidor simulado y la red sobreviven a
/// [restart], como si se apagara y se volviera a prender.
class TestTablet {
  TestTablet({this.platform, LocalDatabase? on}) : db = on ?? LocalDatabase(NativeDatabase.memory());

  /// Una plataforma como la de la guía; null usa el servidor simulado.
  final FakePlatform? platform;

  final LocalDatabase db;
  final clock = TestClock();
  final network = FakeNetwork();
  final secrets = MemorySecrets();

  /// La configuración que entrega el servidor; una prueba la puede cambiar.
  Json configuration = readDemo('configuration');
  late final api = SimulatedApi(
    read: (name) async => name == 'configuration' ? configuration : readDemo(name),
    delay: Duration.zero,
  );

  late LocalStore store;
  late ShiftService shift;
  late TabletService tablet;
  late SyncService sync;

  /// Con qué servidor «se compiló» la app; una prueba lo puede cambiar.
  late String server = platform == null ? '' : 'plataforma.ejemplo';
  late String key = platform == null ? '' : FakePlatform.key;

  Future<void> start() async {
    store = LocalStore(db);
    tablet = await TabletService(
      store,
      secrets: secrets,
      simulated: api,
      connect: platform == null
          ? HttpApi.new
          : (server, key) => HttpApi(server, key, client: MockClient(platform!.handle)),
    ).load(name: 'Corte 1', server: server, key: key);
    shift = await ShiftService(store, clock: clock.call, matchPayroll: _match).load();
    shift.sampleLabel = RollLabel.fromJson(readDemo('sample_label'));
    sync = await SyncService(shift, tablet, network).load();
  }

  /// Sin calcular la huella, que en las pruebas de pantalla solo las haría lentas.
  static Future<AppUser?> _match(String payroll, List<AppUser> users) async {
    const names = {'20481': 'Ana Torres', '20517': 'Raúl Méndez', '20702': 'Jorge Lara'};
    return users.where((u) => u.name == names[payroll]).firstOrNull;
  }

  /// Vuelve a leer todo de la base, sin nada de lo que había en memoria.
  Future<void> restart() async {
    await store.writes.flush();
    await start();
  }

  /// Con la primera descarga hecha y Ana en la tableta.
  Future<void> prepare({bool sampleShift = true}) async {
    await start();
    await sync.sync();
    if (sampleShift && platform == null) await _seed();
    await restart();
    shift.signIn((await _match('20481', await store.users()))!);
  }

  /// El turno de ejemplo del prototipo: 18 de diciembre, 11:24.
  Future<void> _seed() async {
    final fixture = jsonDecode(File('test/fixtures/shift.json').readAsStringSync()) as Json;
    final c = shift.configuration, day = clock.now;
    for (final MapEntry(key: center, value: formats) in (fixture['records'] as Json).entries) {
      for (final MapEntry(key: formatId, value: list) in (formats as Json).entries) {
        final f = c.formats.firstWhere((f) => f.id == formatId);
        final run = ShiftRun(
          id: newId(),
          workCenterId: center,
          formatId: formatId,
          shiftId: '1',
          date: DateTime(day.year, day.month, day.day),
          configurationVersion: c.version,
          startedAt: DateTime(day.year, day.month, day.day, 6),
        );
        store.startRun(run);
        for (final r in (list as List).cast<Json>()) {
          final minutes = parseTime(r['time'] as String)!;
          final at = DateTime(day.year, day.month, day.day, 0, minutes);
          final equipment =
              f.equipment.isNotEmpty ? f.equipment : c.workCenters.firstWhere((x) => x.id == center).equipment;
          final id = newId();
          api.records[id] = {}; // ya se había enviado
          store.saveRecord(
            run.id,
            CaptureRecord.fromJson({
              ...r,
              'id': id,
              'created_at': at.toIso8601String(),
              'updated_at': at.toIso8601String(),
              'equipment': equipment.first,
              'group': c.groups.first,
            }),
            correction: false,
          );
        }
      }
    }
    for (final s in (fixture['specifications'] as List).cast<Json>()) {
      store.rememberSpecification(SapSpecification.fromJson(s));
    }
  }
}

Future<TestTablet> demoTablet({bool sampleShift = true}) async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true; // cada prueba usa la suya
  final t = TestTablet();
  await t.prepare(sampleShift: sampleShift);
  return t;
}

/// Una tableta conectada a [platform], con Ana dentro.
Future<TestTablet> platformTablet(FakePlatform platform) async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final t = TestTablet(platform: platform);
  await t.prepare();
  return t;
}

Future<ShiftService> demoShift() async => (await demoTablet()).shift;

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
Future<ShiftService> pumpApp(WidgetTester tester, {Size size = const Size(1280, 800), TestTablet? on}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final t = on ?? (await tester.runAsync(demoTablet))!;
  Get
    ..put(t.store)
    ..put(t.shift)
    ..put(t.tablet)
    ..put(t.sync)
    ..put(ToastService());
  await tester.pumpWidget(const ProductionCaptureApp());
  await settle(tester);
  return t.shift;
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

/// Palabras partidas entre dos renglones dentro de [area].
Set<String> brokenWords(WidgetTester tester, Finder area) => {
      for (final p in tester.renderObjectList<RenderParagraph>(find.descendant(of: area, matching: find.byType(RichText))))
        for (final m in RegExp(r'\p{L}{3,}', unicode: true).allMatches(p.text.toPlainText()))
          if ({
                for (final b in p.getBoxesForSelection(TextSelection(baseOffset: m.start, extentOffset: m.end))) b.top.round(),
              }.length >
              1)
            m[0]!,
    };

Future<void> tapText(WidgetTester tester, String text) => tap(tester, find.text(text));
Future<void> tapKey(WidgetTester tester, String key) => tap(tester, find.byKey(ValueKey(key)));

Future<void> type(WidgetTester tester, String keys) async {
  for (final k in keys.split('')) {
    await tapKey(tester, 'key-${k.toLowerCase()}');
  }
}

/// Teclea la nómina en la pantalla de ingreso y toca Entrar.
Future<void> logIn(WidgetTester tester, String payroll) async {
  for (final d in payroll.split('')) {
    await tapKey(tester, 'login-$d');
  }
  await tapKey(tester, 'login-enter');
  await settle(tester);
}

/// Inicio, confirmar persona y captura.
Future<void> openFormat(WidgetTester tester, String id, {String user = 'Ana'}) async {
  await tapKey(tester, 'open-$id');
  if (find.byKey(const ValueKey('module-Módulo 1')).evaluate().isNotEmpty) await tapKey(tester, 'module-Módulo 1');
  await tapText(tester, 'Continuar como $user');
}

Future<void> closeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  Get.reset();
  await tester.pump(const Duration(seconds: 5));
}
