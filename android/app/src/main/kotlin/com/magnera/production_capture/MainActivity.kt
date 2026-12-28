package com.magnera.production_capture

import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Nombre que se le puso a la tableta en Ajustes › Acerca del dispositivo.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "produccion/device")
            .setMethodCallHandler { call, result ->
                if (call.method == "name") result.success(deviceName()) else result.notImplemented()
            }
    }

    // Cada nombre se lee solo si falta el anterior, y uno que Android no deje
    // leer cuenta como vacío: el de Bluetooth puede estar restringido.
    private fun deviceName(): String =
        sequenceOf(
            { Settings.Global.getString(contentResolver, "device_name") },
            { Settings.Secure.getString(contentResolver, "bluetooth_name") },
        )
            .map { read -> runCatching { read() }.getOrNull()?.trim().orEmpty() }
            .firstOrNull { it.isNotEmpty() } ?: Build.MODEL
}
