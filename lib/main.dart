import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';

import 'package:production_capture/routes/app_pages.dart';
import 'package:production_capture/routes/app_routes.dart';
import 'package:production_capture/services/shift_service.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/toast.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Tableta horizontal, como el artboard «Tableta» (1280 x 800).
  if (!kIsWeb) {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  }
  Get.put(await ShiftService().load());
  Get.put(ToastService());
  runApp(const ProductionCaptureApp());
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
        initialRoute: Routes.home,
        defaultTransition: Transition.fadeIn,
        transitionDuration: const Duration(milliseconds: 180),
        builder: (context, child) => ToastHost(child: child!),
      );
}
