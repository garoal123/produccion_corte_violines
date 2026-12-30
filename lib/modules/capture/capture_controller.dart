import 'dart:async';
import 'dart:math' as math;

import 'package:get/get.dart';

import 'package:production_capture/data/local_store.dart' show QueuedOperation;
import 'package:production_capture/logic/auto_values.dart';
import 'package:production_capture/logic/dates.dart';
import 'package:production_capture/logic/format_link.dart';
import 'package:production_capture/logic/inspection_schedule.dart';
import 'package:production_capture/logic/numbers.dart';
import 'package:production_capture/logic/record_checker.dart';
import 'package:production_capture/logic/sap_memory.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/models/shift_run.dart';
import 'package:production_capture/modules/finish/finish_dialog.dart';
import 'package:production_capture/services/shift_service.dart';
import 'package:production_capture/services/sync_service.dart';
import 'package:production_capture/services/tablet_service.dart';
import 'package:production_capture/widgets/toast.dart';

enum SlotState {
  complete('Completa'),
  alert('Con alerta'),
  current('En captura'),
  missed('Sin revisión'),
  pending('Pendiente'),
  idle('Sin producción'); // en pantalla sale la disposición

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

/// Pasos para leer la etiqueta de un rollo.
enum ScanStep { closed, camera, read }

/// Captura de un formato: registro en pantalla, sección, teclado, guardado y
/// fin de turno. La misma lógica sirve para todos los formatos.
class CaptureController extends GetxController {
  final _shift = Get.find<ShiftService>();

  // Cambian juntos al pasar al turno de otro módulo.
  late CaptureFormat format;
  late RecordChecker checker;
  InspectionSchedule? get schedule => checker.schedule;
  late AutoValues auto;

  /// La configuración con la que empezó el turno.
  late Configuration configuration;
  SapMemory get sap => _shift.sap;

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
  ScanStep scan = ScanStep.closed;
  String _equipment = '';
  String _group = '';

  RecordNoun get noun => format.noun;
  bool get isNew => _original == null;
  int get index => isNew ? saved.length : saved.indexOf(_original!);
  String get code => _shift.codeOf(format);
  /// Secciones que tocan al registro en pantalla.
  List<FormatSection> get sections => format.sectionsOf(record);
  FormatSection get section => sections.firstWhere((s) => s.id == sectionId, orElse: () => sections.first);
  bool get keyboardOpen => target != null;

  @override
  void onInit() {
    super.onInit();
    _start();
  }

  /// Pone en pantalla el turno que se acaba de abrir.
  void _start() {
    format = _shift.openFormat!;
    checker = _shift.checkerFor(format);
    auto = _shift.autoValuesFor(format);
    configuration = _shift.configurationOf(format);
    _equipment = _shift.equipmentInUse(format);
    _group = _shift.user.value!.group;
    final correction = _shift.correctionOf(format);
    final i = correction == null ? -1 : saved.indexWhere((r) => r.id == correction.record.id);
    if (i >= 0) {
      _openSaved(i);
      _resume(correction!);
    } else {
      _openNew(focus: true);
    }
  }

  // ---- registros ----

  /// Deja en la tableta lo que está en pantalla. Se llama con cada cambio, para
  /// retomarlo si la app se cierra.
  void _stash() {
    if (isNew) {
      _shift.keepDraft(format, _hasData(record) ? CaptureDraft(record, sectionId) : null);
    } else {
      _shift.keepCorrection(format, record.dirty ? CaptureDraft(record, sectionId) : null);
    }
  }

  /// Pone en pantalla un registro a medias, en la sección donde iba.
  void _resume(CaptureDraft draft) {
    record = draft.record;
    if (sections.any((s) => s.id == draft.sectionId)) sectionId = draft.sectionId;
  }

  bool _hasData(CaptureRecord r) => r.dirty && (format.isInspection || r.hasContent);

  /// Un registro nuevo; [linked] es el kit que se eligió de la lista.
  CaptureRecord _blank([CaptureRecord? linked]) {
    final slot = schedule?.nextSlot(saved, equipment: _equipment) ?? '';
    final line = schedule?.slots.where((s) => s.id == slot).firstOrNull?.equipment ?? '';
    final r = CaptureRecord(slot: slot)
      ..equipment = line.isEmpty ? _equipment : line
      ..group = _group;
    r.disposition = machineStatus(r.slot)?.disposition ?? '';
    for (final h in format.header.where((h) => h.editable && h.inherited)) {
      final last = _lastHeader(h);
      if (last != null) r.header[h.id] = last;
    }
    // El módulo sigue con las mismas personas; lo de la hora se captura otra vez.
    final before = saved.where((x) => !idleOf(x)).lastOrNull;
    for (final s in format.sections.where((s) => s.type == SectionType.table)) {
      r.tables[s.id] = [
        for (final row in before?.tables[s.id] ?? const <RecordRow>[])
          if (s.fields.any((f) => f.carried))
            RecordRow()..values.addAll({for (final f in s.fields) if (f.carried) f.id: row.value(f.id)}),
      ];
    }
    final order = format.orderField, unitField = schedule?.plan.unitField;
    final filled = _shift.fillLinked(format, r, linked);
    if (unitField != null) {
      if (!filled) {
        r.values[unitField] = _nextNumber(unitField);
        if (order != null && saved.isNotEmpty) r.values[order] = saved.last.value(order);
      }
    } else if (format.isInspection) {
      final last = order == null ? null : saved.where((x) => x.value(order).isNotEmpty).lastOrNull;
      if (last != null) {
        r.values[order!] = last.value(order);
        schedule!.inherit(r, saved, _shift.orders);
      }
    } else {
      // Fuera de las inspecciones, lo que se llena una vez se copia del anterior.
      if (saved.lastOrNull case final last?) {
        for (final f in format.sections
            .where((s) => s.oncePer == OncePer.shift || s.oncePer == OncePer.order)
            .expand((s) => s.fields)) {
          if (last.values[f.id] case final v?) r.values[f.id] = v;
          if (last.points[f.id] case final a?) r.points[f.id] = a;
          if (last.specification[f.id] case final v?) r.specification[f.id] = v;
          if (last.actual[f.id] case final v?) r.actual[f.id] = v;
        }
      }
      sap.keepLast(format, r, saved, _shift.orders);
      if (noun.numberField case final field? when saved.isNotEmpty && r.value(field).isEmpty) {
        r.values[field] = _nextNumber(field);
      }
    }
    auto.fill(r);
    return r;
  }

  String _nextNumber(String field) =>
      '${saved.fold(0, (n, x) => math.max(n, int.tryParse(x.value(field)) ?? 0)) + 1}';

  /// Por unidad ya no hay nada nuevo que capturar cuando están todas.
  bool get canStartNew => !format.byUnit || schedule!.nextSlot(saved).isNotEmpty;
  int get _count => saved.length + (canStartNew ? 1 : 0);

  void _openNew({bool focus = false}) {
    if (!canStartNew) return _openSaved(saved.length - 1);
    _original = null;
    final draft = _shift.draftOf(format);
    record = draft?.record ?? _blank();
    _reset();
    if (draft != null) {
      _resume(draft);
    } else if (format.isInspection) {
      sectionId = _firstPending();
    } else if (focus) {
      // El código SAP y el consecutivo ya vienen llenos: se empieza después.
      target = _typeable(section).where((t) => t.kind != TargetKind.sap && t.read(record).isEmpty).firstOrNull;
    }
  }

  void _openSaved(int i) {
    _original = saved[i];
    record = saved[i].copy();
    _reset();
  }

  void _reset() {
    sectionId = sections.first.id;
    showErrors = false;
    target = null;
    scan = ScanStep.closed;
    shiftKey = accentKey = false;
  }

  String _firstPending() => checker.missing(record, saved).firstOrNull?.sectionId ?? sections.first.id;

  /// Los kits entregados que faltan por verificar.
  List<CaptureRecord> get pendingUnits =>
      schedule?.plan.unitField == null ? const [] : _shift.pendingLinked(format);
  bool isUnitOf(CaptureRecord r, CaptureRecord linked) => _shift.isLinkedTo(format, r, linked);
  String unitName(CaptureRecord linked) => nameOf(_blank(linked), saved.length);

  /// Captura el kit [linked]. Uno a medias se termina o se descarta antes.
  void openUnit(CaptureRecord linked) {
    final pending = pendingRecord;
    if (isUnitOf(pending, linked)) return openRecord(saved.length);
    if (_blockedByEdit()) return;
    if (_hasData(pending)) {
      ToastService.to.show('Guarda o descarta ${nameOf(pending, saved.length)} antes de seguir.', error: true);
      return;
    }
    _original = null;
    record = _blank(linked);
    _reset();
    sectionId = _firstPending();
    update();
  }

  void startNew() {
    // Con un kit elegido de la lista y sin tocar, «Nuevo» regresa al primero.
    if (!isNew || (pendingUnits.isNotEmpty && !_hasData(record))) {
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
      _openSaved(i);
    }
    update();
  }

  void previousRecord() => openRecord((index - 1) % _count);
  void nextRecord() => openRecord((index + 1) % _count);

  /// Una corrección sin guardar se guarda o se descarta antes de seguir.
  bool _blockedByEdit() {
    if (isNew || !record.dirty) return false;
    ToastService.to.show('Guarda o descarta los cambios de ${nameOf(record, index)} antes de seguir.', error: true);
    return true;
  }

  void goHome() {
    if (_blockedByEdit()) return;
    _stash();
    _shift.closeCapture(format);
    Get.back<void>();
  }

  void discard() {
    final name = nameOf(record, index);
    if (isNew) {
      _shift.keepDraft(format, null);
      record = _blank();
    } else {
      _shift.keepCorrection(format, null);
      record = _original!.copy();
    }
    _reset();
    if (isNew && format.isInspection) sectionId = _firstPending();
    ToastService.to.show('Se descartaron los cambios de $name.');
    update();
  }

  String nameOf(CaptureRecord r, int i) {
    final plan = schedule?.plan;
    if (plan?.unitField case final field?) {
      final linked = _shift.linkedOf(format, r);
      return _named(r.value(field).isEmpty ? '${i + 1}' : r.value(field), linked == null ? '' : _shift.linkedFolio(format, linked));
    }
    if (format.byUnit) return '${plan!.unitPrefix}${r.slot}';
    if (schedule != null) return '${noun.singular} ${schedule!.label(r.slot)}';
    final own = noun.nameField == null ? '' : r.value(noun.nameField!).trim();
    final number = r.value(noun.numberField ?? '').trim();
    if (own.isEmpty || r.time.isEmpty) return _named(number.isEmpty ? '${i + 1}' : number);
    return _named(number, own);
  }

  /// «Kit 4 · K-0934».
  String _named(String number, [String folio = '']) =>
      '${noun.singular} ${[number, folio].where((x) => x.isNotEmpty).join(' · ')}';

  /// En el encabezado la línea ya se ve en su selector: basta «Máquina 1».
  String titleOf(CaptureRecord r, int i) {
    final slot = schedule?.slots.where((s) => s.id == r.slot).firstOrNull;
    return slot == null || slot.equipment.isEmpty ? nameOf(r, i) : slot.label;
  }

  /// El registro en captura, aunque se esté viendo otro.
  CaptureRecord get pendingRecord => isNew ? record : _shift.draftOf(format)?.record ?? _blank();

  bool idleOf(CaptureRecord r) => checker.isIdle(r);
  bool alertOf(CaptureRecord r) => checker.hasAlert(r, saved);

  /// En qué va el envío de un registro guardado.
  QueuedOperation? operationOf(CaptureRecord r) => Get.find<SyncService>().operationOf(r.id);

  // ---- encabezado ----
  List<String> get equipmentOptions => _shift.equipmentFor(format);

  String headerValue(HeaderItem h) => switch (h.source) {
        HeaderSource.fixed => h.editable ? _editableHeader(h) : h.value,
        HeaderSource.equipment => record.equipment,
        HeaderSource.unit || HeaderSource.workCenter || HeaderSource.shiftName => auto.of(h.source, record),
        HeaderSource.group => record.group,
        HeaderSource.shift => '${shortDate(_shift.dateOf(format))} · ${_shift.shiftOf(format).name}',
        HeaderSource.reviewReason => schedule?.reason(record, saved) ?? '',
        HeaderSource.sapCode => switch (record.value(format.sapField?.id ?? '')) { '' => '—', final code => code },
        HeaderSource.compliance => _compliance(),
        HeaderSource.progress => _progress(),
      };

  /// Las franjas del turno; por máquina, solo las de la línea en pantalla.
  List<ReviewSlot> get visibleSlots => [
        for (final s in schedule?.slots ?? const <ReviewSlot>[])
          if (s.equipment.isEmpty || s.equipment == record.equipment) s,
      ];

  String _progress() {
    final byMachine = schedule?.plan.machines.isNotEmpty ?? false;
    final done = byMachine ? saved.where((r) => r.equipment == record.equipment).length : saved.length;
    return '$done de ${visibleSlots.length}';
  }

  /// «91.7% · 3 kits» de la orden en pantalla.
  String _compliance() {
    final order = format.orderField;
    final list = [for (final r in saved) if (order == null || r.value(order) == record.value(order)) r];
    final result = RecordChecker.compliance(list);
    if (result.total == 0) return 'Sin registros';
    return '${formatNumber(result.good / result.total * 100, 1)}% · ${noun.count(list.length)}';
  }

  /// Lo que se corrigió en este registro, o lo del último que se guardó.
  String _editableHeader(HeaderItem h) =>
      record.header[h.id] ?? (h.inherited ? _lastHeader(h) : null) ?? h.value;
  String? _lastHeader(HeaderItem h) => saved.where((r) => r.header.containsKey(h.id)).lastOrNull?.header[h.id];

  void setHeader(HeaderSource source, String v) {
    if (source == HeaderSource.equipment && format.runPerEquipment) return _switchTurn(v);
    if (source == HeaderSource.equipment && (schedule?.plan.machines.isNotEmpty ?? false)) {
      // Cambiar de línea es ir a sus máquinas: a la primera que falte.
      final line = schedule!.slots.where((s) => s.equipment == v);
      return openSlot(line.where((s) => !saved.any((r) => r.slot == s.id)).firstOrNull ?? line.first);
    }
    if (source == HeaderSource.equipment) {
      _equipment = record.equipment = v;
    } else {
      _group = record.group = v;
    }
    if (!isNew) record.dirty = true;
    auto.fill(record);
    _stash();
    update();
  }

  /// Cada módulo lleva su turno: se guarda lo que va en este y se abre el otro.
  void _switchTurn(String equipment) {
    if (equipment == record.equipment || _blockedByEdit()) return;
    if (_shift.runOf(format, of: equipment)?.isFinished ?? false) {
      ToastService.to.show('El turno de $equipment ya se terminó.', error: true);
      return;
    }
    _stash();
    final chosen = _shift.equipment.value;
    _shift
      ..closeCapture(format)
      ..equipment.value = equipment
      ..openCapture(_shift.formats.firstWhere((f) => f.id == format.id));
    if (chosen.isEmpty) _shift.equipment.value = '';
    _start();
    update();
  }

  /// Un dato del encabezado que se elige de una lista.
  void chooseHeader(HeaderItem h, String v) => _change((r) => r.header[h.id] = v);

  // ---- tablas ----
  List<RecordRow> rowsOf(FormatSection s) => record.tables[s.id] ?? const [];

  void addRow() {
    final s = section, first = s.fields.where((f) => f.type != FieldType.select).firstOrNull;
    _change((r) => (r.tables[s.id] ??= []).add(RecordRow()));
    if (first != null) focus(InputTarget.cell(s.id, rowsOf(s).length - 1, first.id));
  }

  void removeRow(int i) {
    target = null;
    _change((r) => r.tables[section.id]!.removeAt(i));
  }

  void setRowDisposition(int i, String label) {
    target = null;
    _change((r) => r.tables[section.id]![i].disposition = label);
  }

  void setCell(int i, FormatField f, String v) => _change((r) => r.tables[section.id]![i].values[f.id] = v);

  /// Lo que lleva en el turno esa persona en esa operación, con esta hora.
  /// Sin renglón, lo de todo el módulo.
  double rowTotal(FormatSection s, RecordRow? row, FormatField f) {
    bool same(RecordRow x) => row == null || s.fields.every((c) => !c.carried || x.value(c.id) == row.value(c.id));
    final before = [
      for (final r in saved)
        if (r != _original && !idleOf(r))
          for (final x in r.tables[s.id] ?? const <RecordRow>[])
            if (same(x) && !checker.isRowIdle(x)) x,
    ];
    return sumOf([...before, if (row != null) row else ...rowsOf(s)], f);
  }

  double sumOf(Iterable<RecordRow> rows, FormatField f) =>
      rows.fold(0, (sum, x) => sum + (checker.isRowIdle(x) ? 0 : parseValue(x.value(f.id)) ?? 0));

  // ---- secciones ----
  int get sectionIndex => sections.indexWhere((s) => s.id == section.id);
  bool get hasNextSection => sectionIndex < sections.length - 1;
  SectionDone? doneOf(FormatSection s) => schedule?.done(s, record, saved);

  void openSection(String id) {
    sectionId = id;
    target = null;
    scan = ScanStep.closed;
    _stash();
    update();
  }

  void nextSection() {
    if (hasNextSection) openSection(sections[sectionIndex + 1].id);
  }

  /// Lo que falta, solo después de intentar guardar.
  List<MissingItem> get errors => showErrors ? [?_repeated(), ...checker.missing(record, saved)] : const [];

  // ---- franjas de revisión ----
  SlotState slotState(ReviewSlot slot) {
    final r = saved.where((r) => r.slot == slot.id).firstOrNull;
    if (r != null && idleOf(r)) return SlotState.idle;
    if (r != null) return alertOf(r) ? SlotState.alert : SlotState.complete;
    if (isNew && record.slot == slot.id) return SlotState.current;
    if (format.byUnit && !schedule!.plan.unitsInOrder) return SlotState.pending;
    final p = schedule!.position(slot.id);
    final last = saved.isEmpty ? -1 : schedule!.position(saved.last.slot);
    final current = schedule!.slots.isEmpty ? -1 : schedule!.position(pendingRecord.slot);
    return p < last || (p < current && current < schedule!.slots.length) ? SlotState.missed : SlotState.pending;
  }

  /// Lo que dice el formato por hora de la máquina de esa franja.
  MachineStatus? machineStatus(String slotId) {
    final slot = schedule?.slots.where((s) => s.id == slotId).firstOrNull;
    return slot == null || slot.equipment.isEmpty ? null : _shift.machineStatus(format, slot.equipment, slot.label);
  }

  /// «Según Horario de producción: en paro 5 de 5 horas capturadas.»
  String? get machineStatusText {
    final status = machineStatus(record.slot);
    if (status == null) return null;
    final from = configuration.formats.firstWhere((f) => f.id == format.dispositionFormat);
    return 'Según ${from.shortName}: ${status.idle == null ? 'con producción en' : 'en paro ${status.idle} de'} '
        '${from.noun.count(status.hours)} ${from.noun.pick('capturado', 'capturada')}${status.hours == 1 ? '' : 's'}.';
  }

  /// Bajo cada franja: su estado, o por qué no hubo captura.
  String slotText(ReviewSlot slot) {
    final state = slotState(slot);
    String short(String label) =>
        format.dispositions.where((d) => d.label == label).firstOrNull?.shortLabel ?? state.label;
    if (state == SlotState.idle) return short(saved.firstWhere((r) => r.slot == slot.id).disposition);
    if (state != SlotState.pending) return state.label;
    if (schedule!.plan.unitsOptional) return 'Sin limpiar';
    final waiting = machineStatus(slot.id)?.disposition ?? '';
    return waiting.isEmpty ? state.label : '${short(waiting)} por guardar';
  }

  void openSlot(ReviewSlot slot) {
    final i = saved.indexWhere((r) => r.slot == slot.id);
    if (i >= 0) return openRecord(i);
    if (!isNew) {
      if (_blockedByEdit()) return;
      _openNew();
    }
    record.slot = slot.id;
    if (slot.equipment.isNotEmpty) _equipment = record.equipment = slot.equipment;
    if (machineStatus(slot.id) case final status?) record.disposition = status.disposition;
    auto.fill(record);
    sectionId = _firstPending();
    target = null;
    _stash();
    update();
  }

  // ---- cambios del registro ----
  void _change(void Function(CaptureRecord r) fn) {
    final orderField = format.orderField;
    final before = orderField == null ? '' : record.value(orderField);
    fn(record);
    record.dirty = true;
    if (isNew) {
      if (orderField != null && record.value(orderField) != before) {
        schedule?.inherit(record, saved, _shift.orders);
        sap.keepLast(format, record, saved, _shift.orders);
      }
      sap.recall(format, record);
    }
    auto.fill(record);
    _stash();
    update();
  }

  void selectOption(FormatField f, String option) => _change((r) => r.values[f.id] = option);
  void answerPoint(FormatField f, PointAnswer a) => _change((r) => r.points[f.id] = a);

  /// Marca como conformes los puntos de la sección que faltan.
  void answerRemaining() => _change((r) {
        for (final f in section.fields) {
          r.points[f.id] ??= PointAnswer.conforming;
        }
      });

  void addNote(String phrase) => _change((r) {
        final notes = r.notes.trimRight();
        final text = notes.isEmpty ? phrase : '$notes${RegExp(r'[.!?]$').hasMatch(notes) ? '' : '.'} $phrase';
        if (text.length <= maxNotes) r.notes = text;
      });

  // ---- disposición ----
  bool get asksDisposition => format.dispositions.isNotEmpty;
  bool get dispositionPerRow => format.sections.any((s) => s.rowDisposition);
  bool get isIdle => idleOf(record);
  bool isDisposition(Disposition d) =>
      record.disposition.isEmpty ? d == format.dispositions.first : d.label == record.disposition;
  void setDisposition(Disposition d) {
    target = null;
    _change((r) => r.disposition = d.label);
  }

  // ---- código SAP ----
  bool get searchingSap => target?.kind == TargetKind.sap;
  void chooseSap(String code) {
    target = null;
    _change((r) => sap.choose(format, r, code));
  }

  // ---- etiqueta del rollo ----
  RollLabel get label => _shift.sampleLabel;
  List<FormatField> get labelFields => [for (final f in section.fields) if (f.labelData != null) f];

  /// La cámara está pendiente y la etiqueta es de ejemplo: con la plataforma no
  /// se ofrece, para que esos datos no lleguen allá.
  bool get canScan =>
      Get.find<TabletService>().isSimulated && section.type == SectionType.fields && labelFields.isNotEmpty;

  void setScan(ScanStep step) {
    scan = step;
    target = null;
    update();
  }

  /// «132 kg», «40,367 yd» o el lote tal cual.
  String labelText(FormatField f) {
    final v = label[f.labelData!];
    final n = f.type.isNumeric ? parseValue(v) : null;
    return '${n == null ? v : formatNumber(n, v.contains('.') ? 1 : 0)}${f.unitSuffix}';
  }

  /// Lo que hay que revisar antes de usar la etiqueta.
  List<String> get labelWarnings {
    final lot = labelFields.where((f) => f.labelData == 'lot').firstOrNull;
    final repeated =
        lot == null ? null : saved.where((r) => r != _original && r.value(lot.id) == label['lot']).firstOrNull;
    final known = sap.find(label['code']), unit = label['unit'];
    return [
      if (repeated != null)
        'Este lote ya se capturó en el turno, a las ${repeated.time}. Revisa que no sea el mismo rollo.',
      if (known == null || known.description.isEmpty)
        'Código nuevo: se agrega al catálogo SAP con unidad $unit.'
      else if (known.unit != unit)
        'El catálogo tiene ${known.unit.isEmpty ? 'sin unidad' : known.unit} y la etiqueta $unit. '
            'Se actualiza con la etiqueta.',
    ];
  }

  void useLabel() {
    sap.learn(SapCode(label['code'], label['description'], label['unit']));
    scan = ScanStep.closed;
    _change((r) {
      r
        ..label = label
        ..sapQuery = '';
      for (final f in labelFields) {
        r.values[f.id] = label[f.labelData!];
        r.labelFields.add(f.id);
      }
    });
    ToastService.to.show('Datos del lote ${label['lot']} leídos de la etiqueta.');
  }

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

  bool get canUsePrevious => _previous != null;
  String previousValue(FormatField f) => f.automatic ? '' : _previous?.value(f.id) ?? '';
  void usePreviousValue(FormatField f) => _change((r) => r.values[f.id] = previousValue(f));

  void usePreviousValues() {
    _change((r) {
      for (final f in section.fields) {
        if (f.copyable && r.value(f.id).trim().isEmpty && previousValue(f).isNotEmpty) r.values[f.id] = previousValue(f);
      }
    });
    ToastService.to.show('Se copiaron los valores del registro anterior, menos los folios.');
  }

  // ---- teclado ----
  void focus(InputTarget t) {
    target = t;
    scan = ScanStep.closed;
    if (t.kind == TargetKind.sap) record.sapQuery = '';
    // Un dato heredado del encabezado se corrige desde lo que ya se ve.
    if (t.kind == TargetKind.header) {
      record.header[t.id] ??= _editableHeader(format.header.firstWhere((h) => h.id == t.id));
    }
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
      case TargetKind.sap:
        return const KeyboardField(label: 'Buscar código SAP o descripción', type: FieldType.text);
      case TargetKind.header:
        final h = format.header.firstWhere((h) => h.id == t.id);
        return KeyboardField(label: '${h.label}${h.required ? ' · obligatorio' : ''}', type: h.type);
      case TargetKind.key:
        final c = configuration.catalogs[t.catalog]!;
        return KeyboardField(
            label: '${c.name} ${t.id} · ${c.key(t.id)?.description ?? ''}', type: FieldType.decimal, unit: c.unit);
      case TargetKind.cell:
        final f = field();
        final s = format.sections.firstWhere((s) => s.id == t.catalog);
        // «Piezas · 20911 · Cerrar costado»: de quién es la celda.
        final who = f.carried
            ? ''
            : [
                for (final c in s.fields.where((c) => c.carried).take(2))
                  if (rowsOf(s)[t.row].value(c.id) case final v when v.isNotEmpty) v,
              ].join(' · ');
        return KeyboardField(
            label: '${f.label} · ${who.isEmpty ? '${s.rowNoun!.singular} ${t.row + 1}' : who}', type: f.type, unit: f.unit);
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
  void _write(String v) {
    if (target!.kind == TargetKind.notes && v.length > maxNotes && v.length > typed.length) return;
    _change((r) => target!.write(r, v));
  }

  /// Lo que acepta la plataforma en las observaciones.
  static const maxNotes = 500;

  void typeDigit(String d) {
    var v = typed;
    if (keyboardField.type == FieldType.time) {
      if (v.length >= 5) return;
      if (v.length == 2) v += ':';
    }
    if (keyboardField.type == FieldType.date) {
      if (v.length >= 10) return;
      if (v.length == 2 || v.length == 5) v += '/';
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
      SectionType.fields => [
          for (final f in s.fields)
            if (f.type == FieldType.sap)
              InputTarget.sap(f.id)
            else if (f.type != FieldType.select && !f.automatic)
              InputTarget.value(f.id),
        ],
      SectionType.catalogKeys => [
          for (final id in s.catalogs)
            for (final code in (record.keys[id]?.keys.toList() ?? <String>[])..sort()) InputTarget.key(id, code),
        ],
      // La específica ya heredada se salta; las opcionales vacías también.
      SectionType.measures => [
          for (final f in s.fields) ...[
            if (!f.fixedRange &&
                f.target.isEmpty &&
                (target == InputTarget.specification(f.id) ||
                    (f.required && (record.specification[f.id] ?? '').isEmpty)))
              InputTarget.specification(f.id),
            if (f.required || f.target.isNotEmpty || target == InputTarget.actual(f.id) || (record.specification[f.id] ?? '').isNotEmpty)
              InputTarget.actual(f.id),
          ],
        ],
      // Lo que ya venía de la hora anterior se salta.
      SectionType.table => [
          for (final (i, row) in rowsOf(s).indexed)
            for (final f in checker.columnsOf(s, row))
              if (f.type != FieldType.select &&
                  (!f.carried || row.value(f.id).isEmpty || target == InputTarget.cell(s.id, i, f.id)))
                InputTarget.cell(s.id, i, f.id),
        ],
      SectionType.points || SectionType.closing => const [],
    };
  }

  /// «Siguiente»: el próximo dato de la sección o, al terminar, la sección
  /// que sigue.
  void nextField() {
    final list = _typeable(section);
    final i = target == null ? -1 : list.indexOf(target!);
    if (target?.kind == TargetKind.notes || target?.kind == TargetKind.header || !hasNextSection) {
      closeKeyboard();
    } else if (i >= 0 && i + 1 < list.length) {
      focus(list[i + 1]);
    } else {
      nextSection();
    }
  }

  // ---- guardar y terminar ----
  /// El kit de otro registro, para no verificarlo dos veces. Al corregir solo se
  /// revisa si cambió: el propio registro también vuelve en lo que comparte la plataforma.
  MissingItem? _repeated() {
    final field = schedule?.plan.unitField, order = format.orderField;
    if (field == null || !_shift.isRepeated(format, record)) return null;
    if (_original case final o? when isSameUnit(format, o, record)) return null;
    return MissingItem(
      '${noun.singular} ${record.value(field)}${order == null ? '' : ' de la orden ${record.value(order)}'} '
      'ya está ${noun.pick('capturado', 'capturada')}',
      sections.firstWhere((s) => s.fields.any((f) => f.id == field)).id,
      target: InputTarget.value(field),
      fieldIds: {field, ?order},
    );
  }

  void save() {
    final repeated = _repeated();
    final missing = [?repeated, ...checker.missing(record, saved)];
    if (missing.isNotEmpty) {
      showErrors = true;
      sectionId = missing.first.sectionId;
      target = missing.first.target;
      shiftKey = accentKey = false;
      ToastService.to.show(repeated == null ? 'Falta: ${missingText(missing, 3)}' : '${repeated.text}.', error: true);
      update();
      return;
    }
    final alert = checker.evaluate(record, saved).where((r) => r.alert).firstOrNull;
    final edited = !isNew;
    final position = index;
    _tidy();
    _shift.save(format, record, replaces: _original);
    final name = nameOf(record, position);
    _openNew(focus: true);
    final next = nameOf(record, saved.length);
    ToastService.to.show(
      '$name ${edited ? noun.pick('actualizado', 'actualizada') : noun.pick('guardado', 'guardada')}'
      '${alert == null ? '' : ' con alerta: ${alert.alertText.toLowerCase()}'}. '
      '${!isNew ? 'Ya no hay pendientes.' : slotsExhausted ? 'Ya no hay revisiones pendientes.' : format.byUnit ? 'Sigue: $next.' : 'Sigue ${noun.pick('el', 'la')} ${next.toLowerCase()}.'}',
    );
    update();
  }

  /// Antes de guardar: fija el encabezado y quita lo que no corresponde.
  void _tidy() {
    record.sapQuery = '';
    record.linkedFields.clear();
    for (final h in format.header) {
      if (h.editable) record.header[h.id] = _editableHeader(h);
    }
    // Un campo que copia a otro no cuenta como captura de su sección.
    for (final s in sections) {
      final automatic = s.fields.where((f) => f.sameAs != null);
      if (s.fields.every((f) => f.automatic || record.value(f.id).trim().isEmpty)) {
        for (final f in automatic) {
          record.values[f.id] = '';
        }
      }
    }
    // Al cambiar de máquina pueden quedar puntos que no le tocan.
    final asked = {for (final s in sections) for (final f in s.fields) f.id};
    record.points.removeWhere((id, _) => !asked.contains(id));
  }

  /// Ya no quedan franjas; una revisión más queda como extra.
  bool get slotsExhausted => isNew && schedule != null && record.slot.isEmpty;

  String missingText(List<MissingItem> list, int max) =>
      '${list.take(max).map((m) => m.text).join(', ')}${list.length > max ? ' y ${list.length - max} más' : ''}';

  /// Un evento sigue abierto mientras no tenga su última hora, la de término.
  FormatField? endOf(FormatSection s) =>
      s.rowsAsCards ? s.fields.where((f) => f.type == FieldType.time && !f.required).lastOrNull : null;

  String _openEvents() {
    final out = StringBuffer();
    for (final s in format.sections) {
      final end = endOf(s);
      if (end == null) continue;
      final n = saved.expand((r) => r.tables[s.id] ?? const <RecordRow>[]).where((x) => x.value(end.id).isEmpty).length;
      if (n > 0) out.write('Hay ${s.rowNoun!.count(n)} de «${s.name}» sin hora de ${end.label.toLowerCase()}. ');
    }
    return '$out';
  }

  Future<void> finish() async {
    if (_blockedByEdit()) return;
    final draft = isNew ? record : _shift.draftOf(format)?.record;
    if (configuration.settings.requireCompleteRecord && draft != null && _hasData(draft)) {
      ToastService.to.show(
        'Guarda o descarta ${noun.pick('el', 'la')} ${noun.singular.toLowerCase()} en captura antes de terminar el '
        'turno.',
        error: true,
      );
      return;
    }
    if (format.byUnit && saved.isEmpty) {
      ToastService.to.show(
          'Guarda al menos ${noun.pick('un', 'una')} ${noun.singular.toLowerCase()} antes de terminar.',
          error: true);
      return;
    }
    final pending = schedule?.open(saved) ?? const [];
    if (format.byUnit && schedule!.plan.unitsRequired && pending.isNotEmpty) {
      final names = pending.take(3).map((s) => s.id).join(', ');
      ToastService.to.show(
          'Para terminar el turno falta: $names${pending.length > 3 ? ' y ${pending.length - 3} más' : ''}.',
          error: true);
      return;
    }
    target = null;
    update();
    final open = schedule == null || schedule!.plan.unitsOptional ? 0 : pending.length;
    final sync = Get.find<SyncService>();
    final online = sync.status.value == ConnectionStatus.online;
    final ok = await FinishDialog.show(
      formatName: format.shortName,
      savedText: noun.count(saved.length),
      message: '${open == 0 ? '' : format.byUnit ? '${open == 1 ? 'Falta' : 'Faltan'} $open por capturar. ' : '${open == 1 ? 'Queda' : 'Quedan'} ${noun.count(open)} sin capturar. '}'
          '${_openEvents()}'
          '${saved.isEmpty ? 'Sin registros no se envía nada. ' : 'Al terminar, el turno llega a la plataforma como Cerrado para que Producción lo revise. Después ya no se puede corregir.'}'
          '${online ? '' : ' Ahora no hay conexión: se guarda en la tableta y se envía solo cuando vuelva.'}',
    );
    if (!ok) return;
    final count = noun.count(saved.length);
    _shift
      ..finishShift(format)
      ..closeCapture(format);
    Get.back<void>();
    ToastService.to.show('Turno de ${format.shortName} terminado con $count. '
        '${online ? 'Se está enviando.' : 'Pendiente de sincronizar: se envía solo al volver la conexión.'}');
    // Primero aparece como pendiente; el envío corre aparte.
    await sync.refreshOutbox();
    unawaited(sync.sync(download: false));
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
  List<String> get quickNotes => [for (final k in keysFor(configuration.catalogs[notesCatalogId]!)) k.description];
}

class CaptureBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(CaptureController.new);
}
