# Producción Corte, Violines y Costura · app de tableta (Flutter)

Captura por turno de la producción y las inspecciones de Corte, Violines y Costura (Magnera, planta Atlacomulco).

**Alcance de esta versión: solo diseño y navegación.** Trabaja con datos de ejemplo en memoria. No hay API, sincronización, guardado en la tableta ni ingreso real; al cerrar la app se pierde lo capturado.

## Cómo correrla

```bash
flutter pub get
flutter run              # tableta o emulador, en horizontal
flutter run -d chrome    # para revisar el diseño (ventana de 1280 x 800)
flutter test
```

Requiere Flutter 3.50 o más reciente. Nóminas de ejemplo: 20481, 20517, 20634, 20702 y 20815.

## Pantallas

| Pantalla | Dónde está | Cómo se llega |
|---|---|---|
| Inicio | `modules/home/` | Al abrir la app |
| Usuario | `modules/user/` (diálogo) | Al abrir un formato o tocar el nombre |
| Captura | `modules/capture/` | Después de confirmar quién captura |
| Cierre del registro | `modules/capture/sections/closing_section.dart` | Última pestaña de la captura |
| Terminar turno | `modules/finish/` (diálogo) | Botón al pie de la lista de registros |

«Atrás» cierra primero el teclado y luego regresa al inicio. Un registro nuevo a medias se conserva al salir.

## Estructura

Sigue la de Auditorías integrales: GetX, un módulo por pantalla, código en inglés y textos en español.

```
assets/demo/   configuration.json (centros, turnos, catálogos, reglas y formatos) · shift.json (turno de ejemplo)
lib/
  models/      configuración y registro
  logic/       lectura de valores, reglas, franjas de inspección, vínculos entre formatos y memoria de códigos SAP; sin interfaz, con pruebas
  services/    shift_service.dart: el turno en memoria
  modules/     pantallas
  widgets/     componentes compartidos; app_icon.dart trae los iconos del prototipo
  theme/       colores y texto de MagneraCoa
```

**No hay código por formato.** Las secciones, los campos, el encabezado y las reglas salen de `configuration.json`. La forma de ese JSON es provisional: el contrato de la API está pendiente.

Un formato puede llenarse desde otro (`link`): «Inocuidad de kits» de Costura toma la orden y el número de cada kit que Corte entregó en «Kits a Costura».

## Dónde se conecta el back

En `lib/services/shift_service.dart`: `load()` (configuración y órdenes), `validPayroll()` (ingreso), `save()` (guardado local) y `finishShift()` (envío como «Cerrado»).

## Diferencias con el prototipo

La app sigue el artboard «Tableta» publicado al 24 de diciembre de 2026, con sus tres centros. A propósito cambia esto:

- Los registros de «Producción por equipo» se separan por centro; en el prototipo, Violines mostraba los de Corte.
- Un registro nuevo a medias se conserva al ir al inicio o ver otro, y una corrección sin guardar se guarda o se descarta antes de seguir. En el prototipo se perdían.
- Una hora o una fracción incompleta («42 1/», «25:00») bloquea el guardado.
- Los controles crecen a 44 px. Las teclas de letras miden unos 35 px de ancho, porque diez no caben en un tercio de la pantalla, y se compensan con más alto.
- «Escanear etiqueta» muestra una etiqueta dibujada con datos de ejemplo, en lugar de la foto del prototipo.
- Al terminar el turno, el aviso dice que no se envió, porque todavía no hay envío.

## Pendiente

- **Por diseñar:** sin conexión, pendiente de sincronizar, error de sincronización, primera descarga y configuración inicial de la tableta. «En línea» y «Configuración sincronizada» son fijos.
- **Escanear etiqueta:** falta usar la cámara y leer los códigos; hoy siempre devuelve la misma etiqueta de ejemplo.
- **Código SAP:** el catálogo y lo que se recuerda de cada código viven en memoria.
- **Por definir:** el contrato de la API, de dónde salen orden, componente, cliente y tela (hoy de ejemplo), y los horarios de turno.
- **Limpieza Costura (FCD-00209):** el formato llega sin actividades; las tres que se ven son ejemplos del prototipo.
- **Turno 3:** la regla de «hora de término posterior al inicio» bloquea una actividad que cruza la medianoche (23:30 a 00:30).
- **Inspecciones por equipo:** las franjas se llevan por formato, así que Violinera 1 y Violinera 2 comparten las mismas.

La fuente Nunito Sans se incluye con su licencia (`assets/fonts/OFL.txt`).
