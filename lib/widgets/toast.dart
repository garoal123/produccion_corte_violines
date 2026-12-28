import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:production_capture/data/local_store.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/app_icon.dart';

/// Aviso breve al pie de la pantalla. Se conserva al cambiar de ruta.
class ToastService extends GetxService {
  static ToastService get to => Get.find();

  final message = ''.obs;
  final isError = false.obs;
  Timer? _timer;

  void show(String text, {bool error = false}) {
    message.value = text;
    isError.value = error;
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 3500), () => message.value = '');
  }

  @override
  void onClose() {
    _timer?.cancel();
    super.onClose();
  }
}

class ToastHost extends StatelessWidget {
  const ToastHost({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(children: [
        child,
        const _StorageAlert(),
        Positioned(
          left: 0,
          right: 0,
          bottom: 96,
          child: IgnorePointer(
            child: Obx(() {
              final t = ToastService.to;
              if (t.message.value.isEmpty) return const SizedBox.shrink();
              final error = t.isError.value;
              return Center(
                child: Material(
                  type: MaterialType.transparency,
                  child: Container(
                    key: const ValueKey('toast'),
                    constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .9),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.navyDeep,
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: AppShadows.raised,
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      AppIcon(AppIcons.check.withStroke(2.6),
                          size: 18, color: error ? AppColors.onNavyError : AppColors.onNavyOk),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(t.message.value, style: appText(15, 21, weight: w600, color: Colors.white)),
                      ),
                    ]),
                  ),
                ),
              );
            }),
          ),
        ),
      ]);
}

/// Aviso fijo mientras la tableta no pueda escribir en su base local.
class _StorageAlert extends StatelessWidget {
  const _StorageAlert();

  @override
  Widget build(BuildContext context) => Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: Obx(() {
          if (!Get.find<LocalStore>().writes.failing.value) return const SizedBox.shrink();
          return Material(
            color: AppColors.danger,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Text(
                'La tableta no está guardando lo capturado. No cierres la app: se sigue intentando. Avisa a sistemas; '
                'puede que falte espacio.',
                textAlign: TextAlign.center,
                style: appText(15, 21, weight: w700, color: Colors.white),
              ),
            ),
          );
        }),
      );
}
