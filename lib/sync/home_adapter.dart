import 'dart:convert';

import 'package:cryptography/dart.dart';

import 'package:production_capture/logic/numbers.dart';
import 'package:production_capture/models/configuration.dart';
import 'package:production_capture/models/shift_run.dart';
import 'package:production_capture/sync/production_api.dart';

/// Traduce `GET home/` a la configuración de la app. Los ids de campos,
/// secciones y centros son los de la plataforma; un formato lleva además su
/// centro («2-corte»), porque la plataforma manda uno por cada centro.
///
/// Un dato nuevo que la app no conozca no detiene la lectura: un tipo de campo
/// se toma como texto y un límite se ignora.
HomeData readHome(Json home) {
  final formats = _maps(home['formats']);
  final configuration = _configuration(home, formats);
  final users = home['users'] as Json;
  final prefix = '${users['algorithm']}\$${users['iterations']}\$${users['salt']}\$';
  return HomeData(
    configuration: configuration,
    users: [
      for (final u in _maps(users['entries']))
        AppUser(
          id: '${u['id']}',
          payrollHash: '$prefix${u['hash']}',
          name: u['full_name'] as String,
          role: u['role_display'] as String? ?? '',
          group: _text(u['group']),
        ),
    ],
    itemSpecs: _maps(home['item_specs']),
    weeklyCaptures: _maps(home['weekly_captures']),
    linkedCaptures: _maps(home['linked_captures']),
    interpretedDispositions: _maps(home['interpreted_dispositions']),
    runs: _maps(home['runs']),
  );
}

/// Id de un formato en la app.
String formatKey(Object? id, Object? center) => '$id-$center';

List<Json> _maps(dynamic v) => (v as List? ?? const []).cast<Json>();
String _text(dynamic v) => v == null ? '' : '$v'.trim();

/// Entero si lo es: así «3» no se lee «3.0» en los avisos.
num? _number(dynamic v) => switch (parseValue(_text(v))) {
      final n? when n == n.roundToDouble() => n.round(),
      final n => n,
    };

/// El orden del prototipo; la plataforma no manda uno. Lo que no está aquí va
/// al final, como llegó.
const _centerOrder = ['corte', 'violines', 'costura'];
const _codeOrder = [
  'FCD-00198', 'FCD-00377', 'FCD-00236', 'FCD-00214', 'FCD-00247', 'FCD-00329', 'FCD-00299', 'FCD-00297', //
  'FCD-00477', 'FCD-00220', 'FCD-00221', 'FCD-00213', 'FCD-00209',
];

List<Json> _inOrder(List<Json> list, String key, List<String> order) => [
      for (final k in order) ...list.where((x) => x[key] == k),
      ...list.where((x) => !order.contains(x[key])),
    ];

Json _configuration(Json home, List<Json> formats) {
  final catalogs = {for (final c in _maps(home['catalogs'])) c['key'] as String: c};
  final used = <String, Json>{};
  final rules = home['rules'] as Json;
  final json = <String, dynamic>{
    'plant': home['plant'],
    'work_centers': [
      for (final c in _inOrder(_maps(home['centers']), 'key', _centerOrder))
        {'id': c['key'], 'name': c['name'], 'equipment': _names(c['equipment'])},
    ],
    'shifts': [
      for (final s in _maps(home['shifts']))
        {'id': s['name'], 'name': s['name'], 'start': s['start_time'], 'end': s['end_time']},
    ],
    'groups': {
      for (final f in formats)
        for (final s in _maps(f['sections']))
          for (final x in _maps(s['fields']))
            if (x['auto_value'] == 'grupo') ...?(x['options'] as List?)?.cast<String>(),
    }.toList(),
    'settings': {
      'use_previous_values': rules['use_previous_values'] ?? true,
      'require_complete_record': rules['close_without_pending'] ?? true,
      'require_payroll_on_open': rules['payroll_on_open'] ?? true,
      'keyboard_side': rules['keyboard_side'] == 'derecha' ? 'right' : 'left',
    },
    'sap_codes': [
      for (final c in _maps(home['sap_codes']))
        {'code': c['code'], 'description': _text(c['description']), 'unit': _text(c['unit'])},
    ],
    'formats': [for (final f in _inOrder(formats, 'code', _codeOrder)) _Format(f, formats, catalogs, used).toJson()],
    'catalogs': {
      ...used,
      notesCatalogId: _catalog(catalogs['observaciones'] ?? const {'name': 'Observaciones', 'keys': <Json>[]}),
    },
  };
  // La plataforma versiona cada formato; aquí se guarda todo junto, así que la
  // versión sale del contenido. Se usa ya leída del texto, igual que después la
  // lee la base local.
  final text = jsonEncode(json);
  final hash = const DartSha256().hashSync(utf8.encode(text));
  return {
    ...jsonDecode(text) as Json,
    'version': [for (final b in hash.bytes.take(6)) b.toRadixString(16).padLeft(2, '0')].join(),
  };
}

/// Los módulos van antes que las líneas y las violineras antes que la Linner,
/// como en el prototipo.
List<Json> _equipment(dynamic list) {
  bool first(Json e) => RegExp('^(Módulo|Violinera)').hasMatch('${e['name']}');
  return [..._maps(list).where(first), ..._maps(list).where((e) => !first(e))];
}

List<String> _names(dynamic equipment) => [for (final e in _equipment(equipment)) e['name'] as String];

Json _catalog(Json c, {Json? field}) => {
      'name': field?['name'] ?? c['name'],
      'unit': [_text(field?['unit']), _text(c['unit'])].firstWhere((u) => u.isNotEmpty, orElse: () => ''),
      'required': field?['is_required'] ?? false,
      'keys': [
        for (final k in _maps(c['keys']))
          {
            'code': k['key'],
            'description': k['description'],
            'active': true,
            'requires_comment': k['requires_comment'] ?? false,
            'work_centers': k['centers'],
          },
      ],
    };

const _headerSources = {
  'equipo': 'equipment',
  'grupo': 'group',
  'turno': 'shift_name',
  'fecha': 'shift',
  'centro': 'work_center',
  'motivo': 'review_reason',
  'avance': 'progress',
  'cumple': 'compliance',
  'sap': 'sap_code',
};
const _types = {
  'texto': 'text',
  'entero': 'integer',
  'decimal': 'decimal',
  'fraccion': 'fraction',
  'hora': 'time',
  'fecha': 'date',
  'seleccion': 'select',
  'sino': 'select',
  'sap': 'sap',
  'calculado': 'decimal',
};
const _labelData = {
  'lote': 'lot',
  'codigo': 'code',
  'peso_neto': 'net_weight',
  'yardas': 'length_yards',
  'metros': 'length_meters',
  'orden': 'order',
  'peso_bruto': 'gross_weight',
  'tara': 'tare',
};
const _oncePer = {'turno': 'shift', 'orden': 'order', 'semana': 'week'};

/// Cada tipo de campo se dibuja en su propia clase de sección.
enum _Kind { fields, points, measures, keys }

class _Format {
  _Format(this.f, this.all, this.catalogs, this.used)
      : key = formatKey(f['id'], f['center']),
        captureUnit = f['capture_unit'] as String,
        sections = _maps(f['sections']);

  final Json f;
  final List<Json> all;
  final Map<String, Json> catalogs;

  /// Catálogos por campo que se van usando, para toda la configuración.
  final Map<String, Json> used;
  final String key;
  final String captureUnit;
  final List<Json> sections;

  /// Los campos que se capturan, sin el encabezado ni las columnas de tablas.
  late final List<Json> body = [
    for (final s in sections)
      if (s['type'] != 'encabezado' && s['type'] != 'tabla') ..._maps(s['fields']),
  ];
  late final bool _hasTable = sections.any((s) => s['type'] == 'tabla');

  /// La orden: mientras no cambie, sus datos se heredan. La plataforma no la
  /// marca; se reconoce por el nombre del campo.
  late final Json? order = body
      .where((x) => x['type'] == 'texto' && RegExp(r'\b(orden|pedido)\b', caseSensitive: false).hasMatch('${x['name']}'))
      .firstOrNull;
  bool get _isRequest => '${order?['name']}'.toLowerCase().contains('pedido');

  static bool _isFolio(Json x) => '${x['name']}'.toLowerCase().contains('folio');

  Json toJson() {
    final byEquipment = captureUnit == 'equipo';
    final equipment = _names(f['equipment']);
    final noun = f['record_name'] as String;
    return {
      'id': key,
      'remote_id': f['id'],
      'version': f['version'],
      'name': f['name'],
      'short_name': f['short_name'],
      'codes': {f['center']: f['code']},
      'active': true,
      'kind': captureUnit == 'libre' ? 'production' : 'inspection',
      'equipment': equipment,
      'record': {
        'singular': noun,
        'plural': pluralOf(noun),
        'feminine': isFeminine(noun),
        'name_field': body.where((x) => x['type'] == 'texto' && x['is_required'] == true && _isFolio(x)).firstOrNull?['id'],
        if (captureUnit == 'libre') 'number_field': _numberField(noun),
      },
      'frequency': switch (captureUnit) {
        'equipo' => 'por máquina y turno',
        'maquina' => 'por máquina del módulo',
        'hora' when _hasTable && f['check_minutes'] == 60 => 'cada hora',
        'carro' => 'antes de usarlo',
        'kit' => 'por kit',
        'inicio_final' => 'inicio y final',
        _ => null,
      },
      'order_field': order?['id'],
      'answers': f['answers'],
      'dispositions': [
        for (final d in _maps(f['dispositions']))
          {'id': d['id'], 'label': d['name'], 'captures': d['without_capture'] != true},
      ],
      'disposition_title':
          _text(f['disposition_title']).isEmpty && captureUnit == 'maquina' ? 'Disposición de la máquina' : _text(f['disposition_title']),
      'disposition_from': switch (f['disposition_from']) {
        final Json from => {'format': formatKey(from['format'], f['center']), 'column': from['column']},
        _ => null,
      },
      'run_per_equipment': f['run_per_equipment'] ?? false,
      'inspection': _inspection(byEquipment ? equipment : const []),
      'link': _link(),
      'header': [
        for (final s in sections)
          if (s['type'] == 'encabezado')
            for (final x in _maps(s['fields'])) _headerItem(s, x, byEquipment),
      ],
      'rules': [
        for (final l in _maps(f['limits']))
          if (l['is_active'] == true) ?_rule(l),
        {'type': 'inspection'},
      ],
      'sections': [
        for (final s in sections)
          if (s['type'] != 'encabezado') ..._section(s, byEquipment),
      ],
    };
  }

  Json? _inspection(List<String> equipment) {
    final order = {
      'order_noun': _isRequest ? 'pedido' : 'orden',
      'order_noun_feminine': !_isRequest,
      'units_required': f['require_all_units'] ?? false,
    };
    return switch (captureUnit) {
      'hora' => {
          ...order,
          'interval_minutes': f['check_minutes'] ?? 60,
          'initial_review': f['start_check'] ?? false,
          // Una hora con tabla se nombra por cuando se cumple: «Hora 07:00».
          'slot_label': f['start_check'] == true || _hasTable ? 'time' : 'range',
        },
      'equipo' => {...order, 'units': equipment, 'units_are_equipment': true},
      'maquina' => {
          ...order,
          // Una línea sin máquinas registradas se captura completa.
          'machines': {
            for (final e in _equipment(f['equipment']))
              e['name']: (e['machines'] as List? ?? const []).isEmpty ? [e['name']] : e['machines'],
          },
          'compact_slots': _maps(f['equipment']).any((e) => (e['machines'] as List? ?? const []).length > 8),
        },
      'carro' => {
          ...order,
          'unit_count': f['unit_count'] ?? 1,
          'unit_prefix': 'Carro ',
          'compact_slots': (f['unit_count'] as int? ?? 1) > 8,
          'units_optional': true,
        },
      'kit' => {...order, 'unit_field': _kitField()},
      'inicio_final' => {
          ...order,
          'units': ['Inicio', 'Final'],
          'units_in_order': true,
          'unit_prefix': '${f['record_name']} · ',
        },
      _ => null,
    };
  }

  /// El consecutivo del registro. La plataforma no lo marca: se reconoce por
  /// el nombre, «Número de kit».
  String? _numberField(String noun) => body
      .where((x) => x['type'] == 'entero' && (x['name'] as String).toLowerCase() == 'número de ${noun.toLowerCase()}')
      .firstOrNull?['id'] as String?;

  /// El campo con el número de kit.
  String? _kitField() {
    bool named(Json x) => '${x['name']} ${x['id']}'.toLowerCase().contains('kit');
    return (body.where((x) => x['type'] == 'entero' && named(x)).firstOrNull ?? body.where(named).firstOrNull)?['id']
        as String?;
  }

  static bool _inHeader(Json format, String id) => _maps(format['sections'])
      .where((s) => s['type'] == 'encabezado')
      .any((s) => _maps(s['fields']).any((x) => x['id'] == id));

  Json? _link() {
    final link = f['linked_format'] as Json?;
    if (link == null) return null;
    final other = all.where((x) => x['id'] == link['format']).firstOrNull;
    if (other == null) return null;
    String ref(Json format, String id) => _inHeader(format, id) ? 'header:$id' : id;
    return {
      'format': formatKey(other['id'], other['center']),
      'pairs': [
        for (final p in _maps(link['fields']))
          {
            'value': ref(f, p['own_field'] as String),
            'other': ref(other, p['linked_field'] as String),
            'identifies': p['identifies'] ?? true,
          },
      ],
    };
  }

  Json _headerItem(Json s, Json x, bool byEquipment) {
    final auto = _text(x['auto_value']);
    return switch (x['source']) {
      'fijo' => {'id': x['id'], 'label': x['name'], 'source': 'fixed', 'value': _text(x['fixed_value'])},
      'dato' when _headerSources.containsKey(auto) => {
          'id': x['id'],
          'label': x['name'],
          'source': byEquipment && auto == 'equipo' ? 'unit' : _headerSources[auto],
        },
      _ => {
          'id': x['id'],
          'label': x['name'],
          'source': 'fixed',
          'editable': true,
          'type': switch (_types[x['type']]) { null || 'select' || 'sap' => 'text', final t => t },
          'required': x['is_required'] == true && x['condition'] == null,
          'inherited': s['filled'] != 'registro',
          'options': x['options'],
        },
    };
  }

  String _catalogId(String field) => '$key/$field';

  Json? _rule(Json l) {
    final field = _text(l['field']), against = _text(l['against']);
    final keys = body.where((x) => x['id'] == field && x['type'] == 'clave').firstOrNull;
    final hours = keys != null && _catalogOf(keys)['unit'] == 'h';
    final type = switch (l['type']) {
      'porcentaje' when keys != null => 'catalog_percent',
      'diferencia' => l['as_percentage'] == true ? 'percent_difference' : 'difference',
      'maximo' => hours ? 'catalog_minutes' : 'maximum',
      'minimo' => 'minimum',
      'horas' => 'time_order',
      _ => null,
    };
    if (type == null) return null;
    return {
      'type': type,
      'name': l['name'],
      if (keys != null) 'catalog': _catalogId(field),
      if (type == 'catalog_percent') 'base_field': against else if (keys == null) 'field': field,
      'key': _text(l['key']),
      'other_field': against,
      'limit': _number(l['value']) ?? 0,
      'requires_notes': l['action'] == 'observaciones',
      'blocks': l['action'] == 'bloquea',
    };
  }

  Json _catalogOf(Json x) =>
      used[_catalogId(x['id'] as String)] ??= _catalog(catalogs[x['catalog']] ?? const {'keys': <Json>[]}, field: x);

  static _Kind _kindOf(Json section, Json x) => switch (x['type']) {
        'conforme' => _Kind.points,
        'clave' => _Kind.keys,
        'entero' || 'decimal' || 'fraccion' when x['source'] == 'captura' =>
          x['criterion'] == 'tolerancia' || (section['type'] == 'medidas' && x['criterion'] == 'rango')
              ? _Kind.measures
              : _Kind.fields,
        _ => _Kind.fields,
      };

  /// Una sección con campos de varios tipos se parte en una por tipo.
  List<Json> _section(Json s, bool byEquipment) {
    final id = s['id'] as String, name = s['name'] as String;
    if (s['type'] == 'cierre') return [{'id': id, 'name': name, 'type': 'closing'}];
    if (s['type'] == 'tabla') {
      final row = _text(s['row_name']).isEmpty ? 'Renglón' : _text(s['row_name']);
      return [
        {
          'id': id,
          'name': name,
          'type': 'table',
          'row': {'singular': row, 'plural': pluralOf(row), 'feminine': isFeminine(row)},
          'row_disposition': s['row_disposition'] ?? false,
          'rows_as_cards': s['row_display'] == 'fichas',
          'can_be_empty': s['can_be_empty'] ?? false,
          'fields': [
            for (final x in _maps(s['fields']))
              {..._field(_Kind.fields, x, byEquipment, sap: false), 'carried': x['carry_over'] ?? false, 'compare_with': x['compare_with']},
          ],
        },
      ];
    }
    final groups = <_Kind, List<Json>>{};
    for (final x in _maps(s['fields'])) {
      (groups[_kindOf(s, x)] ??= []).add(x);
    }
    final sap = body.any((x) => x['type'] == 'sap');
    return [
      for (final (i, MapEntry(key: kind, value: fields)) in groups.entries.indexed)
        {
          'id': i == 0 ? id : '$id~${kind.name}',
          'name': i == 0
              ? name
              : '$name · ${switch (kind) {
                  _Kind.fields => 'datos',
                  _Kind.points => 'puntos',
                  _Kind.measures => 'medidas',
                  _Kind.keys => 'claves',
                }}',
          'type': switch (kind) {
            _Kind.fields => 'fields',
            _Kind.points => 'points',
            _Kind.measures => 'measures',
            _Kind.keys => 'catalog_keys',
          },
          'once_per': _oncePer[s['filled']],
          'skip_on_initial_review': s['skip_on_start'] ?? false,
          'quick_fill': s['mark_all'] ?? false,
          'remember_specification': s['remember'] ?? false,
          if (kind == _Kind.keys)
            'catalogs': [
              for (final x in fields)
                if (_catalogOf(x).isNotEmpty) _catalogId(x['id'] as String),
            ]
          else
            'fields': [for (final x in fields) _field(kind, x, byEquipment, sap: sap)],
        },
    ];
  }

  Json _field(_Kind kind, Json x, bool byEquipment, {required bool sap}) {
    final name = x['name'] as String, source = x['source'], auto = _text(x['auto_value']);
    final condition = x['condition'] as Json?, range = x['criterion'] == 'rango';
    final formula = x['formula'] as Json?;
    return {
      'id': x['id'],
      'label': name,
      'type': kind == _Kind.points ? 'point' : _types[x['type']] ?? 'text',
      'unit': _text(x['unit']),
      'required': x['is_required'] ?? false,
      'visible': true,
      'detail': _text(x['help']),
      'options': x['type'] == 'sino' ? const ['Sí', 'No'] : x['options'],
      if (range) ...{'min': _number(x['minimum']), 'max': _number(x['maximum'])},
      if (range) 'blocks': x['out_of_range'] == 'bloquea',
      if (kind == _Kind.measures) ...{
        'mode': range ? 'range' : 'tolerance',
        'tolerance': [_text(x['tolerance']), '0'].firstWhere((t) => t.isNotEmpty),
        'target': _text(x['target']),
      },
      'copyable': !_isFolio(x),
      'remembered': x['remember'] ?? false,
      // La plataforma tampoco marca este: se reconoce por el nombre.
      'sap_description': sap && x['type'] == 'texto' && name.toLowerCase().startsWith('descripción'),
      'label_data': _labelData[x['label_data']],
      'only_units': x['applies_to'],
      if (condition != null) 'condition': {'field': condition['field'], 'values': condition['values']},
      if (source == 'igual') 'same_as': x['same_as'],
      if (source == 'fijo') 'fixed_value': _text(x['fixed_value']),
      if (source == 'dato') 'auto': byEquipment && auto == 'equipo' ? 'unit' : _headerSources[auto],
      if ((source == 'calculado' || x['type'] == 'calculado') && _text(formula?['operation']).isNotEmpty)
        'formula': {'operation': formula!['operation'], 'fields': formula['fields']},
    };
  }
}

/// «Revisiones», «Actividades», «Kits». La plataforma solo manda el singular.
String pluralOf(String noun) {
  if (noun.isEmpty) return noun;
  if (noun.endsWith('ión')) return '${noun.substring(0, noun.length - 2)}ones';
  if (RegExp(r'[aeiouáé]$').hasMatch(noun)) return '${noun}s';
  if (noun.endsWith('z')) return '${noun.substring(0, noun.length - 1)}ces';
  return RegExp(r'[dlnr]$').hasMatch(noun) ? '${noun}es' : '${noun}s';
}

bool isFeminine(String noun) => RegExp(r'(a|ión|dad|tud)$').hasMatch(noun);
