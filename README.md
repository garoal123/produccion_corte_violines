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

Un formato puede llenarse desde otro (`link`): «Inocuidad de kits» de Costura toma la orden y el número de cada kit que Corte entregó en «Kits a Costura».

## Cómo trabaja sin red

- **Guardado.** Cada tecla se guarda al momento en SQLite, fuera del hilo de la pantalla. Un registro y el cierre de un turno se guardan completos o no se guardan. Si la tableta no puede escribir (por ejemplo, sin espacio), aparece un aviso fijo y se sigue intentando.
- **Retomar.** Si la app se cierra a media captura, al abrirla pide la nómina y vuelve al mismo registro y sección, también en una corrección.
- **Turno.** Empieza con lo primero que se captura en un formato y conserva la versión de configuración con la que empezó. Si llega el siguiente turno sin haberlo terminado, la tarjeta lo avisa y hay que terminarlo antes de empezar otro.
- **Envío.** Cada registro y cada corrección se envían al guardarlos, y el cierre al terminar el turno, cuando ya llegaron todos sus registros. Sin red se juntan en una cola y salen en orden, en lotes de hasta 500; se reintenta cada minuto y al volver la red. El id del turno y de cada registro es un UUID v4 creado en la tableta, así que repetir un envío no duplica nada.
- **Rechazos.** Lo que la plataforma rechaza queda «Por corregir» en Sincronización, con el motivo. «Corregir» reabre el turno si ya se había terminado. Un turno no se cierra mientras tenga algo por corregir.
- **Correcciones.** Un registro enviado se puede corregir hasta que el turno se cierra. Lo que llega después de cerrado ya no entra: se avisa y el registro sigue en la tableta.
- **Varias tabletas.** Si otra tableta tiene abierto ese formato en ese centro y turno, y la plataforma ya lo sabía al sincronizar, aquí se continúa el mismo turno. Si las dos empezaron sin saber una de la otra, quedan dos turnos.
- **Descarga.** Al abrir la app, al volver la red y cada 5 minutos.
- **Borrado.** Solo se borra lo que el servidor confirmó, después de `settings.retention_days` días (la API no lo manda: son 30).
- **Ingreso.** Al abrir la app siempre se teclea la nómina, de 5 dígitos; la sesión no se conserva. Se compara con las huellas de la tableta. Si no está y hay red, se actualiza la lista de usuarios antes de rechazarla (5 s como máximo).
- **Nómina.** Se compara en la tableta con la huella que manda la plataforma (PBKDF2) y nunca se envía; por eso no se usa `access/`. La clave del servidor va en el almacén seguro del sistema.
- **Herencia.** Las órdenes con sus medidas y lo último de cada código SAP se recuerdan entre turnos. Las medidas, las secciones semanales y los formatos vinculados también se comparten entre tabletas.

## La API

Se usan dos llamadas, con la clave en `X-Api-Key`: `GET home/` (con ETag) y `POST sync/`. `test/fake_platform.dart` imita sus respuestas según la guía, y `test/fixtures/home.json` es un `home/` de ejemplo. Ninguna prueba toca un servidor real.

La API no trae estos datos y la app los resuelve así:

- **Grupo (A, B o C):** sale del `group` de cada usuario y sus opciones del campo con `auto_value: grupo`.
- **Orden, folio y descripción del material:** no vienen marcados; se reconocen por el nombre del campo. Si cambian de nombre en la plataforma, dejan de heredarse.
- **Cambio de versión:** la guía pide usar la versión nueva en los registros siguientes; la app termina el turno con la versión con la que empezó.

En la web, `web/sqlite3.wasm` (sqlite3 3.9.4) y `web/drift_worker.js` (drift 2.36.0) deben ser de la misma versión que los paquetes.

## Cambios del 29 de diciembre de 2026

Salen en la 0.8.0, junto con los del 30 de diciembre.

- **Limpieza Costura:** se captura una limpieza por máquina de cada línea o módulo (`capture_unit: maquina`). Antes la plataforma rechazaba todos sus registros.
- **Horario de producción (FCD-00213):** ya se captura y se envía. Los operadores van en una tabla y los eventos de la bitácora en fichas (secciones `tabla`, que se envían en `tables`). Cada renglón lleva su disposición; con una sin captura solo se piden nómina, operación y máquina, que pasan solas a la hora siguiente. Debajo de cada cantidad sale lo que lleva esa persona en el turno, y al final de la tabla el total. Las piezas por abajo del estándar por hora se resaltan y se cuentan en Cierre como dato informativo, sin alerta. Los eventos de la bitácora no se copian a la hora siguiente; al terminar el turno se avisa si alguno quedó sin hora de término.
- **Disposición de Limpieza Costura (`disposition_from`):** sale de Horario de producción. Si la máquina paró en todas las horas capturadas del turno, su limpieza se propone como «Paro de producción» y se guarda sin captura. Se usan los registros de la tableta y, si no hay, `interpreted_dispositions` de `home/`.
- **Disposición:** el panel va siempre bajo el encabezado, dice si es de la línea, de la máquina o del módulo, y se marca en ámbar cuando no hay captura. Esos registros muestran su disposición en la lista y en su franja.
- **Un turno por módulo (`run_per_equipment`):** cambiar de módulo en el encabezado, o en el filtro del inicio, abre el turno de ese módulo y conserva a medias el anterior.
- **Base local, versión 3:** `shift_runs` guarda el equipo. Al actualizar desde la 0.7.0 se copian los turnos, borradores y envíos pendientes; hay una prueba que lo comprueba.
- **Terminar turno:** si el formato pide todas las unidades (`require_all_units`), la app no deja terminar mientras falte una y dice cuáles. Por máquina, solo cuentan las líneas ya empezadas.
- **Inicio, igual al prototipo:** filtro «Equipo o línea», cuatro tarjetas por fila a 1280 (sin «Campos activos» en las tarjetas chicas), los módulos antes que las líneas, centros, formatos y equipos en el orden del diseño, y los kits por verificar en «Inocuidad de kits».
- **Kits a Costura:** «Número de kit» se propone solo, uno más que el mayor guardado en el turno, y se puede cambiar. Los kits se nombran con número y folio («Kit 4 · K-0934»).
- **Inocuidad de kits:** la lista muestra todos los kits entregados que faltan por verificar, con su hora; se toca el que se quiera capturar. El módulo llega desde Kits a Costura y corregirlo ya no deja el kit como pendiente (`identifies` del vínculo). Un kit que llega dos veces cuenta una sola, y el que ya verificó otra tableta no sale.
- **Encabezado:** el nombre del equipo («Violinera 1») ya no se corta.
- **Teclado:** su título ya no se corta a 1024 × 768.
- **Resumen del inicio:** cuatro datos. «Configuración sincronizada» es la última vez que se revisó la configuración, no el último envío.
- **Al actualizar la app,** la tableta vuelve a bajar todo una vez. Hay que cambiar el número de `Pref.etag` cada vez que `home_adapter.dart` traduzca distinto; si no, el servidor contesta 304 y se queda la traducción anterior.
- **Pruebas contra desarrollo:** los resultados están en `resultados-pruebas-dev.md`.

## Cambios del 30 de diciembre de 2026

- **Inocuidad de kits:** un kit ya verificado no se guarda otra vez, aunque se teclee a mano. Se compara la orden y el número, sin distinguir mayúsculas, con lo del último día en esta tableta y en las demás. Sin red solo se conoce lo que ya se había descargado, así que la plataforma también debe rechazarlo.
- **Inicio:** al terminar un turno con registros ya no dice «Turno terminado sin registros» mientras se envía.
- **Grupo:** se llena con el grupo de quien captura (`auto_value: grupo`) y se puede cambiar. La plataforma empezó a mandarlo este día; antes el campo salía vacío.
- **A 1024 × 768:** los nombres de las pestañas y los datos de las tarjetas del inicio ya no se parten.

## Diferencias con el prototipo

La app sigue el artboard «Tableta», con sus tres centros. El 29 de diciembre de 2026 se comparó con todos los formatos de los tres centros, el guardado vacío, el buscador SAP, el escaneo y el diálogo de usuario. A propósito cambia esto:

- Los registros de «Producción por equipo» se separan por centro; en el prototipo, Violines mostraba los de Corte.
- Un registro nuevo a medias se conserva al ir al inicio o ver otro, y una corrección sin guardar se guarda o se descarta antes de seguir. En el prototipo se perdían.
- Una hora o una fracción incompleta («42 1/», «25:00») bloquea el guardado.
- Los controles crecen a 44 px. Las teclas de letras miden unos 35 px de ancho, porque diez no caben en un tercio de la pantalla, y se compensan con más alto.
- «Escanear etiqueta» muestra una etiqueta dibujada con datos de ejemplo, en lugar de la foto del prototipo.
- El ingreso sigue su propio diseño («Ingreso · Producción Corte y Violines»), con la letra y los colores de la app. «Modo demostración» solo sale con el servidor simulado.
- Nuevas, sin prototipo: cerrar sesión, sincronización y los estados de conexión. Lo que falta por enviar se ve en la barra superior.
- En Horario de producción, defectos y cambios de aguja son opcionales, como los manda la plataforma; el prototipo los exige.
- Limpieza Costura junta varias líneas en un turno, así que la lista dice «Módulo 1 · Máquina 2», y al terminar se nombran las máquinas que faltan en lugar de solo contarlas.
- Al corregir un registro guardado no salen «Anterior» ni «Usar valores anteriores», y ese botón no copia «Folios de etiqueta».
- Al terminar un turno se avisa que después ya no se puede corregir.
- A menos de 1100 px de ancho útil, el inicio muestra tres tarjetas por fila y no cuatro, para no partir palabras.

## Pendiente

- **Revisiones a medio turno:** al empezar tarde, la app propone la primera franja del turno y no la de la hora actual, como el prototipo.
- **Escanear etiqueta:** falta usar la cámara y leer los códigos; con el servidor simulado devuelve una etiqueta de ejemplo y con la plataforma el botón no sale.
- **Inspección Linner, «No aplica»:** en el prototipo se marcan así las medidas que el saco no lleva (Fuelle, alturas y spouts). La plataforma ya tiene el dato `allows_not_applicable`, encendido en cinco medidas desde el 30 de diciembre de 2026, pero la guía no dice cómo se envía la respuesta. Mientras tanto la app pide las siete medidas.
- **Producción por equipo de Violines:** el prototipo tiene «Desperdicio y rechazo»; la versión publicada en la plataforma no trae esa sección. Al agregarla allá sale en la app.
- **Personas:** quien captura debe tener su nómina registrada en la plataforma.
- **Nombre de la máquina en Horario de producción:** se teclea libre. La app reconoce «1» como «Máquina 1», pero la plataforma compara el nombre exacto en `interpreted_dispositions` y las toma por máquinas distintas. Falta que la plataforma mande una lista o compare igual.
- **Limpieza Costura (FCD-00209):** el formato llega sin actividades; las tres que se ven son ejemplos del prototipo.
- **Turno 3:** la regla de «hora de término posterior al inicio» bloquea una actividad que cruza la medianoche (23:30 a 00:30).
- **Inspecciones por equipo:** las franjas se llevan por formato, así que Violinera 1 y Violinera 2 comparten las mismas.

La fuente Nunito Sans se incluye con su licencia (`assets/fonts/OFL.txt`).
