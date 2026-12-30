import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/modules/capture/capture_controller.dart';
import 'package:production_capture/modules/capture/capture_keyboard.dart';
import 'package:production_capture/modules/capture/section_tabs.dart';
import 'package:production_capture/services/sync_service.dart';
import 'package:production_capture/widgets/app_icon.dart';

import 'helpers.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('captura un rollo completo, lo guarda y termina el turno', (tester) async {
    final shift = await pumpApp(tester);
    final format = formatOf(shift, 'cutting_production');
    await openFormat(tester, 'cutting_production');
    expect(find.text('Producción de corte · FCD-00198'), findsOneWidget);

    await type(tester, 'R-9');
    await tapKey(tester, 'key-next'); // código SAP, ya viene del rollo anterior
    await tapKey(tester, 'key-next');
    await type(tester, '100.5');
    await tapText(tester, 'Siguiente →');
    await tapText(tester, 'Siguiente →'); // yardas por rollo es opcional
    await type(tester, '900');
    await tapText(tester, 'Siguiente →'); // pasa a Producción
    await tapKey(tester, 'field-actual_length');
    await type(tester, '42');
    await tapText(tester, '½');
    expect(tester.widget<Text>(find.byKey(const ValueKey('kb-value'))).data, '42 1/2');
    await tapText(tester, 'Siguiente →');
    await type(tester, '600');
    await tapText(tester, 'Ocultar');

    // A medias no deja terminar.
    await tapText(tester, 'Terminar turno');
    expect(find.textContaining('Guarda o descarta el rollo en captura'), findsOneWidget);

    await tapKey(tester, 'save');
    expect(shift.recordsOf(format), hasLength(3));
    expect(shift.recordsOf(format).last.capturedBy, 'Ana Torres');
    expect(find.textContaining('Rollo R-9 guardado'), findsOneWidget);

    await tapText(tester, 'Ocultar');
    await tapText(tester, 'Terminar turno');
    expect(find.text('¿Terminar el turno de Producción de corte?'), findsOneWidget);
    await tapText(tester, 'Terminar y enviar a la plataforma');
    expect(shift.isFinished(format), isTrue);
    expect(find.textContaining('Buenos días'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('guardar vacío lleva al primer dato que falta', (tester) async {
    await pumpApp(tester);
    await openFormat(tester, 'cutting_production');
    await tapText(tester, 'Siguiente sección');
    await tapKey(tester, 'save');
    expect(find.textContaining('Falta: Folio de rollo'), findsWidgets);
    expect(find.byType(CaptureKeyboard), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('cambia de persona solo con una nómina válida y completa', (tester) async {
    final shift = await pumpApp(tester);
    await tapKey(tester, 'open-sewing_kits');
    for (final d in '99999'.split('')) {
      await tapKey(tester, 'payroll-$d');
    }
    expect(find.text('Nómina no válida para esta tableta'), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      await tap(tester, icon(AppIcons.backspace));
    }
    for (final d in '20517'.split('')) {
      await tapKey(tester, 'payroll-$d');
    }
    expect(find.textContaining('20517'), findsNothing);
    await tapKey(tester, 'payroll-enter');
    expect(shift.user.value!.name, 'Raúl Méndez');
    expect(find.text('Kits a Costura · FCD-00247'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('el registro a medias se conserva al ir al inicio y regresar', (tester) async {
    final shift = await pumpApp(tester);
    await openFormat(tester, 'cutting_production');
    await type(tester, 'R-7');
    await tester.binding.handlePopRoute(); // atrás cierra el teclado
    await settle(tester);
    expect(find.byType(CaptureKeyboard), findsNothing);
    await tester.binding.handlePopRoute(); // atrás regresa al inicio
    await settle(tester);
    expect(find.text('Rollo en captura sin guardar'), findsOneWidget);
    await openFormat(tester, 'cutting_production');
    expect(find.text('R-7'), findsWidgets);
    expect(shift.recordsOf(formatOf(shift, 'cutting_production')), hasLength(2));
    await closeApp(tester);
  });

  testWidgets('una corrección sin guardar no se pierde al cambiar de registro', (tester) async {
    await pumpApp(tester);
    await openFormat(tester, 'cutting_production');
    await tapText(tester, 'Ocultar');
    await tapText(tester, 'Rollo R-24117');
    await tapKey(tester, 'field-input_kg');
    await type(tester, '1');
    await tapText(tester, 'Ocultar');
    await tapText(tester, 'Rollo R-24118');
    expect(find.textContaining('Guarda o descarta los cambios de Rollo R-24117'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('inspección: una medida fuera se guarda con alerta', (tester) async {
    final shift = await pumpApp(tester);
    await tapText(tester, 'Violines');
    await openFormat(tester, 'violins_inspection');
    expect(find.text('Revisión 11 a 12'), findsWidgets);
    expect(find.text('Revisión periódica'), findsOneWidget);
    await tapKey(tester, 'actual-width');
    await type(tester, '5');
    for (final m in ['52', '12', '24', '36']) {
      await tapText(tester, 'Siguiente →');
      await type(tester, m);
    }
    expect(find.text('Fuera +1 pulg'), findsOneWidget);
    await tapKey(tester, 'save');
    expect(find.textContaining('guardada con alerta: medida fuera de tolerancia'), findsOneWidget);
    final f = formatOf(shift, 'violins_inspection');
    expect(shift.recordsOf(f), hasLength(6));
    expect(shift.recordsOf(f).last.slot, '660');
    await closeApp(tester);
  });

  testWidgets('la etiqueta del rollo llena sus datos', (tester) async {
    await pumpApp(tester);
    await openFormat(tester, 'cutting_production');
    await tapText(tester, 'Escanear etiqueta');
    await tapText(tester, 'Leer etiqueta');
    expect(find.textContaining('Código nuevo'), findsOneWidget);
    await tapText(tester, 'Usar estos datos');
    final r = Get.find<CaptureController>().record;
    expect(r.values, containsPair('roll_folio', 'YW40000037'));
    expect(r.values, containsPair('sap_code', '1000010793'));
    expect(r.values, containsPair('input_kg', '132'));
    // El folio de devolución se toma del folio de rollo.
    expect(r.values, containsPair('return_folio', 'YW40000037'));
    await closeApp(tester);
  });

  testWidgets('busca un código SAP con el teclado y lo elige', (tester) async {
    await pumpApp(tester);
    await openFormat(tester, 'cutting_production');
    await tapKey(tester, 'field-sap_code');
    await type(tester, '14749');
    expect(find.byKey(const ValueKey('sap-1000014825')), findsNothing);
    await tapKey(tester, 'sap-1000014749');
    expect(Get.find<CaptureController>().record.value('sap_code'), '1000014749');
    expect(find.byType(CaptureKeyboard), findsNothing);
    await closeApp(tester);
  });

  testWidgets('inicio: el filtro deja los formatos del equipo y se quita al cambiar de centro', (tester) async {
    await pumpApp(tester);
    final printing = find.byKey(const ValueKey('open-printing_check'));
    expect(printing, findsOneWidget);
    await tapKey(tester, 'equipment-Cortadora 1');
    expect(printing, findsNothing);
    expect(find.byKey(const ValueKey('open-cutting_production')), findsOneWidget);
    await tapText(tester, 'Costura');
    expect(find.textContaining('por kit · 1 por verificar'), findsOneWidget);
    await tapText(tester, 'Corte');
    expect(printing, findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('impresión: el paro de producción se guarda sin captura', (tester) async {
    final shift = await pumpApp(tester);
    await openFormat(tester, 'printing_check');
    await tapText(tester, 'Paro de producción');
    await tapKey(tester, 'save');
    expect(shift.recordsOf(formatOf(shift, 'printing_check')).last.disposition, 'Paro de producción');
    expect(find.text('Paro'), findsOneWidget); // en su franja
    await closeApp(tester);
  });

  testWidgets('impresión: «Todo conforme» contesta los puntos que faltan', (tester) async {
    final shift = await pumpApp(tester);
    await openFormat(tester, 'printing_check');
    await tapKey(tester, 'point-c15-nonconforming');
    await tapText(tester, 'Todo conforme');
    await tapKey(tester, 'save');
    final points = shift.recordsOf(formatOf(shift, 'printing_check')).last.points;
    expect(points['c15'], PointAnswer.nonconforming);
    expect(points['c19'], PointAnswer.conforming);
    await closeApp(tester);
  });

  testWidgets('limpieza: se captura cada máquina hasta terminar', (tester) async {
    final shift = await pumpApp(tester);
    final f = formatOf(shift, 'cutting_cleaning');
    await openFormat(tester, 'cutting_cleaning');
    final c = Get.find<CaptureController>();
    for (final unit in f.inspection!.units) {
      expect(c.record.slot, unit);
      for (final field in c.sections.expand((s) => s.fields)) {
        c.answerPoint(field, PointAnswer.conforming);
      }
      await tapKey(tester, 'save');
    }
    expect(shift.recordsOf(f), hasLength(5));
    expect(c.canStartNew, isFalse);
    expect(find.textContaining('Ya no hay pendientes'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('kits: el encabezado se corrige con el teclado', (tester) async {
    await pumpApp(tester);
    await openFormat(tester, 'sewing_kits');
    await tapKey(tester, 'header-order');
    await tapKey(tester, 'key-Borrar');
    await type(tester, '5');
    await tapText(tester, 'Ocultar');
    expect(Get.find<CaptureController>().record.header['order'], 'OP-48195');
    await closeApp(tester);
  });

  testWidgets('costura: la inocuidad del kit que entregó Corte se contesta y se guarda', (tester) async {
    final shift = await pumpApp(tester);
    final f = formatOf(shift, 'kit_safety');
    await tapText(tester, 'Costura');
    await openFormat(tester, 'kit_safety');
    final c = Get.find<CaptureController>();
    expect(c.record.value('order'), 'OP-48190');
    expect(c.record.value('kit_number'), '4');
    await tapKey(tester, 'field-arrival_time');
    await type(tester, '1120');
    await tapText(tester, 'Ocultar');
    await tapKey(tester, 'tab-safety');
    for (final id in ['i1', 'i2', 'i3', 'i4']) {
      await tapKey(tester, 'point-$id-conforming');
    }
    await tapKey(tester, 'save');
    expect(shift.recordsOf(f), hasLength(4));
    expect(c.isNew, isTrue);
    expect(c.record.value('kit_number'), '5');
    await closeApp(tester);
  });

  testWidgets('kits: el número sigue al anterior y «Usar valores anteriores» no lo cambia', (tester) async {
    final shift = await pumpApp(tester);
    final f = formatOf(shift, 'sewing_kits');
    await openFormat(tester, 'sewing_kits');
    final c = Get.find<CaptureController>();
    expect(c.nameOf(c.saved.first, 0), 'Kit 1 · K-0931');
    expect(c.record.value('kit_number'), '5');
    expect(c.nameOf(c.record, 4), 'Kit 5');
    c.usePreviousValues();
    expect(c.record.value('kit_number'), '5');
    // Sin nada tecleado no queda un registro a medias.
    c.record.dirty = false;
    c.goHome();
    await settle(tester);
    expect(shift.draftOf(f), isNull);
    await closeApp(tester);
  });

  testWidgets('costura: se elige cuál de los kits entregados se verifica', (tester) async {
    final shift = await pumpApp(tester);
    final cut = formatOf(shift, 'sewing_kits'), last = shift.recordsOf(cut).last;
    shift.recordsOf(cut).add(CaptureRecord()
      ..createdAt = last.createdAt!.add(const Duration(minutes: 5))
      ..time = '11:20'
      ..header.addAll({...last.header, 'order': 'OP-48190'})
      ..values.addAll({...last.values, 'kit_number': '5', 'kit_folio': 'K-0935'}));
    await tapText(tester, 'Costura');
    await openFormat(tester, 'kit_safety');
    final c = Get.find<CaptureController>();
    expect(c.nameOf(c.saved.first, 0), 'Kit 1 · K-0931');
    expect(find.text('Kit 4 · K-0934'), findsNWidgets(2)); // la lista y el encabezado
    expect(find.text('Por verificar'), findsNWidgets(2));
    expect(find.text('En captura'), findsOneWidget);
    await tapText(tester, 'Entregado a Costura 11:20');
    expect(c.record.value('kit_number'), '5');
    expect(find.text('Kit 5 · K-0935'), findsNWidgets(2));
    await tapText(tester, 'Nuevo kit');
    expect(c.record.value('kit_number'), '4');
    // Uno a medias no se pierde al tocar otro.
    await tapKey(tester, 'field-arrival_time');
    await type(tester, '1120');
    await tapText(tester, 'Ocultar');
    await tapText(tester, 'Entregado a Costura 11:20');
    expect((c.record.value('kit_number'), c.record.value('arrival_time')), ('4', '11:20'));
    await closeApp(tester);
  });

  testWidgets('costura: un kit ya verificado no se guarda otra vez', (tester) async {
    final shift = await pumpApp(tester);
    final f = formatOf(shift, 'kit_safety');
    await tapText(tester, 'Costura');
    await openFormat(tester, 'kit_safety');
    final c = Get.find<CaptureController>(), n = c.saved.length, first = c.saved.first;
    // Tecleado a mano, con otras mayúsculas.
    c.record.values.addAll({
      'order': first.value('order').toLowerCase(),
      'kit_number': first.value('kit_number'),
      'arrival_time': '11:20',
    });
    c.record.points.addAll({for (final i in ['i1', 'i2', 'i3', 'i4']) i: PointAnswer.conforming});
    await tapKey(tester, 'save');
    expect(shift.recordsOf(f), hasLength(n));
    expect(find.textContaining('ya está capturado.'), findsOneWidget);
    // Corregir uno guardado sin cambiar de kit sí se puede.
    c.discard();
    c.openRecord(0);
    c.record.values['arrival_time'] = '11:25';
    c.save();
    await settle(tester);
    expect(shift.recordsOf(f).first.value('arrival_time'), '11:25');
    // Cambiarlo al kit de otro registro, no.
    c.openRecord(1);
    c.record.values.addAll({'order': first.value('order'), 'kit_number': first.value('kit_number')});
    c.save();
    await settle(tester);
    expect(shift.recordsOf(f)[1].value('kit_number'), isNot(first.value('kit_number')));
    await closeApp(tester);
  });

  testWidgets('el inicio cambia solo cuando el turno terminado entra a la cola', (tester) async {
    final shift = await pumpApp(tester);
    await openFormat(tester, 'cutting_production');
    await tapText(tester, 'Ocultar');
    await tapText(tester, 'Terminar turno');
    await tapText(tester, 'Terminar y enviar a la plataforma');
    // En la tableta el inicio se dibuja antes de que la base conteste.
    final outbox = Get.find<SyncService>().outbox, items = [...outbox];
    outbox.value = [];
    shift.revision.value++;
    await settle(tester);
    outbox.value = items;
    await settle(tester);
    expect(find.text('Turno terminado sin registros'), findsNothing);
    await closeApp(tester);
  });

  testWidgets('costura: no hace falta limpiar todos los carros para terminar', (tester) async {
    final shift = await pumpApp(tester);
    await tapText(tester, 'Costura');
    await openFormat(tester, 'cart_cleaning');
    expect(Get.find<CaptureController>().record.slot, '4');
    await tapText(tester, 'Terminar turno');
    await tapText(tester, 'Terminar y enviar a la plataforma');
    expect(shift.isFinished(formatOf(shift, 'cart_cleaning')), isTrue);
    await closeApp(tester);
  });

  // Un desborde de texto o de controles hace fallar la prueba.
  for (final size in const [Size(1280, 800), Size(1024, 768)]) {
    for (final right in [false, true]) {
      testWidgets('todas las secciones caben a ${size.width}x${size.height}, teclado ${right ? 'der' : 'izq'}',
          (tester) async {
        final shift = await pumpApp(tester, size: size);
        shift.keyboardOnLeft.value = !right;
        for (final center in shift.configuration.workCenters) {
          await tapText(tester, center.name);
          for (final f in shift.formats) {
            await openFormat(tester, f.id);
            for (final s in Get.find<CaptureController>().sections) {
              await tapKey(tester, 'tab-${s.id}');
            }
            expect(brokenWords(tester, find.byType(SectionTabs)), isEmpty, reason: f.id);
            await tap(tester, icon(AppIcons.home));
          }
        }
        await closeApp(tester);
      });
    }
  }
}
