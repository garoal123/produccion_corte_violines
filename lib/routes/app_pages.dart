import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import 'package:production_capture/modules/capture/capture_controller.dart';
import 'package:production_capture/modules/capture/capture_screen.dart';
import 'package:production_capture/modules/home/home_controller.dart';
import 'package:production_capture/modules/home/home_screen.dart';
import 'package:production_capture/modules/login/login_screen.dart';
import 'package:production_capture/modules/setup/setup_screen.dart';
import 'package:production_capture/routes/app_routes.dart';
import 'package:production_capture/services/shift_service.dart';
import 'package:production_capture/services/tablet_service.dart';

abstract final class AppPages {
  /// Sin nombre, servidor o primera descarga, se empieza por configurarla;
  /// después, por ingresar.
  static String get initial {
    final shift = Get.find<ShiftService>();
    if (!Get.find<TabletService>().isConfigured || !shift.isReady) return Routes.setup;
    return shift.user.value == null ? Routes.login : Routes.home;
  }

  static final pages = <GetPage<dynamic>>[
    GetPage(name: Routes.home, page: () => const HomeScreen(), binding: HomeBinding(), middlewares: [_RequireUser()]),
    GetPage(name: Routes.login, page: () => const LoginScreen()),
    GetPage(name: Routes.setup, page: () => const SetupScreen()),
    GetPage(
      name: Routes.capture,
      page: () => const CaptureScreen(),
      binding: CaptureBinding(),
      middlewares: [_RequireFormat()],
    ),
  ];
}

/// Nadie llega al inicio sin ingresar.
class _RequireUser extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) =>
      AppPages.initial == Routes.home ? null : RouteSettings(name: AppPages.initial);
}

/// Sin formato abierto (p. ej. al recargar en el navegador) regresa al inicio.
class _RequireFormat extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) =>
      Get.find<ShiftService>().openFormat == null ? const RouteSettings(name: Routes.home) : null;
}
