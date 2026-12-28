import 'package:get/get.dart';

import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/modules/user/user_dialog.dart';
import 'package:production_capture/routes/app_routes.dart';
import 'package:production_capture/services/shift_service.dart';
import 'package:production_capture/services/sync_service.dart';
import 'package:production_capture/services/tablet_service.dart';

class HomeController extends GetxController {
  final shift = Get.find<ShiftService>();
  final sync = Get.find<SyncService>();
  final tablet = Get.find<TabletService>();

  /// Si la app se cerró a media captura, vuelve ahí. No confirma quién captura:
  /// acaba de ingresar.
  @override
  void onReady() {
    super.onReady();
    final f = shift.takeInterrupted();
    if (f != null) _capture(f);
  }

  /// Abre un formato; antes pide confirmar quién captura, si está configurado.
  Future<void> open(CaptureFormat f) async {
    if (shift.isFinished(f)) return;
    final ask = shift.configuration.settings.requirePayrollOnOpen || !shift.userAuthorized;
    if (ask && !await UserDialog.show(f)) return;
    await _capture(f);
  }

  Future<void> _capture(CaptureFormat f) async {
    shift.openCapture(f);
    await Get.toNamed<void>(Routes.capture);
  }
}

class HomeBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(HomeController.new);
}
