import 'package:production_capture/logic/inspection_schedule.dart';
import 'package:production_capture/logic/numbers.dart';
import 'package:production_capture/logic/table_rows.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';

/// A qué parte del registro escribe el teclado.
enum TargetKind { value, sap, header, key, specification, actual, cell, notes }

/// Un dato que se teclea: campo, clave de catálogo, medida u observaciones.
class InputTarget {
  const InputTarget.value(this.id) : kind = TargetKind.value, catalog = '', row = 0;
  /// Búsqueda de un código SAP: el campo cambia al elegir uno.
  const InputTarget.sap(this.id) : kind = TargetKind.sap, catalog = '', row = 0;
  const InputTarget.header(this.id) : kind = TargetKind.header, catalog = '', row = 0;
  const InputTarget.key(this.catalog, this.id) : kind = TargetKind.key, row = 0;
  const InputTarget.specification(this.id) : kind = TargetKind.specification, catalog = '', row = 0;
  const InputTarget.actual(this.id) : kind = TargetKind.actual, catalog = '', row = 0;

  /// Una columna de un renglón; [catalog] es la sección.
  const InputTarget.cell(this.catalog, this.row, this.id) : kind = TargetKind.cell;
  const InputTarget.notes() : kind = TargetKind.notes, catalog = '', id = '', row = 0;

  final TargetKind kind;
  final String catalog;
  final String id;
  final int row;

  RecordRow? _row(CaptureRecord r) => r.tables[catalog]?.elementAtOrNull(row);

  String read(CaptureRecord r) => switch (kind) {
        TargetKind.value => r.value(id),
        TargetKind.sap => r.sapQuery,
        TargetKind.header => r.header[id] ?? '',
        TargetKind.key => r.keys[catalog]?[id] ?? '',
        TargetKind.specification => r.specification[id] ?? '',
        TargetKind.actual => r.actual[id] ?? '',
        TargetKind.cell => _row(r)?.value(id) ?? '',
        TargetKind.notes => r.notes,
      };

  void write(CaptureRecord r, String v) {
    switch (kind) {
      case TargetKind.value:
        r.values[id] = v;
        r.labelFields.remove(id);
      case TargetKind.sap:
        r.sapQuery = v;
      case TargetKind.header:
        r.header[id] = v;
      case TargetKind.key:
        (r.keys[catalog] ??= {})[id] = v;
      case TargetKind.specification:
        r.specification[id] = v;
      case TargetKind.actual:
        r.actual[id] = v;
      case TargetKind.cell:
        _row(r)?.values[id] = v;
      case TargetKind.notes:
        r.notes = v;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is InputTarget && other.kind == kind && other.catalog == catalog && other.id == id && other.row == row;

  @override
  int get hashCode => Object.hash(kind, catalog, id, row);
}

/// Resultado de una regla, como se ve en el cierre del registro.
class RuleResult {
  const RuleResult({
    required this.name,
    required this.detail,
    this.alert = false,
    this.requiresNotes = false,
    this.informative = false,
    this.blocking,
    this.alertText = '',
    this._alerts,
    this.alertFields = const [],
  });

  final String name;
  final String detail;
  final bool alert;
  final bool requiresNotes;

  /// Solo se muestra: no es una regla ni manda alerta.
  final bool informative;

  /// Campo que hay que corregir para poder guardar.
  final String? blocking;
  final String alertText;

  /// Lo que se envía a la plataforma: un texto por cada cosa que se pasó, y los
  /// campos que resalta.
  final List<String>? _alerts;
  List<String> get alerts => alert ? _alerts ?? [alertText] : const [];
  final List<String> alertFields;
}

enum MeasureState { inside, outside, pending, notApplicable }

class MeasureResult {
  const MeasureResult(this.state, [this.difference = '']);
  final MeasureState state;
  final String difference;
}

/// Lo que impide guardar el registro.
class MissingItem {
  const MissingItem(this.text, this.sectionId, {this.target, this.fieldIds = const {}});
  final String text;
  final String sectionId;
  final InputTarget? target;

  /// Puntos u opciones sin contestar, para marcarlos en pantalla.
  final Set<String> fieldIds;
}

/// Evalúa un registro contra las reglas del formato. Sin estado ni interfaz.
class RecordChecker {
  const RecordChecker({required this.format, required this.configuration, this.schedule});

  final CaptureFormat format;
  final Configuration configuration;
  final InspectionSchedule? schedule;

  /// Sin producción: no se pide nada ni se evalúan reglas.
  bool isIdle(CaptureRecord r) => schedule?.isIdle(r) ?? false;

  bool isDone(FormatSection s, CaptureRecord r, List<CaptureRecord> saved) => schedule?.done(s, r, saved) != null;

  /// Suma de un catálogo, o solo de su clave [key].
  double catalogTotal(CaptureRecord r, String catalog, [String key = '']) => (r.keys[catalog] ?? const {})
      .entries
      .fold(0, (sum, e) => key.isEmpty || e.key == key ? sum + (parseValue(e.value) ?? 0) : sum);

  double? _number(CaptureRecord r, String id) => parseValue(r.values[id] ?? r.actual[id]);

  /// Regla que limita un catálogo en este formato, si la hay.
  FormatRule? catalogRule(String catalog) => format.rules.where((x) => x.catalog == catalog).firstOrNull;

  /// Porcentaje del catálogo contra su campo base; null si no se puede calcular.
  double? catalogPercent(CaptureRecord r, FormatRule rule) {
    final base = _number(r, rule.field);
    return base == null || base <= 0 ? null : catalogTotal(r, rule.catalog, rule.key) / base * 100;
  }

  bool catalogOverLimit(CaptureRecord r, String catalog) {
    final rule = catalogRule(catalog);
    if (rule == null) return false;
    return switch (rule.type) {
      RuleType.catalogMinutes => catalogTotal(r, catalog, rule.key) * 60 > rule.limit + 1e-9,
      RuleType.catalogPercent => (catalogPercent(r, rule) ?? 0) > rule.limit + 1e-9,
      _ => _limit(rule, r).alert,
    };
  }

  MeasureResult measure(FormatField f, CaptureRecord r) {
    if (f.allowsNotApplicable && r.actual[f.id] == notApplicableText) {
      return const MeasureResult(MeasureState.notApplicable);
    }
    final real = parseValue(r.actual[f.id]);
    if (f.fixedRange) {
      if (real == null) return const MeasureResult(MeasureState.pending);
      if (f.min != null && real < f.min!) return MeasureResult(MeasureState.outside, 'abajo de ${f.min}');
      if (f.max != null && real > f.max!) return MeasureResult(MeasureState.outside, 'arriba de ${f.max}');
      return const MeasureResult(MeasureState.inside);
    }
    final spec = parseValue(f.target.isEmpty ? r.specification[f.id] : f.target);
    if (spec == null || real == null) {
      final empty = (r.specification[f.id] ?? '').isEmpty && (r.actual[f.id] ?? '').isEmpty;
      return MeasureResult(empty && !f.required ? MeasureState.notApplicable : MeasureState.pending);
    }
    final diff = real - spec;
    if (diff.abs() <= (parseValue(f.tolerance) ?? 0) + 1e-9) return const MeasureResult(MeasureState.inside);
    return MeasureResult(MeasureState.outside, '${diff > 0 ? '+' : '−'}${trimNumber(diff.abs())}${f.unitSuffix}');
  }

  /// Puntos que cumplen de los contestados, sin contar los N/A.
  static ({int good, int total}) compliance(Iterable<CaptureRecord> records) {
    final answers = [
      for (final r in records) for (final a in r.points.values) if (a != PointAnswer.notApplicable) a,
    ];
    return (good: answers.where((a) => a == PointAnswer.conforming).length, total: answers.length);
  }

  List<RuleResult> evaluate(CaptureRecord r, List<CaptureRecord> saved) => isIdle(r) ? const [] : [
        for (final rule in format.rules)
          ...switch (rule.type) {
            RuleType.catalogPercent => [_catalogPercent(rule, r)],
            RuleType.catalogMinutes => [_catalogMinutes(rule, r)],
            RuleType.maximum || RuleType.minimum => [_limit(rule, r)],
            RuleType.percentDifference || RuleType.difference => [_difference(rule, r)],
            RuleType.timeOrder => [_timeOrder(rule, r)],
            RuleType.inspection => _inspection(r, saved),
          },
        ..._outOfRange(r, saved),
        for (final s in format.sectionsOf(r))
          if (s.type == SectionType.table) ..._table(s, r),
        ..._commentKeys(r),
      ];

  bool hasAlert(CaptureRecord r, List<CaptureRecord> saved) => evaluate(r, saved).any((x) => x.alert);

  RuleResult _catalogPercent(FormatRule rule, CaptureRecord r) {
    final catalog = configuration.catalogs[rule.catalog]!;
    final limit = rule.limit;
    final pct = catalogPercent(r, rule);
    final alert = catalogOverLimit(r, rule.catalog);
    return RuleResult(
      name: rule.name,
      detail: '${pct == null ? 'Sin ${_name(rule.field)}' : '${formatNumber(catalogTotal(r, rule.catalog, rule.key), 1)} ${catalog.unit}'
              ' · ${formatNumber(pct, 1)}%'} · límite $limit%',
      alert: alert,
      requiresNotes: alert && rule.requiresNotes,
      blocking: alert && rule.blocks ? rule.catalog : null,
      alertText: '${catalog.name} arriba de $limit%',
      alerts: ['${catalog.name} de ${formatNumber(pct, 2)} % (máximo $limit %)'],
      alertFields: [Catalog.fieldId(rule.catalog)],
    );
  }

  RuleResult _catalogMinutes(FormatRule rule, CaptureRecord r) {
    final limit = rule.limit;
    final alert = catalogOverLimit(r, rule.catalog);
    final catalog = configuration.catalogs[rule.catalog]!;
    final minutes = formatNumber(catalogTotal(r, rule.catalog, rule.key) * 60);
    return RuleResult(
      name: rule.name,
      detail: '$minutes min · límite $limit min',
      alert: alert,
      requiresNotes: alert && rule.requiresNotes,
      blocking: alert && rule.blocks ? rule.catalog : null,
      alertText: '${catalog.name} arriba de $limit min',
      alerts: ['${catalog.name} de $minutes min (máximo $limit min)'],
      alertFields: [Catalog.fieldId(rule.catalog)],
    );
  }

  /// Un campo o la suma de un catálogo contra un máximo o un mínimo.
  RuleResult _limit(FormatRule rule, CaptureRecord r) {
    final max = rule.type == RuleType.maximum, limit = rule.limit;
    final catalog = configuration.catalogs[rule.catalog];
    final hours = catalog?.inHours ?? false;
    final v = catalog == null ? _number(r, rule.field) : catalogTotal(r, rule.catalog, rule.key) * (hours ? 60 : 1);
    final unit = hours ? ' min' : catalog == null ? format.field(rule.field)?.unitSuffix ?? '' : ' ${catalog.unit}';
    final alert = v != null && (max ? v > limit + 1e-9 : v < limit - 1e-9);
    final what = max ? 'máximo' : 'mínimo', name = catalog?.name ?? format.fieldLabel(rule.field);
    return RuleResult(
      name: rule.name,
      detail: '${v == null ? 'Sin ${name.toLowerCase()}' : '${trimNumber(v)}$unit'} · $what $limit$unit',
      alert: alert,
      requiresNotes: alert && rule.requiresNotes,
      blocking: alert && rule.blocks ? (catalog == null ? rule.field : rule.catalog) : null,
      alertText: '$name ${max ? 'arriba' : 'abajo'} de $limit$unit',
      alerts: [if (v != null) '$name de ${trimNumber(v)}$unit ($what $limit$unit)'],
      alertFields: [catalog == null ? rule.field : Catalog.fieldId(rule.catalog)],
    );
  }

  String _name(String id) => format.fieldLabel(id).toLowerCase();

  RuleResult _difference(FormatRule rule, CaptureRecord r) {
    final limit = rule.limit, percent = rule.type == RuleType.percentDifference;
    final unit = percent ? '%' : format.field(rule.field)?.unitSuffix ?? '';
    final a = _number(r, rule.field), b = _number(r, rule.otherField);
    final diff = a == null || b == null || (percent && b <= 0) ? null : (a - b).abs() / (percent ? b / 100 : 1);
    final alert = diff != null && diff > limit + 1e-9;
    return RuleResult(
      name: rule.name,
      detail: '${diff == null ? 'Faltan datos para comparar' : '${formatNumber(diff, 1)}$unit entre ${_name(rule.field)} y ${_name(rule.otherField)}'}'
          ' · tolerancia $limit$unit',
      alert: alert,
      requiresNotes: alert && rule.requiresNotes,
      blocking: alert && rule.blocks ? rule.field : null,
      alertText: '${rule.name} arriba de $limit$unit',
      alerts: ['${rule.name} de ${formatNumber(diff, 2)}${percent ? ' %' : unit} (máximo $limit${percent ? ' %' : unit})'],
      alertFields: [rule.field],
    );
  }

  RuleResult _timeOrder(FormatRule rule, CaptureRecord r) {
    final start = parseTime(r.value(rule.field)), end = parseTime(r.value(rule.otherField));
    final ready = start != null && end != null;
    // Una actividad puede cruzar la medianoche: más de 12 h hacia adelante es
    // que la segunda hora va antes.
    final minutes = ready ? (end - start) % 1440 : 0;
    final wrong = ready && (minutes == 0 || minutes > 720);
    return RuleResult(
      name: rule.name,
      detail: wrong
          ? '${format.fieldLabel(rule.otherField)} es igual o anterior a ${_name(rule.field)}'
          : (ready ? '$minutes min de diferencia' : 'Falta capturar los dos campos'),
      alert: wrong,
      requiresNotes: wrong && rule.requiresNotes,
      blocking: wrong && rule.blocks ? rule.otherField : null,
      alertFields: [rule.field, rule.otherField],
      alertText: '${format.fieldLabel(rule.otherField)} anterior a ${_name(rule.field)}',
    );
  }

  List<RuleResult> _inspection(CaptureRecord r, List<CaptureRecord> saved) {
    final outside = <String>[], outsideAlerts = <String>[], outsideFields = <String>[];
    final nonconforming = <FormatField>[];
    var hasMeasures = false;
    for (final s in format.sectionsOf(r)) {
      if (isDone(s, r, saved)) continue;
      for (final f in s.fields) {
        if (s.type == SectionType.measures) {
          hasMeasures = true;
          final m = measure(f, r);
          if (m.state == MeasureState.outside) {
            outside.add('${f.plainLabel} ${m.difference}');
            outsideAlerts.add('${f.plainLabel}: ${r.actual[f.id]}${f.unitSuffix}, ${m.difference}');
            outsideFields.add(f.id);
          }
        } else if (s.type == SectionType.points && r.points[f.id] == PointAnswer.nonconforming) {
          nonconforming.add(f);
        }
      }
    }
    final cleaning = format.answers == AnswerSet.cleaning, bad = format.answers.bad;
    final result = compliance([r]);
    return [
      if (hasMeasures)
        RuleResult(
          name: 'Medidas contra especificación',
          detail: outside.isEmpty ? 'Ninguna medida fuera de tolerancia' : 'Fuera: ${outside.join(', ')}',
          alert: outside.isNotEmpty,
          alertText: 'Medida fuera de tolerancia',
          alerts: outsideAlerts,
          alertFields: outsideFields,
        ),
      if (format.sections.any((s) => s.type == SectionType.points))
        RuleResult(
          name: cleaning ? 'Actividades de limpieza' : 'Puntos de verificación',
          detail: nonconforming.isEmpty ? 'Ningún punto marcado como «$bad»' : '$bad: ${nonconforming.map((f) => f.label).join(', ')}',
          alert: nonconforming.isNotEmpty,
          alertText: switch (format.answers) {
            AnswerSet.verification => 'Punto no conforme',
            AnswerSet.cleaning => 'Actividad no realizada',
            AnswerSet.compliance => 'Punto que no cumple',
            _ => 'Punto en «$bad»',
          },
          alerts: [for (final f in nonconforming) '${f.plainLabel}: ${bad.toLowerCase()}'],
          alertFields: [for (final f in nonconforming) f.id],
        ),
      if (format.answers == AnswerSet.compliance)
        RuleResult(
          name: 'Cumplimiento ${format.noun.pick('del', 'de la')} ${format.noun.singular.toLowerCase()}',
          detail: result.total == 0
              ? 'Sin puntos respondidos'
              : '${result.good} de ${result.total} puntos · ${formatNumber(result.good / result.total * 100)}%',
        ),
    ];
  }

  static bool _isOut(FormatField f, String v) => TableRows.isOut(f, v);

  /// Lo que quedó abajo del estándar o fuera de rango en cada renglón. No impide
  /// guardar. Los campos con alerta van en su renglón, no en el registro.
  List<RuleResult> _table(FormatSection s, CaptureRecord r) {
    final compared = [for (final f in s.fields) if (f.compareWith.isNotEmpty) f];
    final below = <String>[], out = <String>[];
    for (final (i, row) in (r.tables[s.id] ?? const <RecordRow>[]).indexed) {
      final name = '${s.rowName} ${i + 1}';
      for (final f in TableRows.asked(format, s, row)) {
        final v = row.value(f.id).trim();
        final text = '$name: ${f.unit.isEmpty ? '${f.label} $v' : '$v ${f.label.toLowerCase()}'}';
        if (TableRows.isBelow(format, f, row, r)) {
          below.add('$text, abajo del estándar de ${TableRows.standardOf(format, f, r)}');
        }
        if (f.blocks == false && _isOut(f, v)) out.add('$text (rango ${f.rangeText})');
      }
    }
    return [
      if (compared.isNotEmpty)
        RuleResult(
          name: '${compared.first.label} contra ${_labelOf(compared.first.compareWith).toLowerCase()}',
          detail: below.isEmpty ? 'Nada abajo del estándar' : below.join('. '),
          alert: below.isNotEmpty,
          alertText: '${compared.first.label} abajo del estándar',
          alerts: below,
        ),
      if (out.isNotEmpty)
        RuleResult(
            name: '${s.name}: valores fuera de rango',
            detail: out.join('. '),
            alert: true,
            alertText: 'Valor fuera de rango',
            alerts: out),
      if (s.rowDisposition)
        if (r.tables[s.id] case final rows? when rows.isNotEmpty)
          RuleResult(
            name: 'Máquinas en paro o sin orden',
            detail: '${rows.where((x) => format.isIdle(x.disposition)).length} de ${rows.length} en '
                '${format.noun.pick('el', 'la')} ${format.noun.singular.toLowerCase()}',
            informative: true,
          ),
    ];
  }

  String _labelOf(String id) => format.header.where((h) => h.id == id).firstOrNull?.label ?? format.fieldLabel(id);

  void _checkTable(List<MissingItem> out, FormatSection s, CaptureRecord r) {
    final rows = r.tables[s.id] ?? const <RecordRow>[];
    // Un renglón vacío no se envía, pero no cuenta como capturado.
    if (!s.canBeEmpty && rows.every((x) => x.isEmpty)) {
      out.add(MissingItem('al menos un ${s.rowName.toLowerCase()}', s.id,
          target: rows.isEmpty ? null : InputTarget.cell(s.id, 0, s.fields.first.id)));
      return;
    }
    for (final (i, row) in rows.indexed) {
      if (row.isEmpty) continue;
      for (final f in TableRows.asked(format, s, row)) {
        final v = row.value(f.id).trim(), what = '${s.rowName} ${i + 1}: ${f.label}';
        void add(String text) => out.add(MissingItem(text, s.id, target: InputTarget.cell(s.id, i, f.id)));
        if (v.isEmpty) {
          if (f.required) add(what);
        } else if (!isWellFormed(f.type, v)) {
          add('$what incompleto o no válido');
        } else if (f.blocks != false && _isOut(f, v)) {
          add('$what fuera de rango (${f.rangeText})');
        }
      }
    }
  }

  /// Campos fuera de un rango que alerta sin bloquear.
  List<RuleResult> _outOfRange(CaptureRecord r, List<CaptureRecord> saved) {
    final out = [
      for (final s in format.sectionsOf(r))
        if (s.type == SectionType.fields && !isDone(s, r, saved))
          for (final f in s.fields)
            if (f.blocks == false && _isOut(f, r.value(f.id))) f,
    ];
    if (out.isEmpty) return const [];
    return [
      RuleResult(
        name: 'Valores fuera de rango',
        detail: [for (final f in out) '${f.label} (${f.rangeText})'].join(', '),
        alert: true,
        alertText: 'Valor fuera de rango',
        alerts: [for (final f in out) '${f.label} de ${r.value(f.id)}${f.unitSuffix} (rango ${f.rangeText})'],
        alertFields: [for (final f in out) f.id],
      ),
    ];
  }

  List<RuleResult> _commentKeys(CaptureRecord r) {
    final found = [
      for (final s in format.sections)
        for (final id in s.catalogs)
          for (final code in (r.keys[id] ?? const <String, String>{}).keys)
            if (configuration.catalogs[id]!.key(code)?.requiresComment ?? false)
              '${configuration.catalogs[id]!.name} $code ${configuration.catalogs[id]!.key(code)!.description}',
    ];
    if (found.isEmpty) return const [];
    return [
      RuleResult(
        name: 'Claves que piden comentario',
        detail: found.join(', '),
        alert: true,
        requiresNotes: true,
        alertText: 'Clave que pide comentario',
        alerts: found,
        alertFields: {
          for (final s in format.sections)
            for (final id in s.catalogs)
              if ((r.keys[id] ?? const <String, String>{})
                  .keys
                  .any((k) => configuration.catalogs[id]!.key(k)?.requiresComment ?? false))
                Catalog.fieldId(id),
        }.toList(),
      ),
    ];
  }

  /// Todo lo que impide guardar, en el orden de las secciones.
  List<MissingItem> missing(CaptureRecord r, List<CaptureRecord> saved) {
    final out = <MissingItem>[];
    if (isIdle(r)) return out;
    final sections = format.sectionsOf(r);
    for (final h in format.header.where((h) => h.editable)) {
      final v = (r.header[h.id] ?? h.value).trim();
      if (v.isEmpty ? h.required : !isWellFormed(h.type, v)) {
        out.add(MissingItem(v.isEmpty ? h.label : '${h.label} incompleto o no válido', sections.first.id,
            target: h.isChoice ? null : InputTarget.header(h.id), fieldIds: {h.id}));
      }
    }
    for (final s in sections) {
      if (isDone(s, r, saved)) continue;
      switch (s.type) {
        case SectionType.points:
          final open = {for (final f in s.fields) if (f.required && r.points[f.id] == null) f.id};
          if (open.isNotEmpty) {
            out.add(MissingItem('${open.length} ${open.length == 1 ? 'punto' : 'puntos'} de ${s.name}', s.id,
                fieldIds: open));
          }
        case SectionType.measures:
          for (final f in s.fields) {
            if (f.allowsNotApplicable && r.actual[f.id] == notApplicableText) continue;
            final spec = InputTarget.specification(f.id), real = InputTarget.actual(f.id);
            if (f.blocks == true && measure(f, r).state == MeasureState.outside) {
              out.add(MissingItem('${f.label} ${measure(f, r).difference}', s.id, target: real));
              continue;
            }
            if (!f.fixedRange && f.target.isEmpty) {
              _checkMeasure(out, s, f, r, spec, 'medida específica', f.required || real.read(r).isNotEmpty);
            }
            _checkMeasure(out, s, f, r, real, 'medida real', f.required || spec.read(r).isNotEmpty);
          }
        case SectionType.fields:
          for (final f in s.fields) {
            final v = r.value(f.id).trim();
            final target = f.type == FieldType.select || f.automatic
                ? null
                : f.type == FieldType.sap
                    ? InputTarget.sap(f.id)
                    : InputTarget.value(f.id);
            void add(String text) => out.add(MissingItem(text, s.id, target: target, fieldIds: {f.id}));
            if (v.isEmpty) {
              if (f.required) add(f.automatic ? '${f.label} (se llena solo)' : f.label);
            } else if (!isWellFormed(f.type, v)) {
              add('${f.label} incompleto o no válido');
            } else if (f.blocks != false && _isOut(f, v)) {
              add('${f.label} fuera de rango (${f.rangeText})');
            }
          }
        case SectionType.catalogKeys:
          for (final id in s.catalogs) {
            if (configuration.catalogs[id]!.required && (r.keys[id] ?? const {}).isEmpty) {
              out.add(MissingItem('una clave de ${configuration.catalogs[id]!.name.toLowerCase()}', s.id));
            }
            (r.keys[id] ?? const <String, String>{}).forEach((code, v) {
              if ((parseValue(v) ?? 0) <= 0) {
                out.add(MissingItem('${configuration.catalogs[id]!.name} $code sin cantidad', s.id,
                    target: InputTarget.key(id, code)));
              }
            });
          }
        case SectionType.table:
          _checkTable(out, s, r);
        case SectionType.closing:
          break;
      }
    }
    final results = evaluate(r, saved);
    for (final x in results.where((x) => x.blocking != null)) {
      final id = x.blocking!;
      final s = sections.firstWhere((s) => s.fields.any((f) => f.id == id) || s.catalogs.contains(id),
          orElse: () => sections.last);
      final field = s.fields.where((f) => f.id == id).firstOrNull;
      out.add(MissingItem(x.alertText, s.id,
          fieldIds: {id},
          target: field == null || field.automatic
              ? null
              : s.type == SectionType.measures
                  ? InputTarget.actual(id)
                  : InputTarget.value(id)));
    }
    final notes = results.where((x) => x.requiresNotes).firstOrNull;
    if (notes != null && r.notes.trim().isEmpty) {
      final closing = sections.firstWhere((s) => s.type == SectionType.closing, orElse: () => sections.last);
      out.add(MissingItem('Observaciones (${notes.alertText.toLowerCase()})', closing.id,
          target: const InputTarget.notes()));
    }
    return out;
  }

  void _checkMeasure(List<MissingItem> out, FormatSection s, FormatField f, CaptureRecord r, InputTarget t, String what,
      bool needed) {
    final v = t.read(r).trim();
    if (v.isEmpty ? needed : !isWellFormed(f.type, v)) {
      out.add(MissingItem('${f.label} ($what${v.isEmpty ? '' : ' no válida'})', s.id, target: t));
    }
  }
}
