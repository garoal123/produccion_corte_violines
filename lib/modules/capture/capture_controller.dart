import 'dart:async';

import 'package:get/get.dart';

import 'package:production_capture/data/local_store.dart' show QueuedOperation;
import 'package:production_capture/logic/auto_values.dart';
import 'package:production_capture/logic/dates.dart';
import 'package:production_capture/logic/format_link.dart';
import 'package:production_capture/logic/inspection_schedule.dart';
import 'package:production_capture/logic/machine_disposition.dart';
import 'package:production_capture/logic/numbers.dart';
import 'package:production_capture/logic/order_memory.dart';
import 'package:production_capture/logic/record_checker.dart';
import 'package:production_capture/logic/sap_memory.dart';
import 'package:production_capture/logic/table_rows.dart';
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
  idle('Sin producción');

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

  /// Al pasar a otro módulo cambian: cada uno lleva su propio turno.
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
    _group = _shift.user.value!.group;
    _open();
  }

  /// Abre el turno del formato donde se quedó.
  void _open() {
    format = _shift.openFormat!;
    checker = _shift.checkerFor(format);
    auto = _shift.autoValuesFor(format);
    configuration = _shift.configurationOf(format);
    final module = _shift.moduleOf(format), chosen = _shift.equipment.value;
    _equipment = module.isNotEmpty
        ? module
        : equipmentOptions.contains(chosen) ? chosen : equipmentOptions.firstOrNull ?? '';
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

  CaptureRecord _blank() {
    final r = CaptureRecord(slot: schedule?.nextSlot(saved) ?? '')
      ..equipment = _equipment
      ..group = _group;
    for (final h in format.header.where((h) => h.editable && h.inherited)) {
      final last = _lastHeader(h);
      if (last != null) r.header[h.id] = last;
    }
    final order = format.orderField;
    if (format.numberField != null) {
      if (order != null && saved.isNotEmpty) r.values[order] = saved.last.value(order);
      if (!format.isInspection) sap.keepLast(format, r, saved, _shift.orders);
      _number(r);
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
    }
    _shift.startTables(format, r);
    _proposeDisposition(r);
    auto.fill(r);
    return r;
  }

  /// Pone el número que sigue: el de la cuenta de la orden, o uno más que el
  /// último del turno.
  void _number(CaptureRecord r) {
    final field = format.sequenceField;
    if (field != null) {
      r.values[field.id] = _shift.nextNumber(format, field, r);
    } else if (format.numberField case final id?) {
      final last = saved.fold(0, (n, x) => switch (int.tryParse(x.value(id))) { final v? when v > n => v, _ => n });
      r.values[id] = '${last + 1}';
    }
  }

  // ---- formatos vinculados ----

  /// Lo que falta capturar aquí de lo que ya se capturó en el otro formato.
  List<LinkedPending> get pending => _shift.pendingOf(format);

  /// Abre un registro nuevo con los datos del otro formato.
  void openPending(LinkedPending x) {
    if (_blockedByEdit()) return;
    final draft = isNew ? record : _shift.draftOf(format)?.record;
    if (draft != null && _hasData(draft)) {
      ToastService.to.show(
          'Guarda o descarta ${noun.pick('el', 'la')} ${noun.singular.toLowerCase()} en captura antes de abrir ${x.name}.',
          error: true);
      return;
    }
    _shift.keepDraft(format, null);
    _original = null;
    record = _blank();
    _reset();
    x.fill(record);
    record.dirty = true;
    auto.fill(record);
    _stash();
    update();
  }

  // ---- disposición tomada de otro formato ----

  /// Las horas que se capturaron de la máquina en pantalla; null si no hay o el
  /// formato no toma la disposición de otro.
  MachineDisposition? get machineHours => _shift.machineDisposition(format, record.equipment, record.slot);
  String get originName =>
      configuration.formats.where((f) => f.id == format.dispositionFrom?.formatId).firstOrNull?.shortName ?? '';

  /// Deja elegida la disposición que dicen las horas. El operador la puede cambiar.
  void _proposeDisposition(CaptureRecord r) {
    if (format.dispositionFrom == null) return;
    final known = _shift.machineDisposition(format, r.equipment, r.slot);
    r
      ..disposition = format.dispositions.where((d) => d.id == known?.id).firstOrNull?.label ?? ''
      ..dispositionSource = known == null ? 'manual' : 'interpreted';
  }

  /// Por unidad ya no hay nada nuevo que capturar cuando están todas.
  bool get canStartNew => !format.byUnit || schedule!.nextSlot(saved).isNotEmpty;
  int get _count => saved.length + (canStartNew ? 1 : 0);

  void _openNew({bool focus = false}) {
    if (!canStartNew && saved.isNotEmpty) return _openSaved(saved.length - 1);
    _original = null;
    final draft = _shift.draftOf(format);
    record = draft?.record ?? _blank();
    _reset();
    if (draft != null) {
      _resume(draft);
    } else if (format.isInspection) {
      sectionId = _firstPending();
    } else if (focus) {
      // El código SAP se conserva del registro anterior: se empieza después.
      target = _typeable(section).where((t) => t.kind != TargetKind.sap).firstOrNull;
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
    if (format.numberField != null) return format.numberedName(r) ?? '${noun.singular} ${i + 1}';
    if (format.byUnit) return '${plan!.unitPrefix}${schedule!.label(r.slot)}';
    if (schedule != null) return '${noun.singular} ${schedule!.label(r.slot)}';
    final own = noun.nameField == null ? '' : r.value(noun.nameField!).trim();
    return '${noun.singular} ${own.isEmpty || r.time.isEmpty ? i + 1 : own}';
  }

  /// El registro en captura, aunque se esté viendo otro.
  CaptureRecord get pendingRecord => isNew ? record : _shift.draftOf(format)?.record ?? _blank();

  bool idleOf(CaptureRecord r) => checker.isIdle(r);
  bool alertOf(CaptureRecord r) => checker.hasAlert(r, saved);

  /// En qué va el envío de un registro guardado.
  QueuedOperation? operationOf(CaptureRecord r) => Get.find<SyncService>().operationOf(r.id);

  // ---- encabezado ----
  List<String> get equipmentOptions => _shift.equipmentFor(format);

  /// Lo que se puede elegir en un dato del encabezado; null si no es una lista.
  List<String>? optionsOf(HeaderItem h) => switch (h.source) {
        HeaderSource.equipment => equipmentOptions,
        HeaderSource.group => h.options.isEmpty ? configuration.groups : h.options,
        _ when h.isLeader => _shift.leadersFor(format, h.id),
        _ when h.isChoice => h.options,
        _ => null,
      };

  /// Los líderes salen de la plataforma y pueden cambiar a medio turno.
  List<String> fieldOptions(FormatField f) => f.isLeader ? _shift.leadersFor(format, f.id) : f.options;

  String headerValue(HeaderItem h) => switch (h.source) {
        HeaderSource.fixed => h.editable ? _editableHeader(h) : h.value,
        HeaderSource.equipment => record.equipment,
        HeaderSource.unit || HeaderSource.workCenter || HeaderSource.shiftName => auto.of(h.source, record),
        HeaderSource.group => record.group,
        HeaderSource.shift => '${shortDate(_shift.dateOf(format))} · ${_shift.shiftOf(format).name}',
        HeaderSource.reviewReason => schedule?.reason(record, saved) ?? '',
        HeaderSource.sapCode => switch (record.value(format.sapField?.id ?? '')) { '' => '—', final code => code },
        HeaderSource.compliance => _compliance(),
        HeaderSource.progress => '${saved.length} de ${schedule?.slots.length ?? 0}',
      };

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
  String? _lastHeader(HeaderItem h) =>
      saved.where((r) => r.header.containsKey(h.id) && !idleOf(r)).lastOrNull?.header[h.id];

  void setHeader(HeaderItem h, String v) {
    if (h.source == HeaderSource.equipment) {
      if (format.runPerEquipment) return _switchModule(v);
      _equipment = record.equipment = v;
    } else if (h.source == HeaderSource.group) {
      _group = record.group = v;
    } else {
      return _change((r) => r.header[h.id] = v);
    }
    if (!isNew) record.dirty = true;
    auto.fill(record);
    _stash();
    update();
  }

  /// Cada módulo o línea lleva su turno: se guarda lo que está en pantalla y se
  /// abre el del otro.
  void _switchModule(String module) {
    if (module == _shift.moduleOf(format) || _blockedByEdit()) return;
    if (_shift.runOf(format, module: module)?.isFinished ?? false) {
      ToastService.to.show('El turno de $module ya se terminó.', error: true);
      return;
    }
    _stash();
    _shift.switchModule(format, module);
    _open();
    update();
  }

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

  /// Bajo cada franja: su estado, o por qué no hubo captura.
  String slotText(ReviewSlot slot) {
    final state = slotState(slot);
    String? short(bool Function(Disposition) test) => format.dispositions.where(test).firstOrNull?.shortLabel;
    if (state == SlotState.idle) {
      final r = saved.firstWhere((r) => r.slot == slot.id);
      return short((d) => d.label == r.disposition) ?? state.label;
    }
    if (state != SlotState.pending) return state.label;
    if (schedule!.plan.unitsOptional) return 'Sin limpiar';
    if (format.dispositionFrom == null) return state.label;
    final known = _shift.machineDisposition(format, record.equipment, slot.id);
    final waiting = known == null ? null : short((d) => d.id == known.id && !d.captures);
    return waiting == null ? state.label : '$waiting por guardar';
  }

  void openSlot(ReviewSlot slot) {
    final i = saved.indexWhere((r) => r.slot == slot.id);
    if (i >= 0) return openRecord(i);
    if (!isNew) {
      if (_blockedByEdit()) return;
      _openNew();
    }
    record.slot = slot.id;
    _proposeDisposition(record);
    sectionId = _firstPending();
    target = null;
    _stash();
    update();
  }

  // ---- cambios del registro ----
  void _change(void Function(CaptureRecord r) fn) {
    final orderField = format.orderField;
    final before = orderField == null ? '' : record.value(orderField);
    final sequence = format.sequenceField;
    String counted() => sequence == null ? '' : format.readRef(record, sequence.resetsBy).trim().toLowerCase();
    final count = counted();
    fn(record);
    record.dirty = true;
    if (isNew) {
      // Cada orden lleva su cuenta; al corregir un registro conserva su número.
      if (counted() != count) {
        _number(record);
        record.linkedFields.remove(sequence!.id);
      }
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

  /// Marca o quita «No aplica» en una medida que el producto puede no llevar.
  void toggleNotApplicable(FormatField f) {
    final on = record.actual[f.id] == notApplicableText;
    if (target?.id == f.id) target = null;
    _change((r) => setSpecification(f, r, on ? '' : notApplicableText));
  }

  // ---- tablas ----
  List<RecordRow> rowsOf(FormatSection s) => record.tables[s.id] ?? const [];

  void addRow(FormatSection s) {
    final rows = rowsOf(s);
    if (rows.length >= FormatSection.maxRows) {
      ToastService.to.show('Ya son ${FormatSection.maxRows} renglones, el máximo.', error: true);
      return;
    }
    _change((r) => (r.tables[s.id] ??= []).add(RecordRow()));
    final first = s.fields.firstOrNull;
    if (first != null) focus(InputTarget.cell(s.id, rowsOf(s).length - 1, first.id));
  }

  void removeRow(FormatSection s, int row) {
    if (target?.kind == TargetKind.cell) target = null;
    _change((r) => r.tables[s.id]!.removeAt(row));
  }

  void setRowDisposition(FormatSection s, int row, Disposition d) {
    if (target?.kind == TargetKind.cell) target = null;
    _change((r) => r.tables[s.id]![row].disposition = d.label);
  }

  void setCell(InputTarget t, String v) => _change((r) => t.write(r, v));

  /// «Turno 243»: lo que lleva ese operador, o todo el módulo sin [row].
  String shiftTotal(FormatSection s, FormatField f, [RecordRow? row]) =>
      trimNumber(TableRows.shiftTotal(format, s, f.id, record, saved, like: row));
  String hourTotal(FormatSection s, FormatField f) => trimNumber(TableRows.sum(format, s, f.id, [record]));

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
  bool get asksDisposition => format.dispositions.isNotEmpty && section.type != SectionType.closing;
  bool get isIdle => idleOf(record);
  bool isDisposition(Disposition d) =>
      record.disposition.isEmpty ? d == format.dispositions.first : d.label == record.disposition;
  void setDisposition(Disposition d) {
    target = null;
    _change((r) {
      r.disposition = d.label;
      if (format.dispositionFrom != null) {
        r.dispositionSource = d.id == machineHours?.id ? 'interpreted' : 'manual';
      }
    });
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
      case TargetKind.value:
        final f = field();
        return KeyboardField(label: '${f.label}${f.required ? ' · obligatorio' : ''}', type: f.type, unit: f.unit);
      case TargetKind.cell:
        final f = field(), s = format.sections.firstWhere((s) => s.id == t.catalog);
        // «Piezas · 20911 · Cerrar costado»: de quién es la celda.
        final row = rowsOf(s).elementAtOrNull(t.row);
        final who = f.carryOver
            ? ''
            : [
                for (final x in s.fields.where((x) => x.carryOver).take(2))
                  if (row?.value(x.id) case final v? when v.isNotEmpty) v,
              ].join(' · ');
        return KeyboardField(
            label: '${f.label} · ${who.isEmpty ? '${s.rowName} ${t.row + 1}' : who}${f.required ? ' · obligatorio' : ''}',
            type: f.type,
            unit: f.unit);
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
      // Lo que viene lleno de la hora anterior se salta.
      SectionType.table => [
          for (final (i, row) in rowsOf(s).indexed)
            for (final f in TableRows.asked(format, s, row))
              if (InputTarget.cell(s.id, i, f.id) case final t
                  when f.type != FieldType.select && (t == target || row.value(f.id).isEmpty || !f.carryOver))
                t,
        ],
      // La específica ya heredada se salta; las opcionales vacías también.
      SectionType.measures => [
          for (final f in s.fields.where((f) => record.actual[f.id] != notApplicableText)) ...[
            if (!f.fixedRange &&
                f.target.isEmpty &&
                (target == InputTarget.specification(f.id) ||
                    (f.required && (record.specification[f.id] ?? '').isEmpty)))
              InputTarget.specification(f.id),
            if (f.required || f.target.isNotEmpty || target == InputTarget.actual(f.id) || (record.specification[f.id] ?? '').isNotEmpty)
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
  /// revisa si cambió.
  MissingItem? _repeated() {
    final field = schedule?.plan.unitField, order = format.orderField;
    if (field == null || !_shift.isRepeated(format, record, _original)) return null;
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
      // Sin líderes en la lista no hay qué elegir: lo resuelve quien administra.
      final noLeaders = format.header.any(
          (h) => h.isLeader && h.required && headerValue(h).isEmpty && _shift.leadersFor(format, h.id).isEmpty);
      ToastService.to.show(
          '${repeated == null ? 'Falta: ${missingText(missing, 3)}' : '${repeated.text}.'}'
          '${noLeaders ? '. No hay líderes registrados: pide que los den de alta en la plataforma.' : ''}',
          error: true);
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
    for (final rows in record.tables.values) {
      rows.removeWhere((r) => r.isEmpty);
    }
    // En paro solo queda quién y en qué máquina.
    for (final s in sections.where((s) => s.rowDisposition)) {
      for (final row in rowsOf(s)) {
        final asked = {for (final f in TableRows.asked(format, s, row)) f.id};
        row.values.removeWhere((id, _) => !asked.contains(id));
      }
    }
    for (final h in format.header) {
      if (h.editable) record.header[h.id] = _editableHeader(h);
    }
    // Un campo que copia a otro no cuenta como captura de su sección.
    for (final s in sections.where((s) => s.type != SectionType.table)) {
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
    target = null;
    update();
    final left = missingUnits;
    if (left.isNotEmpty) {
      ToastService.to.show(
        '${left.length == 1 ? 'Falta 1 ${noun.singular.toLowerCase()}' : 'Faltan ${left.length} ${noun.plural.toLowerCase()}'}: '
        '${left.take(3).join(', ')}${left.length > 3 ? ' y ${left.length - 3} más' : ''}. '
        'Este formato pide todas antes de terminar el turno.',
        error: true,
      );
      return;
    }
    final open = schedule == null || schedule!.plan.unitsOptional
        ? 0
        : schedule!.slots.where((s) => !saved.any((r) => r.slot == s.id)).length;
    final sync = Get.find<SyncService>();
    final online = sync.status.value == ConnectionStatus.online;
    final ok = await FinishDialog.show(
      formatName: format.runPerEquipment ? '${format.shortName} · ${_shift.moduleOf(format)}' : format.shortName,
      savedText: noun.count(saved.length),
      message: '$_review${open == 0 ? '' : format.byUnit ? '${open == 1 ? 'Falta' : 'Faltan'} $open por capturar. ' : '${open == 1 ? 'Queda' : 'Quedan'} ${noun.count(open)} sin capturar. '}'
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

  /// Las unidades sin capturar, si el formato las pide todas. Se revisa aquí
  /// porque también aplica sin red.
  List<String> get missingUnits {
    if (!format.requireAllUnits || !format.byUnit) return const [];
    final plan = schedule!.plan;
    final slots = plan.perMachine ? _shift.machinesOf(format, _shift.moduleOf(format)) : [for (final s in schedule!.slots) s.id];
    return [
      for (final id in slots)
        if (!saved.any((r) => r.slot == id)) '${plan.numbered ? plan.unitPrefix : ''}${plan.perMachine ? '${_shift.moduleOf(format)} · ' : ''}$id',
    ];
  }

  /// Lo que conviene revisar antes de terminar. Nada de esto lo impide.
  String get _review {
    final events = [
      for (final r in saved)
        for (final s in format.sections) if (s.type == SectionType.table && TableRows.open(s, r) > 0) nameOf(r, 0),
    ];
    final working = [
      for (final r in saved)
        if (idleOf(r) && (_shift.machineDisposition(format, r.equipment, r.slot)?.produced ?? false)) nameOf(r, 0),
    ];
    return [
      if (events.isNotEmpty) 'Hay eventos sin término en ${events.join(', ')}. ',
      if (working.isNotEmpty) '${working.join(', ')}: en paro, pero $originName tiene producción. ',
    ].join();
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
