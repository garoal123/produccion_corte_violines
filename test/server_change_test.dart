import 'package:flutter_test/flutter_test.dart';

import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/shift_run.dart';
import 'package:production_capture/services/sync_service.dart';

import 'fake_platform.dart';
import 'helpers.dart';

/// La app se instala compilada para otro servidor.
void main() {
  void capture(TestTablet t, String format, {bool draft = false}) {
    final s = t.shift..signIn(t.shift.authorizedUsers.first);
    if (s.workCenterId.value != 'corte' && s.configuration.workCenters.any((c) => c.id == 'corte')) {
      s.selectWorkCenter('corte');
    }
    final f = formatOf(s, format);
    s.openCapture(f);
    if (draft) {
      s.keepDraft(f, CaptureDraft(CaptureRecord()..notes = 'a medias', f.sections.first.id));
    } else {
      s.save(f, CaptureRecord());
    }
    s.closeCapture(f);
  }

  test('del simulado a la plataforma: empieza de cero y lo de prueba no se envía', () async {
    final p = FakePlatform();
    final t = TestTablet(platform: p)..server = '';
    await t.start();
    expect(t.tablet.isSimulated, isTrue);
    await t.sync.sync();
    capture(t, 'cutting_production');
    await t.store.writes.flush();

    t.server = 'plataforma.ejemplo';
    await t.restart();
    expect(t.tablet.isSimulated, isFalse);
    expect(t.shift.isReady, isFalse);
    expect(t.sync.unsent, 0);
    await t.sync.sync();
    expect(t.shift.configuration.formats, hasLength(12));
    expect(p.syncs, isEmpty);
  });

  test('con capturas sin enviar sigue con su plataforma, y cambia cuando ya no quedan', () async {
    final p = FakePlatform();
    final t = await platformTablet(p);
    t.network.up = false;
    capture(t, '1-corte');
    await t.restart();
    expect(t.tablet.isHeld, isFalse);

    t
      ..server = ''
      ..key = ''; // como un `flutter run` sin archivo
    await t.restart();
    expect(t.tablet.isHeld, isTrue);
    expect(t.tablet.isSimulated, isFalse);
    expect(t.sync.unsent, 1);

    t.network.up = true;
    await t.store.db.delete(t.db.operations).go(); // enviado
    await t.sync.sync();
    await t.restart();
    expect(t.tablet.isHeld, isFalse);
    expect(t.tablet.isSimulated, isTrue);
  });

  test('un registro a medias también cuenta', () async {
    final t = await platformTablet(FakePlatform());
    capture(t, '1-corte', draft: true);
    await t.restart();
    t.server = 'otra.ejemplo';
    await t.restart();
    expect(t.tablet.isHeld, isTrue);
  });

  test('el mismo servidor escrito distinto, o con otra clave, no borra nada', () async {
    final p = FakePlatform();
    final t = await platformTablet(p);
    capture(t, '1-corte');
    t
      ..server = 'https://plataforma.ejemplo/api/app/'
      ..key = 'NUEVA';
    p.validKey = 'NUEVA';
    await t.restart();
    expect(t.tablet.isHeld, isFalse);
    expect(t.sync.unsent, 1);
    await t.sync.sync();
    expect(t.sync.status.value, ConnectionStatus.online);
  });

  test('una dirección mal escrita se explica', () async {
    final t = TestTablet(platform: FakePlatform())..server = 'http://plataforma.ejemplo';
    await t.start();
    await t.sync.sync();
    expect(t.sync.status.value, ConnectionStatus.refused);
    expect(t.sync.problem.value, contains('https'));
  });
}
