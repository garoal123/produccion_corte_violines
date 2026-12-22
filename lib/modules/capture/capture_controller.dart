import 'package:get/get.dart';

import 'package:production_capture/logic/inspection_schedule.dart';
import 'package:production_capture/logic/numbers.dart';
import 'package:production_capture/logic/record_checker.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/modules/finish/finish_dialog.dart';
import 'package:production_capture/services/shift_service.dart';
import 'package:production_capture/widgets/toast.dart';

enum SlotState {
  complete('Completa'),
  alert('Con alerta'),
  current('En captura'),
  missed('Sin revisión'),
  pending('Pendiente');

  const SlotState(this.label);
  final String label;
}

/// Lo que muestra el teclado del campo que se está escribiendo.
class KeyboardField {
  const KeyboardField({required this.label, required this.type, this.unit = ''});
  final String label;
  final FieldType type;
  final String unit;
  bool get isText => type == FieldType.text;
}

/// Captura de un formato: registro en pantalla, sección, teclado, guardado y
/// fin de turno. La misma lógica sirve para todos los formatos.
class CaptureController extends GetxController {
  final _shift = Get.find<ShiftService>();

  late final CaptureFormat format = _shift.openFormat!;
  late final RecordChecker checker = _shift.checkerFor(format);
  InspectionSchedule? get schedule => checker.schedule;
  Configuration get configuration => _shift.configuration;

  List<CaptureRecord> get saved => _shift.recordsOf(format);

  /// Registro en pantalla: el nuevo, o una copia del guardado que se corrige.
  late CaptureRecord record;

  /// El registro guardado que se corrige; null si es nuevo.
  CaptureRecord? _original;
  late String sectionId;
  bool showErrors = false;
  InputTarget? target;
  bool shiftKey = false;
  bool accentKey = false;
  String _equipment = '';
  String _group = '';

  RecordNoun get noun => format.noun;
  bool get isNew => _original == null;
  int get index => isNew ? saved.length : saved.indexOf(_original!);
  String get code => _shift.codeOf(format);
  FormatSection get section => format.section(sectionId);
  bool get keyboardOpen => target != null;

  @override
  void onInit() {
    super.onInit();
    _equipment = equipmentOptions.first;
    _group = configuration.groups.first;
    _openNew(focus: true);
  }

  @override
  void onClose() {
    _stash();
    super.onClose();
  }

  // ---- registros ----

  /// Conserva el registro nuevo a medias al ver otro o salir al inicio.
  void _stash() {
    if (isNew && !_shift.isFinished(format)) _shift.keepDraft(format, _hasData(record) ? record : null);
  }

  bool _hasData(CaptureRecord r) => format.isInspection ? r.dirty : r.hasContent;

  CaptureRecord _blank() {
    final r = CaptureRecord(slot: schedule?.nextSlot(saved) ?? '')
      ..equipment = _equipment
      ..group = _group;
    if (schedule != null && saved.isNotEmpty) {
      final order = schedule!.plan.orderField;
      r.values[order] = saved.last.value(order);
      schedule!.inherit(r, saved);
    }
    return r;
  }

  void _openNew({bool focus = false}) {
    _original = null;
    record = _shift.draftOf(format) ?? _blank();
    _reset();
    if (format.isInspection) {
      sectionId = _firstPending();
    } else if (focus) {
      final first = _typeable(section).firstOrNull;
      if (first != null) target = first;
    }
  }

  void _reset() {
    sectionId = format.sections.first.id;
    showErrors = false;
    target = null;
    shiftKey = accentKey = false;
  }

  String _firstPending() => checker.missing(record, saved).firstOrNull?.sectionId ?? format.sections.first.id;

  void startNew() {
    if (!isNew) {
      if (_blockedByEdit()) return;
      _openNew(focus: true);
    }
    update();
  }

  /// Abre el registro [i]; el último es el que está en captura.
  void openRecord(int i) {
    if (i == index) return;
    if (_blockedByEdit()) return;
    _stash();
    if (i >= saved.length) {
      _openNew();
    } else {
      _original = saved[i];
      record = saved[i].copy();
      _reset();
    }
    update();
  }

  void previousRecord() => openRecord((index - 1) % (saved.length + 1));
  void nextRecord() => openRecord((index + 1) % (saved.length + 1));

  /// Una corrección sin guardar se guarda o se descarta antes de seguir.
  bool _blockedByEdit() {
    if (isNew || !record.dirty) return false;
    ToastService.to.show('Guarda o descarta los cambios de ${nameOf(record, index)} antes de seguir.', error: true);
    return true;
  }

  void goHome() {
    if (_blockedByEdit()) return;
    _stash();
    _shift.revision.value++; // el inicio muestra el registro a medias
    Get.back<void>();
  }

  void discard() {
    final name = nameOf(record, index);
    if (isNew) {
      _shift.keepDraft(format, null);
      record = _blank();
    } else {
      record = _original!.copy();
    }
    _reset();
    if (isNew && format.isInspection) sectionId = _firstPending();
    ToastService.to.show('Se descartaron los cambios de $name.');
    update();
  }

  String nameOf(CaptureRecord r, int i) {
    if (schedule != null) return '${noun.singular} ${schedule!.label(r.slot)}';
    final own = noun.nameField == null ? '' : r.value(noun.nameField!).trim();
    return '${noun.singular} ${own.isEmpty || r.time.isEmpty ? i + 1 : own}';
  }

  /// El registro en captura, aunque se esté viendo otro.
  CaptureRecord get pendingRecord => isNew ? record : _shift.draftOf(format) ?? _blank();

  bool alertOf(CaptureRecord r) => checker.hasAlert(r, saved);

  // ---- encabezado ----
  List<String> get equipmentOptions => _shift.equipmentFor(format);

  String headerValue(HeaderItem h) => switch (h.source) {
        HeaderSource.fixed => h.value,
        HeaderSource.equipment => record.equipment,
        HeaderSource.group => record.group,
        HeaderSource.shift => '${shortDate(_shift.now)} · ${_shift.shift.name}',
        HeaderSource.reviewReason => schedule?.reason(record, saved) ?? '',
      };

  void setHeader(HeaderSource source, String v) {
    if (source == HeaderSource.equipment) {
      _equipment = record.equipment = v;
    } else {
      _group = record.group = v;
    }
    if (!isNew) record.dirty = true;
    update();
  }

  // ---- secciones ----
  int get sectionIndex => format.sections.indexWhere((s) => s.id == sectionId);
  bool get hasNextSection => sectionIndex < format.sections.length - 1;
  SectionDone? doneOf(FormatSection s) => schedule?.done(s, record, saved);

  void openSection(String id) {
    sectionId = id;
    target = null;
    update();
  }

  void nextSection() {
    if (hasNextSection) openSection(format.sections[sectionIndex + 1].id);
  }

  /// Lo que falta, solo después de intentar guardar.
  List<MissingItem> get errors => showErrors ? checker.missing(record, saved) : const [];

  // ---- franjas de revisión ----
  SlotState slotState(ReviewSlot slot) {
    final r = saved.where((r) => r.slot == slot.id).firstOrNull;
    if (r != null) return alertOf(r) ? SlotState.alert : SlotState.complete;
    if (isNew && record.slot == slot.id) return SlotState.current;
    final p = schedule!.position(slot.id);
    final last = saved.isEmpty ? -1 : schedule!.position(saved.last.slot);
    final current = schedule!.slots.isEmpty ? -1 : schedule!.position(pendingRecord.slot);
    return p < last || (p < current && current < schedule!.slots.length) ? SlotState.missed : SlotState.pending;
  }

  void openSlot(ReviewSlot slot) {
    final i = saved.indexWhere((r) => r.slot == slot.id);
    if (i >= 0) return openRecord(i);
    if (!isNew) {
      if (_blockedByEdit()) return;
      _openNew();
    }
    record.slot = slot.id;
    sectionId = _firstPending();
    target = null;
    update();
  }

  // ---- cambios del registro ----
  void _change(void Function(CaptureRecord r) fn) {
    final orderField = schedule?.plan.orderField;
    final before = orderField == null ? '' : record.value(orderField);
    fn(record);
    record.dirty = true;
    if (orderField != null && isNew && record.value(orderField) != before) schedule!.inherit(record, saved);
    update();
  }

  void selectOption(FormatField f, String option) => _change((r) => r.values[f.id] = option);
  void answerPoint(FormatField f, PointAnswer a) => _change((r) => r.points[f.id] = a);
  void addNote(String phrase) => _change((r) {
        final notes = r.notes.trimRight();
        r.notes = notes.isEmpty ? phrase : '$notes${RegExp(r'[.!?]$').hasMatch(notes) ? '' : '.'} $phrase';
      });

  void toggleKey(String catalog, String code) {
    if (record.keys[catalog]?.containsKey(code) ?? false) return removeKey(catalog, code);
    target = InputTarget.key(catalog, code);
    _change((r) => (r.keys[catalog] ??= {})[code] = '');
  }

  void removeKey(String catalog, String code) {
    if (target == InputTarget.key(catalog, code)) target = null;
    _change((r) => r.keys[catalog]?.remove(code));
  }

  // ---- valores anteriores ----
  CaptureRecord? get _previous => format.isInspection || !configuration.settings.usePreviousValues
      ? null
      : (isNew ? saved.lastOrNull : (index > 0 ? saved[index - 1] : null));

  bool get canUsePrevious => _previous != null && section.fields.any((f) => previousValue(f).isNotEmpty);
  String previousValue(FormatField f) => f.copyable ? _previous?.value(f.id) ?? '' : '';
  void usePreviousValue(FormatField f) => _change((r) => r.values[f.id] = previousValue(f));

  void usePreviousValues() {
    _change((r) {
      for (final f in section.fields) {
        if (r.value(f.id).trim().isEmpty && previousValue(f).isNotEmpty) r.values[f.id] = previousValue(f);
      }
    });
    ToastService.to.show('Se copiaron los valores del registro anterior, menos los folios.');
  }

  // ---- teclado ----
  void focus(InputTarget t) {
    target = t;
    shiftKey = accentKey = false;
    update();
  }

  void closeKeyboard() {
    target = null;
    update();
  }

  KeyboardField get keyboardField {
    final t = target!;
    FormatField field() => format.sections.expand((s) => s.fields).firstWhere((f) => f.id == t.id);
    switch (t.kind) {
      case TargetKind.notes:
        return const KeyboardField(label: 'Observaciones', type: FieldType.text);
      case TargetKind.key:
        final c = configuration.catalogs[t.catalog]!;
        return KeyboardField(
            label: '${c.name} ${t.id} · ${c.key(t.id)?.description ?? ''}', type: FieldType.decimal, unit: c.unit);
      case TargetKind.value:
        final f = field();
        return KeyboardField(label: '${f.label}${f.required ? ' · obligatorio' : ''}', type: f.type, unit: f.unit);
      case TargetKind.specification || TargetKind.actual:
        final f = field();
        final what = t.kind == TargetKind.specification ? 'medida específica' : 'medida real';
        return KeyboardField(label: '${f.label} · $what', type: f.type, unit: f.unit);
    }
  }

  String get typed => target?.read(record) ?? '';
  void _write(String v) => _change((r) => target!.write(r, v));

  void typeDigit(String d) {
    var v = typed;
    if (keyboardField.type == FieldType.time) {
      if (v.length >= 5) return;
      if (v.length == 2) v += ':';
    }
    _write(v + d);
  }

  void typePoint() {
    if (!typed.contains('.')) _write('${typed.isEmpty ? '0' : typed}.');
  }

  void typeColon() {
    final v = typed;
    if (v.isEmpty || v.length > 2 || v.contains(':')) return;
    _write('${v.padLeft(2, '0')}:');
  }

  void typeSlash() {
    if (RegExp(r'\d$').hasMatch(typed) && !typed.contains('/')) _write('$typed/');
  }

  /// ½, ¼ y ¾: agrega la fracción o reemplaza la que ya tenía.
  void typeFraction(String fraction) {
    final whole = typed.contains('/') ? (typed.contains(' ') ? typed.split(' ').first : '') : typed.trimRight();
    _write(whole.isEmpty ? fraction : '$whole $fraction');
  }

  void typeSpace() {
    if (typed.isNotEmpty && !typed.endsWith(' ')) _write('$typed ');
  }

  void backspace() {
    if (typed.isNotEmpty) _write(typed.substring(0, typed.length - 1));
  }

  void clear() => _write('');

  bool get upperCase =>
      shiftKey || typed.isEmpty || (target?.kind == TargetKind.notes && RegExp(r'[.!?]\s$').hasMatch(typed));

  void toggleShift() {
    shiftKey = !shiftKey;
    update();
  }

  void toggleAccent() {
    accentKey = !accentKey;
    update();
  }

  void typeText(String c) {
    const accents = {'a': 'á', 'e': 'é', 'i': 'í', 'o': 'ó', 'u': 'ú'};
    var out = accentKey ? accents[c] ?? c : c;
    if (upperCase) out = out.toUpperCase();
    shiftKey = accentKey = false;
    _write(typed + out);
  }

  /// Datos que se teclean en una sección, en orden.
  List<InputTarget> _typeable(FormatSection s) {
    if (doneOf(s) != null) return const [];
    return switch (s.type) {
      SectionType.fields => [for (final f in s.fields) if (f.type != FieldType.select) InputTarget.value(f.id)],
      SectionType.catalogKeys => [
          for (final id in s.catalogs)
            for (final code in (record.keys[id]?.keys.toList() ?? <String>[])..sort()) InputTarget.key(id, code),
        ],
      // La específica ya heredada se salta; las opcionales vacías también.
      SectionType.measures => [
          for (final f in s.fields) ...[
            if (!f.fixedRange &&
                (target == InputTarget.specification(f.id) ||
                    (f.required && (record.specification[f.id] ?? '').isEmpty)))
              InputTarget.specification(f.id),
            if (f.required || target == InputTarget.actual(f.id) || (record.specification[f.id] ?? '').isNotEmpty)
              InputTarget.actual(f.id),
          ],
        ],
      _ => const [],
    };
  }

  /// «Siguiente»: el próximo dato de la sección o, al terminar, la sección
  /// que sigue.
  void nextField() {
    final list = _typeable(section);
    final i = target == null ? -1 : list.indexOf(target!);
    if (target?.kind == TargetKind.notes || !hasNextSection) {
      closeKeyboard();
    } else if (i >= 0 && i + 1 < list.length) {
      focus(list[i + 1]);
    } else {
      nextSection();
    }
  }

  // ---- guardar y terminar ----
  void save() {
    final missing = checker.missing(record, saved);
    if (missing.isNotEmpty) {
      showErrors = true;
      sectionId = missing.first.sectionId;
      target = missing.first.target;
      shiftKey = accentKey = false;
      ToastService.to.show('Falta: ${missingText(missing, 3)}', error: true);
      update();
      return;
    }
    final alert = checker.evaluate(record, saved).where((r) => r.alert).firstOrNull;
    final edited = !isNew;
    final position = index;
    _shift.save(format, record, replaces: _original, schedule: schedule);
    final name = nameOf(record, position);
    _openNew(focus: true);
    final next = nameOf(record, saved.length).toLowerCase();
    ToastService.to.show(
      '$name ${edited ? noun.pick('actualizado', 'actualizada') : noun.pick('guardado', 'guardada')}'
      '${alert == null ? '' : ' con alerta: ${alert.alertText.toLowerCase()}'}. '
      '${slotsExhausted ? 'Ya se capturaron todas las revisiones del turno.' : 'Sigue ${noun.pick('el', 'la')} $next.'}',
    );
    update();
  }

  /// Ya no quedan franjas; una revisión más queda como extra.
  bool get slotsExhausted => isNew && schedule != null && record.slot.isEmpty;

  String missingText(List<MissingItem> list, int max) =>
      '${list.take(max).map((m) => m.text).join(', ')}${list.length > max ? ' y ${list.length - max} más' : ''}';

  Future<void> finish() async {
    if (_blockedByEdit()) return;
    final draft = isNew ? record : _shift.draftOf(format);
    if (configuration.settings.requireCompleteRecord && draft != null && _hasData(draft)) {
      ToastService.to.show(
        'Guarda o descarta ${noun.pick('el', 'la')} ${noun.singular.toLowerCase()} en captura antes de terminar el '
        'turno.',
        error: true,
      );
      return;
    }
    target = null;
    update();
    final open = schedule?.slots.where((s) => !saved.any((r) => r.slot == s.id)).length ?? 0;
    final ok = await FinishDialog.show(
      formatName: format.shortName,
      savedText: noun.count(saved.length),
      message: '${open == 0 ? '' : open == 1 ? 'Queda 1 revisión sin capturar. ' : 'Quedan $open revisiones sin capturar. '}'
          'Al terminar, el turno llega a la plataforma como Cerrado para que '
          '${format.isInspection ? 'lo revisen.' : 'Producción lo revise y lo envíe a JDE.'}',
    );
    if (!ok) return;
    _shift.finishShift(format);
    Get.back<void>();
    // El envío está pendiente: no se avisa como enviado.
    ToastService.to.show('Turno de ${format.shortName} terminado con ${noun.count(saved.length)}. '
        'Demostración: no se envió a la plataforma.');
  }

  // ---- textos del cierre ----
  String keyTotalText(Catalog c) {
    final rule = checker.catalogRule(c.id);
    final pct = rule?.type == RuleType.catalogPercent ? checker.catalogPercent(record, rule!) : null;
    return '${formatNumber(checker.catalogTotal(record, c.id), c.inHours ? 2 : 1)} ${c.unit}'
        '${pct == null ? '' : ' · ${formatNumber(pct, 1)}%'}';
  }

  String get workCenterName => _shift.workCenter.name;
  List<CatalogKey> keysFor(Catalog c) => c.keysFor(_shift.workCenterId.value);
  List<String> get quickNotes => format.isInspection ? configuration.inspectionNotes : configuration.productionNotes;
}

class CaptureBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(CaptureController.new);
}
