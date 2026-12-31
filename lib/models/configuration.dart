/// Configuración que arma las pantallas: centros, turnos, catálogos, reglas y
/// formatos. Se lee siempre de la base local. Es la forma propia de la app: lo que
/// manda la plataforma en `home/` se traduce en `sync/home_adapter.dart`, y el
/// servidor simulado la entrega tal cual (`assets/demo/configuration.json`).
library;

import 'dart:math' as math;

typedef Json = Map<String, dynamic>;

List<T> _list<T>(dynamic v, T Function(Json) f) => [for (final x in (v as List? ?? const [])) f(x as Json)];
List<String> _strings(dynamic v) => [for (final x in (v as List? ?? const [])) x as String];

class Configuration {
  Configuration.fromJson(Json j)
      : version = j['version'] as String,
        plant = j['plant'] as String,
        workCenters = _list(j['work_centers'], WorkCenter.fromJson),
        shifts = _list(j['shifts'], Shift.fromJson),
        groups = _strings(j['groups']),
        settings = CaptureSettings(j['settings'] as Json),
        catalogs = {for (final e in (j['catalogs'] as Json).entries) e.key: Catalog.fromJson(e.key, e.value as Json)},
        sapCodes = _list(j['sap_codes'], SapCode.fromJson),
        formats = _list(j['formats'], CaptureFormat.fromJson);

  /// Un turno termina con la versión con la que empezó.
  final String version;
  final String plant;
  final List<WorkCenter> workCenters;
  final List<Shift> shifts;
  final List<String> groups;
  final CaptureSettings settings;
  final Map<String, Catalog> catalogs;

  /// Catálogo SAP del servidor. Los códigos conocidos en la tableta se agregan
  /// en `SapMemory`.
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

  /// Días que un turno ya recibido por el servidor se queda en la tableta. Al
  /// menos una semana: las secciones semanales se consultan ahí.
  int get retentionDays => math.max(7, _values['retention_days'] as int? ?? 30);
}

/// Frases rápidas para las observaciones generales.
const notesCatalogId = 'notes';

/// Catálogo de claves: desperdicio, rechazo, tiempo muerto y observaciones.
class Catalog {
  Catalog.fromJson(this.id, Json j)
      : name = j['name'] as String,
        unit = j['unit'] as String,
        required = j['required'] as bool? ?? false,
        keys = _list(j['keys'], CatalogKey.fromJson);

  final String id;
  final String name;
  final String unit;

  /// Hay que capturar al menos una clave.
  final bool required;
  final List<CatalogKey> keys;

  /// Campo de la plataforma: «1-corte/k-desp» es `k-desp`.
  static String fieldId(String catalogId) => catalogId.split('/').last;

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
class AnswerSet {
  const AnswerSet(this.good, this.bad, [this.skip = '']);

  static const verification = AnswerSet('Conforme', 'No conforme', 'N/A');
  static const cleaning = AnswerSet('Realizada', 'No realizada', 'N/A');
  static const compliance = AnswerSet('Cumple', 'No cumple');

  /// Un nombre, o la lista de respuestas: la segunda siempre es la que alerta.
  static AnswerSet parse(dynamic v) {
    if (v is List && v.length > 1) {
      final good = v[0] as String, bad = v[1] as String, skip = v.length > 2 ? v[2] as String : '';
      for (final known in const [verification, cleaning, compliance]) {
        if (known.good == good && known.bad == bad && known.skip == skip) return known;
      }
      return AnswerSet(good, bad, skip);
    }
    return switch (v) { 'cleaning' => cleaning, 'compliance' => compliance, _ => verification };
  }

  final String good;
  final String bad;

  /// La que no aplica; vacía si no se ofrece.
  final String skip;
  bool get canSkip => skip.isNotEmpty;
}

/// Estado de la máquina en una revisión. Si no captura, se guarda vacía.
class Disposition {
  Disposition.fromJson(Json j)
      : label = j['label'] as String,
        id = j['id'] as String? ?? '',
        captures = j['captures'] as bool;

  final String label;

  /// Id con el que se envía.
  final String id;
  final bool captures;

  /// Para una celda o una franja: «Producción en curso» queda «En curso».
  String get shortLabel => label.replaceFirst('Producción en', 'En').replaceFirst(' de producción', '');
}

class CaptureFormat {
  CaptureFormat.fromJson(Json j)
      : id = j['id'] as String,
        name = j['name'] as String,
        shortName = j['short_name'] as String,
        remoteId = j['remote_id'] as int?,
        version = j['version'] as int? ?? 1,
        codes = (j['codes'] as Json).cast<String, String>(),
        active = j['active'] as bool,
        kind = FormatKind.values.byName(j['kind'] as String),
        equipment = _strings(j['equipment']),
        noun = RecordNoun.fromJson(j['record'] as Json),
        frequency = j['frequency'] as String?,
        orderField = j['order_field'] as String?,
        answers = AnswerSet.parse(j['answers']),
        dispositions = _list(j['dispositions'], Disposition.fromJson),
        dispositionTitle = j['disposition_title'] as String? ?? '',
        dispositionFrom = j['disposition_from'] == null
            ? null
            : DispositionOrigin.fromJson(j['disposition_from'] as Json),
        runPerEquipment =
            j['run_per_equipment'] == true || ((j['inspection'] as Json?)?['machines'] as Json? ?? const {}).isNotEmpty,
        requireAllUnits = (j['require_all_units'] ?? (j['inspection'] as Json?)?['units_required']) as bool? ?? false,
        allowedUsers = _strings(j['allowed_users']),
        machines = {
          for (final e in ((j['machines'] ?? (j['inspection'] as Json?)?['machines']) as Json? ?? const {}).entries) e.key: _strings(e.value),
        },
        inspection = j['inspection'] == null ? null : InspectionPlan.fromJson(_inspectionOf(j)),
        link = j['link'] == null ? null : FormatLink.fromJson(j['link'] as Json),
        header = _list(j['header'], HeaderItem.fromJson),
        rules = _list(j['rules'], FormatRule.fromJson),
        sections = _list(j['sections'], FormatSection.fromJson);

  final String id;
  final String name;
  final String shortName;

  /// Id y versión en la plataforma. Van en cada registro que se envía.
  final int? remoteId;
  final int version;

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

  /// Cómo se llama en la pantalla; vacío, «Disposición de la línea».
  final String dispositionTitle;

  /// Además, cada renglón de una tabla lleva la suya.
  bool get dispositionPerRow => sections.any((s) => s.rowDisposition);

  /// La disposición ya se sabe por lo capturado en otro formato.
  final DispositionOrigin? dispositionFrom;

  /// Cada equipo, módulo o línea lleva su propio turno: se captura y se termina
  /// por separado.
  final bool runPerEquipment;

  /// El turno no se termina mientras falte una unidad.
  final bool requireAllUnits;

  /// Ids de quienes lo pueden capturar; vacía, cualquiera.
  final List<String> allowedUsers;

  /// Máquinas de cada módulo o línea, si se captura una por una.
  final Map<String, List<String>> machines;
  final InspectionPlan? inspection;

  /// Formato del que un registro nuevo toma sus datos.
  final FormatLink? link;
  final List<HeaderItem> header;
  final List<FormatRule> rules;

  /// Todas las secciones. Las que tocan a un registro salen de [sectionsFor].
  final List<FormatSection> sections;

  bool get isInspection => inspection != null;

  /// ¿Con la disposición [label] se guarda sin captura? Vacía es la primera.
  bool isIdle(String label) => dispositions.any((d) => d.label == label && !d.captures);

  /// Lo que lleva cuenta: el número de kit.
  FormatField? get sequenceField =>
      sections.expand((s) => s.fields).where((f) => f.sequence).firstOrNull;

  /// Campo que numera los registros, si no se numeran solos.
  String? get numberField => inspection?.unitField ?? sequenceField?.id ?? noun.numberField;

  /// Una captura por máquina, área, carro o kit, en vez de por hora.
  bool get byUnit => inspection?.byUnit ?? false;

  /// Secciones con algo que llenar en la unidad [unit]. Con [value] se quitan
  /// también los campos que dependen de otro que no tiene la respuesta que piden.
  List<FormatSection> sectionsFor(String unit, {String Function(String id)? value}) => [
        for (final s in sections)
          if (!s.hasFields)
            s
          else if (s.fields.where((f) => f.appliesTo(unit) && (value == null || f.isShown(value))).toList() case final fields when fields.isNotEmpty)
            s.withFields(fields),
      ];

  FormatField? field(String id) => sections.expand((s) => s.fields).where((f) => f.id == id).firstOrNull;
  String fieldLabel(String id) => field(id)?.label ?? id;

  FormatField? get sapField =>
      sections.expand((s) => s.fields).where((f) => f.type == FieldType.sap).firstOrNull;
}

/// Dos formatos que registran lo mismo en distinto momento, como la entrega de
/// un kit en Corte y su revisión en Costura.
class FormatLink {
  FormatLink.fromJson(Json j)
      : formatId = j['format'] as String,
        pairs = _list(
            j['pairs'],
            (p) => (
                  value: p['value'] as String,
                  other: p['other'] as String,
                  identifies: p['identifies'] as bool? ?? true,
                ));

  final String formatId;

  /// Dato propio y su igual en el otro formato. Con «header:» sale del
  /// encabezado; si no, es un campo. Dos registros son el mismo si coincide todo
  /// lo que los identifica; lo demás solo se copia.
  final List<({String value, String other, bool identifies})> pairs;
}

/// De qué columna de otro formato sale la disposición de cada máquina.
class DispositionOrigin {
  DispositionOrigin.fromJson(Json j)
      : formatId = j['format'] as String,
        column = j['column'] as String;

  final String formatId;
  final String column;
}

/// Un turno termina con la configuración con la que empezó. En otra 0.8.0 las
/// horas de una tabla no decían que se nombran por cuando terminan.
Json _inspectionOf(Json format) {
  final own = format['inspection'] as Json;
  final hourly = own['slot_label'] == 'time' &&
      own['initial_review'] != true &&
      (format['sections'] as List).any((s) => (s as Json)['type'] == 'table');
  return hourly ? {...own, 'slot_label': 'end'} : own;
}

/// Cómo se llama cada registro: rollo, actividad, kit o revisión.
class RecordNoun {
  RecordNoun.fromJson(Json j)
      : singular = j['singular'] as String,
        plural = j['plural'] as String,
        feminine = j['feminine'] as bool,
        nameField = j['name_field'] as String?,
        numberField = j['number_field'] as String?;

  final String singular;
  final String plural;
  final bool feminine;

  /// Campo que da nombre al registro («Rollo R-24117»); sin él se numera.
  final String? nameField;

  /// Campo con su consecutivo («Kit 5»), si no lleva una cuenta por orden.
  final String? numberField;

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
        numbered = j['unit_count'] != null,
        unitsAreEquipment = j['units_are_equipment'] as bool? ?? false,
        perMachine = j['per_machine'] as bool? ?? (j['machines'] as Json? ?? const {}).isNotEmpty,
        unitPrefix = j['unit_prefix'] as String? ?? '',
        unitField = j['unit_field'] as String?,
        unitsInOrder = j['units_in_order'] as bool? ?? false,
        unitsOptional = j['units_optional'] as bool? ?? false,
        compactSlots = j['compact_slots'] as bool? ?? false,
        intervalMinutes = j['interval_minutes'] as int? ?? 0,
        labelAsRange = j['slot_label'] == 'range',
        labelAsEnd = j['slot_label'] == 'end',
        initialReview = j['initial_review'] as bool? ?? false,
        orderNoun = j['order_noun'] as String? ?? 'orden',
        orderNounFeminine = j['order_noun_feminine'] as bool? ?? true;

  /// Máquinas, áreas o carros por revisar una vez en el turno; vacío va por
  /// hora, salvo que haya [unitField].
  final List<String> units;

  /// Las unidades van del 1 en adelante: carros.
  final bool numbered;

  /// La unidad es la máquina o el área que se captura.
  final bool unitsAreEquipment;

  /// Una captura por cada máquina del módulo ([CaptureFormat.machines]).
  final bool perMachine;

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

  /// «07:00» es la hora que termina a las 07:00; la última acaba con el turno.
  final bool labelAsEnd;
  final bool initialReview;
  final String orderNoun;
  final bool orderNounFeminine;

  bool get byUnit => units.isNotEmpty || unitField != null || perMachine;
}

enum HeaderSource {
  /// Texto fijo, o un dato de la orden que se captura.
  fixed,
  equipment,

  /// La máquina o el área de la captura, cuando se hace una por cada una.
  unit,
  workCenter,
  group,

  /// Nombre del turno, sin la fecha.
  shiftName,

  /// Fecha y turno.
  shift,
  reviewReason,

  /// Código SAP capturado en el registro.
  sapCode,

  /// Unidades capturadas de las que tocan en el turno.
  progress,

  /// Porcentaje de puntos que cumplen en la orden.
  compliance;

  static HeaderSource parse(String v) => switch (v) {
        'work_center' => workCenter,
        'shift_name' => shiftName,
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
        editable = j['editable'] as bool? ?? false,
        type = FieldType.values.byName(j['type'] as String? ?? 'text'),
        required = j['required'] as bool? ?? false,
        options = _strings(j['options']),
        isLeader = j['leader'] as bool? ?? false,
        inherited = j['inherited'] as bool? ?? true;

  final String id;
  final String label;
  final HeaderSource source;
  final String value;

  /// Se corrige con el teclado y se guarda con cada registro.
  final bool editable;
  final FieldType type;
  final bool required;

  /// Se elige de esta lista en lugar de teclearse.
  final List<String> options;

  /// La lista son los líderes de Costura dados de alta en la plataforma.
  final bool isLeader;
  bool get isChoice => isLeader || (editable && options.isNotEmpty);

  /// Pasa de un registro al siguiente.
  final bool inherited;
}

enum RuleType {
  /// Suma de un catálogo contra un porcentaje de un campo base.
  catalogPercent('catalog_percent'),

  /// Suma en minutos de un catálogo de horas.
  catalogMinutes('catalog_minutes'),

  /// Un campo, o la suma de un catálogo, arriba o abajo de un valor.
  maximum('maximum'),
  minimum('minimum'),

  /// Diferencia entre dos campos: en porcentaje o en su unidad.
  percentDifference('percent_difference'),
  difference('difference'),

  /// La segunda hora debe ser posterior a la primera.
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
        key = j['key'] as String? ?? '',
        blocks = j['blocks'] as bool? ?? j['type'] == RuleType.timeOrder.key,
        field = (j['field'] ?? j['base_field'] ?? '') as String,
        otherField = j['other_field'] as String? ?? '',
        limit = j['limit'] as num? ?? 0,
        requiresNotes = j['requires_notes'] as bool? ?? false;

  final RuleType type;
  final String name;
  final String catalog;

  /// Solo cuenta esta clave del catálogo; vacía, todas.
  final String key;

  /// Al pasar el límite no deja guardar.
  final bool blocks;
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

  /// Varios renglones con las mismas columnas, que son los campos.
  table('table'),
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
        rememberSpecification = j['remember_specification'] as bool? ?? false,
        rowName = (j['row_name'] ?? (j['row'] as Json?)?['singular']) as String? ?? 'Renglón',
        asCards = j['row_display'] == 'cards' || j['rows_as_cards'] == true,
        canBeEmpty = j['can_be_empty'] as bool? ?? false,
        rowDisposition = j['row_disposition'] as bool? ?? false,
        keepsRows = j['keeps_rows'] as bool? ?? false;

  FormatSection._(FormatSection s, this.fields)
      : id = s.id,
        name = s.name,
        type = s.type,
        catalogs = s.catalogs,
        oncePer = s.oncePer,
        skipOnInitialReview = s.skipOnInitialReview,
        quickFill = s.quickFill,
        rememberSpecification = s.rememberSpecification,
        rowName = s.rowName,
        asCards = s.asCards,
        canBeEmpty = s.canBeEmpty,
        rowDisposition = s.rowDisposition,
        keepsRows = s.keepsRows;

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

  /// Tablas: cómo se llama cada renglón («Operador»), si va en fichas, si puede
  /// quedar sin renglones y si cada uno lleva su disposición.
  final String rowName;
  final bool asCards;
  final bool canBeEmpty;
  final bool rowDisposition;

  /// Los renglones pasan completos al registro siguiente.
  final bool keepsRows;
  static const maxRows = 100;

  /// La hora en que termina un evento: mientras esté vacía, sigue abierto.
  FormatField? get endField {
    final times = [for (final f in fields) if (f.type == FieldType.time) f];
    return asCards && times.length > 1 && !times.last.required ? times.last : null;
  }

  bool get hasFields => type != SectionType.catalogKeys && type != SectionType.closing;
}

enum FieldType {
  integer('Número entero'),
  decimal('Número decimal'),
  fraction('Medida con fracción'),
  time('Hora (24 h)'),
  date('Fecha (dd/mm/aaaa)'),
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
        carryOver = (j['carry_over'] ?? j['carried']) as bool? ?? false,
        showTotal = j['show_total'] as bool? ?? false,
        compareWith = j['compare_with'] as String? ?? '',
        allowsNotApplicable = j['allows_not_applicable'] as bool? ?? false,
        sequence = j['sequence'] as bool? ?? false,
        resetsBy = j['resets_by'] as String? ?? '',
        isLeader = j['leader'] as bool? ?? false,
        sameAs = j['same_as'] as String?,
        remembered = j['remembered'] as bool? ?? false,
        sapDescription = j['sap_description'] as bool? ?? false,
        labelData = j['label_data'] as String?,
        blocks = j['blocks'] as bool?,
        target = j['target'] as String? ?? '',
        fixedValue = j['fixed_value'] as String?,
        auto = j['auto'] == null ? null : HeaderSource.parse(j['auto'] as String),
        formula = j['formula'] == null ? null : Formula.fromJson(j['formula'] as Json),
        _conditionField = (j['condition'] as Json?)?['field'] as String?,
        _conditionValues = _strings((j['condition'] as Json?)?['values']),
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

  /// Columna que pasa llena al registro siguiente.
  final bool carryOver;

  /// Columna que muestra lo que lleva el turno.
  final bool showTotal;

  /// Campo contra el que se compara; quedar abajo alerta, sin bloquear.
  final String compareWith;

  /// Medida que se puede marcar «No aplica».
  final bool allowsNotApplicable;

  /// Se propone el número que sigue, con una cuenta por cada valor de
  /// [resetsBy] (con «header:» si está en el encabezado).
  final bool sequence;
  final String resetsBy;

  /// Sus opciones son los líderes de Costura.
  final bool isLeader;

  /// Se llena solo con el valor de este otro campo; no se teclea.
  final String? sameAs;

  /// Se recuerda por código SAP, como las medidas específicas.
  final bool remembered;

  /// Toma la descripción del código SAP elegido.
  final bool sapDescription;

  /// Dato de la etiqueta del rollo que lo llena al escanear.
  final String? labelData;

  /// Fuera de rango no deja guardar (true) o guarda con alerta (false). Sin
  /// decirlo, un campo bloquea y una medida alerta.
  final bool? blocks;

  /// Medida de la orden que ya viene en el formato: no se captura.
  final String target;

  /// Lo que se llena solo: un texto fijo, un dato del turno o un cálculo.
  final String? fixedValue;
  final HeaderSource? auto;
  final Formula? formula;
  final String? _conditionField;
  final List<String> _conditionValues;

  /// Quién lo hace y con qué, en las actividades de limpieza.
  final String detail;
  final List<String> _onlyUnits;
  final List<String> _exceptUnits;

  bool get automatic => sameAs != null || fixedValue != null || auto != null || formula != null;
  bool isShown(String Function(String id) value) =>
      _conditionField == null || _conditionValues.contains(value(_conditionField));
  bool appliesTo(String unit) =>
      (_onlyUnits.isEmpty || _onlyUnits.contains(unit)) && !_exceptUnits.contains(unit);

  /// Etiqueta sin el número de punto del formato («6. Copa Zahn»).
  String get plainLabel => label.replaceFirst(RegExp(r'^\d+\. '), '');
  String get unitSuffix => unit.isEmpty ? '' : ' $unit';
  String get rangeText => '${min ?? '—'} a ${max ?? '—'}';
}

/// Cálculo entre campos.
class Formula {
  Formula.fromJson(Json j)
      : operation = j['operation'] as String,
        fields = _strings(j['fields']);

  /// suma, resta, multiplicacion, division, porcentaje, minutos u horas.
  final String operation;
  final List<String> fields;
}
