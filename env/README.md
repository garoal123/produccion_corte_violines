# Servidor de la app

La app no tiene pantalla de configuración: la dirección y la clave se ponen al compilar.

**Sin plataforma (servidor simulado):**

```bash
flutter run
```

Nóminas de ejemplo: 20481, 20517, 20634, 20702 y 20815.

**Con la plataforma de desarrollo:**

1. La primera vez, copia la plantilla: `cp env/dev.local.example.json env/dev.local.json`
2. Pega la clave en `PCV_API_KEY`.
3. Corre: `flutter run --dart-define-from-file=env/dev.local.json`

`env/*.local.json` está en `.gitignore`: la clave no se sube. Sin dirección o sin clave, la app usa el servidor simulado.

## Nombre de la tableta

Es el de Ajustes › Acerca del dispositivo, por ejemplo `TAB-CORTE-01`; si no tiene, el de Bluetooth o el modelo. Al cambiarlo, cierra y abre la app. Con `PCV_DEVICE` se puede fijar al compilar. Solo se muestra: la plataforma identifica a la tableta por su clave.

## Al cambiar de servidor

- Lo capturado en el simulado se borra; nunca se envía a la plataforma.
- Si quedan capturas sin enviar a una plataforma, la tableta sigue con ella y lo avisa. Cambia al abrir la app cuando ya no quede nada pendiente.

## Para producción

- Una clave puesta al compilar se puede extraer del APK.
- La plataforma da una clave por tableta y con ella sabe cuál es. Si varias tabletas llevan el mismo APK, las ve como una sola.
