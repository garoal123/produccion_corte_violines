import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:production_capture/routes/app_pages.dart';
import 'package:production_capture/services/shift_service.dart';
import 'package:production_capture/services/sync_service.dart';
import 'package:production_capture/services/tablet_service.dart';
import 'package:production_capture/sync/http_api.dart';
import 'package:production_capture/sync/production_api.dart';
import 'package:production_capture/theme/app_theme.dart';
import 'package:production_capture/widgets/app_icon.dart';
import 'package:production_capture/widgets/common.dart';

/// Configuración de la tableta y primera descarga: lo único que necesita red.
/// No viene en el prototipo.
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _tablet = Get.find<TabletService>();
  final _shift = Get.find<ShiftService>();
  final _sync = Get.find<SyncService>();

  late final _name = TextEditingController(text: _tablet.name.value);
  late final _server = TextEditingController(
      text: _tablet.server.value.isEmpty ? simulatedServer : _tablet.server.value);
  final _key = TextEditingController();
  bool _hasKey = false;
  bool _working = false;
  String _error = '';

  /// La tableta ya funcionaba: solo se están cambiando sus datos.
  bool get _editing => _tablet.isConfigured && _shift.isReady;

  @override
  void initState() {
    super.initState();
    _tablet.secrets.read().then((k) {
      if (mounted) setState(() => _hasKey = k.isNotEmpty);
    }, onError: (Object _) {/* sin clave guardada */});
  }

  @override
  void dispose() {
    _name.dispose();
    _server.dispose();
    _key.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final name = _name.text.trim(), server = _server.text.trim(), key = _key.text.trim();
    final simulated = server.toLowerCase() == simulatedServer;
    final target = simulated ? simulatedServer : server;
    if (!simulated && server.isNotEmpty) {
      try {
        HttpApi.baseUrl(server);
      } on FormatException catch (e) {
        return setState(() => _error = '${e.message}.');
      }
    }
    // La clave de un servidor no se manda a otro.
    final changes = _tablet.server.value.isNotEmpty && !_tablet.isCurrent(target);
    final missing = [
      if (name.isEmpty) 'el nombre de la tableta',
      if (server.isEmpty) 'el servidor',
      if (!simulated && key.isEmpty && (changes || !_hasKey)) 'la clave',
    ];
    if (missing.isNotEmpty) return setState(() => _error = 'Falta ${missing.join(' y ')}.');
    if (changes && !_tablet.isSimulated && _sync.unsent > 0) {
      return setState(() => _error = 'Hay ${_sync.unsent} por enviar al servidor anterior. Envíalos antes de cambiarlo.');
    }
    setState(() {
      _working = true;
      _error = '';
    });
    try {
      if (changes) {
        // Si el nuevo no contesta, la tableta sigue como estaba.
        await _tablet.check(target, key);
        await _sync.settled();
        await _shift.clearServerData();
      }
      await _tablet.save(name: name, server: target, key: key.isEmpty ? null : key);
      await _sync.retryAll();
    } on ApiError catch (e) {
      _error = '${'$e'.replaceFirst(RegExp(r'\.$'), '')}.';
    } catch (e) {
      _error = 'No se pudieron guardar los datos en la tableta.';
    }
    if (!mounted) return;
    if (_shift.isReady && _error.isEmpty) {
      await Get.offAllNamed<void>(AppPages.initial);
      return;
    }
    setState(() {
      _working = false;
      if (_error.isEmpty) _error = '${_sync.problem.value}.';
    });
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: _editing && !_working,
      child: Scaffold(
        backgroundColor: AppColors.page,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Container(
                width: 920,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                    color: AppColors.card, borderRadius: BorderRadius.circular(20), boxShadow: AppShadows.raised),
                child: IntrinsicHeight(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Expanded(flex: 2, child: _side()),
                    Expanded(flex: 3, child: Padding(padding: const EdgeInsets.all(32), child: _form())),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ));

  Widget _side() => ColoredBox(
        color: AppColors.navy,
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 16, children: [
            Text('Producción', style: appText(14, 20, weight: w700, color: AppColors.inkNav)),
            Text(_editing ? 'Datos de la tableta' : 'Prepara esta tableta',
                style: appText(30, 38, weight: w700, color: Colors.white)),
            Text(
              _editing
                  ? 'Lo capturado y lo pendiente de enviar se conservan, salvo que cambies de servidor: entonces la '
                      'tableta empieza de cero con lo que mande el nuevo.'
                  : 'Solo esta vez necesitas conexión, para descargar la configuración y los usuarios autorizados. '
                      'Después puedes capturar turnos completos sin red.',
              style: appText(16, 24, color: AppColors.inkNav),
            ),
          ]),
        ),
      );

  Widget _form() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 16, children: [
        _field('Nombre de la tableta', 'Por ejemplo: Corte 1', _name, 'setup-name'),
        _field('Servidor', 'La dirección de la plataforma, o «$simulatedServer» para probar sin ella', _server, 'setup-server'),
        _field('Clave', _hasKey ? 'Ya hay una clave guardada; escribe solo si cambió' : 'Se genera en la plataforma, en Tabletas. El simulado no la necesita',
            _key, 'setup-key',
            secret: true),
        if (_error.isNotEmpty)
          Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8, children: [
            const AppIcon(AppIcons.alert, size: 20, color: AppColors.error),
            Expanded(child: Text(_error, style: appText(15, 21, weight: w600, color: AppColors.error))),
          ]),
        Wrap(alignment: WrapAlignment.end, spacing: 12, runSpacing: 12, children: [
          if (_editing) AppButton('Cancelar', tone: ButtonTone.outline, onTap: _working ? null : Get.back<void>),
          AppButton(
            _working
                ? 'Descargando…'
                : _editing
                    ? 'Guardar y sincronizar'
                    : _error.isEmpty
                        ? 'Descargar y empezar'
                        : 'Reintentar',
            key: const ValueKey('setup-start'),
            tone: ButtonTone.success,
            onTap: _working ? null : _start,
          ),
        ]),
      ]);

  Widget _field(String label, String help, TextEditingController text, String key, {bool secret = false}) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          Text(label, style: appText(15, 20, weight: w700, color: AppColors.navy)),
          TextField(
            key: ValueKey(key),
            controller: text,
            enabled: !_working,
            obscureText: secret,
            autocorrect: false,
            enableSuggestions: !secret,
            style: appText(17, 24, weight: w600, color: AppColors.navy),
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              enabledBorder: _border(AppColors.borderStrong),
              disabledBorder: _border(AppColors.border),
              focusedBorder: _border(AppColors.violet),
            ),
          ),
          Text(help, style: appText(13, 18)),
        ],
      );

  static OutlineInputBorder _border(Color c) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c, width: 2));
}
