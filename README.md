# Producción Corte, Violines y Costura · app de tableta (Flutter)

Captura por turno de la producción y las inspecciones de Corte, Violines y Costura (Magnera, planta Atlacomulco).

**Local primero.** Un turno completo se captura sin red: ingresar, abrir formatos, capturar, corregir y terminar. La red solo es indispensable la primera vez, para bajar la configuración y los usuarios. La API de la plataforma solo sirve para sincronizar. También hay un servidor simulado dentro de la app, para probar sin ella.

## Cómo correrla

```bash
flutter pub get
flutter run              # tableta o emulador, en horizontal
flutter run -d chrome    # para revisar el diseño (ventana de 1280 x 800)
flutter test
dart run build_runner build   # solo al cambiar una tabla de lib/data/local_database.dart
```

Requiere Flutter 3.50 o más reciente.

No hay pantalla de configuración: la app abre en el ingreso.

- **Sin la plataforma:** `flutter run` usa el servidor simulado. Nóminas de ejemplo: 20481, 20517, 20634, 20702 y 20815.
- **Con la plataforma:** `flutter run --dart-define-from-file=env/dev.local.json`. Ese archivo lleva la dirección y la clave, y Git lo ignora. Cómo crearlo y qué pasa al cambiar de servidor está en [env/README.md](env/README.md).
- **Nombre de la tableta:** sale de Ajustes › Acerca del dispositivo.

En la web el navegador puede impedir la conexión si el servidor no la permite (CORS); en la tableta no pasa.

## Pantallas

| Pantalla | Dónde está | Cómo se llega |
|---|---|---|
| Ingreso | `modules/login/` | Al abrir la app y al cerrar sesión |
| Inicio | `modules/home/` | Después de ingresar |
| Sincronización | `modules/sync/` (diálogo) | Al tocar el estado de conexión |
| Usuario | `modules/user/` (diálogo) | Al abrir un formato o tocar el nombre |
| Captura | `modules/capture/` | Después de confirmar quién captura |
| Cierre del registro | `modules/capture/sections/closing_section.dart` | Última pestaña de la captura |
| Terminar turno | `modules/finish/` (diálogo) | Botón al pie de la lista de registros |

«Atrás» cierra primero el teclado y luego regresa al inicio. Un registro nuevo a medias se conserva al salir.

## Estructura

Sigue la de Auditorías integrales: GetX, un módulo por pantalla, código en inglés y textos en español.

```
assets/demo/   lo que entrega el servidor simulado: configuration.json y server.json (usuarios con huella) · sample_label.json
env/           servidor y clave con los que se compila
lib/
  config/      lo que se fija al compilar
  data/        base local: tablas (Drift/SQLite), lecturas y cola de escrituras
  models/      configuración, turno y registro
  logic/       lectura de valores, reglas, franjas de inspección, vínculos entre formatos, memoria de órdenes y códigos SAP, huella de nómina y record_body.dart, el registro como se envía; sin interfaz, con pruebas
  services/    shift_service.dart: el turno · sync_service.dart: envío y descarga · tablet_service.dart: nombre, servidor y clave
  sync/        http_api.dart: la API · home_adapter.dart: traduce `home/` a la configuración de la app · simulated_api.dart: el servidor simulado
  modules/     pantallas
  widgets/     componentes compartidos; app_icon.dart trae los iconos del prototipo
  theme/       colores y texto de MagneraCoa
```

**No hay código por formato.** Las secciones, los campos, el encabezado y las reglas salen de `GET home/`. `home_adapter.dart` los traduce a la forma de `assets/demo/configuration.json`, que es la que leen las pantallas.

Dos formatos pueden estar vinculados (`link`): lo que se captura en «Kits a Costura» sale «Por verificar» en «Inocuidad de kits», y al revés. Al tocarlo se copian la orden, el número de kit y el módulo.

**Tablas.** Una sección puede tener varios renglones, como los operadores de «Horario de producción», o fichas, como su bitácora. `logic/table_rows.dart` hace las cuentas y `sections/table_section.dart` las muestra. La hora siguiente empieza con los mismos operadores; los eventos de la bitácora no se copian, y al terminar el turno se avisa si alguno quedó sin hora de término.

**Un turno por módulo.** En los formatos de Costura cada módulo o línea se captura y se termina por separado; se elige antes de empezar. «Limpieza Costura» pide todas las máquinas del módulo y propone la disposición de cada una con las horas capturadas en «Horario de producción» (`logic/machine_disposition.dart`).

## Cómo trabaja sin red

- **Guardado.** Cada tecla se guarda al momento en SQLite, fuera del hilo de la pantalla. Un registro y el cierre de un turno se guardan completos o no se guardan. Si la tableta no puede escribir (por ejemplo, sin espacio), aparece un aviso fijo y se sigue intentando.
- **Retomar.** Si la app se cierra a media captura, al abrirla pide la nómina y vuelve al mismo registro y sección, también en una corrección.
- **Turno.** Empieza con lo primero que se captura en un formato y conserva la versión de configuración con la que empezó. Si llega el siguiente turno sin haberlo terminado, la tarjeta lo avisa y hay que terminarlo antes de empezar otro.
- **Envío.** Cada registro y cada corrección se envían al guardarlos, y el cierre al terminar el turno, cuando ya llegaron todos sus registros. Sin red se juntan en una cola y salen en orden, en lotes de hasta 500; se reintenta cada minuto y al volver la red. El id del turno y de cada registro es un UUID v4 creado en la tableta, así que repetir un envío no duplica nada.
- **Rechazos.** Lo que la plataforma rechaza queda «Por corregir» en Sincronización, con el motivo. «Corregir» reabre el turno si ya se había terminado. Un turno no se cierra mientras tenga algo por corregir.
- **Correcciones.** Un registro enviado se puede corregir hasta que el turno se cierra. Lo que llega después de cerrado ya no entra: se avisa y el registro sigue en la tableta.
- **Varias tabletas.** Si otra tableta tiene abierto ese formato en ese centro y turno, y la plataforma ya lo sabía al sincronizar, aquí se continúa el mismo turno. Si las dos empezaron sin saber una de la otra, quedan dos turnos.
- **Descarga.** Al abrir la app, al volver la red y cada 5 minutos. Si `home_adapter.dart` traduce distinto, hay que subir `homeReaderVersion`; si no, el servidor contesta 304 y se queda la traducción anterior.
- **Actualizar la app.** La base local va en la versión 3. Hay pruebas que abren bases de la 0.7.0 y de la 0.8.0 con capturas y envíos a medias.
- **Borrado.** Solo se borra lo que el servidor confirmó, después de `settings.retention_days` días (la API no lo manda: son 30).
- **Ingreso.** Al abrir la app siempre se teclea la nómina, de 5 dígitos; la sesión no se conserva. Se compara con las huellas de la tableta. Si no está y hay red, se actualiza la lista de usuarios antes de rechazarla (5 s como máximo).
- **Permisos.** La plataforma dice quién captura cada formato; a los demás se les avisa al dar su nómina.
- **Kits ya verificados.** En «Inocuidad de kits» un kit no se guarda dos veces, aunque se teclee a mano. Se compara la orden y el número con lo de esta tableta y lo descargado de las demás; sin red solo se conoce lo que ya se había bajado.
- **Consecutivos.** El número de kit sigue la cuenta de cada orden, también con los que no se han enviado. Dos tabletas sin red pueden repetir un número; se puede corregir.
- **Nómina.** Se compara en la tableta con la huella que manda la plataforma (PBKDF2) y nunca se envía; por eso no se usa `access/`. Las nóminas que un formato pide como dato (operadores, quien entrega o recibe un kit) sí se guardan y se envían con el registro. La clave del servidor va en el almacén seguro del sistema.
- **Herencia.** Las órdenes con sus medidas y lo último de cada código SAP se recuerdan entre turnos. Las medidas, las secciones semanales y los formatos vinculados también se comparten entre tabletas.

## La API

Se usan dos llamadas, con la clave en `X-Api-Key`: `GET home/` (con ETag) y `POST sync/`. `test/fake_platform.dart` imita sus respuestas según la guía, y `test/fixtures/home.json` es un `home/` de ejemplo. Ninguna prueba toca un servidor real.

La app sigue la guía del 30 de diciembre de 2026. Lo que la guía no resuelve, o la app hace distinto:

- **Orden, folio y descripción del material:** no siempre vienen marcados; se reconocen por el nombre del campo. Si cambian de nombre en la plataforma, dejan de heredarse.
- **Cambio de versión:** la guía pide usar la versión nueva en los registros siguientes; la app termina el turno con la versión con la que empezó.

En la web, `web/sqlite3.wasm` (sqlite3 3.9.4) y `web/drift_worker.js` (drift 2.36.0) deben ser de la misma versión que los paquetes.

## Diferencias con el prototipo

La app sigue el artboard «Tableta», con sus tres centros. El 29 de diciembre de 2026 se comparó con todos los formatos de los tres centros, el guardado vacío, el buscador SAP, el escaneo y el diálogo de usuario. A propósito cambia esto:

- Los registros de «Producción por equipo» se separan por centro; en el prototipo, Violines mostraba los de Corte.
- Un registro nuevo a medias se conserva al ir al inicio o ver otro, y una corrección sin guardar se guarda o se descarta antes de seguir. En el prototipo se perdían.
- Una hora o una fracción incompleta («42 1/», «25:00») bloquea el guardado.
- Los controles crecen a 44 px. Las teclas de letras miden unos 35 px de ancho, porque diez no caben en un tercio de la pantalla, y se compensan con más alto.
- «Escanear etiqueta» muestra una etiqueta dibujada con datos de ejemplo, en lugar de la foto del prototipo.
- El ingreso sigue su propio diseño («Ingreso · Producción Corte y Violines»), con la letra y los colores de la app. «Modo demostración» solo sale con el servidor simulado.
- Nuevas, sin prototipo: cerrar sesión, sincronización, los estados de conexión y elegir módulo antes de abrir un formato de Costura. Lo que falta por enviar se ve en la barra superior.
- En Horario de producción, defectos y cambios de aguja son opcionales, como los manda la plataforma; el prototipo los exige.
- Las piezas por abajo del estándar son una alerta, como en la guía.
- Al terminar «Limpieza Costura» se nombran las máquinas que faltan, en lugar de solo contarlas.
- Al corregir un registro guardado no salen «Anterior» ni «Usar valores anteriores».
- Al terminar un turno se avisa que después ya no se puede corregir.
- A menos de 1100 px de ancho útil, el inicio muestra tres tarjetas por fila y no cuatro, para no partir palabras.

## Pendiente

- **Revisiones a medio turno:** al empezar tarde, la app propone la primera franja del turno y no la de la hora actual, como el prototipo.
- **Escanear etiqueta:** falta usar la cámara y leer los códigos; con el servidor simulado devuelve una etiqueta de ejemplo y con la plataforma el botón no sale.
- **Producción por equipo de Violines:** el prototipo tiene «Desperdicio y rechazo»; la versión publicada en la plataforma no trae esa sección. Al agregarla allá sale en la app.
- **Personas:** quien captura debe tener su nómina registrada en la plataforma.
- **Limpieza Costura (FCD-00209):** la plataforma todavía manda tres actividades de ejemplo, «por definir».
- **Inspecciones por equipo:** las franjas se llevan por formato, así que Violinera 1 y Violinera 2 comparten las mismas.

La fuente Nunito Sans se incluye con su licencia (`assets/fonts/OFL.txt`).
