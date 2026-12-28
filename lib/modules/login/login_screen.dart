import 'dart:async';

import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:production_capture/logic/dates.dart';
import 'package:production_capture/logic/payroll_hash.dart';
import 'package:production_capture/models/shift_run.dart';
import 'package:production_capture/modules/sync/sync_dialog.dart';
import 'package:production_capture/routes/app_routes.dart';
import 'package:production_capture/services/shift_service.dart';
import 'package:production_capture/services/sync_service.dart';
import 'package:production_capture/services/tablet_service.dart';
import 'package:production_capture/sync/simulated_api.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/app_icon.dart';
import 'package:production_capture/widgets/common.dart';
import 'package:production_capture/widgets/key_button.dart';

/// Ingreso por nómina (diseño «Ingreso · Producción Corte y Violines»). Se
/// compara con las huellas de la tableta, así que funciona sin red. Lo tecleado
/// no se guarda ni se muestra.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const _width = 560.0, _key = 92.0, _gap = 12.0;

  /// Lo más que se espera al servidor por si la persona es nueva.
  static const _refreshLimit = Duration(seconds: 5);

  final _shift = Get.find<ShiftService>();
  final _sync = Get.find<SyncService>();
  final _tablet = Get.find<TabletService>();

  String _typed = '';
  String _error = '';
  bool _checking = false;

  bool get _online => _sync.status.value == ConnectionStatus.online;

  void _type(String typed) {
    if (_checking || typed.length > payrollLength) return;
    setState(() {
      _typed = typed;
      _error = '';
    });
  }

  Future<void> _enter() async {
    if (_typed.length != payrollLength || _checking) return;
    setState(() {
      _checking = true;
      _error = '';
    });
    AppUser? user;
    try {
      user = await _shift.userByPayroll(_typed) ?? await _findNew(_typed);
    } finally {
      if (mounted) {
        setState(() {
          _checking = false;
          if (user == null) {
            _error = _whyNot();
          }
        });
      }
    }
    if (user == null || !mounted) return;
    _shift.signIn(user);
    await Get.offAllNamed<void>(Routes.home);
  }

  String _whyNot() {
    if (!_shift.isReady) {
      final problem = _sync.problem.value;
      return 'Todavía no se puede entrar. ${problem.isEmpty ? 'Se está descargando la configuración' : problem}.';
    }
    return _online
        ? 'No encontramos esa nómina. Revísala e inténtalo de nuevo.'
        : '${_sync.status.value.label}: esta nómina no está guardada en la tableta. '
            'Conecta la tableta a la red para ingresar por primera vez.';
  }

  /// Con red, puede ser alguien que se dio de alta después de la última
  /// descarga: se actualiza la lista antes de decir que no existe. Si falta la
  /// primera descarga, siempre se intenta.
  Future<AppUser?> _findNew(String payroll) async {
    if (_shift.isReady && !_online && !_sync.syncing.value) return null;
    Set<String> hashes() => {for (final u in _shift.authorizedUsers) u.payrollHash};
    final before = hashes();
    await _sync.sync(force: true).timeout(_refreshLimit, onTimeout: () {});
    return setEquals(before, hashes()) ? null : _shift.userByPayroll(payroll);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.page,
        body: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: _side()),
          Expanded(
            child: SafeArea(
              left: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
                // En una pantalla menor que la del diseño se reduce completo.
                child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: _payroll())),
              ),
            ),
          ),
        ]),
      );

  // ---- lado azul ----

  Widget _side() => ColoredBox(
        color: AppColors.navy,
        child: SafeArea(
          right: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(56, 40, 48, 40),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(spacing: 16, children: [
                const AppIcon(AppIcons.factory, size: 34, color: AppColors.inkNav),
                Flexible(
                  child: Text('MAGNERACOA · APP DE CAPTURA',
                      style: appText(15, 22, weight: w700, color: AppColors.inkNav).copyWith(letterSpacing: 1.2)),
                ),
              ]),
              const SizedBox(height: 40),
              Text('Producción\nCorte y Violines', style: appText(44, 51, weight: w700, color: Colors.white)),
              const SizedBox(height: 28),
              Text(
                'Ingresa tu número de nómina para capturar la producción y las inspecciones de tu turno. '
                'La tableta se comparte: cada registro queda a nombre de quien lo captura. '
                'Si no hay red, se guarda en la tableta y se sincroniza después.',
                style: appText(18, 29, color: AppColors.inkNav),
              ),
              const SizedBox(height: 36),
              Obx(() {
                _shift.revision.value; // avanza con el reloj
                final now = _shift.now, status = _sync.status.value;
                return Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 14, children: [
                  // La primera vez, los turnos llegan con la configuración.
                  if (_shift.hasConfiguration)
                    _pill('${_shift.shift.name} · ${_shift.shift.start}–${_shift.shift.end}',
                        leading: const AppIcon(AppIcons.clock, size: 22, color: Colors.white)),
                  _pill('${weekdayDate(now)} · ${clockOf(now)}'),
                  // Abre la sincronización: si nadie puede entrar, ahí dice por
                  // qué.
                  _pill(
                    status.label,
                    key: const ValueKey('connection'),
                    onTap: SyncDialog.show,
                    leading: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(color: status.onNavy, shape: BoxShape.circle),
                    ),
                  ),
                ]);
              }),
            ]),
          ),
        ),
      );

  Widget _pill(String text, {Key? key, Widget? leading, VoidCallback? onTap}) {
    const padding = EdgeInsets.symmetric(horizontal: 26, vertical: 14);
    final content = Row(mainAxisSize: MainAxisSize.min, spacing: 12, children: [
      ?leading,
      Flexible(child: Text(text, style: appText(17, 22, weight: w700, color: Colors.white))),
    ]);
    if (onTap != null) {
      return Tappable(key: key, onTap: onTap, color: AppColors.onNavySoft, padding: padding, child: content);
    }
    return Container(
      padding: padding,
      decoration: BoxDecoration(color: AppColors.onNavySoft, borderRadius: BorderRadius.circular(999)),
      child: content,
    );
  }

  // ---- nómina y teclado ----

  Widget _payroll() => SizedBox(
        width: _width,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Número de nómina', style: appText(30, 36, weight: w700, color: AppColors.navy)),
          const SizedBox(height: 24),
          Semantics(
            label: 'Número de nómina, ${_typed.length} dígitos',
            excludeSemantics: true,
            child: Container(
              height: 120,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _error.isEmpty ? AppColors.violet : AppColors.error, width: 2.5),
              ),
              child: _typed.isEmpty
                  ? Text('Teclea tu nómina', style: appText(22, 28))
                  : Row(mainAxisSize: MainAxisSize.min, spacing: 12, children: [
                      for (var i = 0; i < _typed.length; i++)
                        Container(
                          key: ValueKey('login-dot-$i'),
                          width: 16,
                          height: 16,
                          decoration: const BoxDecoration(color: AppColors.navy, shape: BoxShape.circle),
                        ),
                    ]),
            ),
          ),
          Container(
            height: 60,
            padding: const EdgeInsets.symmetric(vertical: 10),
            alignment: Alignment.topCenter,
            child: Semantics(
              liveRegion: true,
              child: Text(
                _error.isNotEmpty
                    ? _error
                    : _checking && !_online
                        ? '${_sync.status.value.label}: verificando la nómina contra las guardadas en la tableta…'
                        : '',
                textAlign: TextAlign.center,
                style: appText(15, 20, color: _error.isEmpty ? AppColors.ink : AppColors.error),
              ),
            ),
          ),
          _keys(),
          if (_tablet.isSimulated) ...[const SizedBox(height: 20), _demo()],
        ]),
      );

  Widget _keys() {
    Widget digit(String d) =>
        KeyButton(d, () => _type(_typed + d), key: ValueKey('login-$d'), fontSize: 40, radius: 16);
    final keys = [
      for (var i = 1; i <= 9; i++) digit('$i'),
      KeyButton('⌫', () => _type(_typed.isEmpty ? '' : _typed.substring(0, _typed.length - 1)),
          key: const ValueKey('login-back'),
          tone: KeyTone.function,
          icon: AppIcons.backspace,
          iconSize: 34,
          radius: 16,
          semantics: 'Borrar'),
      digit('0'),
      _checking
          ? Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(color: AppColors.success, borderRadius: BorderRadius.circular(16)),
              child: const SizedBox.square(
                dimension: 30,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 3, semanticsLabel: 'Verificando la nómina'),
              ),
            )
          : KeyButton('Entrar', _typed.length != payrollLength ? null : _enter,
              key: const ValueKey('login-enter'), tone: KeyTone.confirm, fontSize: 20, radius: 16),
    ];
    return Column(spacing: _gap, children: [
      for (var r = 0; r < 4; r++)
        Row(mainAxisSize: MainAxisSize.min, spacing: _gap, children: [
          for (var c = 0; c < 3; c++) SizedBox.square(dimension: _key, child: keys[r * 3 + c]),
        ]),
    ]);
  }

  /// Solo con el servidor simulado: personas de ejemplo.
  Widget _demo() => CustomPaint(
        foregroundPainter: const DashedBorderPainter(BorderSide(color: AppColors.violet, width: 1.5), 14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, spacing: 12, children: [
            Text('Modo demostración:', style: appText(15, 20, color: AppColors.violet)),
            for (final (payroll, name) in SimulatedApi.examples)
              Tappable(
                key: ValueKey('demo-$payroll'),
                onTap: () => _type(payroll),
                color: AppColors.violet,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Center(
                  widthFactor: 1,
                  child: Text('$payroll · $name', style: appText(15, 20, weight: w700, color: Colors.white)),
                ),
              ),
          ]),
        ),
      );
}
