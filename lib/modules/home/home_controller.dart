import 'package:get/get.dart';

import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/modules/user/user_dialog.dart';
import 'package:production_capture/routes/app_routes.dart';
import 'package:production_capture/services/shift_service.dart';

class HomeController extends GetxController {
  final shift = Get.find<ShiftService>();

  /// Abre un formato; antes pide confirmar quién captura, si está configurado.
  Future<void> open(CaptureFormat f) async {
    if (shift.isFinished(f)) return;
    if (shift.configuration.settings.requirePayrollOnOpen && !await UserDialog.show(f)) return;
    shift.openFormat = f;
    await Get.toNamed<void>(Routes.capture);
  }
}

class HomeBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(HomeController.new);
}
