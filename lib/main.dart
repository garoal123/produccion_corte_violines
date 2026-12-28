import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';

import 'package:production_capture/config/environment.dart';
import 'package:production_capture/data/local_database.dart';
import 'package:production_capture/data/local_store.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/routes/app_pages.dart';
import 'package:production_capture/services/device_name.dart';
import 'package:production_capture/services/shift_service.dart';
import 'package:production_capture/services/sync_service.dart';
import 'package:production_capture/services/tablet_service.dart';
import 'package:production_capture/sync/network_monitor.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/toast.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Tableta horizontal, como el artboard «Tableta» (1280 x 800).
  if (!kIsWeb) {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  }
  await registerServices(LocalStore(LocalDatabase()));
  Get.find<SyncService>().start();
  runApp(const ProductionCaptureApp());
}

/// Todo sale de la base local: la app abre igual con red o sin ella.
Future<void> registerServices(LocalStore store) async {
  Get.put(store);
  // Primero el servidor: si cambió, el turno que se lee ya es el del nuevo.
  final tablet = Get.put(await TabletService(store)
      .load(name: await deviceName(), server: Environment.baseUrl, key: Environment.apiKey));
  final shift = Get.put(await ShiftService(store).load());
  final label = jsonDecode(await rootBundle.loadString('assets/demo/sample_label.json')) as Json;
  shift.sampleLabel = RollLabel.fromJson(label);
  Get.put(await SyncService(shift, tablet, DeviceNetworkMonitor()).load());
  Get.put(ToastService());
}

class ProductionCaptureApp extends StatelessWidget {
  const ProductionCaptureApp({super.key});

  @override
  Widget build(BuildContext context) => GetMaterialApp(
        title: 'Producción Corte y Violines',
        debugShowCheckedModeBanner: false,
        theme: appTheme(),
        locale: const Locale('es', 'MX'),
        supportedLocales: const [Locale('es', 'MX'), Locale('es')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        getPages: AppPages.pages,
        initialRoute: AppPages.initial,
        defaultTransition: Transition.fadeIn,
        transitionDuration: const Duration(milliseconds: 180),
        builder: (context, child) => ToastHost(child: child!),
      );
}
