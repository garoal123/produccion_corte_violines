import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:production_capture/logic/record_checker.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/modules/capture/capture_controller.dart';
import 'package:production_capture/widgets/app_icon.dart';

import 'fake_platform.dart';
import 'helpers.dart';

/// Lo nuevo de la guía del 30 de diciembre, con los formatos de la plataforma.
void main() {
  setUpAll(loadFonts);
  tearDown(Get.reset);

  late FakePlatform p;
  late TestTablet t;
  setUp(() => p = FakePlatform());

  Future<void> open(WidgetTester tester, String center) async {
    t = (await tester.runAsync(() => platformTablet(p)))!;
    await pumpApp(tester, on: t);
    await tapText(tester, center);
  }

  Future<void> sync(WidgetTester tester) async {
    await tester.runAsync(() => t.sync.sync(force: true));
    await settle(tester);
  }

  CaptureController c() => Get.find<CaptureController>();
  FormatSection section(String id) => c().format.sections.firstWhere((s) => s.id == id);
  Json format(int id, [String center = 'costura']) =>
      (p.home['formats'] as List).cast<Json>().firstWhere((f) => f['id'] == id && f['center'] == center);

  void header() => c()
    ..setHeader(c().format.header.firstWhere((h) => h.id == 'h-orden'), '4500129044')
    ..setHeader(c().format.header.firstWhere((h) => h.id == 'h-cliente'), 'Violines del Centro')
    ..setHeader(c().format.header.firstWhere((h) => h.id == 'h-estandar'), '60')
    ..setHeader(c().format.header.firstWhere((h) => h.id == 'h-lider'), 'Jorge Lara');

  void row(String s, int i, Map<String, String> values) {
    if (c().rowsOf(section(s)).length <= i) c().addRow(section(s));
    values.forEach((id, v) => c().setCell(InputTarget.cell(s, i, id), v));
  }

  const names = [('20811', 'Cerrar costados', '1'), ('20834', 'Pegar asa', '2'), ('20850', 'Etiquetar', '3')];
  void operators() {
    for (final (i, (a, b, m)) in names.indexed) {
      row('s-hora', i, {'t-nomina': a, 't-operacion': b, 't-maquina': m});
    }
  }

  void pieces(int i, String n, [String defects = '0', String needles = '0']) =>
      row('s-hora', i, {'t-piezas': n, 't-defectos': defects, 't-aguja': needles});

  testWidgets('horario: lo que se envía es lo de la guía', (tester) async {
    await open(tester, 'Costura');
    await openFormat(tester, '15-costura');
    expect(c().record.equipment, 'Módulo 1');
    header();
    operators();
    for (var i = 0; i < 3; i++) {
      pieces(i, '60');
    }
    await tapKey(tester, 'save');
    final f = c().format;
    expect(t.shift.recordsOf(f), hasLength(1));

    // La hora siguiente empieza con los mismos operadores, sin piezas.
    expect(c().rowsOf(section('s-hora')).map((r) => r.value('t-nomina')), ['20811', '20834', '20850']);
    expect(c().rowsOf(section('s-hora')).first.value('t-piezas'), '');
    expect(c().headerValue(c().format.header.firstWhere((h) => h.id == 'h-lider')), 'Jorge Lara');
    pieces(0, '61', '2');
    pieces(1, '41', '1', '1');
    c().setRowDisposition(section('s-hora'), 2, f.dispositions[2]);
    await settle(tester);
    expect(c().shiftTotal(section('s-hora'), section('s-hora').fields[3], c().rowsOf(section('s-hora')).first), '121');
    expect(tester.widgetList<Text>(find.descendant(of: find.byKey(const ValueKey('total-t-piezas')), matching: find.byType(Text))).map((x) => x.data),
        ['102', 'Turno 282']);
    c().openSection('s-bitacora');
    row('s-bitacora', 0, {
      'b-maquina': '2', 'b-operacion': 'Pegar asa', 'b-problema': 'Aguja rota', 'b-causa': 'Desgaste', //
      'b-accion': 'Cambio de aguja', 'b-responsable': 'Mantenimiento', 'b-inicio': '07:10',
    });
    await settle(tester);
    expect(find.text('Abierto'), findsOneWidget);
    row('s-bitacora', 0, {'b-termino': '07:24'});
    await settle(tester);
    expect(find.text('Cerrado'), findsOneWidget);
    c().closeKeyboard();
    await settle(tester);
    await tapKey(tester, 'save');

    await sync(tester);
    expect(t.sync.problem.value, '');
    expect(t.sync.unsent, 0);
    final sent = p.records[t.shift.recordsOf(f).last.id]!;
    expect([sent['equipment'], sent['identifier'], sent['disposition']], ['Módulo 1', '08:00', 'd-1']);
    expect(sent['values'], {
      'h-equipo': 'Módulo 1', 'h-orden': '4500129044', 'h-cliente': 'Violines del Centro', 'h-estandar': '60', //
      'h-lider': 'Jorge Lara', 'h-fecha': '18/12 · Turno 1',
    });
    expect(sent['alerts'], ['Operador 2: 41 piezas, abajo del estándar de 60']);
    expect(sent['alert_fields'], isEmpty);
    expect(sent['tables'], {
      's-hora': [
        {
          'disposition': 'd-1', 'alert_fields': isEmpty, //
          'values': {
            't-nomina': '20811', 't-operacion': 'Cerrar costados', 't-maquina': '1', 't-defectos': '2', //
            't-aguja': '0', 't-piezas': '61',
          },
        },
        {
          'disposition': 'd-1', 'alert_fields': ['t-piezas'], //
          'values': {
            't-nomina': '20834', 't-operacion': 'Pegar asa', 't-maquina': '2', 't-defectos': '1', //
            't-aguja': '1', 't-piezas': '41',
          },
        },
        {
          'disposition': 'd-3', 'alert_fields': isEmpty, //
          'values': {'t-nomina': '20850', 't-operacion': 'Etiquetar', 't-maquina': '3'},
        },
      ],
      's-bitacora': [
        {
          'disposition': null, 'alert_fields': isEmpty, //
          'values': {
            'b-maquina': '2', 'b-operacion': 'Pegar asa', 'b-problema': 'Aguja rota', 'b-causa': 'Desgaste', //
            'b-accion': 'Cambio de aguja', 'b-responsable': 'Mantenimiento', 'b-inicio': '07:10', 'b-termino': '07:24',
          },
        },
      ],
    });
    // Apagar y prender: la tabla sigue ahí.
    await tester.runAsync(t.restart);
    expect(t.shift.runsOf(f).single.records.last.tables['s-hora'], hasLength(3));
    await closeApp(tester);
  });

  testWidgets('horario: un paro de todo el módulo va sin datos y la hora siguiente conserva todo', (tester) async {
    await open(tester, 'Costura');
    await openFormat(tester, '15-costura');
    header();
    operators();
    for (var i = 0; i < 3; i++) {
      pieces(i, '60');
    }
    await tapKey(tester, 'save');
    await tapKey(tester, 'disposition-Paro de producción');
    await tapKey(tester, 'save');
    final f = c().format;
    expect(c().rowsOf(section('s-hora')), hasLength(3));
    expect(c().headerValue(c().format.header.firstWhere((h) => h.id == 'h-orden')), '4500129044');
    await sync(tester);
    final sent = p.records[t.shift.recordsOf(f).last.id]!;
    expect([sent['disposition'], sent['values'], sent['tables']], ['d-2', isEmpty, isEmpty]);
    expect(t.sync.unsent, 0);
    await closeApp(tester);
  });

  testWidgets('horario: dice qué falta, y se teclea en la tabla', (tester) async {
    await open(tester, 'Costura');
    await openFormat(tester, '15-costura');
    await tapKey(tester, 'save');
    expect(find.textContaining('Falta: '), findsWidgets);
    expect(t.shift.recordsOf(c().format), isEmpty);
    await tapKey(tester, 'cell-s-hora-0-t-nomina');
    await type(tester, '20811');
    expect(c().rowsOf(section('s-hora')).single.value('t-nomina'), '20811');
    await tapText(tester, 'Siguiente →');
    await type(tester, 'asa');
    expect(c().rowsOf(section('s-hora')).single.value('t-operacion'), 'Asa');
    await tapText(tester, 'Ocultar');
    await tapKey(tester, 'add-s-hora');
    await tapText(tester, 'Ocultar');
    await tapKey(tester, 'remove-s-hora-0');
    expect(c().rowsOf(section('s-hora')).single.isEmpty, isTrue);
    await tapKey(tester, 'choice-h-lider');
    await tester.tap(find.text('Marta Ríos').last);
    await settle(tester);
    expect(c().record.header['h-lider'], 'Marta Ríos');
    await closeApp(tester);
  });

  testWidgets('horario: sin líderes en la plataforma, lo dice', (tester) async {
    final header = (format(15)['sections'] as List).cast<Json>().first['fields'] as List;
    header.cast<Json>().firstWhere((x) => x['id'] == 'h-lider')['options'] = <String>[];
    await open(tester, 'Costura');
    await openFormat(tester, '15-costura');
    await tapKey(tester, 'save');
    expect(find.textContaining('No hay líderes registrados'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('cada módulo lleva su turno', (tester) async {
    await open(tester, 'Costura');
    await openFormat(tester, '15-costura');
    final f = c().format;
    for (final m in ['Módulo 1', 'Módulo 2']) {
      if (m != 'Módulo 1') c().setHeader(c().format.header.firstWhere((h) => h.source == HeaderSource.equipment), m);
      expect([c().record.equipment, c().record.slot, c().saved.length], [m, c().schedule!.slots.first.id, 0]);
      header();
      operators();
      for (var i = 0; i < 3; i++) {
        pieces(i, '60');
      }
      await settle(tester);
      await tapKey(tester, 'save');
    }
    t.shift.finishShift(c().format);
    await sync(tester);
    expect(t.sync.unsent, 0);
    expect(p.records.values.map((r) => (r['run'] as Json)['client_id']).toSet(), hasLength(2));
    expect(p.closed, {t.shift.runOf(f, module: 'Módulo 2')!.id});
    expect(t.shift.runOf(f, module: 'Módulo 1')!.isFinished, isFalse);
    await closeApp(tester);
  });

  Future<void> hours(WidgetTester tester) async {
    await openFormat(tester, '15-costura');
    header();
    operators();
    pieces(0, '60');
    pieces(1, '60');
    c().setRowDisposition(section('s-hora'), 2, c().format.dispositions[1]);
    await settle(tester);
    await tapKey(tester, 'save');
    await tap(tester, icon(AppIcons.home));
  }

  testWidgets('limpieza: por máquina, con la disposición del horario; pide todas para terminar', (tester) async {
    await open(tester, 'Costura');
    await hours(tester);
    await openFormat(tester, '11-costura');
    expect(c().record.slot, 'Máquina 1');
    expect(find.text('Según Horario de producción: en paro 0 de 1 horas capturadas.'), findsOneWidget);
    void clean() {
      for (final f in c().sections.expand((s) => s.fields)) {
        c().answerPoint(f, PointAnswer.conforming);
      }
    }

    // Parada, pero el horario dice que produjo: se avisa y queda como elegida a mano.
    await tapKey(tester, 'disposition-Paro de producción');
    expect(find.textContaining('Revisa: Horario de producción tiene producción de esta máquina en 1 de 1 horas'),
        findsOneWidget);
    await tapKey(tester, 'disposition-Producción en curso');
    clean();
    await tapKey(tester, 'save');
    clean();
    await tapKey(tester, 'save');
    expect(c().record.slot, 'Máquina 3');
    expect(c().isIdle, isTrue); // el operador de la 3 estuvo en paro
    await tapKey(tester, 'save');
    expect(find.textContaining('todavía no tiene horas de esta máquina'), findsOneWidget);
    expect(c().missingUnits, [for (final n in [4, 5, 6]) 'Módulo 1 · Máquina $n']);
    await tapText(tester, 'Terminar turno');
    expect(find.text('Terminar y enviar a la plataforma'), findsNothing);
    final f = c().format;
    expect(t.shift.isFinished(f), isFalse);
    while (c().canStartNew) {
      clean();
      await tapKey(tester, 'save');
    }
    await sync(tester);
    final sent = {for (final r in t.shift.recordsOf(f)) r.slot: p.records[r.id]!};
    expect(sent.keys, [for (var i = 1; i <= 6; i++) 'Máquina $i']);
    expect(sent['Máquina 1']!['equipment'], 'Módulo 1');
    expect(sent['Máquina 1']!['identifier'], 'Máquina 1');
    expect([for (final r in sent.values) '${r['disposition']} ${r['disposition_source']}'], [
      'd-1 interpreted', 'd-1 interpreted', 'd-2 interpreted', 'd-1 manual', 'd-1 manual', 'd-1 manual', //
    ]);
    await tapText(tester, 'Terminar turno');
    await tapText(tester, 'Terminar y enviar a la plataforma');
    await sync(tester);
    expect(t.sync.unsent, 0);
    expect(p.closed, hasLength(1));
    await closeApp(tester);
  });

  testWidgets('limpieza: si la plataforma dice que faltan máquinas, el turno se reabre', (tester) async {
    await open(tester, 'Costura');
    await openFormat(tester, '11-costura');
    final f = c().format;
    while (c().canStartNew) {
      c().setDisposition(f.dispositions[1]);
      await settle(tester);
      await tapKey(tester, 'save');
    }
    // Mientras tanto agregan una máquina al módulo.
    ((format(11)['equipment'] as List).cast<Json>().firstWhere((e) => e['name'] == 'Módulo 1')['machines'] as List)
        .add('Máquina 7');
    await tapText(tester, 'Terminar turno');
    await tapText(tester, 'Terminar y enviar a la plataforma');
    await sync(tester);
    expect(p.closed, isEmpty);
    expect(t.shift.runOf(f, module: 'Módulo 1')!.isFinished, isFalse);
    expect(find.textContaining('Máquina 7'), findsWidgets);
    await closeApp(tester);
  });

  testWidgets('un formato con permisos rechaza a los demás', (tester) async {
    format(15)['allowed_users'] = [10];
    await open(tester, 'Costura');
    await openFormat(tester, '15-costura');
    expect(find.text('Esa nómina no tiene permiso para capturar Horario de producción.'), findsOneWidget);
    expect(Get.isRegistered<CaptureController>(), isFalse);
    for (final d in '20702'.split('')) {
      await tapKey(tester, 'payroll-$d');
    }
    await tapKey(tester, 'payroll-enter');
    expect(t.shift.user.value!.name, 'Jorge Lara');
    expect(c().format.id, '15-costura');
    await closeApp(tester);
  });

  testWidgets('kits: el consecutivo sigue la cuenta de la orden, también sin red', (tester) async {
    await open(tester, 'Corte');
    await openFormat(tester, '3-corte');
    final order = c().format.header.firstWhere((h) => h.id == 'h-orden');
    c().setHeader(order, '4500129030');
    expect(c().record.value('c-noKit'), '43');
    c().setHeader(order, 'NUEVA');
    expect(c().record.value('c-noKit'), '1');
    c().setHeader(order, '4500129030');
    void fill() => c()
      ..setValues({
        'c-folio': 'K-9${c().saved.length}', 'c-cantidad': '10', 'c-entrego': '20517', 'c-recibio': '20481', //
        'c-acc': 'Completos', 'c-modLin': 'Módulo 1',
      });
    fill();
    await settle(tester);
    t.network.up = false;
    await tapKey(tester, 'save');
    expect(t.shift.recordsOf(c().format), hasLength(1));
    expect(c().record.value('c-noKit'), '44');
    await tap(tester, icon(AppIcons.home));

    // En Costura aparece por verificar aunque no se haya enviado.
    await tapText(tester, 'Corte');
    await openFormat(tester, '8-corte');
    expect(c().pending.map((x) => x.name), containsAll(['Kit 41 · K-3301', 'Kit 41 · K-3401', 'Kit 43 · K-90']));
    final x = c().pending.firstWhere((x) => x.name == 'Kit 43 · K-90');
    await tapKey(tester, 'pending-${x.id}');
    expect([c().record.value('c-orden'), c().record.value('c-kit')], ['4500129030', '43']);
    c().setValues({'c-ingreso': '11:20'});
    for (final f in c().sections.expand((s) => s.fields).where((f) => f.id.startsWith('c-i') && f.id != 'c-ingreso')) {
      c().answerPoint(f, PointAnswer.conforming);
    }
    await settle(tester);
    await tapKey(tester, 'save');
    expect(c().pending.map((x) => x.name), isNot(contains('Kit 43 · K-90')));
    t.network.up = true;
    await sync(tester);
    expect(t.sync.unsent, 0);
    expect(p.records.values.map((r) => r['identifier']), ['Kit 43 · K-90', 'Kit 43 · K-90']);
    await closeApp(tester);
  });

  testWidgets('un kit que ya verificó otra tableta no se guarda otra vez', (tester) async {
    (p.home['linked_captures'] as List).add({
      'format': 8, 'identifier': 'Kit 9', 'equipment': '', 'captured_at': '2026-12-18T10:00:00-06:00', //
      'values': {'c-orden': 'op-1', 'c-kit': '9'},
    });
    await open(tester, 'Corte');
    await openFormat(tester, '8-corte');
    c().setValues({'c-orden': 'OP-1', 'c-kit': '9'});
    c().save();
    await settle(tester);
    expect(c().saved, isEmpty);
    expect(find.textContaining('Kit 9 de la orden OP-1 ya está capturado.'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('Linner: «No aplica» se envía como N/A y no se pide', (tester) async {
    await open(tester, 'Violines');
    await openFormat(tester, '7-violines');
    c().openSection('s-med');
    await settle(tester);
    await tapKey(tester, 'skip-c-fuelle');
    expect(find.text('Este saco no la lleva'), findsOneWidget);
    expect(c().record.actual['c-fuelle'], notApplicableText);
    c().setValues({'c-orden': 'OP-1', 'c-desc': 'Linner', 'c-lote': 'L1', 'c-prep': 'A'});
    for (final f in section('s-med').fields.where((f) => f.id != 'c-fuelle')) {
      c()
        ..setCell(InputTarget.specification(f.id), '10')
        ..setCell(InputTarget.actual(f.id), '10');
    }
    c().answerPoint(section('s-blo').fields.single, PointAnswer.conforming);
    await settle(tester);
    await tapKey(tester, 'save');
    await sync(tester);
    expect(t.sync.unsent, 0);
    final sent = p.records.values.single;
    expect((sent['values'] as Json)['c-fuelle'], 'N/A');
    expect((sent['order_values'] as Json).keys, isNot(contains('c-fuelle')));
    expect(sent['alerts'], isEmpty);
    await closeApp(tester);
  });

  testWidgets('las nóminas de los kits ajenos no quedan en la tableta', (tester) async {
    await open(tester, 'Corte');
    final rows = await tester.runAsync(() => t.db.customSelect('SELECT value FROM preferences').get());
    expect(rows!.map((r) => '${r.data}').join(), allOf(isNot(contains('20481')), isNot(contains('20517'))));
    await closeApp(tester);
  });
}

extension on CaptureController {
  void setValues(Map<String, String> v) => v.forEach((id, x) => setCell(InputTarget.value(id), x));

}
