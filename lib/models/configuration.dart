/// Configuración que arma las pantallas: centros, turnos, catálogos, reglas y
/// formatos. Hoy sale de `assets/demo/configuration.json`; cuando exista la API
/// solo cambia de dónde se lee.
///
/// La forma del JSON es provisional: el contrato de la API está pendiente.
library;

typedef Json = Map<String, dynamic>;

List<T> _list<T>(dynamic v, T Function(Json) f) => [for (final x in (v as List? ?? const [])) f(x as Json)];
List<String> _strings(dynamic v) => [for (final x in (v as List? ?? const [])) x as String];

class Configuration {
  Configuration.fromJson(Json j)
      : workCenters = _list(j['work_centers'], WorkCenter.fromJson),
        shifts = _list(j['shifts'], Shift.fromJson),
        groups = _strings(j['groups']),
        settings = CaptureSettings(j['settings'] as Json),
        catalogs = {for (final e in (j['catalogs'] as Json).entries) e.key: Catalog.fromJson(e.key, e.value as Json)},
        formats = _list(j['formats'], CaptureFormat.fromJson),
        productionNotes = _strings((j['quick_notes'] as Json)['production']),
        inspectionNotes = _strings((j['quick_notes'] as Json)['inspection']);

  final List<WorkCenter> workCenters;
  final List<Shift> shifts;
  final List<String> groups;
  final CaptureSettings settings;
  final Map<String, Catalog> catalogs;
  final List<CaptureFormat> formats;

  /// Frases rápidas para las observaciones.
  final List<String> productionNotes;
  final List<String> inspectionNotes;

  List<CaptureFormat> activeFormats(String workCenterId) =>
      [for (final f in formats) if (f.active && f.codes.containsKey(workCenterId)) f];
}

class WorkCenter {
  WorkCenter.fromJson(Json j)
      : id = j['id'] as String,
        name = j['name'] as String,
        equipment = _strings(j['equipment']);

  final String id;
  final String name;
  final List<String> equipment;
}

class Shift {
  Shift.fromJson(Json j)
      : id = j['id'] as String,
        name = j['name'] as String,
        start = j['start'] as String,
        end = j['end'] as String;

  final String id;
  final String name;

  /// Horas en formato «HH:mm».
  final String start;
  final String end;
}

/// Límites e interruptores de captura.
class CaptureSettings {
  CaptureSettings(this._values);
  final Json _values;

  num number(String key) => _values[key] as num;

  bool get usePreviousValues => _values['use_previous_values'] as bool;
  bool get requireCompleteRecord => _values['require_complete_record'] as bool;
  bool get requirePayrollOnOpen => _values['require_payroll_on_open'] as bool;
  bool get requireInspectionNotes => _values['require_inspection_notes'] as bool;
  bool get keyboardOnLeft => _values['keyboard_side'] != 'right';
}

/// Catálogo de claves que se capturan con kg u horas.
class Catalog {
  Catalog.fromJson(this.id, Json j)
      : name = j['name'] as String,
        unit = j['unit'] as String,
        keys = _list(j['keys'], CatalogKey.fromJson);

  final String id;
  final String name;
  final String unit;
  final List<CatalogKey> keys;

  bool get inHours => unit == 'h';
  CatalogKey? key(String code) => keys.where((k) => k.code == code).firstOrNull;
  List<CatalogKey> keysFor(String workCenterId) =>
      [for (final k in keys) if (k.active && k.workCenters.contains(workCenterId)) k];
}

class CatalogKey {
  CatalogKey.fromJson(Json j)
      : code = j['code'] as String,
        description = j['description'] as String,
        active = j['active'] as bool,
        requiresComment = j['requires_comment'] as bool,
        workCenters = _strings(j['work_centers']);

  final String code;
  final String description;
  final bool active;
  final bool requiresComment;
  final List<String> workCenters;
}

enum FormatKind { production, inspection }

class CaptureFormat {
  CaptureFormat.fromJson(Json j)
      : id = j['id'] as String,
        name = j['name'] as String,
        shortName = j['short_name'] as String,
        codes = (j['codes'] as Json).cast<String, String>(),
        active = j['active'] as bool,
        kind = FormatKind.values.byName(j['kind'] as String),
        equipment = _strings(j['equipment']),
        noun = RecordNoun.fromJson(j['record'] as Json),
        inspection = j['inspection'] == null ? null : InspectionPlan.fromJson(j['inspection'] as Json),
        header = _list(j['header'], HeaderItem.fromJson),
        rules = _list(j['rules'], FormatRule.fromJson),
        sections = [
          for (final s in _list(j['sections'], FormatSection.fromJson))
            if (!s.hasFields || s.fields.isNotEmpty) s,
        ];

  final String id;
  final String name;
  final String shortName;

  /// Código del formato por centro de trabajo.
  final Map<String, String> codes;
  final bool active;
  final FormatKind kind;

  /// Equipos propios del formato; vacío usa los del centro de trabajo.
  final List<String> equipment;
  final RecordNoun noun;
  final InspectionPlan? inspection;
  final List<HeaderItem> header;
  final List<FormatRule> rules;

  /// Solo secciones con algo visible.
  final List<FormatSection> sections;

  bool get isInspection => inspection != null;
  FormatSection section(String id) => sections.firstWhere((s) => s.id == id, orElse: () => sections.first);
}

/// Cómo se llama cada registro: rollo, actividad, kit o revisión.
class RecordNoun {
  RecordNoun.fromJson(Json j)
      : singular = j['singular'] as String,
        plural = j['plural'] as String,
        feminine = j['feminine'] as bool,
        nameField = j['name_field'] as String?;

  final String singular;
  final String plural;
  final bool feminine;

  /// Campo que da nombre al registro («Rollo R-24117»); sin él se numera.
  final String? nameField;

  String pick(String masculine, String feminineText) => feminine ? feminineText : masculine;

  /// «1 rollo», «3 rollos».
  String count(int n) => '$n ${(n == 1 ? singular : plural).toLowerCase()}';

  /// «1 guardado», «3 guardadas».
  String savedCount(int n) => '$n ${pick('guardado', 'guardada')}${n == 1 ? '' : 's'}';
}

/// Cómo se reparten las revisiones de una inspección en el turno.
class InspectionPlan {
  InspectionPlan.fromJson(Json j)
      : intervalSetting = j['interval_setting'] as String,
        labelAsRange = j['slot_label'] == 'range',
        initialReview = j['initial_review'] as bool,
        orderField = j['order_field'] as String,
        orderNoun = j['order_noun'] as String,
        orderNounFeminine = j['order_noun_feminine'] as bool;

  /// Llave del ajuste con los minutos entre revisiones.
  final String intervalSetting;

  /// true: «06 a 07», una por intervalo. false: «08:00», al cumplirse.
  final bool labelAsRange;
  final bool initialReview;

  /// Campo de la orden: mientras no cambie, se heredan sus datos.
  final String orderField;
  final String orderNoun;
  final bool orderNounFeminine;
}

enum HeaderSource {
  /// Valor de la orden. Hoy es de ejemplo: falta definir de dónde llega.
  fixed,
  equipment,
  group,
  shift,
  reviewReason;

  static HeaderSource parse(String v) => v == 'review_reason' ? reviewReason : values.byName(v);
}

class HeaderItem {
  HeaderItem.fromJson(Json j)
      : label = j['label'] as String,
        source = HeaderSource.parse(j['source'] as String),
        value = j['value'] as String? ?? '';

  final String label;
  final HeaderSource source;
  final String value;
}

enum RuleType {
  /// Suma de un catálogo contra un porcentaje de un campo base.
  catalogPercent('catalog_percent'),

  /// Suma en minutos de un catálogo de horas.
  catalogMinutes('catalog_minutes'),

  /// Diferencia porcentual entre dos campos.
  percentDifference('percent_difference'),

  /// La segunda hora debe ser posterior a la primera. Bloquea el guardado.
  timeOrder('time_order'),

  /// Medidas fuera de tolerancia y puntos No conforme.
  inspection('inspection');

  const RuleType(this.key);
  final String key;
}

class FormatRule {
  FormatRule.fromJson(Json j)
      : type = RuleType.values.firstWhere((t) => t.key == j['type']),
        name = j['name'] as String? ?? '',
        catalog = j['catalog'] as String? ?? '',
        field = (j['field'] ?? j['base_field'] ?? '') as String,
        otherField = j['other_field'] as String? ?? '',
        limitSetting = j['limit_setting'] as String? ?? '';

  final RuleType type;
  final String name;
  final String catalog;
  final String field;
  final String otherField;
  final String limitSetting;
}

enum SectionType {
  fields('fields'),
  catalogKeys('catalog_keys'),
  points('points'),
  measures('measures'),
  closing('closing');

  const SectionType(this.key);
  final String key;
}

/// Secciones que se llenan una sola vez.
enum OncePer { shift, order }

class FormatSection {
  FormatSection.fromJson(Json j)
      : id = j['id'] as String,
        name = j['name'] as String,
        type = SectionType.values.firstWhere((t) => t.key == j['type']),
        fields = [for (final f in _list(j['fields'], FormatField.fromJson)) if (f.visible) f],
        catalogs = _strings(j['catalogs']),
        oncePer = j['once_per'] == null ? null : OncePer.values.byName(j['once_per'] as String),
        skipOnInitialReview = j['skip_on_initial_review'] as bool? ?? false;

  final String id;
  final String name;
  final SectionType type;

  /// Solo los campos visibles.
  final List<FormatField> fields;
  final List<String> catalogs;
  final OncePer? oncePer;
  final bool skipOnInitialReview;

  bool get hasFields => type != SectionType.catalogKeys && type != SectionType.closing;
}

enum FieldType {
  integer('Número entero'),
  decimal('Número decimal'),
  fraction('Medida con fracción'),
  time('Hora (24 h)'),
  text('Texto y números'),
  select('Selección'),
  point('Conforme / No conforme');

  const FieldType(this.label);
  final String label;

  bool get isNumeric => this == integer || this == decimal || this == fraction;
}

class FormatField {
  FormatField.fromJson(Json j)
      : id = j['id'] as String,
        label = j['label'] as String,
        type = FieldType.values.byName(j['type'] as String? ?? 'point'),
        unit = j['unit'] as String? ?? '',
        required = j['required'] as bool,
        visible = j['visible'] as bool,
        min = j['min'] as num?,
        max = j['max'] as num?,
        options = _strings(j['options']),
        tolerance = j['tolerance'] as String? ?? '0',
        fixedRange = j['mode'] == 'range',
        copyable = j['copyable'] as bool? ?? true;

  final String id;
  final String label;
  final FieldType type;
  final String unit;
  final bool required;
  final bool visible;
  final num? min;
  final num? max;
  final List<String> options;

  /// Medidas: tolerancia ± contra la medida específica.
  final String tolerance;

  /// Medidas: se compara contra [min]–[max] y no contra una específica.
  final bool fixedRange;

  /// Los folios no se copian con «Usar valores anteriores».
  final bool copyable;

  /// Etiqueta sin el número de punto del formato («6. Copa Zahn»).
  String get plainLabel => label.replaceFirst(RegExp(r'^\d+\. '), '');
  String get unitSuffix => unit.isEmpty ? '' : ' $unit';
  String get rangeText => '${min ?? '—'} a ${max ?? '—'}';
}
