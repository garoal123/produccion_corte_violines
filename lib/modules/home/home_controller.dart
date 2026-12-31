import 'package:get/get.dart';

import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/modules/home/equipment_dialog.dart';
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
    if (f != null && shift.canCapture(f, shift.user.value!)) _capture(f, shift.moduleOf(f));
  }

  /// Abre un formato; antes pide confirmar quién captura, si está configurado.
  Future<void> open(CaptureFormat f) async {
    var module = '';
    if (f.runPerEquipment) {
      final options = shift.equipmentFor(f), chosen = shift.equipment.value;
      if (options.isEmpty) return;
      final known = options.contains(chosen) ? chosen : options.length == 1 ? options.single : null;
      module = known ?? await EquipmentDialog.show(f) ?? '';
      if (module.isEmpty || (shift.runOf(f, module: module)?.isFinished ?? false)) return;
    } else if (shift.isFinished(f)) {
      return;
    }
    final ask = shift.configuration.settings.requirePayrollOnOpen ||
        !shift.userAuthorized ||
        !shift.canCapture(f, shift.user.value!);
    if (ask && !await UserDialog.show(f)) return;
    await _capture(f, module);
  }

  Future<void> _capture(CaptureFormat f, String module) async {
    shift.openCapture(f, module: module);
    await Get.toNamed<void>(Routes.capture);
  }
}

class HomeBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(HomeController.new);
}
