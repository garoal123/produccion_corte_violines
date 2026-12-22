import 'package:production_capture/logic/inspection_schedule.dart';
import 'package:production_capture/logic/numbers.dart';
import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';

/// A qué parte del registro escribe el teclado.
enum TargetKind { value, key, specification, actual, notes }

/// Un dato que se teclea: campo, clave de catálogo, medida u observaciones.
class InputTarget {
  const InputTarget.value(this.id) : kind = TargetKind.value, catalog = '';
  const InputTarget.key(this.catalog, this.id) : kind = TargetKind.key;
  const InputTarget.specification(this.id) : kind = TargetKind.specification, catalog = '';
  const InputTarget.actual(this.id) : kind = TargetKind.actual, catalog = '';
  const InputTarget.notes() : kind = TargetKind.notes, catalog = '', id = '';

  final TargetKind kind;
  final String catalog;
  final String id;

  String read(CaptureRecord r) => switch (kind) {
        TargetKind.value => r.value(id),
        TargetKind.key => r.keys[catalog]?[id] ?? '',
        TargetKind.specification => r.specification[id] ?? '',
        TargetKind.actual => r.actual[id] ?? '',
        TargetKind.notes => r.notes,
      };

  void write(CaptureRecord r, String v) {
    switch (kind) {
      case TargetKind.value:
        r.values[id] = v;
      case TargetKind.key:
        (r.keys[catalog] ??= {})[id] = v;
      case TargetKind.specification:
        r.specification[id] = v;
      case TargetKind.actual:
        r.actual[id] = v;
      case TargetKind.notes:
        r.notes = v;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is InputTarget && other.kind == kind && other.catalog == catalog && other.id == id;

  @override
  int get hashCode => Object.hash(kind, catalog, id);
}

/// Resultado de una regla, como se ve en el cierre del registro.
class RuleResult {
  const RuleResult({
    required this.name,
    required this.detail,
    this.alert = false,
    this.requiresNotes = false,
    this.blocking,
    this.alertText = '',
  });

  final String name;
  final String detail;
  final bool alert;
  final bool requiresNotes;

  /// Campo que hay que corregir para poder guardar.
  final String? blocking;
  final String alertText;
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

  CaptureSettings get _settings => configuration.settings;

  bool isDone(FormatSection s, CaptureRecord r, List<CaptureRecord> saved) => schedule?.done(s, r, saved) != null;

  double catalogTotal(CaptureRecord r, String catalog) =>
      (r.keys[catalog] ?? const {}).values.fold(0, (sum, v) => sum + (parseValue(v) ?? 0));

  /// Regla que limita un catálogo en este formato, si la hay.
  FormatRule? catalogRule(String catalog) => format.rules.where((x) => x.catalog == catalog).firstOrNull;

  /// Porcentaje del catálogo contra su campo base; null si no se puede calcular.
  double? catalogPercent(CaptureRecord r, FormatRule rule) {
    final base = parseValue(r.value(rule.field));
    return base == null || base <= 0 ? null : catalogTotal(r, rule.catalog) / base * 100;
  }

  bool catalogOverLimit(CaptureRecord r, String catalog) {
    final rule = catalogRule(catalog);
    if (rule == null) return false;
    final limit = _settings.number(rule.limitSetting);
    return rule.type == RuleType.catalogMinutes
        ? catalogTotal(r, catalog) * 60 > limit + 1e-9
        : (catalogPercent(r, rule) ?? 0) > limit + 1e-9;
  }

  MeasureResult measure(FormatField f, CaptureRecord r) {
    final real = parseValue(r.actual[f.id]);
    if (f.fixedRange) {
      if (real == null) return const MeasureResult(MeasureState.pending);
      if (f.min != null && real < f.min!) return MeasureResult(MeasureState.outside, 'abajo de ${f.min}');
      if (f.max != null && real > f.max!) return MeasureResult(MeasureState.outside, 'arriba de ${f.max}');
      return const MeasureResult(MeasureState.inside);
    }
    final spec = parseValue(r.specification[f.id]);
    if (spec == null || real == null) {
      final empty = (r.specification[f.id] ?? '').isEmpty && (r.actual[f.id] ?? '').isEmpty;
      return MeasureResult(empty && !f.required ? MeasureState.notApplicable : MeasureState.pending);
    }
    final diff = real - spec;
    if (diff.abs() <= (parseValue(f.tolerance) ?? 0) + 1e-9) return const MeasureResult(MeasureState.inside);
    return MeasureResult(MeasureState.outside, '${diff > 0 ? '+' : '−'}${trimNumber(diff.abs())}${f.unitSuffix}');
  }

  List<RuleResult> evaluate(CaptureRecord r, List<CaptureRecord> saved) => [
        for (final rule in format.rules)
          ...switch (rule.type) {
            RuleType.catalogPercent => [_catalogPercent(rule, r)],
            RuleType.catalogMinutes => [_catalogMinutes(rule, r)],
            RuleType.percentDifference => [_percentDifference(rule, r)],
            RuleType.timeOrder => [_timeOrder(rule, r)],
            RuleType.inspection => _inspection(r, saved),
          },
        ..._commentKeys(r),
      ];

  bool hasAlert(CaptureRecord r, List<CaptureRecord> saved) => evaluate(r, saved).any((x) => x.alert);

  RuleResult _catalogPercent(FormatRule rule, CaptureRecord r) {
    final catalog = configuration.catalogs[rule.catalog]!;
    final limit = _settings.number(rule.limitSetting);
    final pct = catalogPercent(r, rule);
    final alert = catalogOverLimit(r, rule.catalog);
    return RuleResult(
      name: rule.name,
      detail: '${pct == null ? 'Sin kg de entrada' : '${formatNumber(catalogTotal(r, rule.catalog), 1)} ${catalog.unit}'
              ' · ${formatNumber(pct, 1)}%'} · límite $limit%',
      alert: alert,
      requiresNotes: alert,
      alertText: '${catalog.name} arriba de $limit%',
    );
  }

  RuleResult _catalogMinutes(FormatRule rule, CaptureRecord r) {
    final limit = _settings.number(rule.limitSetting);
    final alert = catalogOverLimit(r, rule.catalog);
    return RuleResult(
      name: rule.name,
      detail: '${formatNumber(catalogTotal(r, rule.catalog) * 60)} min · pide comentario arriba de $limit min',
      alert: alert,
      requiresNotes: alert,
      alertText: '${configuration.catalogs[rule.catalog]!.name} arriba de $limit min',
    );
  }

  RuleResult _percentDifference(FormatRule rule, CaptureRecord r) {
    final limit = _settings.number(rule.limitSetting);
    final a = parseValue(r.value(rule.field)), b = parseValue(r.value(rule.otherField));
    final diff = a == null || b == null || a <= 0 ? null : (a - b).abs() / a * 100;
    final alert = diff != null && diff > limit + 1e-9;
    return RuleResult(
      name: rule.name,
      detail: '${diff == null ? 'Faltan yardas para comparar' : '${formatNumber(diff, 1)}% entre yardas por rollo y reales'}'
          ' · tolerancia $limit%',
      alert: alert,
      requiresNotes: alert,
      alertText: '${rule.name} arriba de $limit%',
    );
  }

  RuleResult _timeOrder(FormatRule rule, CaptureRecord r) {
    final start = parseTime(r.value(rule.field)), end = parseTime(r.value(rule.otherField));
    final ready = start != null && end != null;
    final wrong = ready && end <= start;
    return RuleResult(
      name: rule.name,
      detail: wrong
          ? 'La hora de término es igual o anterior al inicio'
          : (ready ? '${end - start} min de actividad' : 'Falta capturar el horario'),
      alert: wrong,
      blocking: wrong ? rule.otherField : null,
      alertText: 'Hora de término no posterior al inicio',
    );
  }

  List<RuleResult> _inspection(CaptureRecord r, List<CaptureRecord> saved) {
    final outside = <String>[], nonconforming = <String>[];
    var hasMeasures = false;
    for (final s in format.sections) {
      if (isDone(s, r, saved)) continue;
      for (final f in s.fields) {
        if (s.type == SectionType.measures) {
          hasMeasures = true;
          final m = measure(f, r);
          if (m.state == MeasureState.outside) outside.add('${f.plainLabel} ${m.difference}');
        } else if (s.type == SectionType.points && r.points[f.id] == PointAnswer.nonconforming) {
          nonconforming.add(f.label);
        }
      }
    }
    final notes = _settings.requireInspectionNotes;
    return [
      if (hasMeasures)
        RuleResult(
          name: 'Medidas contra especificación',
          detail: outside.isEmpty ? 'Ninguna medida fuera de tolerancia' : 'Fuera: ${outside.join(', ')}',
          alert: outside.isNotEmpty,
          requiresNotes: notes && outside.isNotEmpty,
          alertText: 'Medida fuera de tolerancia',
        ),
      RuleResult(
        name: 'Puntos de verificación',
        detail: nonconforming.isEmpty ? 'Ningún punto no conforme' : 'No conforme: ${nonconforming.join(', ')}',
        alert: nonconforming.isNotEmpty,
        requiresNotes: notes && nonconforming.isNotEmpty,
        alertText: 'Punto no conforme',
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
      ),
    ];
  }

  /// Todo lo que impide guardar, en el orden de las secciones.
  List<MissingItem> missing(CaptureRecord r, List<CaptureRecord> saved) {
    final out = <MissingItem>[];
    for (final s in format.sections) {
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
            final spec = InputTarget.specification(f.id), real = InputTarget.actual(f.id);
            if (!f.fixedRange) {
              _checkMeasure(out, s, f, r, spec, 'medida específica', f.required || real.read(r).isNotEmpty);
            }
            _checkMeasure(out, s, f, r, real, 'medida real', f.required || spec.read(r).isNotEmpty);
          }
        case SectionType.fields:
          for (final f in s.fields) {
            final v = r.value(f.id).trim();
            final target = f.type == FieldType.select ? null : InputTarget.value(f.id);
            void add(String text) => out.add(MissingItem(text, s.id, target: target, fieldIds: {f.id}));
            if (v.isEmpty) {
              if (f.required) add(f.label);
            } else if (!isWellFormed(f.type, v)) {
              add('${f.label} incompleto o no válido');
            } else if (f.type.isNumeric) {
              final n = parseValue(v)!;
              if ((f.min != null && n < f.min!) || (f.max != null && n > f.max!)) {
                add('${f.label} fuera de rango (${f.rangeText})');
              }
            }
          }
        case SectionType.catalogKeys:
          for (final id in s.catalogs) {
            (r.keys[id] ?? const <String, String>{}).forEach((code, v) {
              if (parseValue(v) == null) {
                out.add(MissingItem('${configuration.catalogs[id]!.name} $code sin cantidad', s.id,
                    target: InputTarget.key(id, code)));
              }
            });
          }
        case SectionType.closing:
          break;
      }
    }
    final results = evaluate(r, saved);
    for (final x in results.where((x) => x.blocking != null)) {
      final s = format.sections.firstWhere((s) => s.fields.any((f) => f.id == x.blocking));
      out.add(MissingItem(x.alertText, s.id, target: InputTarget.value(x.blocking!)));
    }
    final notes = results.where((x) => x.requiresNotes).firstOrNull;
    if (notes != null && r.notes.trim().isEmpty) {
      final closing = format.sections.firstWhere((s) => s.type == SectionType.closing, orElse: () => format.sections.last);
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
