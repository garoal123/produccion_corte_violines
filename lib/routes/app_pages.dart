import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import 'package:production_capture/modules/capture/capture_controller.dart';
import 'package:production_capture/modules/capture/capture_screen.dart';
import 'package:production_capture/modules/home/home_controller.dart';
import 'package:production_capture/modules/home/home_screen.dart';
import 'package:production_capture/routes/app_routes.dart';
import 'package:production_capture/services/shift_service.dart';

abstract final class AppPages {
  static final pages = <GetPage<dynamic>>[
    GetPage(name: Routes.home, page: () => const HomeScreen(), binding: HomeBinding()),
    GetPage(
      name: Routes.capture,
      page: () => const CaptureScreen(),
      binding: CaptureBinding(),
      middlewares: [_RequireFormat()],
    ),
  ];
}

/// Sin formato abierto (p. ej. al recargar en el navegador) regresa al inicio.
class _RequireFormat extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) =>
      Get.find<ShiftService>().openFormat == null ? const RouteSettings(name: Routes.home) : null;
}
