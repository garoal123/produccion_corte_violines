import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/foundation.dart' show ValueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:production_capture/data/local_store.dart';
import 'package:production_capture/logic/inspection_schedule.dart';
import 'package:production_capture/logic/payroll_hash.dart';
import 'package:production_capture/logic/record_body.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/modules/capture/capture_controller.dart';
import 'package:production_capture/services/shift_service.dart';
import 'package:production_capture/services/sync_service.dart';

import 'fake_platform.dart';
import 'helpers.dart';

const anaHash = '804fa45017afdc27a7388bf767a588bd743ea3054c1955b783bf7044348c2b77';

/// El primer rollo de la guía (07:42).
CaptureRecord roll([String folio = 'R-24117']) => CaptureRecord()
  ..equipment = 'Cortadora 1'
  ..header.addAll({'h-orden': 'OP-48213', 'h-comp': 'Cuerpo 42 pulg'})
  ..values.addAll({
    'c-folio': folio,
    'c-sap': '3000010845',
    'c-kgEnt': '182.5',
    'c-ydsRollo': '1450',
    'c-ydsReal': '1438',
    'c-largo': '42',
    'c-cortes': '620',
  })
  ..dirty = true;

/// Abre el formato para otro módulo, desde el inicio.
Future<void> openFormatAfter(WidgetTester tester, TestTablet t, String id, String module) async {
  t.shift.equipment.value = module;
  await settle(tester);
  await openFormat(tester, id);
}

/// Un formato que se captura por máquina, sobre el de Limpieza Corte.
Json machineCleaning(FakePlatform p) {
  final base = p.formats.firstWhere((f) => f['id'] == 5);
  return {
    ...jsonDecode(jsonEncode(base)) as Json,
    'id': 20,
    'center': 'costura',
    'short_name': 'Limpieza Costura',
    'capture_unit': 'maquina',
    'require_all_units': true,
    'sections': [
      {
        ...(base['sections'] as List).first as Json,
        'fields': [
          {...((base['sections'] as List).first['fields'] as List)[1] as Json, 'id': 'h-linea', 'name': 'Línea', 'auto_value': 'equipo'},
        ],
      },
      {
        ...(base['sections'] as List)[1] as Json,
        'fields': [
          {...((base['sections'] as List)[1]['fields'] as List).first as Json, 'applies_to': <String>[]},
        ],
      },
      (base['sections'] as List).last,
    ],
    'equipment': [
      {'id': 10, 'name': 'Línea 1', 'machines': ['Máquina 1', 'Máquina 2']},
      {'id': 11, 'name': 'Línea 2', 'machines': ['Máquina 1']},
      {'id': 12, 'name': 'Línea 3', 'machines': <String>[]},
    ],
  };
}

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  late FakePlatform p;
  late TestTablet t;
  late CaptureFormat cutting;

  setUp(() async {
    p = FakePlatform();
    t = await platformTablet(p);
    t.shift.selectWorkCenter('corte');
    cutting = formatOf(t.shift, '1-corte');
  });

  String catalog(CaptureFormat f, String field) =>
      f.sections.expand((s) => s.catalogs).firstWhere((c) => Catalog.fieldId(c) == field);

  CaptureRecord save(CaptureRecord r) {
    t.shift
      ..openCapture(cutting)
      ..save(cutting, r)
      ..closeCapture(cutting);
    return r;
  }

  void finish() => t.shift
    ..openCapture(cutting)
    ..finishShift(cutting)
    ..closeCapture(cutting);

  void correct(CaptureRecord old, void Function(CaptureRecord) change) {
    final r = old.copy();
    change(r);
    t.shift
      ..openCapture(cutting)
      ..save(cutting, r, replaces: old)
      ..closeCapture(cutting);
  }

  CaptureRecord only() => t.shift.recordsOf(cutting).single;

  group('Lo que se envía', () {
    test('un rollo es el de la guía', () async {
      t.clock.now = DateTime(2026, 12, 18, 7, 42, 10);
      save(roll()
        ..keys[catalog(cutting, 'k-desp')] = {'02': '2.0', '01': '3.1'}
        ..keys[catalog(cutting, 'k-rech')] = {'01': '1.9'});
      await t.sync.sync();
      expect(t.sync.problem.value, '');
      final sent = p.records.values.single;
      expect(sent['values'], {
        'h-orden': 'OP-48213', 'h-comp': 'Cuerpo 42 pulg', 'h-tela': '3000010845', 'h-fecha': '18/12 · Turno 1', //
        'c-folio': 'R-24117', 'c-sap': '3000010845', 'c-kgEnt': '182.5', 'c-ydsRollo': '1450', 'c-ydsReal': '1438',
        'c-largo': '42', 'c-cortes': '620', 'c-folioDev': 'R-24117',
      });
      expect(sent['keys'], {
        'k-desp': [{'key': '01', 'quantity': '3.1'}, {'key': '02', 'quantity': '2.0'}],
        'k-rech': [{'key': '01', 'quantity': '1.9'}],
      });
      expect(sent['captured_at'], startsWith('2026-12-18T07:42:10'));
      expect([sent['type'], sent['format'], sent['format_version'], sent['center']], ['record', 1, 1, 'corte']);
      expect([sent['equipment'], sent['identifier'], sent['user_hash']], ['Cortadora 1', '', anaHash]);
      expect([sent['disposition'], sent['alerts'], sent['alert_fields'], sent['label']], [null, isEmpty, isEmpty, null]);
      expect(t.shift.runOf(cutting)!.folio, 'T-1017');
    });

    test('la alerta de desperdicio, igual que en la guía', () async {
      save(roll()
        ..values['c-kgEnt'] = '132'
        ..keys[catalog(cutting, 'k-desp')] = {'02': '6.3'}
        ..notes = 'Empalmes al final del rollo');
      await t.sync.sync();
      final sent = p.records.values.single;
      expect(sent['alerts'], ['Desperdicio de 4.77 % (máximo 3 %)']);
      expect(sent['alert_fields'], ['k-desp']);
    });

    test('limpieza: solo los puntos de ese equipo', () async {
      final f = formatOf(t.shift, '5-corte');
      final r = CaptureRecord(slot: 'Cortadora 1')
        ..equipment = 'Cortadora 1'
        ..notes = 'Falta aspiradora industrial';
      for (var i = 1; i <= 6; i++) {
        r.points['c-l$i'] =
            i == 3 ? PointAnswer.nonconforming : i == 6 ? PointAnswer.notApplicable : PointAnswer.conforming;
      }
      t.shift
        ..openCapture(f)
        ..save(f, r);
      await t.sync.sync();
      final sent = p.records[r.id]!;
      expect(sent['identifier'], 'Cortadora 1');
      expect(sent['values'], {
        'h-area': 'Corte e impresión', 'h-grupo': 'Turno 1', 'h-fecha': '18/12 · Turno 1', //
        'c-l1': 'Realizada', 'c-l2': 'Realizada', 'c-l3': 'No realizada', 'c-l4': 'Realizada', 'c-l5': 'Realizada',
        'c-l6': 'N/A',
      }..remove(f.header.any((h) => h.id == 'h-area') ? '' : 'h-area'));
      expect((sent['alerts'] as List).single, endsWith('no realizada'));
      expect(sent['alert_fields'], ['c-l3']);
    });

    test('el grupo sale de quien captura, se puede cambiar y lo conserva otra tableta', () async {
      final p = FakePlatform();
      for (final f in p.formats) {
        for (final s in (f['sections'] as List).cast<Json>()) {
          for (final x in (s['fields'] as List).cast<Json>().where((x) => x['id'] == 'h-grupo')) {
            x.addAll({'auto_value': 'grupo', 'options': ['A', 'B', 'C']});
          }
        }
      }
      for (final u in ((p.home['users'] as Json)['entries'] as List).cast<Json>()) {
        u['group'] = 'B';
      }
      final t = await platformTablet(p);
      t.shift.selectWorkCenter('corte');
      final f = formatOf(t.shift, '5-corte');
      expect(t.shift.configuration.groups, ['A', 'B', 'C']);
      expect(f.header.singleWhere((h) => h.id == 'h-grupo').source, HeaderSource.group);
      t.shift.openCapture(f);
      addTearDown(Get.reset);
      Get
        ..put(t.shift)
        ..put(t.sync);
      final c = CaptureController()..onInit();
      expect(c.record.group, 'B');
      c.setHeader(HeaderSource.group, 'C');
      for (final x in f.sectionsOf(c.record).expand((s) => s.fields)) {
        c.record.points[x.id] = PointAnswer.conforming;
      }
      final id = c.record.id;
      t.shift.save(f, c.record);
      await t.sync.sync();
      expect((p.records[id]!['values'] as Json)['h-grupo'], 'C');
      // Lo que llega de otra tableta no pierde el grupo al corregirse.
      final body = RecordBody(t.shift.checkerFor(f), t.shift.autoValuesFor(f), t.shift.runOf(f)!);
      final back = body.decode({...p.records[id]!, 'captured_at': '2026-12-18T07:42:10-06:00'});
      expect((body.encode(back, const [], userHash: '')['values'] as Json)['h-grupo'], 'C');
    });

    group('limpieza por máquina', () {
      setUp(() async {
        p.formats.add(machineCleaning(p));
        t = await platformTablet(p);
        t.shift.selectWorkCenter('costura');
      });

      testWidgets('se elige la línea y se captura cada máquina', (tester) async {
        await pumpApp(tester, on: t);
        final f = formatOf(t.shift, '20-costura');
        await openFormat(tester, f.id);
        final c = Get.find<CaptureController>();
        Future<void> save() async {
          c.answerPoint(f.sections.first.fields.first, PointAnswer.conforming);
          await settle(tester);
          await tapKey(tester, 'save');
        }

        expect(find.byKey(const ValueKey('slot-Línea 2 · Máquina 1')), findsNothing);
        c.setHeader(HeaderSource.equipment, 'Línea 2');
        await settle(tester);
        expect(c.record.slot, 'Línea 2 · Máquina 1');
        await save();
        // La línea quedó completa: sigue la primera que falta.
        expect((c.record.equipment, c.record.slot), ('Línea 1', 'Línea 1 · Máquina 1'));
        await save();
        expect(c.record.slot, 'Línea 1 · Máquina 2');
        // La plataforma no cerraría el turno con una línea a medias.
        await tapText(tester, 'Terminar turno');
        expect(find.textContaining('falta: Línea 1 · Máquina 2.'), findsOneWidget);
        expect(t.shift.isFinished(f), isFalse);
        // Elegir una línea ya completa abre lo guardado; no lo repite.
        c.setHeader(HeaderSource.equipment, 'Línea 2');
        expect((c.isNew, c.record.slot), (false, 'Línea 2 · Máquina 1'));
        c.setHeader(HeaderSource.equipment, 'Línea 1');
        expect((c.isNew, c.record.slot), (true, 'Línea 1 · Máquina 2'));
        await save();
        // Línea 3 no se ha empezado: no hace falta.
        expect(c.schedule!.open(c.saved), isEmpty);
        await save();
        expect(c.canStartNew, isFalse);

        await tester.runAsync(t.sync.sync);
        expect({for (final r in p.records.values) (r['equipment'], r['identifier'])}, {
          ('Línea 2', 'Máquina 1'), ('Línea 1', 'Máquina 1'), ('Línea 1', 'Máquina 2'), ('Línea 3', 'Línea 3'), //
        });
        for (final r in p.records.values) {
          expect((r['values'] as Json)['h-linea'], r['equipment']);
        }
        await closeApp(tester);
      });

      test('otra tableta reconoce las máquinas ya capturadas', () async {
        final f = formatOf(t.shift, '20-costura');
        t.shift
          ..openCapture(f)
          ..save(
              f,
              CaptureRecord(slot: 'Línea 2 · Máquina 1')
                ..equipment = 'Línea 2'
                ..points[f.sections.first.fields.first.id] = PointAnswer.conforming);
        await t.sync.sync();
        final body = RecordBody(t.shift.checkerFor(f), t.shift.autoValuesFor(f), t.shift.runOf(f)!);
        final r = body.decode(p.records.values.single);
        expect((r.equipment, r.slot), ('Línea 2', 'Línea 2 · Máquina 1'));
      });
    });

    group('horario por módulo', () {
      late CaptureFormat f;
      setUp(() async {
        p.formats.add(jsonDecode(File('test/fixtures/hourly.json').readAsStringSync()) as Json);
        t = await platformTablet(p);
        t.shift.selectWorkCenter('costura');
        f = formatOf(t.shift, '15-costura');
      });

      Future<void> fill(WidgetTester tester, String cell, String keys) async {
        await tapKey(tester, 'cell-$cell');
        await type(tester, keys);
      }

      testWidgets('cada módulo lleva su turno y sus renglones pasan a la hora siguiente', (tester) async {
        await pumpApp(tester, on: t);
        expect(find.textContaining('cada hora · Módulo 1'), findsOneWidget);
        await openFormat(tester, f.id);
        final c = Get.find<CaptureController>();
        expect(c.nameOf(c.record, 0), 'Hora 07:00');
        await tapKey(tester, 'save');
        expect(c.missingText(c.errors, 9), 'Orden, Estándar por hora, Líder, al menos un operador');
        await tapKey(tester, 'header-h-orden');
        await type(tester, 'op1');
        await tapKey(tester, 'header-h-estandar');
        await type(tester, '60');
        c.chooseHeader(c.format.header.firstWhere((h) => h.id == 'h-lider'), 'Marta Ríos');
        for (final (i, payroll) in ['11111', '22222'].indexed) {
          await tapKey(tester, 'add-row');
          await type(tester, payroll);
          await fill(tester, '$i-t-operacion', 'coser');
          await fill(tester, '$i-t-maquina', '$i');
        }
        await fill(tester, '0-t-piezas', '40');
        // La segunda máquina paró: no pide piezas.
        c.setRowDisposition(1, 'Paro de producción');
        await settle(tester);
        await settle(tester);
        // Abajo del estándar se resalta, pero no es una alerta.
        expect([for (final r in c.checker.evaluate(c.record, c.saved)) (r.detail, r.alert)],
            [('1 de 1 por abajo de 60 por hora', false), ('1 de 2 en la hora', false)]);
        await tapKey(tester, 'save');

        expect(c.nameOf(c.record, 1), 'Hora 08:00');
        final rows = c.record.tables['s-hora']!;
        expect([for (final r in rows) r.value('t-nomina')], ['11111', '22222']);
        expect([for (final r in rows) r.value('t-piezas')], ['', '']);
        expect(rows[1].disposition, '');
        expect(find.text('Turno 40'), findsNWidgets(2)); // su renglón y el total
        await fill(tester, '0-t-piezas', '35');
        expect(find.text('Turno 75'), findsNWidgets(2));

        // Otro módulo es otro turno; lo de este se queda a medias.
        c.setHeader(HeaderSource.equipment, 'Módulo 2');
        await settle(tester);
        expect((c.saved.length, c.record.equipment, c.record.tables['s-hora']!.length), (0, 'Módulo 2', 0));
        c.setHeader(HeaderSource.equipment, 'Módulo 1');
        await settle(tester);
        expect((c.saved.length, c.record.tables['s-hora']![0].value('t-piezas')), (1, '35'));
        await fill(tester, '1-t-piezas', '20');
        await tapKey(tester, 'tab-s-bitacora');
        await tapKey(tester, 'add-row');
        await type(tester, 'm1');
        await fill(tester, '0-b-problema', 'hilo');
        await fill(tester, '0-b-inicio', '0710');
        await tapKey(tester, 'save');
        expect(c.record.tables['s-bitacora'], isEmpty); // cada hora lleva sus eventos
        c.setDisposition(c.format.dispositions[1]);
        await settle(tester);
        await tapKey(tester, 'save');

        await tapText(tester, 'Terminar turno');
        expect(find.textContaining('Hay 1 evento de «Bitácora del turno» sin hora de término.', findRichText: true),
            findsOneWidget);
        await tapText(tester, 'Terminar y enviar a la plataforma');
        expect(find.textContaining('cada hora · Módulo 2'), findsOneWidget);
        t.shift.equipment.value = 'Módulo 1';
        await settle(tester);
        expect(find.text('Turno terminado'), findsOneWidget);
        await openFormatAfter(tester, t, f.id, 'Módulo 2');
        final c2 = Get.find<CaptureController>();
        expect(c2.record.equipment, 'Módulo 2');
        c2.setHeader(HeaderSource.equipment, 'Módulo 1'); // ya se terminó
        expect(c2.record.equipment, 'Módulo 2');

        // Al terminar ya empezó a enviar: avanza con el reloj de la prueba.
        for (var i = 0; i < 100 && p.closed.isEmpty; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
          await tester.pump(const Duration(milliseconds: 10));
        }
        expect(t.sync.rejected, isEmpty);
        expect(p.closed, hasLength(1));
        final sent = p.records.values.toList();
        expect([for (final r in sent) r['identifier']],
            ['Hora 1 · 06:00 a 07:00', 'Hora 2 · 07:00 a 08:00', 'Hora 3 · 08:00 a 09:00']);
        expect(sent[0]['tables'], {
          's-hora': [
            {'values': {'t-nomina': '11111', 't-operacion': 'Coser', 't-maquina': '0', 't-piezas': '40'}, 'disposition': 'd-1'},
            {'values': {'t-nomina': '22222', 't-operacion': 'Coser', 't-maquina': '1'}, 'disposition': 'd-2'},
          ],
          's-bitacora': isEmpty,
        });
        expect(sent[2]['disposition'], 'd-2');
        expect(sent[2]['tables'], isEmpty);
        await closeApp(tester);
      });

      test('Limpieza Costura toma el paro de cada máquina del horario', () async {
        final hourly = p.formats.firstWhere((x) => x['id'] == 15);
        p.formats.add({
          ...machineCleaning(p),
          'dispositions': hourly['dispositions'],
          'disposition_from': {'format': 15, 'column': 't-maquina'},
        });
        final h = CaptureRecord(slot: '420')
          ..equipment = 'Línea 1'
          ..tables['s-hora'] = [
            RecordRow(disposition: 'Paro de producción')..values.addAll({'t-maquina': '1'}),
            RecordRow()..values.addAll({'t-maquina': 'Máquina 2', 't-piezas': '3'}),
          ];
        p.home['interpreted_dispositions'] = [
          for (final (machine, id, hours) in [('Máquina 1', 'd-2', 1), ('1', 'd-1', 3)])
            {
              'format': 20, 'center': 'costura', 'date': '2026-12-18', 'shift': 'Turno 1', //
              'equipment': 'Línea 2', 'machine': machine, 'disposition': id, 'hours': hours,
            },
        ];
        t = await platformTablet(p);
        t.shift.selectWorkCenter('costura');
        f = formatOf(t.shift, '15-costura');
        t.shift.equipment.value = 'Línea 1';
        t.shift
          ..openCapture(f)
          ..save(f, h)
          ..closeCapture(f);
        final cleaning = formatOf(t.shift, '20-costura');
        MachineStatus? of(String line, String machine) => t.shift.machineStatus(cleaning, line, machine);
        expect(of('Línea 1', 'Máquina 1'), (disposition: 'Paro de producción', idle: 1, hours: 1));
        expect(of('Línea 1', 'Máquina 2'), (disposition: '', idle: 0, hours: 1));
        expect(of('Línea 1', 'Máquina 3'), isNull);
        // Otra hora con producción: ya no es un paro del turno.
        t.shift
          ..openCapture(f)
          ..save(f, CaptureRecord(slot: '480')
            ..equipment = 'Línea 1'
            ..tables['s-hora'] = [RecordRow()..values.addAll({'t-maquina': '1', 't-piezas': '3'})])
          ..closeCapture(f);
        expect(of('Línea 1', 'Máquina 1'), (disposition: '', idle: 1, hours: 2));
        // De otra tableta manda el que cubre más horas.
        expect(of('Línea 2', 'Máquina 1'), (disposition: '', idle: null, hours: 3));
      });

      test('lo que se guarda se lee igual al reabrir y en otra tableta', () async {
        CaptureRecord hour(String equipment) => CaptureRecord(slot: '420')
          ..equipment = equipment
          ..header.addAll({'h-orden': 'OP-1', 'h-estandar': '60', 'h-lider': 'Marta Ríos'})
          ..tables['s-hora'] = [
            RecordRow(disposition: 'Paro de producción')
              ..values.addAll({'t-nomina': '11111', 't-operacion': 'Coser', 't-maquina': '1'}),
          ];
        for (final module in ['Módulo 1', 'Módulo 2']) {
          t.shift.equipment.value = module;
          t.shift
            ..openCapture(f)
            ..save(f, hour(module))
            ..closeCapture(f);
        }
        await t.sync.sync();
        final sent = p.records.values.toList();
        expect(sent.map((r) => (r['run'] as Json)['client_id']).toSet(), hasLength(2));

        await t.restart();
        t.shift.selectWorkCenter('costura');
        f = formatOf(t.shift, '15-costura');
        void check() {
          for (final module in ['Módulo 1', 'Módulo 2']) {
            t.shift.equipment.value = module;
            final r = t.shift.recordsOf(f).single;
            expect((r.equipment, r.slot), (module, '420'));
            expect(r.tables['s-hora']!.single.toJson(), hour(module).tables['s-hora']!.single.toJson());
          }
        }

        check();
        p.home['runs'] = [
          for (final r in sent)
            {
              'client_id': (r['run'] as Json)['client_id'], 'folio': 'T-1', 'status': 'abierta', 'center': 'costura', //
              'shift': 'Turno 1', 'shift_date': '2026-12-18', 'format': 15, 'equipment': r['equipment'],
              'last_record_at': r['captured_at'],
              'records': [{...r, 'number': 1, 'corrected_at': null, 'user': {'id': 7, 'full_name': 'Ana Torres'}}],
            },
        ];
        t = await platformTablet(p);
        t.shift.selectWorkCenter('costura');
        f = formatOf(t.shift, '15-costura');
        check();
      });
    });

    test('el kit de Corte llega con su módulo, y corregirlo no lo deja pendiente', () async {
      p.formats.firstWhere((x) => x['id'] == 8)['linked_format'] = {
        'format': 3,
        'fields': [
          {'own_field': 'c-orden', 'linked_field': 'h-orden', 'identifies': true},
          {'own_field': 'c-kit', 'linked_field': 'c-noKit', 'identifies': true},
          {'own_field': 'h-equipo', 'linked_field': 'c-modLin', 'identifies': false},
        ],
      };
      t = await platformTablet(p);
      final cut = formatOf(t.shift, '3-corte'), f = formatOf(t.shift, '8-costura');
      expect((cut.noun.numberField, cut.noun.nameField), ('c-noKit', 'c-folio'));
      t.shift
        ..selectWorkCenter('corte')
        ..openCapture(cut)
        ..save(
            cut,
            CaptureRecord()
              ..header['h-orden'] = 'OP-1'
              ..values.addAll({'c-noKit': '7', 'c-folio': 'K-7', 'c-modLin': 'Módulo 3'}))
        ..selectWorkCenter('costura')
        ..openCapture(f);
      final r = CaptureRecord();
      expect(t.shift.fillLinked(f, r), isTrue);
      expect((r.header['h-equipo'], r.value('c-kit')), ('Módulo 3', '7'));
      expect(t.shift.linkedFolio(f, t.shift.linkedOf(f, r)!), 'K-7');
      r.header['h-equipo'] = 'Módulo 4';
      t.shift.save(f, r);
      expect(t.shift.pendingLinked(f), isEmpty);
    });

    testWidgets('los kits de otra tableta salen una vez, menos los que ya verificó', (tester) async {
      p.formats.firstWhere((x) => x['id'] == 8)['linked_format'] = {
        'format': 3,
        'fields': [
          {'own_field': 'c-orden', 'linked_field': 'h-orden'},
          {'own_field': 'c-kit', 'linked_field': 'c-noKit'},
        ],
      };
      p.home['linked_captures'] = [
        for (final (i, kit) in ['7', '8', '8', '9'].indexed)
          {
            'format': 3,
            'identifier': '',
            'equipment': '',
            'captured_at': '2026-12-18T09:0$i:00-06:00',
            'values': {'h-orden': 'OP-1', 'c-noKit': kit},
          },
        {
          'format': 8,
          'identifier': 'Kit 9',
          'equipment': '',
          'captured_at': '2026-12-18T10:00:00-06:00',
          'values': {'c-orden': 'OP-1', 'c-kit': '9'},
        },
      ];
      t = await platformTablet(p);
      await pumpApp(tester, on: t);
      await tapText(tester, 'Costura');
      expect(find.textContaining('2 por verificar'), findsOneWidget);
      await openFormat(tester, '8-costura');
      expect(find.text('Kit 7'), findsNWidgets(2)); // la lista y el encabezado
      expect(find.text('Por verificar'), findsNWidgets(2));
      await tapText(tester, 'Kit 8');
      expect(Get.find<CaptureController>().record.value('c-kit'), '8');
      // El 9 lo verificó otra tableta: tecleado a mano tampoco se guarda.
      final c = Get.find<CaptureController>()..record.values['c-kit'] = '9';
      c.save();
      await settle(tester);
      expect(c.saved, isEmpty);
      expect(find.textContaining('Kit 9 de la orden OP-1 ya está capturado.'), findsOneWidget);
      await closeApp(tester);
    });

    test('impresión: la revisión de inicio, y un paro sin captura', () async {
      final f = formatOf(t.shift, '4-corte');
      t.shift.openCapture(f);
      final slot = InspectionSchedule(f, t.shift.shift).slots.firstWhere((s) => s.id != initialSlotId).id;
      final stop = CaptureRecord(slot: slot)
        ..equipment = 'Impresora 1'
        ..disposition = 'Paro de producción'
        ..notes = 'Sin tinta';
      t.shift.save(f, stop);
      await t.sync.sync();
      expect(p.records[stop.id]!['disposition'], 'd-2');
      expect(p.records[stop.id]!['values'], isEmpty);
      expect(p.records[stop.id]!['identifier'], startsWith('Revisión 1 · 06:00 a 08:00'));
    });

    test('la nómina no sale de la tableta', () async {
      final ana = await findByPayroll('20481', t.shift.authorizedUsers);
      expect(ana!.name, 'Ana Torres');
      save(roll());
      await t.sync.sync();
      expect(p.requests.any((r) => r.url.path.contains('access')), isFalse);
      expect(p.syncs.map((r) => r.body).join(), isNot(contains('20481')));
    });
  });

  group('La cola', () {
    test('sin red se junta; al volver sale en orden y una sola vez', () async {
      t.network.up = false;
      save(roll());
      correct(only(), (r) => r.values['c-cortes'] = '621');
      finish();
      await t.sync.sync();
      expect(t.sync.status.value, ConnectionStatus.offline);
      expect(p.syncs, isEmpty);

      t.network.up = true;
      p.loseAnswers = true;
      await t.sync.sync(force: true);
      expect(p.records, hasLength(1));
      expect(t.sync.unsent, 2);

      p.loseAnswers = false;
      await t.restart();
      await t.sync.sync(force: true);
      expect(t.sync.unsent, 0);
      expect(p.records, hasLength(1));
      expect((p.records.values.single['values'] as Json)['c-cortes'], '621');
      expect(p.closed, hasLength(1));
      expect(p.syncs.map((r) => p.operationsOf(r).map((o) => o['type']).join(' ')),
          ['record update_record', 'record update_record', 'close_run']);
      expect(t.sync.outbox.single.folio, 'T-1017');
    });

    test('corregir uno ya enviado manda update_record', () async {
      save(roll());
      await t.sync.sync();
      correct(only(), (r) => r.values['c-cortes'] = '621');
      await t.sync.sync();
      expect(p.corrected, {only().id});
      expect(t.sync.unsent, 0);
    });

    test('lo rechazado detiene el cierre; se corrige y el turno se cierra', () async {
      save(roll()..values['c-kgEnt'] = 'x');
      finish();
      await t.sync.sync();
      final item = t.sync.outbox.single;
      expect(item.status, OutboxStatus.rejected);
      expect(item.rejected, hasLength(1));
      expect(p.records, isEmpty);
      expect(p.closed, isEmpty);

      await t.shift.reopen(item.runId);
      correct(only(), (r) => r.values['c-kgEnt'] = '182.5');
      finish();
      await t.sync.sync();
      expect(t.sync.unsent, 0);
      expect(p.records, hasLength(1));
      expect(p.corrected, isEmpty); // llegó como nuevo
      expect(p.closed, hasLength(1));
    });

    test('un registro que la plataforma perdió se vuelve a mandar', () async {
      save(roll());
      await t.sync.sync();
      p.records.clear();
      finish();
      await t.sync.sync();
      expect(p.records, hasLength(1));
      expect(p.closed, hasLength(1));

      expect(t.sync.unsent, 0);
    });

    test('corregir uno que la plataforma no tiene lo manda como nuevo', () async {
      save(roll());
      await t.sync.sync();
      p.records.clear();
      correct(only(), (r) => r.values['c-cortes'] = '621');
      await t.sync.sync();
      expect(p.records.values.single['type'], 'record');
      expect(t.sync.unsent, 0);
    });

    test('si el turno ya se cerró, avisa y conserva el registro', () async {
      save(roll());
      await t.sync.sync();
      p.closed.add(t.shift.runOf(cutting)!.id);
      save(roll('R-2'));
      await t.sync.sync();
      final late_ = t.sync.outbox.single.rejected.single;
      expect(late_.isTooLate, isTrue);
      await t.sync.retryAll();
      expect(t.sync.rejected, hasLength(1));
      await t.sync.dismissTooLate(late_.runId);
      expect(t.sync.unsent, 0);
      await t.restart();
      expect(t.shift.recordsOf(cutting), hasLength(2));
    });

    test('más de lo que acepta el servidor va en partes', () async {
      for (var i = 0; i < 5; i++) {
        save(roll('R-$i'));
      }
      p.maxOperations = 2;
      await t.sync.sync();
      expect(p.records, hasLength(5));
      expect(t.sync.unsent, 0);
    });

    test('clave equivocada o tableta desactivada: se sigue capturando', () async {
      p.active = false;
      save(roll());
      await t.sync.sync();
      expect(t.sync.status.value, ConnectionStatus.refused);
      expect(t.sync.problem.value, contains('desactivada'));
      expect(t.sync.unsent, 1);
      p.active = true;
      p.validKey = 'OTRA';
      await t.sync.sync(force: true);
      expect(t.sync.status.value, ConnectionStatus.refused);
      p.validKey = FakePlatform.key;
      await t.sync.sync(force: true);
      expect(t.sync.status.value, ConnectionStatus.online);
      expect(p.records, hasLength(1));
    });

    test('si le cambian la nómina, va con la huella nueva', () async {
      t.network.up = false;
      save(roll());
      final entry = ((p.home['users'] as Json)['entries'] as List).cast<Json>().first;
      entry['hash'] = 'a' * 64;
      t.network.up = true;
      await t.sync.sync(force: true);
      await t.sync.retryAll();
      expect(t.sync.unsent, 0);
      expect(p.records.values.single['user_hash'], 'a' * 64);
    });
  });

  group('Varias tabletas', () {
    Json openRun() {
      final sent = p.records.values.single;
      return {
        'client_id': (sent['run'] as Json)['client_id'], 'folio': 'T-1017', 'status': 'abierta', 'shift': 'Turno 1', //
        'shift_date': '2026-12-18', 'format': 1, 'code': 'FCD-00198', 'center': 'corte',
        'last_record_at': sent['captured_at'],
        'records': [
          {
            for (final k in ['client_id', 'captured_at', 'equipment', 'identifier', 'values', 'order_values', 'keys', //
              'disposition', 'observations', 'alerts', 'alert_fields', 'label', 'format_version']) k: sent[k],
            'number': 1, 'corrected_at': null, 'user': {'id': 7, 'full_name': 'Ana Torres'},
          },
        ],
      };
    }

    test('otra tableta continúa el turno y lo cierra completo', () async {
      save(roll()..keys[catalog(cutting, 'k-desp')] = {'01': '3.1'});
      await t.sync.sync();
      final first = only().id, runId = t.shift.runOf(cutting)!.id;
      p.home['runs'] = [openRun()];

      t = await platformTablet(p);
      t.shift.selectWorkCenter('corte');
      cutting = formatOf(t.shift, '1-corte');
      expect(only().id, first);
      expect(only().capturedBy, 'Ana Torres');
      expect(only().keys.values.single, {'01': '3.1'});
      expect(t.sync.unsent, 0);

      save(roll('R-2'));
      finish();
      await t.sync.sync();
      expect(p.records, hasLength(2));
      expect(p.records.values.map((r) => (r['run'] as Json)['client_id']).toSet(), {runId});
      expect(p.closed, {runId});
      expect((p.operationsOf(p.syncs.last).last['record_ids'] as List), hasLength(2));
    });

    test('un turno que ya empezó aquí no se mezcla con otro', () async {
      save(roll());
      await t.sync.sync();
      p.home['runs'] = [openRun()..['client_id'] = newId()];
      await t.sync.sync();
      expect(t.shift.recordsOf(cutting), hasLength(1));
    });
  });

  group('Lo que se baja', () {
    test('todos los formatos por centro, con sus códigos SAP y medidas', () {
      final c = t.shift.configuration;
      expect(c.formats, hasLength(12));
      expect(c.workCenters.map((x) => x.id), ['corte', 'violines', 'costura']);
      expect([for (final f in c.activeFormats('corte')) f.id], ['1-corte', '2-corte', '4-corte', '5-corte', '3-corte']);
      expect(t.shift.sap.specification(formatOf(t.shift, '6-violines'), '1000014825')!.values['c-ancho'], '39');
    });

    test('sin personas registradas lo dice', () async {
      final empty = FakePlatform();
      (empty.home['users'] as Json)['entries'] = <Json>[];
      final other = TestTablet(platform: empty);
      await other.start();
      await other.sync.sync();
      expect(other.shift.isReady, isFalse);
      expect(other.sync.problem.value, contains('no tiene personas'));
    });

    test('avisa si el reloj de la tableta está mal', () async {
      p.clock = t.clock.now.add(const Duration(minutes: 20)).toUtc();
      await t.sync.sync();
      expect(t.sync.clockProblem.value, contains('20 min atrasado'));
      p.clock = t.clock.now.toUtc();
      await t.sync.sync();
      expect(t.sync.clockProblem.value, isEmpty);
    });

    test('304: nada cambió y no se toca nada', () async {
      final version = t.shift.configurationVersion;
      await t.sync.sync();
      expect(p.requests.last.headers['If-None-Match'], isNotNull);
      expect(t.shift.configurationVersion, version);
      expect(t.sync.status.value, ConnectionStatus.online);
    });
  });

  test('la clave no queda en la base local', () async {
    save(roll());
    await t.store.writes.flush();
    final rows = <String>[];
    for (final table in t.db.allTables) {
      rows.addAll((await t.db.customSelect('SELECT * FROM ${table.actualTableName}').get()).map((r) => jsonEncode('${r.data}')));
    }
    expect(rows.join(), isNot(contains(FakePlatform.key)));
    expect(rows.join(), isNot(contains('20481')));
  });
}
