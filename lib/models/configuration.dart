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
        sapCodes = _list(j['sap_codes'], SapCode.fromJson),
        formats = _list(j['formats'], CaptureFormat.fromJson);

  final List<WorkCenter> workCenters;
  final List<Shift> shifts;
  final List<String> groups;
  final CaptureSettings settings;
  final Map<String, Catalog> catalogs;

  /// Catálogo SAP. Crece al leer una etiqueta o usar un código nuevo.
  final List<SapCode> sapCodes;
  final List<CaptureFormat> formats;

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

class SapCode {
  const SapCode(this.code, this.description, this.unit);
  SapCode.fromJson(Json j) : this(j['code'] as String, j['description'] as String, j['unit'] as String);

  final String code;
  final String description;
  final String unit;

  /// «2W04M20000PW · LY».
  String get summary => [if (description.isNotEmpty) description, if (unit.isNotEmpty) unit].join(' · ');
}

/// Interruptores de captura.
class CaptureSettings {
  CaptureSettings(this._values);
  final Json _values;

  bool get usePreviousValues => _values['use_previous_values'] as bool;
  bool get requireCompleteRecord => _values['require_complete_record'] as bool;
  bool get requirePayrollOnOpen => _values['require_payroll_on_open'] as bool;
  bool get keyboardOnLeft => _values['keyboard_side'] != 'right';
}

/// Frases rápidas para las observaciones generales.
const notesCatalogId = 'notes';

/// Catálogo de claves: desperdicio, rechazo, tiempo muerto y observaciones.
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

/// Cómo se contestan los puntos de un formato.
enum AnswerSet {
  verification('Conforme', 'No conforme'),
  cleaning('Realizada', 'No realizada'),
  compliance('Cumple', 'No cumple', canSkip: false);

  const AnswerSet(this.good, this.bad, {this.canSkip = true});
  final String good;
  final String bad;

  /// Ofrece también «N/A».
  final bool canSkip;
}

/// Estado de la máquina en una revisión. Si no captura, se guarda vacía.
class Disposition {
  Disposition.fromJson(Json j)
      : label = j['label'] as String,
        captures = j['captures'] as bool;

  final String label;
  final bool captures;
}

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
        frequency = j['frequency'] as String?,
        orderField = j['order_field'] as String?,
        answers = AnswerSet.values.byName(j['answers'] as String? ?? 'verification'),
        dispositions = _list(j['dispositions'], Disposition.fromJson),
        inspection = j['inspection'] == null ? null : InspectionPlan.fromJson(j['inspection'] as Json),
        link = j['link'] == null ? null : FormatLink.fromJson(j['link'] as Json),
        header = _list(j['header'], HeaderItem.fromJson),
        rules = _list(j['rules'], FormatRule.fromJson),
        sections = _list(j['sections'], FormatSection.fromJson);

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

  /// Cada cuánto se llena, cuando no sale del intervalo ni del registro.
  final String? frequency;

  /// Campo de la orden: mientras no cambie, se conserva su código SAP y, en
  /// las inspecciones, todos sus datos.
  final String? orderField;
  final AnswerSet answers;
  final List<Disposition> dispositions;
  final InspectionPlan? inspection;

  /// Formato del que un registro nuevo toma sus datos.
  final FormatLink? link;
  final List<HeaderItem> header;
  final List<FormatRule> rules;

  /// Todas las secciones. Las que tocan a un registro salen de [sectionsFor].
  final List<FormatSection> sections;

  bool get isInspection => inspection != null;

  /// Una captura por máquina, área, carro o kit, en vez de por hora.
  bool get byUnit => inspection?.byUnit ?? false;

  /// Secciones con algo que llenar en la unidad [unit].
  List<FormatSection> sectionsFor(String unit) => [
        for (final s in sections)
          if (!s.hasFields)
            s
          else if (s.fields.where((f) => f.appliesTo(unit)).toList() case final fields when fields.isNotEmpty)
            s.withFields(fields),
      ];

  String fieldLabel(String id) => sections.expand((s) => s.fields).firstWhere((f) => f.id == id).label;

  FormatField? get sapField =>
      sections.expand((s) => s.fields).where((f) => f.type == FieldType.sap).firstOrNull;
}

/// Dos formatos que registran lo mismo en distinto momento, como la entrega de
/// un kit en Corte y su revisión en Costura.
class FormatLink {
  FormatLink.fromJson(Json j)
      : formatId = j['format'] as String,
        pairs = _list(j['pairs'], (p) => (value: p['value'] as String, other: p['other'] as String));

  final String formatId;

  /// Dato propio y su igual en el otro formato. Con «header:» sale del
  /// encabezado; si no, es un campo.
  final List<({String value, String other})> pairs;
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
      : units = [
          ..._strings(j['units']),
          for (var i = 1; i <= (j['unit_count'] as int? ?? 0); i++) '$i',
        ],
        unitPrefix = j['unit_prefix'] as String? ?? '',
        unitField = j['unit_field'] as String?,
        unitsInOrder = j['units_in_order'] as bool? ?? false,
        unitsOptional = j['units_optional'] as bool? ?? false,
        compactSlots = j['compact_slots'] as bool? ?? false,
        intervalMinutes = j['interval_minutes'] as int? ?? 0,
        labelAsRange = j['slot_label'] == 'range',
        initialReview = j['initial_review'] as bool? ?? false,
        orderNoun = j['order_noun'] as String? ?? 'orden',
        orderNounFeminine = j['order_noun_feminine'] as bool? ?? true;

  /// Máquinas, áreas o carros por revisar una vez en el turno; vacío va por
  /// hora, salvo que haya [unitField].
  final List<String> units;

  /// Va antes del nombre de la unidad: «Carro 4».
  final String unitPrefix;

  /// Campo que numera las unidades cuando no hay una lista: se captura una por
  /// cada kit que llegue.
  final String? unitField;

  /// Tocan en orden: dejar una atrás la marca «Sin revisión».
  final bool unitsInOrder;

  /// Se puede terminar el turno sin haberlas capturado todas.
  final bool unitsOptional;

  /// Las franjas son muchas: van en varias filas y con signos.
  final bool compactSlots;
  final int intervalMinutes;

  /// true: «06 a 07», una por intervalo. false: «08:00», al cumplirse.
  final bool labelAsRange;
  final bool initialReview;
  final String orderNoun;
  final bool orderNounFeminine;

  bool get byUnit => units.isNotEmpty || unitField != null;
}

enum HeaderSource {
  /// Valor de la orden. Hoy es de ejemplo: falta definir de dónde llega.
  fixed,
  equipment,
  group,
  shift,
  reviewReason,

  /// Código SAP capturado en el registro.
  sapCode,

  /// Unidades capturadas de las que tocan en el turno.
  progress,

  /// Porcentaje de puntos que cumplen en la orden.
  compliance;

  static HeaderSource parse(String v) => switch (v) {
        'review_reason' => reviewReason,
        'sap_code' => sapCode,
        _ => values.byName(v),
      };
}

class HeaderItem {
  HeaderItem.fromJson(Json j)
      : id = j['id'] as String,
        label = j['label'] as String,
        source = HeaderSource.parse(j['source'] as String),
        value = j['value'] as String? ?? '',
        editable = j['editable'] as bool? ?? false;

  final String id;
  final String label;
  final HeaderSource source;
  final String value;

  /// Se corrige con el teclado y se guarda con cada registro.
  final bool editable;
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
        limit = j['limit'] as num? ?? 0,
        requiresNotes = j['requires_notes'] as bool? ?? false;

  final RuleType type;
  final String name;
  final String catalog;
  final String field;
  final String otherField;
  final num limit;

  /// Al pasar el límite pide observaciones.
  final bool requiresNotes;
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
enum OncePer { shift, week, order }

class FormatSection {
  FormatSection.fromJson(Json j)
      : id = j['id'] as String,
        name = j['name'] as String,
        type = SectionType.values.firstWhere((t) => t.key == j['type']),
        fields = [for (final f in _list(j['fields'], FormatField.fromJson)) if (f.visible) f],
        catalogs = _strings(j['catalogs']),
        oncePer = j['once_per'] == null ? null : OncePer.values.byName(j['once_per'] as String),
        skipOnInitialReview = j['skip_on_initial_review'] as bool? ?? false,
        quickFill = j['quick_fill'] as bool? ?? false,
        rememberSpecification = j['remember_specification'] as bool? ?? false;

  FormatSection._(FormatSection s, this.fields)
      : id = s.id,
        name = s.name,
        type = s.type,
        catalogs = s.catalogs,
        oncePer = s.oncePer,
        skipOnInitialReview = s.skipOnInitialReview,
        quickFill = s.quickFill,
        rememberSpecification = s.rememberSpecification;

  FormatSection withFields(List<FormatField> fields) => FormatSection._(this, fields);

  final String id;
  final String name;
  final SectionType type;

  /// Solo los campos visibles.
  final List<FormatField> fields;
  final List<String> catalogs;
  final OncePer? oncePer;
  final bool skipOnInitialReview;

  /// Ofrece marcar todos los puntos como conformes de un toque.
  final bool quickFill;

  /// Las medidas específicas se recuerdan por código SAP.
  final bool rememberSpecification;

  bool get hasFields => type != SectionType.catalogKeys && type != SectionType.closing;
}

enum FieldType {
  integer('Número entero'),
  decimal('Número decimal'),
  fraction('Medida con fracción'),
  time('Hora (24 h)'),
  text('Texto y números'),
  select('Selección'),
  sap('Código SAP'),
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
        copyable = j['copyable'] as bool? ?? true,
        sameAs = j['same_as'] as String?,
        remembered = j['remembered'] as bool? ?? false,
        sapDescription = j['sap_description'] as bool? ?? false,
        labelData = j['label_data'] as String?,
        detail = j['detail'] as String? ?? '',
        _onlyUnits = _strings(j['only_units']),
        _exceptUnits = _strings(j['except_units']);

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

  /// Se llena solo con el valor de este otro campo; no se teclea.
  final String? sameAs;

  /// Se recuerda por código SAP, como las medidas específicas.
  final bool remembered;

  /// Toma la descripción del código SAP elegido.
  final bool sapDescription;

  /// Dato de la etiqueta del rollo que lo llena al escanear.
  final String? labelData;

  /// Quién lo hace y con qué, en las actividades de limpieza.
  final String detail;
  final List<String> _onlyUnits;
  final List<String> _exceptUnits;

  bool get automatic => sameAs != null;
  bool appliesTo(String unit) =>
      (_onlyUnits.isEmpty || _onlyUnits.contains(unit)) && !_exceptUnits.contains(unit);

  /// Etiqueta sin el número de punto del formato («6. Copa Zahn»).
  String get plainLabel => label.replaceFirst(RegExp(r'^\d+\. '), '');
  String get unitSuffix => unit.isEmpty ? '' : ' $unit';
  String get rangeText => '${min ?? '—'} a ${max ?? '—'}';
}
