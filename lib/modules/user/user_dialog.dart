import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:production_capture/logic/payroll_hash.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/models/shift_run.dart';
import 'package:production_capture/routes/app_routes.dart';
import 'package:production_capture/services/shift_service.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/app_icon.dart';
import 'package:production_capture/widgets/common.dart';
import 'package:production_capture/widgets/key_button.dart';
import 'package:production_capture/widgets/toast.dart';

/// Usuario: confirmar quién captura o cambiar de persona con su nómina
/// completa. Lo tecleado se borra al cerrar; nunca se guarda ni se muestra.
class UserDialog extends StatefulWidget {
  const UserDialog({super.key, this.format});

  /// Formato que se va a abrir; null si solo se cambia de persona.
  final CaptureFormat? format;

  /// true si alguien quedó confirmado para capturar.
  static Future<bool> show([CaptureFormat? format]) async =>
      await Get.dialog<bool>(UserDialog(format: format), barrierDismissible: false, barrierColor: AppColors.scrim) ??
      false;

  @override
  State<UserDialog> createState() => _UserDialogState();
}

class _UserDialogState extends State<UserDialog> {
  final _shift = Get.find<ShiftService>();
  String _typed = '';

  /// La persona de la nómina tecleada, cuando ya se comprobó.
  AppUser? _match;

  /// Comparar la huella tarda un momento, a propósito.
  bool _checking = false;

  Future<void> _type(String typed) async {
    setState(() {
      _typed = typed;
      _match = null;
      _checking = typed.length == payrollLength;
    });
    if (!_checking) return;
    final match = await _shift.userByPayroll(typed);
    if (!mounted || _typed != typed) return; // ya se borró o se cerró
    setState(() {
      _match = match;
      _checking = false;
    });
  }

  void _enter() {
    final match = _match;
    if (match == null) return;
    if (_refused(match)) return;
    _shift.signIn(match);
    ToastService.to.show('Ahora captura ${match.name}.');
    Get.back<bool>(result: true);
  }

  /// La plataforma dice quién captura cada formato.
  bool _refused(AppUser u) {
    final f = widget.format;
    if (f == null || _shift.canCapture(f, u)) return false;
    ToastService.to.show('Esa nómina no tiene permiso para capturar ${f.shortName}.', error: true);
    return true;
  }

  void _signOut() {
    Get.back<bool>(result: false);
    _shift.signOut();
    Get.offAllNamed<void>(Routes.login);
  }

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: AppColors.card,
        clipBehavior: Clip.antiAlias,
        insetPadding: const EdgeInsets.all(24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: SizedBox(
          width: 920,
          child: SingleChildScrollView(
            child: IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(child: Padding(padding: const EdgeInsets.all(32), child: _current())),
                const VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
                Expanded(
                  child: ColoredBox(
                    color: AppColors.muted,
                    child: Padding(padding: const EdgeInsets.all(32), child: _change()),
                  ),
                ),
              ]),
            ),
          ),
        ),
      );

  Widget _title(String text) => Text(text, style: appText(22, 28, weight: w700, color: AppColors.navy));

  Widget _current() {
    final user = _shift.userAuthorized ? _shift.user.value : null;
    final f = widget.format;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _title(f == null ? 'Usuario de la tableta' : '¿Quién captura ${f.shortName}?'),
      const SizedBox(height: 16),
      Text(
        user == null
            ? 'Teclea tu número de nómina para entrar. Funciona aunque la tableta no tenga conexión.'
            : f == null
            ? 'Cambia de operador sin terminar el turno: los registros quedan a nombre de quien los captura.'
            : 'Confirma que sigues tú o cambia de operador con su número de nómina antes de empezar.',
        style: appText(15, 22),
      ),
      if (user != null) ...[
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.muted,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.navy, width: 2),
        ),
        child: Row(children: [
          Avatar(user.initials, size: 64, fontSize: 22, color: AppColors.navy),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(user.name, style: appText(20, 26, weight: w700, color: AppColors.navy)),
              Text('${user.role} · sesión activa en esta tableta', style: appText(14, 20, weight: w600)),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      AppButton('Continuar como ${user.firstName}',
          tone: ButtonTone.success,
          expand: true,
          onTap: () => _refused(user) ? null : Get.back<bool>(result: true)),
      ],
      const SizedBox(height: 16),
      CustomPaint(
        foregroundPainter: const DashedBorderPainter(BorderSide(color: AppColors.borderStrong, width: 2), 14),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 4, children: [
            Text('Por seguridad', style: appText(15, 20, weight: w700, color: AppColors.navy)),
            Text(
              'La tableta no guarda ni muestra números de nómina anteriores. Para cambiar de operador siempre se '
              'teclea la nómina completa.',
              style: appText(14, 20),
            ),
          ]),
        ),
      ),
      const SizedBox(height: 16),
      const Spacer(),
      Wrap(spacing: 12, runSpacing: 12, children: [
        AppButton('Cancelar', tone: ButtonTone.danger, onTap: () => Get.back<bool>(result: false)),
        // Durante una captura no: habría que salir de ella.
        if (f == null && _shift.openFormat == null)
          AppButton('Cerrar sesión', tone: ButtonTone.outline, onTap: _signOut),
      ]),
    ]);
  }

  Widget _change() {
    final complete = _typed.length == payrollLength;
    final (message, color) = !complete
        ? (
            _typed.isEmpty
                ? 'Teclea los $payrollLength dígitos de tu nómina'
                : '${_typed.length} de $payrollLength dígitos',
            AppColors.ink
          )
        : _checking
            ? ('Comprobando…', AppColors.ink)
        : _match != null
            ? ('Nómina válida: toca Entrar', AppColors.ok)
            : ('Nómina no válida para esta tableta', AppColors.error);
    Widget digit(String d) =>
        KeyButton(d, complete ? null : () => _type(_typed + d), key: ValueKey('payroll-$d'));
    final keys = [
      for (var i = 1; i <= 9; i++) digit('$i'),
      KeyButton('⌫', _typed.isEmpty ? null : () => _type(_typed.substring(0, _typed.length - 1)),
          tone: KeyTone.function, icon: AppIcons.backspace, semantics: 'Borrar'),
      digit('0'),
      KeyButton('Entrar', _match == null ? null : _enter,
          key: const ValueKey('payroll-enter'), tone: KeyTone.confirm, fontSize: 18),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _title('Cambiar de usuario'),
      const SizedBox(height: 16),
      Text('Quien captura teclea su número de nómina. Los dígitos se ocultan mientras escribe.',
          style: appText(15, 22)),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.violet, width: 2),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Número de nómina', style: appText(13, 18, weight: w700, color: AppColors.navy)),
          SizedBox(
            height: 44,
            child: Row(spacing: 10, children: [
              for (var i = 0; i < (_typed.isEmpty ? payrollLength : _typed.length); i++)
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _typed.isEmpty ? null : AppColors.navy,
                    border: Border.all(color: AppColors.navy, width: 2),
                  ),
                ),
            ]),
          ),
          Text(message, style: appText(14, 20, weight: w700, color: color)),
        ]),
      ),
      const SizedBox(height: 16),
      Center(
        child: SizedBox(
          width: 76 * 3 + 16,
          child: Column(spacing: 8, children: [
            for (var r = 0; r < 4; r++)
              Row(spacing: 8, children: [
                for (var c = 0; c < 3; c++) SizedBox.square(dimension: 76, child: keys[r * 3 + c]),
              ]),
          ]),
        ),
      ),
    ]);
  }
}
