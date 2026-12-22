import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/common.dart';

/// Terminar turno: confirmación antes de cerrar el formato.
class FinishDialog extends StatelessWidget {
  const FinishDialog({super.key, required this.formatName, required this.savedText, required this.message});

  final String formatName;
  final String savedText;
  final String message;

  static Future<bool> show({required String formatName, required String savedText, required String message}) async =>
      await Get.dialog<bool>(
        FinishDialog(formatName: formatName, savedText: savedText, message: message),
        barrierDismissible: false,
        barrierColor: AppColors.scrim,
      ) ??
      false;

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          width: 560,
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              Text('¿Terminar el turno de $formatName?',
                  style: appText(22, 28, weight: w700, color: AppColors.navy)),
              Text.rich(
                TextSpan(children: [
                  const TextSpan(text: 'Se guardaron '),
                  TextSpan(text: savedText, style: const TextStyle(fontWeight: w700)),
                  TextSpan(text: '. $message'),
                ]),
                style: appText(15, 22),
              ),
              Wrap(alignment: WrapAlignment.end, spacing: 12, runSpacing: 12, children: [
                AppButton('Cancelar', tone: ButtonTone.danger, onTap: () => Get.back<bool>(result: false)),
                AppButton('Terminar y enviar a la plataforma', onTap: () => Get.back<bool>(result: true)),
              ]),
            ],
          ),
        ),
      );
}
