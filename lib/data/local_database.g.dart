// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'local_database.dart';

// ignore_for_file: type=lint
class $ConfigurationsTable extends Configurations
    with TableInfo<$ConfigurationsTable, ConfigurationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConfigurationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<String> version = GeneratedColumn<String>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _downloadedAtMeta = const VerificationMeta(
    'downloadedAt',
  );
  @override
  late final GeneratedColumn<DateTime> downloadedAt = GeneratedColumn<DateTime>(
    'downloaded_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [version, payload, downloadedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'configurations';
  @override
  VerificationContext validateIntegrity(
    Insertable<ConfigurationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('downloaded_at')) {
      context.handle(
        _downloadedAtMeta,
        downloadedAt.isAcceptableOrUnknown(
          data['downloaded_at']!,
          _downloadedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_downloadedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {version};
  @override
  ConfigurationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ConfigurationRow(
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}version'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      downloadedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}downloaded_at'],
      )!,
    );
  }

  @override
  $ConfigurationsTable createAlias(String alias) {
    return $ConfigurationsTable(attachedDatabase, alias);
  }
}

class ConfigurationRow extends DataClass
    implements Insertable<ConfigurationRow> {
  final String version;
  final String payload;
  final DateTime downloadedAt;
  const ConfigurationRow({
    required this.version,
    required this.payload,
    required this.downloadedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['version'] = Variable<String>(version);
    map['payload'] = Variable<String>(payload);
    map['downloaded_at'] = Variable<DateTime>(downloadedAt);
    return map;
  }

  ConfigurationsCompanion toCompanion(bool nullToAbsent) {
    return ConfigurationsCompanion(
      version: Value(version),
      payload: Value(payload),
      downloadedAt: Value(downloadedAt),
    );
  }

  factory ConfigurationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ConfigurationRow(
      version: serializer.fromJson<String>(json['version']),
      payload: serializer.fromJson<String>(json['payload']),
      downloadedAt: serializer.fromJson<DateTime>(json['downloadedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'version': serializer.toJson<String>(version),
      'payload': serializer.toJson<String>(payload),
      'downloadedAt': serializer.toJson<DateTime>(downloadedAt),
    };
  }

  ConfigurationRow copyWith({
    String? version,
    String? payload,
    DateTime? downloadedAt,
  }) => ConfigurationRow(
    version: version ?? this.version,
    payload: payload ?? this.payload,
    downloadedAt: downloadedAt ?? this.downloadedAt,
  );
  ConfigurationRow copyWithCompanion(ConfigurationsCompanion data) {
    return ConfigurationRow(
      version: data.version.present ? data.version.value : this.version,
      payload: data.payload.present ? data.payload.value : this.payload,
      downloadedAt: data.downloadedAt.present
          ? data.downloadedAt.value
          : this.downloadedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ConfigurationRow(')
          ..write('version: $version, ')
          ..write('payload: $payload, ')
          ..write('downloadedAt: $downloadedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(version, payload, downloadedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ConfigurationRow &&
          other.version == this.version &&
          other.payload == this.payload &&
          other.downloadedAt == this.downloadedAt);
}

class ConfigurationsCompanion extends UpdateCompanion<ConfigurationRow> {
  final Value<String> version;
  final Value<String> payload;
  final Value<DateTime> downloadedAt;
  final Value<int> rowid;
  const ConfigurationsCompanion({
    this.version = const Value.absent(),
    this.payload = const Value.absent(),
    this.downloadedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ConfigurationsCompanion.insert({
    required String version,
    required String payload,
    required DateTime downloadedAt,
    this.rowid = const Value.absent(),
  }) : version = Value(version),
       payload = Value(payload),
       downloadedAt = Value(downloadedAt);
  static Insertable<ConfigurationRow> custom({
    Expression<String>? version,
    Expression<String>? payload,
    Expression<DateTime>? downloadedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (version != null) 'version': version,
      if (payload != null) 'payload': payload,
      if (downloadedAt != null) 'downloaded_at': downloadedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ConfigurationsCompanion copyWith({
    Value<String>? version,
    Value<String>? payload,
    Value<DateTime>? downloadedAt,
    Value<int>? rowid,
  }) {
    return ConfigurationsCompanion(
      version: version ?? this.version,
      payload: payload ?? this.payload,
      downloadedAt: downloadedAt ?? this.downloadedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (version.present) {
      map['version'] = Variable<String>(version.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (downloadedAt.present) {
      map['downloaded_at'] = Variable<DateTime>(downloadedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConfigurationsCompanion(')
          ..write('version: $version, ')
          ..write('payload: $payload, ')
          ..write('downloadedAt: $downloadedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AuthorizedUsersTable extends AuthorizedUsers
    with TableInfo<$AuthorizedUsersTable, AuthorizedUserRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AuthorizedUsersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payrollHashMeta = const VerificationMeta(
    'payrollHash',
  );
  @override
  late final GeneratedColumn<String> payrollHash = GeneratedColumn<String>(
    'payroll_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workGroupMeta = const VerificationMeta(
    'workGroup',
  );
  @override
  late final GeneratedColumn<String> workGroup = GeneratedColumn<String>(
    'work_group',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    payrollHash,
    name,
    role,
    workGroup,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'authorized_users';
  @override
  VerificationContext validateIntegrity(
    Insertable<AuthorizedUserRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('payroll_hash')) {
      context.handle(
        _payrollHashMeta,
        payrollHash.isAcceptableOrUnknown(
          data['payroll_hash']!,
          _payrollHashMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payrollHashMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('work_group')) {
      context.handle(
        _workGroupMeta,
        workGroup.isAcceptableOrUnknown(data['work_group']!, _workGroupMeta),
      );
    } else if (isInserting) {
      context.missing(_workGroupMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AuthorizedUserRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AuthorizedUserRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      payrollHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payroll_hash'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      workGroup: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}work_group'],
      )!,
    );
  }

  @override
  $AuthorizedUsersTable createAlias(String alias) {
    return $AuthorizedUsersTable(attachedDatabase, alias);
  }
}

class AuthorizedUserRow extends DataClass
    implements Insertable<AuthorizedUserRow> {
  final String id;
  final String payrollHash;
  final String name;
  final String role;
  final String workGroup;
  const AuthorizedUserRow({
    required this.id,
    required this.payrollHash,
    required this.name,
    required this.role,
    required this.workGroup,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['payroll_hash'] = Variable<String>(payrollHash);
    map['name'] = Variable<String>(name);
    map['role'] = Variable<String>(role);
    map['work_group'] = Variable<String>(workGroup);
    return map;
  }

  AuthorizedUsersCompanion toCompanion(bool nullToAbsent) {
    return AuthorizedUsersCompanion(
      id: Value(id),
      payrollHash: Value(payrollHash),
      name: Value(name),
      role: Value(role),
      workGroup: Value(workGroup),
    );
  }

  factory AuthorizedUserRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AuthorizedUserRow(
      id: serializer.fromJson<String>(json['id']),
      payrollHash: serializer.fromJson<String>(json['payrollHash']),
      name: serializer.fromJson<String>(json['name']),
      role: serializer.fromJson<String>(json['role']),
      workGroup: serializer.fromJson<String>(json['workGroup']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'payrollHash': serializer.toJson<String>(payrollHash),
      'name': serializer.toJson<String>(name),
      'role': serializer.toJson<String>(role),
      'workGroup': serializer.toJson<String>(workGroup),
    };
  }

  AuthorizedUserRow copyWith({
    String? id,
    String? payrollHash,
    String? name,
    String? role,
    String? workGroup,
  }) => AuthorizedUserRow(
    id: id ?? this.id,
    payrollHash: payrollHash ?? this.payrollHash,
    name: name ?? this.name,
    role: role ?? this.role,
    workGroup: workGroup ?? this.workGroup,
  );
  AuthorizedUserRow copyWithCompanion(AuthorizedUsersCompanion data) {
    return AuthorizedUserRow(
      id: data.id.present ? data.id.value : this.id,
      payrollHash: data.payrollHash.present
          ? data.payrollHash.value
          : this.payrollHash,
      name: data.name.present ? data.name.value : this.name,
      role: data.role.present ? data.role.value : this.role,
      workGroup: data.workGroup.present ? data.workGroup.value : this.workGroup,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AuthorizedUserRow(')
          ..write('id: $id, ')
          ..write('payrollHash: $payrollHash, ')
          ..write('name: $name, ')
          ..write('role: $role, ')
          ..write('workGroup: $workGroup')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, payrollHash, name, role, workGroup);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AuthorizedUserRow &&
          other.id == this.id &&
          other.payrollHash == this.payrollHash &&
          other.name == this.name &&
          other.role == this.role &&
          other.workGroup == this.workGroup);
}

class AuthorizedUsersCompanion extends UpdateCompanion<AuthorizedUserRow> {
  final Value<String> id;
  final Value<String> payrollHash;
  final Value<String> name;
  final Value<String> role;
  final Value<String> workGroup;
  final Value<int> rowid;
  const AuthorizedUsersCompanion({
    this.id = const Value.absent(),
    this.payrollHash = const Value.absent(),
    this.name = const Value.absent(),
    this.role = const Value.absent(),
    this.workGroup = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AuthorizedUsersCompanion.insert({
    required String id,
    required String payrollHash,
    required String name,
    required String role,
    required String workGroup,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       payrollHash = Value(payrollHash),
       name = Value(name),
       role = Value(role),
       workGroup = Value(workGroup);
  static Insertable<AuthorizedUserRow> custom({
    Expression<String>? id,
    Expression<String>? payrollHash,
    Expression<String>? name,
    Expression<String>? role,
    Expression<String>? workGroup,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (payrollHash != null) 'payroll_hash': payrollHash,
      if (name != null) 'name': name,
      if (role != null) 'role': role,
      if (workGroup != null) 'work_group': workGroup,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AuthorizedUsersCompanion copyWith({
    Value<String>? id,
    Value<String>? payrollHash,
    Value<String>? name,
    Value<String>? role,
    Value<String>? workGroup,
    Value<int>? rowid,
  }) {
    return AuthorizedUsersCompanion(
      id: id ?? this.id,
      payrollHash: payrollHash ?? this.payrollHash,
      name: name ?? this.name,
      role: role ?? this.role,
      workGroup: workGroup ?? this.workGroup,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (payrollHash.present) {
      map['payroll_hash'] = Variable<String>(payrollHash.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (workGroup.present) {
      map['work_group'] = Variable<String>(workGroup.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AuthorizedUsersCompanion(')
          ..write('id: $id, ')
          ..write('payrollHash: $payrollHash, ')
          ..write('name: $name, ')
          ..write('role: $role, ')
          ..write('workGroup: $workGroup, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ShiftRunsTable extends ShiftRuns
    with TableInfo<$ShiftRunsTable, ShiftRunRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ShiftRunsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workCenterIdMeta = const VerificationMeta(
    'workCenterId',
  );
  @override
  late final GeneratedColumn<String> workCenterId = GeneratedColumn<String>(
    'work_center_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _formatIdMeta = const VerificationMeta(
    'formatId',
  );
  @override
  late final GeneratedColumn<String> formatId = GeneratedColumn<String>(
    'format_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _shiftIdMeta = const VerificationMeta(
    'shiftId',
  );
  @override
  late final GeneratedColumn<String> shiftId = GeneratedColumn<String>(
    'shift_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _shiftDateMeta = const VerificationMeta(
    'shiftDate',
  );
  @override
  late final GeneratedColumn<String> shiftDate = GeneratedColumn<String>(
    'shift_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _configurationVersionMeta =
      const VerificationMeta('configurationVersion');
  @override
  late final GeneratedColumn<String> configurationVersion =
      GeneratedColumn<String>(
        'configuration_version',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES configurations (version)',
        ),
      );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _finishedAtMeta = const VerificationMeta(
    'finishedAt',
  );
  @override
  late final GeneratedColumn<DateTime> finishedAt = GeneratedColumn<DateTime>(
    'finished_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _finishedByMeta = const VerificationMeta(
    'finishedBy',
  );
  @override
  late final GeneratedColumn<String> finishedBy = GeneratedColumn<String>(
    'finished_by',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _folioMeta = const VerificationMeta('folio');
  @override
  late final GeneratedColumn<String> folio = GeneratedColumn<String>(
    'folio',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _closedAtMeta = const VerificationMeta(
    'closedAt',
  );
  @override
  late final GeneratedColumn<DateTime> closedAt = GeneratedColumn<DateTime>(
    'closed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _adoptedMeta = const VerificationMeta(
    'adopted',
  );
  @override
  late final GeneratedColumn<bool> adopted = GeneratedColumn<bool>(
    'adopted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("adopted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _equipmentMeta = const VerificationMeta(
    'equipment',
  );
  @override
  late final GeneratedColumn<String> equipment = GeneratedColumn<String>(
    'equipment',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workCenterId,
    formatId,
    shiftId,
    shiftDate,
    configurationVersion,
    startedAt,
    finishedAt,
    finishedBy,
    folio,
    closedAt,
    adopted,
    equipment,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'shift_runs';
  @override
  VerificationContext validateIntegrity(
    Insertable<ShiftRunRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('work_center_id')) {
      context.handle(
        _workCenterIdMeta,
        workCenterId.isAcceptableOrUnknown(
          data['work_center_id']!,
          _workCenterIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workCenterIdMeta);
    }
    if (data.containsKey('format_id')) {
      context.handle(
        _formatIdMeta,
        formatId.isAcceptableOrUnknown(data['format_id']!, _formatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_formatIdMeta);
    }
    if (data.containsKey('shift_id')) {
      context.handle(
        _shiftIdMeta,
        shiftId.isAcceptableOrUnknown(data['shift_id']!, _shiftIdMeta),
      );
    } else if (isInserting) {
      context.missing(_shiftIdMeta);
    }
    if (data.containsKey('shift_date')) {
      context.handle(
        _shiftDateMeta,
        shiftDate.isAcceptableOrUnknown(data['shift_date']!, _shiftDateMeta),
      );
    } else if (isInserting) {
      context.missing(_shiftDateMeta);
    }
    if (data.containsKey('configuration_version')) {
      context.handle(
        _configurationVersionMeta,
        configurationVersion.isAcceptableOrUnknown(
          data['configuration_version']!,
          _configurationVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_configurationVersionMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('finished_at')) {
      context.handle(
        _finishedAtMeta,
        finishedAt.isAcceptableOrUnknown(data['finished_at']!, _finishedAtMeta),
      );
    }
    if (data.containsKey('finished_by')) {
      context.handle(
        _finishedByMeta,
        finishedBy.isAcceptableOrUnknown(data['finished_by']!, _finishedByMeta),
      );
    }
    if (data.containsKey('folio')) {
      context.handle(
        _folioMeta,
        folio.isAcceptableOrUnknown(data['folio']!, _folioMeta),
      );
    }
    if (data.containsKey('closed_at')) {
      context.handle(
        _closedAtMeta,
        closedAt.isAcceptableOrUnknown(data['closed_at']!, _closedAtMeta),
      );
    }
    if (data.containsKey('adopted')) {
      context.handle(
        _adoptedMeta,
        adopted.isAcceptableOrUnknown(data['adopted']!, _adoptedMeta),
      );
    }
    if (data.containsKey('equipment')) {
      context.handle(
        _equipmentMeta,
        equipment.isAcceptableOrUnknown(data['equipment']!, _equipmentMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {workCenterId, formatId, shiftDate, shiftId, equipment},
  ];
  @override
  ShiftRunRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ShiftRunRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workCenterId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}work_center_id'],
      )!,
      formatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}format_id'],
      )!,
      shiftId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shift_id'],
      )!,
      shiftDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shift_date'],
      )!,
      configurationVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}configuration_version'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      finishedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}finished_at'],
      ),
      finishedBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}finished_by'],
      ),
      folio: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}folio'],
      ),
      closedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}closed_at'],
      ),
      adopted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}adopted'],
      )!,
      equipment: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}equipment'],
      )!,
    );
  }

  @override
  $ShiftRunsTable createAlias(String alias) {
    return $ShiftRunsTable(attachedDatabase, alias);
  }
}

class ShiftRunRow extends DataClass implements Insertable<ShiftRunRow> {
  final String id;
  final String workCenterId;
  final String formatId;
  final String shiftId;

  /// Día en que empezó el turno, «AAAA-MM-DD».
  final String shiftDate;

  /// Versión con la que empezó y con la que termina.
  final String configurationVersion;
  final DateTime startedAt;
  final DateTime? finishedAt;
  final String? finishedBy;

  /// Folio en la plataforma.
  final String? folio;

  /// Cuándo confirmó la plataforma que está cerrado.
  final DateTime? closedAt;

  /// Lo abrió otra tableta y en esta no se ha capturado nada.
  final bool adopted;

  /// De qué equipo es, en los formatos con un turno por equipo; vacío en los
  /// demás.
  final String equipment;
  const ShiftRunRow({
    required this.id,
    required this.workCenterId,
    required this.formatId,
    required this.shiftId,
    required this.shiftDate,
    required this.configurationVersion,
    required this.startedAt,
    this.finishedAt,
    this.finishedBy,
    this.folio,
    this.closedAt,
    required this.adopted,
    required this.equipment,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['work_center_id'] = Variable<String>(workCenterId);
    map['format_id'] = Variable<String>(formatId);
    map['shift_id'] = Variable<String>(shiftId);
    map['shift_date'] = Variable<String>(shiftDate);
    map['configuration_version'] = Variable<String>(configurationVersion);
    map['started_at'] = Variable<DateTime>(startedAt);
    if (!nullToAbsent || finishedAt != null) {
      map['finished_at'] = Variable<DateTime>(finishedAt);
    }
    if (!nullToAbsent || finishedBy != null) {
      map['finished_by'] = Variable<String>(finishedBy);
    }
    if (!nullToAbsent || folio != null) {
      map['folio'] = Variable<String>(folio);
    }
    if (!nullToAbsent || closedAt != null) {
      map['closed_at'] = Variable<DateTime>(closedAt);
    }
    map['adopted'] = Variable<bool>(adopted);
    map['equipment'] = Variable<String>(equipment);
    return map;
  }

  ShiftRunsCompanion toCompanion(bool nullToAbsent) {
    return ShiftRunsCompanion(
      id: Value(id),
      workCenterId: Value(workCenterId),
      formatId: Value(formatId),
      shiftId: Value(shiftId),
      shiftDate: Value(shiftDate),
      configurationVersion: Value(configurationVersion),
      startedAt: Value(startedAt),
      finishedAt: finishedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(finishedAt),
      finishedBy: finishedBy == null && nullToAbsent
          ? const Value.absent()
          : Value(finishedBy),
      folio: folio == null && nullToAbsent
          ? const Value.absent()
          : Value(folio),
      closedAt: closedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(closedAt),
      adopted: Value(adopted),
      equipment: Value(equipment),
    );
  }

  factory ShiftRunRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ShiftRunRow(
      id: serializer.fromJson<String>(json['id']),
      workCenterId: serializer.fromJson<String>(json['workCenterId']),
      formatId: serializer.fromJson<String>(json['formatId']),
      shiftId: serializer.fromJson<String>(json['shiftId']),
      shiftDate: serializer.fromJson<String>(json['shiftDate']),
      configurationVersion: serializer.fromJson<String>(
        json['configurationVersion'],
      ),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      finishedAt: serializer.fromJson<DateTime?>(json['finishedAt']),
      finishedBy: serializer.fromJson<String?>(json['finishedBy']),
      folio: serializer.fromJson<String?>(json['folio']),
      closedAt: serializer.fromJson<DateTime?>(json['closedAt']),
      adopted: serializer.fromJson<bool>(json['adopted']),
      equipment: serializer.fromJson<String>(json['equipment']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workCenterId': serializer.toJson<String>(workCenterId),
      'formatId': serializer.toJson<String>(formatId),
      'shiftId': serializer.toJson<String>(shiftId),
      'shiftDate': serializer.toJson<String>(shiftDate),
      'configurationVersion': serializer.toJson<String>(configurationVersion),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'finishedAt': serializer.toJson<DateTime?>(finishedAt),
      'finishedBy': serializer.toJson<String?>(finishedBy),
      'folio': serializer.toJson<String?>(folio),
      'closedAt': serializer.toJson<DateTime?>(closedAt),
      'adopted': serializer.toJson<bool>(adopted),
      'equipment': serializer.toJson<String>(equipment),
    };
  }

  ShiftRunRow copyWith({
    String? id,
    String? workCenterId,
    String? formatId,
    String? shiftId,
    String? shiftDate,
    String? configurationVersion,
    DateTime? startedAt,
    Value<DateTime?> finishedAt = const Value.absent(),
    Value<String?> finishedBy = const Value.absent(),
    Value<String?> folio = const Value.absent(),
    Value<DateTime?> closedAt = const Value.absent(),
    bool? adopted,
    String? equipment,
  }) => ShiftRunRow(
    id: id ?? this.id,
    workCenterId: workCenterId ?? this.workCenterId,
    formatId: formatId ?? this.formatId,
    shiftId: shiftId ?? this.shiftId,
    shiftDate: shiftDate ?? this.shiftDate,
    configurationVersion: configurationVersion ?? this.configurationVersion,
    startedAt: startedAt ?? this.startedAt,
    finishedAt: finishedAt.present ? finishedAt.value : this.finishedAt,
    finishedBy: finishedBy.present ? finishedBy.value : this.finishedBy,
    folio: folio.present ? folio.value : this.folio,
    closedAt: closedAt.present ? closedAt.value : this.closedAt,
    adopted: adopted ?? this.adopted,
    equipment: equipment ?? this.equipment,
  );
  ShiftRunRow copyWithCompanion(ShiftRunsCompanion data) {
    return ShiftRunRow(
      id: data.id.present ? data.id.value : this.id,
      workCenterId: data.workCenterId.present
          ? data.workCenterId.value
          : this.workCenterId,
      formatId: data.formatId.present ? data.formatId.value : this.formatId,
      shiftId: data.shiftId.present ? data.shiftId.value : this.shiftId,
      shiftDate: data.shiftDate.present ? data.shiftDate.value : this.shiftDate,
      configurationVersion: data.configurationVersion.present
          ? data.configurationVersion.value
          : this.configurationVersion,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      finishedAt: data.finishedAt.present
          ? data.finishedAt.value
          : this.finishedAt,
      finishedBy: data.finishedBy.present
          ? data.finishedBy.value
          : this.finishedBy,
      folio: data.folio.present ? data.folio.value : this.folio,
      closedAt: data.closedAt.present ? data.closedAt.value : this.closedAt,
      adopted: data.adopted.present ? data.adopted.value : this.adopted,
      equipment: data.equipment.present ? data.equipment.value : this.equipment,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ShiftRunRow(')
          ..write('id: $id, ')
          ..write('workCenterId: $workCenterId, ')
          ..write('formatId: $formatId, ')
          ..write('shiftId: $shiftId, ')
          ..write('shiftDate: $shiftDate, ')
          ..write('configurationVersion: $configurationVersion, ')
          ..write('startedAt: $startedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('finishedBy: $finishedBy, ')
          ..write('folio: $folio, ')
          ..write('closedAt: $closedAt, ')
          ..write('adopted: $adopted, ')
          ..write('equipment: $equipment')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workCenterId,
    formatId,
    shiftId,
    shiftDate,
    configurationVersion,
    startedAt,
    finishedAt,
    finishedBy,
    folio,
    closedAt,
    adopted,
    equipment,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ShiftRunRow &&
          other.id == this.id &&
          other.workCenterId == this.workCenterId &&
          other.formatId == this.formatId &&
          other.shiftId == this.shiftId &&
          other.shiftDate == this.shiftDate &&
          other.configurationVersion == this.configurationVersion &&
          other.startedAt == this.startedAt &&
          other.finishedAt == this.finishedAt &&
          other.finishedBy == this.finishedBy &&
          other.folio == this.folio &&
          other.closedAt == this.closedAt &&
          other.adopted == this.adopted &&
          other.equipment == this.equipment);
}

class ShiftRunsCompanion extends UpdateCompanion<ShiftRunRow> {
  final Value<String> id;
  final Value<String> workCenterId;
  final Value<String> formatId;
  final Value<String> shiftId;
  final Value<String> shiftDate;
  final Value<String> configurationVersion;
  final Value<DateTime> startedAt;
  final Value<DateTime?> finishedAt;
  final Value<String?> finishedBy;
  final Value<String?> folio;
  final Value<DateTime?> closedAt;
  final Value<bool> adopted;
  final Value<String> equipment;
  final Value<int> rowid;
  const ShiftRunsCompanion({
    this.id = const Value.absent(),
    this.workCenterId = const Value.absent(),
    this.formatId = const Value.absent(),
    this.shiftId = const Value.absent(),
    this.shiftDate = const Value.absent(),
    this.configurationVersion = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.finishedBy = const Value.absent(),
    this.folio = const Value.absent(),
    this.closedAt = const Value.absent(),
    this.adopted = const Value.absent(),
    this.equipment = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ShiftRunsCompanion.insert({
    required String id,
    required String workCenterId,
    required String formatId,
    required String shiftId,
    required String shiftDate,
    required String configurationVersion,
    required DateTime startedAt,
    this.finishedAt = const Value.absent(),
    this.finishedBy = const Value.absent(),
    this.folio = const Value.absent(),
    this.closedAt = const Value.absent(),
    this.adopted = const Value.absent(),
    this.equipment = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workCenterId = Value(workCenterId),
       formatId = Value(formatId),
       shiftId = Value(shiftId),
       shiftDate = Value(shiftDate),
       configurationVersion = Value(configurationVersion),
       startedAt = Value(startedAt);
  static Insertable<ShiftRunRow> custom({
    Expression<String>? id,
    Expression<String>? workCenterId,
    Expression<String>? formatId,
    Expression<String>? shiftId,
    Expression<String>? shiftDate,
    Expression<String>? configurationVersion,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? finishedAt,
    Expression<String>? finishedBy,
    Expression<String>? folio,
    Expression<DateTime>? closedAt,
    Expression<bool>? adopted,
    Expression<String>? equipment,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workCenterId != null) 'work_center_id': workCenterId,
      if (formatId != null) 'format_id': formatId,
      if (shiftId != null) 'shift_id': shiftId,
      if (shiftDate != null) 'shift_date': shiftDate,
      if (configurationVersion != null)
        'configuration_version': configurationVersion,
      if (startedAt != null) 'started_at': startedAt,
      if (finishedAt != null) 'finished_at': finishedAt,
      if (finishedBy != null) 'finished_by': finishedBy,
      if (folio != null) 'folio': folio,
      if (closedAt != null) 'closed_at': closedAt,
      if (adopted != null) 'adopted': adopted,
      if (equipment != null) 'equipment': equipment,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ShiftRunsCompanion copyWith({
    Value<String>? id,
    Value<String>? workCenterId,
    Value<String>? formatId,
    Value<String>? shiftId,
    Value<String>? shiftDate,
    Value<String>? configurationVersion,
    Value<DateTime>? startedAt,
    Value<DateTime?>? finishedAt,
    Value<String?>? finishedBy,
    Value<String?>? folio,
    Value<DateTime?>? closedAt,
    Value<bool>? adopted,
    Value<String>? equipment,
    Value<int>? rowid,
  }) {
    return ShiftRunsCompanion(
      id: id ?? this.id,
      workCenterId: workCenterId ?? this.workCenterId,
      formatId: formatId ?? this.formatId,
      shiftId: shiftId ?? this.shiftId,
      shiftDate: shiftDate ?? this.shiftDate,
      configurationVersion: configurationVersion ?? this.configurationVersion,
      startedAt: startedAt ?? this.startedAt,
      finishedAt: finishedAt ?? this.finishedAt,
      finishedBy: finishedBy ?? this.finishedBy,
      folio: folio ?? this.folio,
      closedAt: closedAt ?? this.closedAt,
      adopted: adopted ?? this.adopted,
      equipment: equipment ?? this.equipment,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (workCenterId.present) {
      map['work_center_id'] = Variable<String>(workCenterId.value);
    }
    if (formatId.present) {
      map['format_id'] = Variable<String>(formatId.value);
    }
    if (shiftId.present) {
      map['shift_id'] = Variable<String>(shiftId.value);
    }
    if (shiftDate.present) {
      map['shift_date'] = Variable<String>(shiftDate.value);
    }
    if (configurationVersion.present) {
      map['configuration_version'] = Variable<String>(
        configurationVersion.value,
      );
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (finishedAt.present) {
      map['finished_at'] = Variable<DateTime>(finishedAt.value);
    }
    if (finishedBy.present) {
      map['finished_by'] = Variable<String>(finishedBy.value);
    }
    if (folio.present) {
      map['folio'] = Variable<String>(folio.value);
    }
    if (closedAt.present) {
      map['closed_at'] = Variable<DateTime>(closedAt.value);
    }
    if (adopted.present) {
      map['adopted'] = Variable<bool>(adopted.value);
    }
    if (equipment.present) {
      map['equipment'] = Variable<String>(equipment.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ShiftRunsCompanion(')
          ..write('id: $id, ')
          ..write('workCenterId: $workCenterId, ')
          ..write('formatId: $formatId, ')
          ..write('shiftId: $shiftId, ')
          ..write('shiftDate: $shiftDate, ')
          ..write('configurationVersion: $configurationVersion, ')
          ..write('startedAt: $startedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('finishedBy: $finishedBy, ')
          ..write('folio: $folio, ')
          ..write('closedAt: $closedAt, ')
          ..write('adopted: $adopted, ')
          ..write('equipment: $equipment, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SavedRecordsTable extends SavedRecords
    with TableInfo<$SavedRecordsTable, SavedRecordRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SavedRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _runIdMeta = const VerificationMeta('runId');
  @override
  late final GeneratedColumn<String> runId = GeneratedColumn<String>(
    'run_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES shift_runs (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sentBodyMeta = const VerificationMeta(
    'sentBody',
  );
  @override
  late final GeneratedColumn<String> sentBody = GeneratedColumn<String>(
    'sent_body',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    runId,
    payload,
    sentBody,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'saved_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<SavedRecordRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('run_id')) {
      context.handle(
        _runIdMeta,
        runId.isAcceptableOrUnknown(data['run_id']!, _runIdMeta),
      );
    } else if (isInserting) {
      context.missing(_runIdMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('sent_body')) {
      context.handle(
        _sentBodyMeta,
        sentBody.isAcceptableOrUnknown(data['sent_body']!, _sentBodyMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SavedRecordRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavedRecordRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      runId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}run_id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      sentBody: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sent_body'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SavedRecordsTable createAlias(String alias) {
    return $SavedRecordsTable(attachedDatabase, alias);
  }
}

class SavedRecordRow extends DataClass implements Insertable<SavedRecordRow> {
  final String id;
  final String runId;
  final String payload;

  /// Lo último que se puso en la cola de envío; null si lo capturó otra tableta.
  final String? sentBody;
  final DateTime createdAt;
  final DateTime updatedAt;
  const SavedRecordRow({
    required this.id,
    required this.runId,
    required this.payload,
    this.sentBody,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['run_id'] = Variable<String>(runId);
    map['payload'] = Variable<String>(payload);
    if (!nullToAbsent || sentBody != null) {
      map['sent_body'] = Variable<String>(sentBody);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  SavedRecordsCompanion toCompanion(bool nullToAbsent) {
    return SavedRecordsCompanion(
      id: Value(id),
      runId: Value(runId),
      payload: Value(payload),
      sentBody: sentBody == null && nullToAbsent
          ? const Value.absent()
          : Value(sentBody),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory SavedRecordRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavedRecordRow(
      id: serializer.fromJson<String>(json['id']),
      runId: serializer.fromJson<String>(json['runId']),
      payload: serializer.fromJson<String>(json['payload']),
      sentBody: serializer.fromJson<String?>(json['sentBody']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'runId': serializer.toJson<String>(runId),
      'payload': serializer.toJson<String>(payload),
      'sentBody': serializer.toJson<String?>(sentBody),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  SavedRecordRow copyWith({
    String? id,
    String? runId,
    String? payload,
    Value<String?> sentBody = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => SavedRecordRow(
    id: id ?? this.id,
    runId: runId ?? this.runId,
    payload: payload ?? this.payload,
    sentBody: sentBody.present ? sentBody.value : this.sentBody,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  SavedRecordRow copyWithCompanion(SavedRecordsCompanion data) {
    return SavedRecordRow(
      id: data.id.present ? data.id.value : this.id,
      runId: data.runId.present ? data.runId.value : this.runId,
      payload: data.payload.present ? data.payload.value : this.payload,
      sentBody: data.sentBody.present ? data.sentBody.value : this.sentBody,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavedRecordRow(')
          ..write('id: $id, ')
          ..write('runId: $runId, ')
          ..write('payload: $payload, ')
          ..write('sentBody: $sentBody, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, runId, payload, sentBody, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavedRecordRow &&
          other.id == this.id &&
          other.runId == this.runId &&
          other.payload == this.payload &&
          other.sentBody == this.sentBody &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class SavedRecordsCompanion extends UpdateCompanion<SavedRecordRow> {
  final Value<String> id;
  final Value<String> runId;
  final Value<String> payload;
  final Value<String?> sentBody;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const SavedRecordsCompanion({
    this.id = const Value.absent(),
    this.runId = const Value.absent(),
    this.payload = const Value.absent(),
    this.sentBody = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SavedRecordsCompanion.insert({
    required String id,
    required String runId,
    required String payload,
    this.sentBody = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       runId = Value(runId),
       payload = Value(payload),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<SavedRecordRow> custom({
    Expression<String>? id,
    Expression<String>? runId,
    Expression<String>? payload,
    Expression<String>? sentBody,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (runId != null) 'run_id': runId,
      if (payload != null) 'payload': payload,
      if (sentBody != null) 'sent_body': sentBody,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SavedRecordsCompanion copyWith({
    Value<String>? id,
    Value<String>? runId,
    Value<String>? payload,
    Value<String?>? sentBody,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return SavedRecordsCompanion(
      id: id ?? this.id,
      runId: runId ?? this.runId,
      payload: payload ?? this.payload,
      sentBody: sentBody ?? this.sentBody,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (runId.present) {
      map['run_id'] = Variable<String>(runId.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (sentBody.present) {
      map['sent_body'] = Variable<String>(sentBody.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SavedRecordsCompanion(')
          ..write('id: $id, ')
          ..write('runId: $runId, ')
          ..write('payload: $payload, ')
          ..write('sentBody: $sentBody, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DraftsTable extends Drafts with TableInfo<$DraftsTable, DraftRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DraftsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _runIdMeta = const VerificationMeta('runId');
  @override
  late final GeneratedColumn<String> runId = GeneratedColumn<String>(
    'run_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES shift_runs (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _correctionMeta = const VerificationMeta(
    'correction',
  );
  @override
  late final GeneratedColumn<bool> correction = GeneratedColumn<bool>(
    'correction',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("correction" IN (0, 1))',
    ),
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sectionIdMeta = const VerificationMeta(
    'sectionId',
  );
  @override
  late final GeneratedColumn<String> sectionId = GeneratedColumn<String>(
    'section_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    runId,
    correction,
    payload,
    sectionId,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'drafts';
  @override
  VerificationContext validateIntegrity(
    Insertable<DraftRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('run_id')) {
      context.handle(
        _runIdMeta,
        runId.isAcceptableOrUnknown(data['run_id']!, _runIdMeta),
      );
    } else if (isInserting) {
      context.missing(_runIdMeta);
    }
    if (data.containsKey('correction')) {
      context.handle(
        _correctionMeta,
        correction.isAcceptableOrUnknown(data['correction']!, _correctionMeta),
      );
    } else if (isInserting) {
      context.missing(_correctionMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('section_id')) {
      context.handle(
        _sectionIdMeta,
        sectionId.isAcceptableOrUnknown(data['section_id']!, _sectionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sectionIdMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {runId, correction};
  @override
  DraftRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DraftRow(
      runId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}run_id'],
      )!,
      correction: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}correction'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      sectionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}section_id'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $DraftsTable createAlias(String alias) {
    return $DraftsTable(attachedDatabase, alias);
  }
}

class DraftRow extends DataClass implements Insertable<DraftRow> {
  final String runId;
  final bool correction;
  final String payload;

  /// Sección que estaba abierta.
  final String sectionId;
  final DateTime updatedAt;
  const DraftRow({
    required this.runId,
    required this.correction,
    required this.payload,
    required this.sectionId,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['run_id'] = Variable<String>(runId);
    map['correction'] = Variable<bool>(correction);
    map['payload'] = Variable<String>(payload);
    map['section_id'] = Variable<String>(sectionId);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  DraftsCompanion toCompanion(bool nullToAbsent) {
    return DraftsCompanion(
      runId: Value(runId),
      correction: Value(correction),
      payload: Value(payload),
      sectionId: Value(sectionId),
      updatedAt: Value(updatedAt),
    );
  }

  factory DraftRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DraftRow(
      runId: serializer.fromJson<String>(json['runId']),
      correction: serializer.fromJson<bool>(json['correction']),
      payload: serializer.fromJson<String>(json['payload']),
      sectionId: serializer.fromJson<String>(json['sectionId']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'runId': serializer.toJson<String>(runId),
      'correction': serializer.toJson<bool>(correction),
      'payload': serializer.toJson<String>(payload),
      'sectionId': serializer.toJson<String>(sectionId),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  DraftRow copyWith({
    String? runId,
    bool? correction,
    String? payload,
    String? sectionId,
    DateTime? updatedAt,
  }) => DraftRow(
    runId: runId ?? this.runId,
    correction: correction ?? this.correction,
    payload: payload ?? this.payload,
    sectionId: sectionId ?? this.sectionId,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  DraftRow copyWithCompanion(DraftsCompanion data) {
    return DraftRow(
      runId: data.runId.present ? data.runId.value : this.runId,
      correction: data.correction.present
          ? data.correction.value
          : this.correction,
      payload: data.payload.present ? data.payload.value : this.payload,
      sectionId: data.sectionId.present ? data.sectionId.value : this.sectionId,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DraftRow(')
          ..write('runId: $runId, ')
          ..write('correction: $correction, ')
          ..write('payload: $payload, ')
          ..write('sectionId: $sectionId, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(runId, correction, payload, sectionId, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DraftRow &&
          other.runId == this.runId &&
          other.correction == this.correction &&
          other.payload == this.payload &&
          other.sectionId == this.sectionId &&
          other.updatedAt == this.updatedAt);
}

class DraftsCompanion extends UpdateCompanion<DraftRow> {
  final Value<String> runId;
  final Value<bool> correction;
  final Value<String> payload;
  final Value<String> sectionId;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const DraftsCompanion({
    this.runId = const Value.absent(),
    this.correction = const Value.absent(),
    this.payload = const Value.absent(),
    this.sectionId = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DraftsCompanion.insert({
    required String runId,
    required bool correction,
    required String payload,
    required String sectionId,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : runId = Value(runId),
       correction = Value(correction),
       payload = Value(payload),
       sectionId = Value(sectionId),
       updatedAt = Value(updatedAt);
  static Insertable<DraftRow> custom({
    Expression<String>? runId,
    Expression<bool>? correction,
    Expression<String>? payload,
    Expression<String>? sectionId,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (runId != null) 'run_id': runId,
      if (correction != null) 'correction': correction,
      if (payload != null) 'payload': payload,
      if (sectionId != null) 'section_id': sectionId,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DraftsCompanion copyWith({
    Value<String>? runId,
    Value<bool>? correction,
    Value<String>? payload,
    Value<String>? sectionId,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return DraftsCompanion(
      runId: runId ?? this.runId,
      correction: correction ?? this.correction,
      payload: payload ?? this.payload,
      sectionId: sectionId ?? this.sectionId,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (runId.present) {
      map['run_id'] = Variable<String>(runId.value);
    }
    if (correction.present) {
      map['correction'] = Variable<bool>(correction.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (sectionId.present) {
      map['section_id'] = Variable<String>(sectionId.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DraftsCompanion(')
          ..write('runId: $runId, ')
          ..write('correction: $correction, ')
          ..write('payload: $payload, ')
          ..write('sectionId: $sectionId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OperationsTable extends Operations
    with TableInfo<$OperationsTable, OperationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OperationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _seqMeta = const VerificationMeta('seq');
  @override
  late final GeneratedColumn<int> seq = GeneratedColumn<int>(
    'seq',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _runIdMeta = const VerificationMeta('runId');
  @override
  late final GeneratedColumn<String> runId = GeneratedColumn<String>(
    'run_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES shift_runs (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _recordIdMeta = const VerificationMeta(
    'recordId',
  );
  @override
  late final GeneratedColumn<String> recordId = GeneratedColumn<String>(
    'record_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<OperationType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<OperationType>($OperationsTable.$convertertype);
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _queuedAtMeta = const VerificationMeta(
    'queuedAt',
  );
  @override
  late final GeneratedColumn<DateTime> queuedAt = GeneratedColumn<DateTime>(
    'queued_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _detailMeta = const VerificationMeta('detail');
  @override
  late final GeneratedColumn<String> detail = GeneratedColumn<String>(
    'detail',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    seq,
    runId,
    recordId,
    type,
    payload,
    queuedAt,
    reason,
    detail,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'operations';
  @override
  VerificationContext validateIntegrity(
    Insertable<OperationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('seq')) {
      context.handle(
        _seqMeta,
        seq.isAcceptableOrUnknown(data['seq']!, _seqMeta),
      );
    }
    if (data.containsKey('run_id')) {
      context.handle(
        _runIdMeta,
        runId.isAcceptableOrUnknown(data['run_id']!, _runIdMeta),
      );
    } else if (isInserting) {
      context.missing(_runIdMeta);
    }
    if (data.containsKey('record_id')) {
      context.handle(
        _recordIdMeta,
        recordId.isAcceptableOrUnknown(data['record_id']!, _recordIdMeta),
      );
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('queued_at')) {
      context.handle(
        _queuedAtMeta,
        queuedAt.isAcceptableOrUnknown(data['queued_at']!, _queuedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_queuedAtMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    }
    if (data.containsKey('detail')) {
      context.handle(
        _detailMeta,
        detail.isAcceptableOrUnknown(data['detail']!, _detailMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {seq};
  @override
  OperationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OperationRow(
      seq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seq'],
      )!,
      runId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}run_id'],
      )!,
      recordId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}record_id'],
      ),
      type: $OperationsTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      queuedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}queued_at'],
      )!,
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      ),
      detail: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}detail'],
      ),
    );
  }

  @override
  $OperationsTable createAlias(String alias) {
    return $OperationsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<OperationType, String, String> $convertertype =
      const EnumNameConverter<OperationType>(OperationType.values);
}

class OperationRow extends DataClass implements Insertable<OperationRow> {
  final int seq;
  final String runId;

  /// null en un cierre.
  final String? recordId;
  final OperationType type;

  /// El JSON que se envía.
  final String payload;
  final DateTime queuedAt;

  /// Motivo del rechazo (`missing_fields`, `run_closed`…); null si está por
  /// enviar. Lo rechazado no se reintenta solo.
  final String? reason;
  final String? detail;
  const OperationRow({
    required this.seq,
    required this.runId,
    this.recordId,
    required this.type,
    required this.payload,
    required this.queuedAt,
    this.reason,
    this.detail,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['seq'] = Variable<int>(seq);
    map['run_id'] = Variable<String>(runId);
    if (!nullToAbsent || recordId != null) {
      map['record_id'] = Variable<String>(recordId);
    }
    {
      map['type'] = Variable<String>(
        $OperationsTable.$convertertype.toSql(type),
      );
    }
    map['payload'] = Variable<String>(payload);
    map['queued_at'] = Variable<DateTime>(queuedAt);
    if (!nullToAbsent || reason != null) {
      map['reason'] = Variable<String>(reason);
    }
    if (!nullToAbsent || detail != null) {
      map['detail'] = Variable<String>(detail);
    }
    return map;
  }

  OperationsCompanion toCompanion(bool nullToAbsent) {
    return OperationsCompanion(
      seq: Value(seq),
      runId: Value(runId),
      recordId: recordId == null && nullToAbsent
          ? const Value.absent()
          : Value(recordId),
      type: Value(type),
      payload: Value(payload),
      queuedAt: Value(queuedAt),
      reason: reason == null && nullToAbsent
          ? const Value.absent()
          : Value(reason),
      detail: detail == null && nullToAbsent
          ? const Value.absent()
          : Value(detail),
    );
  }

  factory OperationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OperationRow(
      seq: serializer.fromJson<int>(json['seq']),
      runId: serializer.fromJson<String>(json['runId']),
      recordId: serializer.fromJson<String?>(json['recordId']),
      type: $OperationsTable.$convertertype.fromJson(
        serializer.fromJson<String>(json['type']),
      ),
      payload: serializer.fromJson<String>(json['payload']),
      queuedAt: serializer.fromJson<DateTime>(json['queuedAt']),
      reason: serializer.fromJson<String?>(json['reason']),
      detail: serializer.fromJson<String?>(json['detail']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'seq': serializer.toJson<int>(seq),
      'runId': serializer.toJson<String>(runId),
      'recordId': serializer.toJson<String?>(recordId),
      'type': serializer.toJson<String>(
        $OperationsTable.$convertertype.toJson(type),
      ),
      'payload': serializer.toJson<String>(payload),
      'queuedAt': serializer.toJson<DateTime>(queuedAt),
      'reason': serializer.toJson<String?>(reason),
      'detail': serializer.toJson<String?>(detail),
    };
  }

  OperationRow copyWith({
    int? seq,
    String? runId,
    Value<String?> recordId = const Value.absent(),
    OperationType? type,
    String? payload,
    DateTime? queuedAt,
    Value<String?> reason = const Value.absent(),
    Value<String?> detail = const Value.absent(),
  }) => OperationRow(
    seq: seq ?? this.seq,
    runId: runId ?? this.runId,
    recordId: recordId.present ? recordId.value : this.recordId,
    type: type ?? this.type,
    payload: payload ?? this.payload,
    queuedAt: queuedAt ?? this.queuedAt,
    reason: reason.present ? reason.value : this.reason,
    detail: detail.present ? detail.value : this.detail,
  );
  OperationRow copyWithCompanion(OperationsCompanion data) {
    return OperationRow(
      seq: data.seq.present ? data.seq.value : this.seq,
      runId: data.runId.present ? data.runId.value : this.runId,
      recordId: data.recordId.present ? data.recordId.value : this.recordId,
      type: data.type.present ? data.type.value : this.type,
      payload: data.payload.present ? data.payload.value : this.payload,
      queuedAt: data.queuedAt.present ? data.queuedAt.value : this.queuedAt,
      reason: data.reason.present ? data.reason.value : this.reason,
      detail: data.detail.present ? data.detail.value : this.detail,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OperationRow(')
          ..write('seq: $seq, ')
          ..write('runId: $runId, ')
          ..write('recordId: $recordId, ')
          ..write('type: $type, ')
          ..write('payload: $payload, ')
          ..write('queuedAt: $queuedAt, ')
          ..write('reason: $reason, ')
          ..write('detail: $detail')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    seq,
    runId,
    recordId,
    type,
    payload,
    queuedAt,
    reason,
    detail,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OperationRow &&
          other.seq == this.seq &&
          other.runId == this.runId &&
          other.recordId == this.recordId &&
          other.type == this.type &&
          other.payload == this.payload &&
          other.queuedAt == this.queuedAt &&
          other.reason == this.reason &&
          other.detail == this.detail);
}

class OperationsCompanion extends UpdateCompanion<OperationRow> {
  final Value<int> seq;
  final Value<String> runId;
  final Value<String?> recordId;
  final Value<OperationType> type;
  final Value<String> payload;
  final Value<DateTime> queuedAt;
  final Value<String?> reason;
  final Value<String?> detail;
  const OperationsCompanion({
    this.seq = const Value.absent(),
    this.runId = const Value.absent(),
    this.recordId = const Value.absent(),
    this.type = const Value.absent(),
    this.payload = const Value.absent(),
    this.queuedAt = const Value.absent(),
    this.reason = const Value.absent(),
    this.detail = const Value.absent(),
  });
  OperationsCompanion.insert({
    this.seq = const Value.absent(),
    required String runId,
    this.recordId = const Value.absent(),
    required OperationType type,
    required String payload,
    required DateTime queuedAt,
    this.reason = const Value.absent(),
    this.detail = const Value.absent(),
  }) : runId = Value(runId),
       type = Value(type),
       payload = Value(payload),
       queuedAt = Value(queuedAt);
  static Insertable<OperationRow> custom({
    Expression<int>? seq,
    Expression<String>? runId,
    Expression<String>? recordId,
    Expression<String>? type,
    Expression<String>? payload,
    Expression<DateTime>? queuedAt,
    Expression<String>? reason,
    Expression<String>? detail,
  }) {
    return RawValuesInsertable({
      if (seq != null) 'seq': seq,
      if (runId != null) 'run_id': runId,
      if (recordId != null) 'record_id': recordId,
      if (type != null) 'type': type,
      if (payload != null) 'payload': payload,
      if (queuedAt != null) 'queued_at': queuedAt,
      if (reason != null) 'reason': reason,
      if (detail != null) 'detail': detail,
    });
  }

  OperationsCompanion copyWith({
    Value<int>? seq,
    Value<String>? runId,
    Value<String?>? recordId,
    Value<OperationType>? type,
    Value<String>? payload,
    Value<DateTime>? queuedAt,
    Value<String?>? reason,
    Value<String?>? detail,
  }) {
    return OperationsCompanion(
      seq: seq ?? this.seq,
      runId: runId ?? this.runId,
      recordId: recordId ?? this.recordId,
      type: type ?? this.type,
      payload: payload ?? this.payload,
      queuedAt: queuedAt ?? this.queuedAt,
      reason: reason ?? this.reason,
      detail: detail ?? this.detail,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (seq.present) {
      map['seq'] = Variable<int>(seq.value);
    }
    if (runId.present) {
      map['run_id'] = Variable<String>(runId.value);
    }
    if (recordId.present) {
      map['record_id'] = Variable<String>(recordId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(
        $OperationsTable.$convertertype.toSql(type.value),
      );
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (queuedAt.present) {
      map['queued_at'] = Variable<DateTime>(queuedAt.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (detail.present) {
      map['detail'] = Variable<String>(detail.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OperationsCompanion(')
          ..write('seq: $seq, ')
          ..write('runId: $runId, ')
          ..write('recordId: $recordId, ')
          ..write('type: $type, ')
          ..write('payload: $payload, ')
          ..write('queuedAt: $queuedAt, ')
          ..write('reason: $reason, ')
          ..write('detail: $detail')
          ..write(')'))
        .toString();
  }
}

class $OrderMemoriesTable extends OrderMemories
    with TableInfo<$OrderMemoriesTable, OrderMemoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OrderMemoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _formatIdMeta = const VerificationMeta(
    'formatId',
  );
  @override
  late final GeneratedColumn<String> formatId = GeneratedColumn<String>(
    'format_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orderNumberMeta = const VerificationMeta(
    'orderNumber',
  );
  @override
  late final GeneratedColumn<String> orderNumber = GeneratedColumn<String>(
    'order_number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    formatId,
    orderNumber,
    payload,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'order_memories';
  @override
  VerificationContext validateIntegrity(
    Insertable<OrderMemoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('format_id')) {
      context.handle(
        _formatIdMeta,
        formatId.isAcceptableOrUnknown(data['format_id']!, _formatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_formatIdMeta);
    }
    if (data.containsKey('order_number')) {
      context.handle(
        _orderNumberMeta,
        orderNumber.isAcceptableOrUnknown(
          data['order_number']!,
          _orderNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_orderNumberMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {formatId, orderNumber};
  @override
  OrderMemoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OrderMemoryRow(
      formatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}format_id'],
      )!,
      orderNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}order_number'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $OrderMemoriesTable createAlias(String alias) {
    return $OrderMemoriesTable(attachedDatabase, alias);
  }
}

class OrderMemoryRow extends DataClass implements Insertable<OrderMemoryRow> {
  final String formatId;
  final String orderNumber;
  final String payload;
  final DateTime updatedAt;
  const OrderMemoryRow({
    required this.formatId,
    required this.orderNumber,
    required this.payload,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['format_id'] = Variable<String>(formatId);
    map['order_number'] = Variable<String>(orderNumber);
    map['payload'] = Variable<String>(payload);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  OrderMemoriesCompanion toCompanion(bool nullToAbsent) {
    return OrderMemoriesCompanion(
      formatId: Value(formatId),
      orderNumber: Value(orderNumber),
      payload: Value(payload),
      updatedAt: Value(updatedAt),
    );
  }

  factory OrderMemoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OrderMemoryRow(
      formatId: serializer.fromJson<String>(json['formatId']),
      orderNumber: serializer.fromJson<String>(json['orderNumber']),
      payload: serializer.fromJson<String>(json['payload']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'formatId': serializer.toJson<String>(formatId),
      'orderNumber': serializer.toJson<String>(orderNumber),
      'payload': serializer.toJson<String>(payload),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  OrderMemoryRow copyWith({
    String? formatId,
    String? orderNumber,
    String? payload,
    DateTime? updatedAt,
  }) => OrderMemoryRow(
    formatId: formatId ?? this.formatId,
    orderNumber: orderNumber ?? this.orderNumber,
    payload: payload ?? this.payload,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  OrderMemoryRow copyWithCompanion(OrderMemoriesCompanion data) {
    return OrderMemoryRow(
      formatId: data.formatId.present ? data.formatId.value : this.formatId,
      orderNumber: data.orderNumber.present
          ? data.orderNumber.value
          : this.orderNumber,
      payload: data.payload.present ? data.payload.value : this.payload,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OrderMemoryRow(')
          ..write('formatId: $formatId, ')
          ..write('orderNumber: $orderNumber, ')
          ..write('payload: $payload, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(formatId, orderNumber, payload, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OrderMemoryRow &&
          other.formatId == this.formatId &&
          other.orderNumber == this.orderNumber &&
          other.payload == this.payload &&
          other.updatedAt == this.updatedAt);
}

class OrderMemoriesCompanion extends UpdateCompanion<OrderMemoryRow> {
  final Value<String> formatId;
  final Value<String> orderNumber;
  final Value<String> payload;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const OrderMemoriesCompanion({
    this.formatId = const Value.absent(),
    this.orderNumber = const Value.absent(),
    this.payload = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OrderMemoriesCompanion.insert({
    required String formatId,
    required String orderNumber,
    required String payload,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : formatId = Value(formatId),
       orderNumber = Value(orderNumber),
       payload = Value(payload),
       updatedAt = Value(updatedAt);
  static Insertable<OrderMemoryRow> custom({
    Expression<String>? formatId,
    Expression<String>? orderNumber,
    Expression<String>? payload,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (formatId != null) 'format_id': formatId,
      if (orderNumber != null) 'order_number': orderNumber,
      if (payload != null) 'payload': payload,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OrderMemoriesCompanion copyWith({
    Value<String>? formatId,
    Value<String>? orderNumber,
    Value<String>? payload,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return OrderMemoriesCompanion(
      formatId: formatId ?? this.formatId,
      orderNumber: orderNumber ?? this.orderNumber,
      payload: payload ?? this.payload,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (formatId.present) {
      map['format_id'] = Variable<String>(formatId.value);
    }
    if (orderNumber.present) {
      map['order_number'] = Variable<String>(orderNumber.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OrderMemoriesCompanion(')
          ..write('formatId: $formatId, ')
          ..write('orderNumber: $orderNumber, ')
          ..write('payload: $payload, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SapMemoriesTable extends SapMemories
    with TableInfo<$SapMemoriesTable, SapMemoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SapMemoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _formatIdMeta = const VerificationMeta(
    'formatId',
  );
  @override
  late final GeneratedColumn<String> formatId = GeneratedColumn<String>(
    'format_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sapCodeMeta = const VerificationMeta(
    'sapCode',
  );
  @override
  late final GeneratedColumn<String> sapCode = GeneratedColumn<String>(
    'sap_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _capturedOnMeta = const VerificationMeta(
    'capturedOn',
  );
  @override
  late final GeneratedColumn<String> capturedOn = GeneratedColumn<String>(
    'captured_on',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    formatId,
    sapCode,
    payload,
    capturedOn,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sap_memories';
  @override
  VerificationContext validateIntegrity(
    Insertable<SapMemoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('format_id')) {
      context.handle(
        _formatIdMeta,
        formatId.isAcceptableOrUnknown(data['format_id']!, _formatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_formatIdMeta);
    }
    if (data.containsKey('sap_code')) {
      context.handle(
        _sapCodeMeta,
        sapCode.isAcceptableOrUnknown(data['sap_code']!, _sapCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_sapCodeMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('captured_on')) {
      context.handle(
        _capturedOnMeta,
        capturedOn.isAcceptableOrUnknown(data['captured_on']!, _capturedOnMeta),
      );
    } else if (isInserting) {
      context.missing(_capturedOnMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {formatId, sapCode};
  @override
  SapMemoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SapMemoryRow(
      formatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}format_id'],
      )!,
      sapCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sap_code'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      capturedOn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}captured_on'],
      )!,
    );
  }

  @override
  $SapMemoriesTable createAlias(String alias) {
    return $SapMemoriesTable(attachedDatabase, alias);
  }
}

class SapMemoryRow extends DataClass implements Insertable<SapMemoryRow> {
  final String formatId;
  final String sapCode;
  final String payload;
  final String capturedOn;
  const SapMemoryRow({
    required this.formatId,
    required this.sapCode,
    required this.payload,
    required this.capturedOn,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['format_id'] = Variable<String>(formatId);
    map['sap_code'] = Variable<String>(sapCode);
    map['payload'] = Variable<String>(payload);
    map['captured_on'] = Variable<String>(capturedOn);
    return map;
  }

  SapMemoriesCompanion toCompanion(bool nullToAbsent) {
    return SapMemoriesCompanion(
      formatId: Value(formatId),
      sapCode: Value(sapCode),
      payload: Value(payload),
      capturedOn: Value(capturedOn),
    );
  }

  factory SapMemoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SapMemoryRow(
      formatId: serializer.fromJson<String>(json['formatId']),
      sapCode: serializer.fromJson<String>(json['sapCode']),
      payload: serializer.fromJson<String>(json['payload']),
      capturedOn: serializer.fromJson<String>(json['capturedOn']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'formatId': serializer.toJson<String>(formatId),
      'sapCode': serializer.toJson<String>(sapCode),
      'payload': serializer.toJson<String>(payload),
      'capturedOn': serializer.toJson<String>(capturedOn),
    };
  }

  SapMemoryRow copyWith({
    String? formatId,
    String? sapCode,
    String? payload,
    String? capturedOn,
  }) => SapMemoryRow(
    formatId: formatId ?? this.formatId,
    sapCode: sapCode ?? this.sapCode,
    payload: payload ?? this.payload,
    capturedOn: capturedOn ?? this.capturedOn,
  );
  SapMemoryRow copyWithCompanion(SapMemoriesCompanion data) {
    return SapMemoryRow(
      formatId: data.formatId.present ? data.formatId.value : this.formatId,
      sapCode: data.sapCode.present ? data.sapCode.value : this.sapCode,
      payload: data.payload.present ? data.payload.value : this.payload,
      capturedOn: data.capturedOn.present
          ? data.capturedOn.value
          : this.capturedOn,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SapMemoryRow(')
          ..write('formatId: $formatId, ')
          ..write('sapCode: $sapCode, ')
          ..write('payload: $payload, ')
          ..write('capturedOn: $capturedOn')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(formatId, sapCode, payload, capturedOn);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SapMemoryRow &&
          other.formatId == this.formatId &&
          other.sapCode == this.sapCode &&
          other.payload == this.payload &&
          other.capturedOn == this.capturedOn);
}

class SapMemoriesCompanion extends UpdateCompanion<SapMemoryRow> {
  final Value<String> formatId;
  final Value<String> sapCode;
  final Value<String> payload;
  final Value<String> capturedOn;
  final Value<int> rowid;
  const SapMemoriesCompanion({
    this.formatId = const Value.absent(),
    this.sapCode = const Value.absent(),
    this.payload = const Value.absent(),
    this.capturedOn = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SapMemoriesCompanion.insert({
    required String formatId,
    required String sapCode,
    required String payload,
    required String capturedOn,
    this.rowid = const Value.absent(),
  }) : formatId = Value(formatId),
       sapCode = Value(sapCode),
       payload = Value(payload),
       capturedOn = Value(capturedOn);
  static Insertable<SapMemoryRow> custom({
    Expression<String>? formatId,
    Expression<String>? sapCode,
    Expression<String>? payload,
    Expression<String>? capturedOn,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (formatId != null) 'format_id': formatId,
      if (sapCode != null) 'sap_code': sapCode,
      if (payload != null) 'payload': payload,
      if (capturedOn != null) 'captured_on': capturedOn,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SapMemoriesCompanion copyWith({
    Value<String>? formatId,
    Value<String>? sapCode,
    Value<String>? payload,
    Value<String>? capturedOn,
    Value<int>? rowid,
  }) {
    return SapMemoriesCompanion(
      formatId: formatId ?? this.formatId,
      sapCode: sapCode ?? this.sapCode,
      payload: payload ?? this.payload,
      capturedOn: capturedOn ?? this.capturedOn,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (formatId.present) {
      map['format_id'] = Variable<String>(formatId.value);
    }
    if (sapCode.present) {
      map['sap_code'] = Variable<String>(sapCode.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (capturedOn.present) {
      map['captured_on'] = Variable<String>(capturedOn.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SapMemoriesCompanion(')
          ..write('formatId: $formatId, ')
          ..write('sapCode: $sapCode, ')
          ..write('payload: $payload, ')
          ..write('capturedOn: $capturedOn, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LearnedSapCodesTable extends LearnedSapCodes
    with TableInfo<$LearnedSapCodesTable, LearnedSapCodeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LearnedSapCodesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [code, description, unit];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'learned_sap_codes';
  @override
  VerificationContext validateIntegrity(
    Insertable<LearnedSapCodeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_descriptionMeta);
    }
    if (data.containsKey('unit')) {
      context.handle(
        _unitMeta,
        unit.isAcceptableOrUnknown(data['unit']!, _unitMeta),
      );
    } else if (isInserting) {
      context.missing(_unitMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {code};
  @override
  LearnedSapCodeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LearnedSapCodeRow(
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      unit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit'],
      )!,
    );
  }

  @override
  $LearnedSapCodesTable createAlias(String alias) {
    return $LearnedSapCodesTable(attachedDatabase, alias);
  }
}

class LearnedSapCodeRow extends DataClass
    implements Insertable<LearnedSapCodeRow> {
  final String code;
  final String description;
  final String unit;
  const LearnedSapCodeRow({
    required this.code,
    required this.description,
    required this.unit,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['code'] = Variable<String>(code);
    map['description'] = Variable<String>(description);
    map['unit'] = Variable<String>(unit);
    return map;
  }

  LearnedSapCodesCompanion toCompanion(bool nullToAbsent) {
    return LearnedSapCodesCompanion(
      code: Value(code),
      description: Value(description),
      unit: Value(unit),
    );
  }

  factory LearnedSapCodeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LearnedSapCodeRow(
      code: serializer.fromJson<String>(json['code']),
      description: serializer.fromJson<String>(json['description']),
      unit: serializer.fromJson<String>(json['unit']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'code': serializer.toJson<String>(code),
      'description': serializer.toJson<String>(description),
      'unit': serializer.toJson<String>(unit),
    };
  }

  LearnedSapCodeRow copyWith({
    String? code,
    String? description,
    String? unit,
  }) => LearnedSapCodeRow(
    code: code ?? this.code,
    description: description ?? this.description,
    unit: unit ?? this.unit,
  );
  LearnedSapCodeRow copyWithCompanion(LearnedSapCodesCompanion data) {
    return LearnedSapCodeRow(
      code: data.code.present ? data.code.value : this.code,
      description: data.description.present
          ? data.description.value
          : this.description,
      unit: data.unit.present ? data.unit.value : this.unit,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LearnedSapCodeRow(')
          ..write('code: $code, ')
          ..write('description: $description, ')
          ..write('unit: $unit')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(code, description, unit);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LearnedSapCodeRow &&
          other.code == this.code &&
          other.description == this.description &&
          other.unit == this.unit);
}

class LearnedSapCodesCompanion extends UpdateCompanion<LearnedSapCodeRow> {
  final Value<String> code;
  final Value<String> description;
  final Value<String> unit;
  final Value<int> rowid;
  const LearnedSapCodesCompanion({
    this.code = const Value.absent(),
    this.description = const Value.absent(),
    this.unit = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LearnedSapCodesCompanion.insert({
    required String code,
    required String description,
    required String unit,
    this.rowid = const Value.absent(),
  }) : code = Value(code),
       description = Value(description),
       unit = Value(unit);
  static Insertable<LearnedSapCodeRow> custom({
    Expression<String>? code,
    Expression<String>? description,
    Expression<String>? unit,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (code != null) 'code': code,
      if (description != null) 'description': description,
      if (unit != null) 'unit': unit,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LearnedSapCodesCompanion copyWith({
    Value<String>? code,
    Value<String>? description,
    Value<String>? unit,
    Value<int>? rowid,
  }) {
    return LearnedSapCodesCompanion(
      code: code ?? this.code,
      description: description ?? this.description,
      unit: unit ?? this.unit,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LearnedSapCodesCompanion(')
          ..write('code: $code, ')
          ..write('description: $description, ')
          ..write('unit: $unit, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PreferencesTable extends Preferences
    with TableInfo<$PreferencesTable, PreferenceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PreferencesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [name, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'preferences';
  @override
  VerificationContext validateIntegrity(
    Insertable<PreferenceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {name};
  @override
  PreferenceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PreferenceRow(
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $PreferencesTable createAlias(String alias) {
    return $PreferencesTable(attachedDatabase, alias);
  }
}

class PreferenceRow extends DataClass implements Insertable<PreferenceRow> {
  final String name;
  final String value;
  const PreferenceRow({required this.name, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['name'] = Variable<String>(name);
    map['value'] = Variable<String>(value);
    return map;
  }

  PreferencesCompanion toCompanion(bool nullToAbsent) {
    return PreferencesCompanion(name: Value(name), value: Value(value));
  }

  factory PreferenceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PreferenceRow(
      name: serializer.fromJson<String>(json['name']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'name': serializer.toJson<String>(name),
      'value': serializer.toJson<String>(value),
    };
  }

  PreferenceRow copyWith({String? name, String? value}) =>
      PreferenceRow(name: name ?? this.name, value: value ?? this.value);
  PreferenceRow copyWithCompanion(PreferencesCompanion data) {
    return PreferenceRow(
      name: data.name.present ? data.name.value : this.name,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PreferenceRow(')
          ..write('name: $name, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(name, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PreferenceRow &&
          other.name == this.name &&
          other.value == this.value);
}

class PreferencesCompanion extends UpdateCompanion<PreferenceRow> {
  final Value<String> name;
  final Value<String> value;
  final Value<int> rowid;
  const PreferencesCompanion({
    this.name = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PreferencesCompanion.insert({
    required String name,
    required String value,
    this.rowid = const Value.absent(),
  }) : name = Value(name),
       value = Value(value);
  static Insertable<PreferenceRow> custom({
    Expression<String>? name,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (name != null) 'name': name,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PreferencesCompanion copyWith({
    Value<String>? name,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return PreferencesCompanion(
      name: name ?? this.name,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PreferencesCompanion(')
          ..write('name: $name, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$LocalDatabase extends GeneratedDatabase {
  _$LocalDatabase(QueryExecutor e) : super(e);
  $LocalDatabaseManager get managers => $LocalDatabaseManager(this);
  late final $ConfigurationsTable configurations = $ConfigurationsTable(this);
  late final $AuthorizedUsersTable authorizedUsers = $AuthorizedUsersTable(
    this,
  );
  late final $ShiftRunsTable shiftRuns = $ShiftRunsTable(this);
  late final $SavedRecordsTable savedRecords = $SavedRecordsTable(this);
  late final $DraftsTable drafts = $DraftsTable(this);
  late final $OperationsTable operations = $OperationsTable(this);
  late final $OrderMemoriesTable orderMemories = $OrderMemoriesTable(this);
  late final $SapMemoriesTable sapMemories = $SapMemoriesTable(this);
  late final $LearnedSapCodesTable learnedSapCodes = $LearnedSapCodesTable(
    this,
  );
  late final $PreferencesTable preferences = $PreferencesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    configurations,
    authorizedUsers,
    shiftRuns,
    savedRecords,
    drafts,
    operations,
    orderMemories,
    sapMemories,
    learnedSapCodes,
    preferences,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'shift_runs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('saved_records', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'shift_runs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('drafts', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'shift_runs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('operations', kind: UpdateKind.delete)],
    ),
  ]);
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}

typedef $$ConfigurationsTableCreateCompanionBuilder =
    ConfigurationsCompanion Function({
      required String version,
      required String payload,
      required DateTime downloadedAt,
      Value<int> rowid,
    });
typedef $$ConfigurationsTableUpdateCompanionBuilder =
    ConfigurationsCompanion Function({
      Value<String> version,
      Value<String> payload,
      Value<DateTime> downloadedAt,
      Value<int> rowid,
    });

final class $$ConfigurationsTableReferences
    extends
        BaseReferences<
          _$LocalDatabase,
          $ConfigurationsTable,
          ConfigurationRow
        > {
  $$ConfigurationsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$ShiftRunsTable, List<ShiftRunRow>>
  _shiftRunsRefsTable(_$LocalDatabase db) => MultiTypedResultKey.fromTable(
    db.shiftRuns,
    aliasName: 'configurations__version__shift_runs__configuration_version',
  );

  $$ShiftRunsTableProcessedTableManager get shiftRunsRefs {
    final manager = $$ShiftRunsTableTableManager($_db, $_db.shiftRuns).filter(
      (f) => f.configurationVersion.version.sqlEquals(
        $_itemColumn<String>('version')!,
      ),
    );

    final cache = $_typedResult.readTableOrNull(_shiftRunsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ConfigurationsTableFilterComposer
    extends Composer<_$LocalDatabase, $ConfigurationsTable> {
  $$ConfigurationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get downloadedAt => $composableBuilder(
    column: $table.downloadedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> shiftRunsRefs(
    Expression<bool> Function($$ShiftRunsTableFilterComposer f) f,
  ) {
    final $$ShiftRunsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.version,
      referencedTable: $db.shiftRuns,
      getReferencedColumn: (t) => t.configurationVersion,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ShiftRunsTableFilterComposer(
            $db: $db,
            $table: $db.shiftRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ConfigurationsTableOrderingComposer
    extends Composer<_$LocalDatabase, $ConfigurationsTable> {
  $$ConfigurationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get downloadedAt => $composableBuilder(
    column: $table.downloadedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ConfigurationsTableAnnotationComposer
    extends Composer<_$LocalDatabase, $ConfigurationsTable> {
  $$ConfigurationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<DateTime> get downloadedAt => $composableBuilder(
    column: $table.downloadedAt,
    builder: (column) => column,
  );

  Expression<T> shiftRunsRefs<T extends Object>(
    Expression<T> Function($$ShiftRunsTableAnnotationComposer a) f,
  ) {
    final $$ShiftRunsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.version,
      referencedTable: $db.shiftRuns,
      getReferencedColumn: (t) => t.configurationVersion,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ShiftRunsTableAnnotationComposer(
            $db: $db,
            $table: $db.shiftRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ConfigurationsTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $ConfigurationsTable,
          ConfigurationRow,
          $$ConfigurationsTableFilterComposer,
          $$ConfigurationsTableOrderingComposer,
          $$ConfigurationsTableAnnotationComposer,
          $$ConfigurationsTableCreateCompanionBuilder,
          $$ConfigurationsTableUpdateCompanionBuilder,
          (ConfigurationRow, $$ConfigurationsTableReferences),
          ConfigurationRow,
          PrefetchHooks Function({bool shiftRunsRefs})
        > {
  $$ConfigurationsTableTableManager(
    _$LocalDatabase db,
    $ConfigurationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ConfigurationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ConfigurationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ConfigurationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> version = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<DateTime> downloadedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ConfigurationsCompanion(
                version: version,
                payload: payload,
                downloadedAt: downloadedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String version,
                required String payload,
                required DateTime downloadedAt,
                Value<int> rowid = const Value.absent(),
              }) => ConfigurationsCompanion.insert(
                version: version,
                payload: payload,
                downloadedAt: downloadedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ConfigurationsTable, ConfigurationRow>(table),
                  $$ConfigurationsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({shiftRunsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (shiftRunsRefs) db.shiftRuns],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (shiftRunsRefs)
                    await $_getPrefetchedDataByColumns<
                      ConfigurationRow,
                      $ConfigurationsTable,
                      ShiftRunRow,
                      $ShiftRunsTable
                    >(
                      currentTable: table,
                      referencedTable: $$ConfigurationsTableReferences
                          ._shiftRunsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$ConfigurationsTableReferences(
                            db,
                            table,
                            p0,
                          ).shiftRunsRefs,
                      currentColumn: 'version',
                      referencedColumn: 'configuration_version',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ConfigurationsTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $ConfigurationsTable,
      ConfigurationRow,
      $$ConfigurationsTableFilterComposer,
      $$ConfigurationsTableOrderingComposer,
      $$ConfigurationsTableAnnotationComposer,
      $$ConfigurationsTableCreateCompanionBuilder,
      $$ConfigurationsTableUpdateCompanionBuilder,
      (ConfigurationRow, $$ConfigurationsTableReferences),
      ConfigurationRow,
      PrefetchHooks Function({bool shiftRunsRefs})
    >;
typedef $$AuthorizedUsersTableCreateCompanionBuilder =
    AuthorizedUsersCompanion Function({
      required String id,
      required String payrollHash,
      required String name,
      required String role,
      required String workGroup,
      Value<int> rowid,
    });
typedef $$AuthorizedUsersTableUpdateCompanionBuilder =
    AuthorizedUsersCompanion Function({
      Value<String> id,
      Value<String> payrollHash,
      Value<String> name,
      Value<String> role,
      Value<String> workGroup,
      Value<int> rowid,
    });

class $$AuthorizedUsersTableFilterComposer
    extends Composer<_$LocalDatabase, $AuthorizedUsersTable> {
  $$AuthorizedUsersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payrollHash => $composableBuilder(
    column: $table.payrollHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get workGroup => $composableBuilder(
    column: $table.workGroup,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AuthorizedUsersTableOrderingComposer
    extends Composer<_$LocalDatabase, $AuthorizedUsersTable> {
  $$AuthorizedUsersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payrollHash => $composableBuilder(
    column: $table.payrollHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get workGroup => $composableBuilder(
    column: $table.workGroup,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AuthorizedUsersTableAnnotationComposer
    extends Composer<_$LocalDatabase, $AuthorizedUsersTable> {
  $$AuthorizedUsersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get payrollHash => $composableBuilder(
    column: $table.payrollHash,
    builder: (column) => column,
  );

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get workGroup =>
      $composableBuilder(column: $table.workGroup, builder: (column) => column);
}

class $$AuthorizedUsersTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $AuthorizedUsersTable,
          AuthorizedUserRow,
          $$AuthorizedUsersTableFilterComposer,
          $$AuthorizedUsersTableOrderingComposer,
          $$AuthorizedUsersTableAnnotationComposer,
          $$AuthorizedUsersTableCreateCompanionBuilder,
          $$AuthorizedUsersTableUpdateCompanionBuilder,
          (
            AuthorizedUserRow,
            BaseReferences<
              _$LocalDatabase,
              $AuthorizedUsersTable,
              AuthorizedUserRow
            >,
          ),
          AuthorizedUserRow,
          PrefetchHooks Function()
        > {
  $$AuthorizedUsersTableTableManager(
    _$LocalDatabase db,
    $AuthorizedUsersTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AuthorizedUsersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AuthorizedUsersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AuthorizedUsersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> payrollHash = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String> workGroup = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AuthorizedUsersCompanion(
                id: id,
                payrollHash: payrollHash,
                name: name,
                role: role,
                workGroup: workGroup,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String payrollHash,
                required String name,
                required String role,
                required String workGroup,
                Value<int> rowid = const Value.absent(),
              }) => AuthorizedUsersCompanion.insert(
                id: id,
                payrollHash: payrollHash,
                name: name,
                role: role,
                workGroup: workGroup,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AuthorizedUsersTable, AuthorizedUserRow>(table),
                  BaseReferences<
                    _$LocalDatabase,
                    $AuthorizedUsersTable,
                    AuthorizedUserRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AuthorizedUsersTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $AuthorizedUsersTable,
      AuthorizedUserRow,
      $$AuthorizedUsersTableFilterComposer,
      $$AuthorizedUsersTableOrderingComposer,
      $$AuthorizedUsersTableAnnotationComposer,
      $$AuthorizedUsersTableCreateCompanionBuilder,
      $$AuthorizedUsersTableUpdateCompanionBuilder,
      (
        AuthorizedUserRow,
        BaseReferences<
          _$LocalDatabase,
          $AuthorizedUsersTable,
          AuthorizedUserRow
        >,
      ),
      AuthorizedUserRow,
      PrefetchHooks Function()
    >;
typedef $$ShiftRunsTableCreateCompanionBuilder = ShiftRunsCompanion Function({
  required String id,
  required String workCenterId,
  required String formatId,
  required String shiftId,
  required String shiftDate,
  required String configurationVersion,
  required DateTime startedAt,
  Value<DateTime?> finishedAt,
  Value<String?> finishedBy,
  Value<String?> folio,
  Value<DateTime?> closedAt,
  Value<bool> adopted,
  Value<String> equipment,
  Value<int> rowid,
});
typedef $$ShiftRunsTableUpdateCompanionBuilder = ShiftRunsCompanion Function({
  Value<String> id,
  Value<String> workCenterId,
  Value<String> formatId,
  Value<String> shiftId,
  Value<String> shiftDate,
  Value<String> configurationVersion,
  Value<DateTime> startedAt,
  Value<DateTime?> finishedAt,
  Value<String?> finishedBy,
  Value<String?> folio,
  Value<DateTime?> closedAt,
  Value<bool> adopted,
  Value<String> equipment,
  Value<int> rowid,
});

final class $$ShiftRunsTableReferences
    extends BaseReferences<_$LocalDatabase, $ShiftRunsTable, ShiftRunRow> {
  $$ShiftRunsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ConfigurationsTable _configurationVersionTable(_$LocalDatabase db) =>
      db.configurations.createAlias(
        'shift_runs__configuration_version__configurations__version',
      );

  $$ConfigurationsTableProcessedTableManager get configurationVersion {
    final $_column = $_itemColumn<String>('configuration_version')!;

    final manager = $$ConfigurationsTableTableManager(
      $_db,
      $_db.configurations,
    ).filter((f) => f.version.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(
      _configurationVersionTable($_db),
    );
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$SavedRecordsTable, List<SavedRecordRow>>
  _savedRecordsRefsTable(_$LocalDatabase db) => MultiTypedResultKey.fromTable(
    db.savedRecords,
    aliasName: 'shift_runs__id__saved_records__run_id',
  );

  $$SavedRecordsTableProcessedTableManager get savedRecordsRefs {
    final manager = $$SavedRecordsTableTableManager(
      $_db,
      $_db.savedRecords,
    ).filter((f) => f.runId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_savedRecordsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$DraftsTable, List<DraftRow>> _draftsRefsTable(
    _$LocalDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.drafts,
    aliasName: 'shift_runs__id__drafts__run_id',
  );

  $$DraftsTableProcessedTableManager get draftsRefs {
    final manager = $$DraftsTableTableManager(
      $_db,
      $_db.drafts,
    ).filter((f) => f.runId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_draftsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$OperationsTable, List<OperationRow>>
  _operationsRefsTable(_$LocalDatabase db) => MultiTypedResultKey.fromTable(
    db.operations,
    aliasName: 'shift_runs__id__operations__run_id',
  );

  $$OperationsTableProcessedTableManager get operationsRefs {
    final manager = $$OperationsTableTableManager(
      $_db,
      $_db.operations,
    ).filter((f) => f.runId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_operationsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ShiftRunsTableFilterComposer
    extends Composer<_$LocalDatabase, $ShiftRunsTable> {
  $$ShiftRunsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get workCenterId => $composableBuilder(
    column: $table.workCenterId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get formatId => $composableBuilder(
    column: $table.formatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get shiftId => $composableBuilder(
    column: $table.shiftId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get shiftDate => $composableBuilder(
    column: $table.shiftDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get finishedBy => $composableBuilder(
    column: $table.finishedBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get folio => $composableBuilder(
    column: $table.folio,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get closedAt => $composableBuilder(
    column: $table.closedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get adopted => $composableBuilder(
    column: $table.adopted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get equipment => $composableBuilder(
    column: $table.equipment,
    builder: (column) => ColumnFilters(column),
  );

  $$ConfigurationsTableFilterComposer get configurationVersion {
    final $$ConfigurationsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.configurationVersion,
      referencedTable: $db.configurations,
      getReferencedColumn: (t) => t.version,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConfigurationsTableFilterComposer(
            $db: $db,
            $table: $db.configurations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> savedRecordsRefs(
    Expression<bool> Function($$SavedRecordsTableFilterComposer f) f,
  ) {
    final $$SavedRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.savedRecords,
      getReferencedColumn: (t) => t.runId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SavedRecordsTableFilterComposer(
            $db: $db,
            $table: $db.savedRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> draftsRefs(
    Expression<bool> Function($$DraftsTableFilterComposer f) f,
  ) {
    final $$DraftsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.drafts,
      getReferencedColumn: (t) => t.runId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DraftsTableFilterComposer(
            $db: $db,
            $table: $db.drafts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> operationsRefs(
    Expression<bool> Function($$OperationsTableFilterComposer f) f,
  ) {
    final $$OperationsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.operations,
      getReferencedColumn: (t) => t.runId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OperationsTableFilterComposer(
            $db: $db,
            $table: $db.operations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ShiftRunsTableOrderingComposer
    extends Composer<_$LocalDatabase, $ShiftRunsTable> {
  $$ShiftRunsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get workCenterId => $composableBuilder(
    column: $table.workCenterId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get formatId => $composableBuilder(
    column: $table.formatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get shiftId => $composableBuilder(
    column: $table.shiftId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get shiftDate => $composableBuilder(
    column: $table.shiftDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get finishedBy => $composableBuilder(
    column: $table.finishedBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get folio => $composableBuilder(
    column: $table.folio,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get closedAt => $composableBuilder(
    column: $table.closedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get adopted => $composableBuilder(
    column: $table.adopted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get equipment => $composableBuilder(
    column: $table.equipment,
    builder: (column) => ColumnOrderings(column),
  );

  $$ConfigurationsTableOrderingComposer get configurationVersion {
    final $$ConfigurationsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.configurationVersion,
      referencedTable: $db.configurations,
      getReferencedColumn: (t) => t.version,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConfigurationsTableOrderingComposer(
            $db: $db,
            $table: $db.configurations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ShiftRunsTableAnnotationComposer
    extends Composer<_$LocalDatabase, $ShiftRunsTable> {
  $$ShiftRunsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get workCenterId => $composableBuilder(
    column: $table.workCenterId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get formatId =>
      $composableBuilder(column: $table.formatId, builder: (column) => column);

  GeneratedColumn<String> get shiftId =>
      $composableBuilder(column: $table.shiftId, builder: (column) => column);

  GeneratedColumn<String> get shiftDate =>
      $composableBuilder(column: $table.shiftDate, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get finishedBy => $composableBuilder(
    column: $table.finishedBy,
    builder: (column) => column,
  );

  GeneratedColumn<String> get folio =>
      $composableBuilder(column: $table.folio, builder: (column) => column);

  GeneratedColumn<DateTime> get closedAt =>
      $composableBuilder(column: $table.closedAt, builder: (column) => column);

  GeneratedColumn<bool> get adopted =>
      $composableBuilder(column: $table.adopted, builder: (column) => column);

  GeneratedColumn<String> get equipment =>
      $composableBuilder(column: $table.equipment, builder: (column) => column);

  $$ConfigurationsTableAnnotationComposer get configurationVersion {
    final $$ConfigurationsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.configurationVersion,
      referencedTable: $db.configurations,
      getReferencedColumn: (t) => t.version,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConfigurationsTableAnnotationComposer(
            $db: $db,
            $table: $db.configurations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> savedRecordsRefs<T extends Object>(
    Expression<T> Function($$SavedRecordsTableAnnotationComposer a) f,
  ) {
    final $$SavedRecordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.savedRecords,
      getReferencedColumn: (t) => t.runId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SavedRecordsTableAnnotationComposer(
            $db: $db,
            $table: $db.savedRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> draftsRefs<T extends Object>(
    Expression<T> Function($$DraftsTableAnnotationComposer a) f,
  ) {
    final $$DraftsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.drafts,
      getReferencedColumn: (t) => t.runId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DraftsTableAnnotationComposer(
            $db: $db,
            $table: $db.drafts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> operationsRefs<T extends Object>(
    Expression<T> Function($$OperationsTableAnnotationComposer a) f,
  ) {
    final $$OperationsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.operations,
      getReferencedColumn: (t) => t.runId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OperationsTableAnnotationComposer(
            $db: $db,
            $table: $db.operations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ShiftRunsTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $ShiftRunsTable,
          ShiftRunRow,
          $$ShiftRunsTableFilterComposer,
          $$ShiftRunsTableOrderingComposer,
          $$ShiftRunsTableAnnotationComposer,
          $$ShiftRunsTableCreateCompanionBuilder,
          $$ShiftRunsTableUpdateCompanionBuilder,
          (ShiftRunRow, $$ShiftRunsTableReferences),
          ShiftRunRow,
          PrefetchHooks Function({
            bool configurationVersion,
            bool savedRecordsRefs,
            bool draftsRefs,
            bool operationsRefs,
          })
        > {
  $$ShiftRunsTableTableManager(_$LocalDatabase db, $ShiftRunsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ShiftRunsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ShiftRunsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ShiftRunsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workCenterId = const Value.absent(),
                Value<String> formatId = const Value.absent(),
                Value<String> shiftId = const Value.absent(),
                Value<String> shiftDate = const Value.absent(),
                Value<String> configurationVersion = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime?> finishedAt = const Value.absent(),
                Value<String?> finishedBy = const Value.absent(),
                Value<String?> folio = const Value.absent(),
                Value<DateTime?> closedAt = const Value.absent(),
                Value<bool> adopted = const Value.absent(),
                Value<String> equipment = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ShiftRunsCompanion(
                id: id,
                workCenterId: workCenterId,
                formatId: formatId,
                shiftId: shiftId,
                shiftDate: shiftDate,
                configurationVersion: configurationVersion,
                startedAt: startedAt,
                finishedAt: finishedAt,
                finishedBy: finishedBy,
                folio: folio,
                closedAt: closedAt,
                adopted: adopted,
                equipment: equipment,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workCenterId,
                required String formatId,
                required String shiftId,
                required String shiftDate,
                required String configurationVersion,
                required DateTime startedAt,
                Value<DateTime?> finishedAt = const Value.absent(),
                Value<String?> finishedBy = const Value.absent(),
                Value<String?> folio = const Value.absent(),
                Value<DateTime?> closedAt = const Value.absent(),
                Value<bool> adopted = const Value.absent(),
                Value<String> equipment = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ShiftRunsCompanion.insert(
                id: id,
                workCenterId: workCenterId,
                formatId: formatId,
                shiftId: shiftId,
                shiftDate: shiftDate,
                configurationVersion: configurationVersion,
                startedAt: startedAt,
                finishedAt: finishedAt,
                finishedBy: finishedBy,
                folio: folio,
                closedAt: closedAt,
                adopted: adopted,
                equipment: equipment,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ShiftRunsTable, ShiftRunRow>(table),
                  $$ShiftRunsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                configurationVersion = false,
                savedRecordsRefs = false,
                draftsRefs = false,
                operationsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (savedRecordsRefs) db.savedRecords,
                    if (draftsRefs) db.drafts,
                    if (operationsRefs) db.operations,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (configurationVersion) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.configurationVersion,
                            referencedTable: $$ShiftRunsTableReferences
                                ._configurationVersionTable(db),
                            referencedColumn: $$ShiftRunsTableReferences
                                ._configurationVersionTable(db)
                                .version,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (savedRecordsRefs)
                        await $_getPrefetchedDataByColumns<
                          ShiftRunRow,
                          $ShiftRunsTable,
                          SavedRecordRow,
                          $SavedRecordsTable
                        >(
                          currentTable: table,
                          referencedTable: $$ShiftRunsTableReferences
                              ._savedRecordsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ShiftRunsTableReferences(
                                db,
                                table,
                                p0,
                              ).savedRecordsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'run_id',
                          typedResults: items,
                        ),
                      if (draftsRefs)
                        await $_getPrefetchedDataByColumns<
                          ShiftRunRow,
                          $ShiftRunsTable,
                          DraftRow,
                          $DraftsTable
                        >(
                          currentTable: table,
                          referencedTable: $$ShiftRunsTableReferences
                              ._draftsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ShiftRunsTableReferences(
                                db,
                                table,
                                p0,
                              ).draftsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'run_id',
                          typedResults: items,
                        ),
                      if (operationsRefs)
                        await $_getPrefetchedDataByColumns<
                          ShiftRunRow,
                          $ShiftRunsTable,
                          OperationRow,
                          $OperationsTable
                        >(
                          currentTable: table,
                          referencedTable: $$ShiftRunsTableReferences
                              ._operationsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ShiftRunsTableReferences(
                                db,
                                table,
                                p0,
                              ).operationsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'run_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ShiftRunsTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $ShiftRunsTable,
      ShiftRunRow,
      $$ShiftRunsTableFilterComposer,
      $$ShiftRunsTableOrderingComposer,
      $$ShiftRunsTableAnnotationComposer,
      $$ShiftRunsTableCreateCompanionBuilder,
      $$ShiftRunsTableUpdateCompanionBuilder,
      (ShiftRunRow, $$ShiftRunsTableReferences),
      ShiftRunRow,
      PrefetchHooks Function({
        bool configurationVersion,
        bool savedRecordsRefs,
        bool draftsRefs,
        bool operationsRefs,
      })
    >;
typedef $$SavedRecordsTableCreateCompanionBuilder =
    SavedRecordsCompanion Function({
      required String id,
      required String runId,
      required String payload,
      Value<String?> sentBody,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$SavedRecordsTableUpdateCompanionBuilder =
    SavedRecordsCompanion Function({
      Value<String> id,
      Value<String> runId,
      Value<String> payload,
      Value<String?> sentBody,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$SavedRecordsTableReferences
    extends
        BaseReferences<_$LocalDatabase, $SavedRecordsTable, SavedRecordRow> {
  $$SavedRecordsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ShiftRunsTable _runIdTable(_$LocalDatabase db) =>
      db.shiftRuns.createAlias('saved_records__run_id__shift_runs__id');

  $$ShiftRunsTableProcessedTableManager get runId {
    final $_column = $_itemColumn<String>('run_id')!;

    final manager = $$ShiftRunsTableTableManager(
      $_db,
      $_db.shiftRuns,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_runIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SavedRecordsTableFilterComposer
    extends Composer<_$LocalDatabase, $SavedRecordsTable> {
  $$SavedRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sentBody => $composableBuilder(
    column: $table.sentBody,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ShiftRunsTableFilterComposer get runId {
    final $$ShiftRunsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.runId,
      referencedTable: $db.shiftRuns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ShiftRunsTableFilterComposer(
            $db: $db,
            $table: $db.shiftRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SavedRecordsTableOrderingComposer
    extends Composer<_$LocalDatabase, $SavedRecordsTable> {
  $$SavedRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sentBody => $composableBuilder(
    column: $table.sentBody,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ShiftRunsTableOrderingComposer get runId {
    final $$ShiftRunsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.runId,
      referencedTable: $db.shiftRuns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ShiftRunsTableOrderingComposer(
            $db: $db,
            $table: $db.shiftRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SavedRecordsTableAnnotationComposer
    extends Composer<_$LocalDatabase, $SavedRecordsTable> {
  $$SavedRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get sentBody =>
      $composableBuilder(column: $table.sentBody, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$ShiftRunsTableAnnotationComposer get runId {
    final $$ShiftRunsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.runId,
      referencedTable: $db.shiftRuns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ShiftRunsTableAnnotationComposer(
            $db: $db,
            $table: $db.shiftRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SavedRecordsTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $SavedRecordsTable,
          SavedRecordRow,
          $$SavedRecordsTableFilterComposer,
          $$SavedRecordsTableOrderingComposer,
          $$SavedRecordsTableAnnotationComposer,
          $$SavedRecordsTableCreateCompanionBuilder,
          $$SavedRecordsTableUpdateCompanionBuilder,
          (SavedRecordRow, $$SavedRecordsTableReferences),
          SavedRecordRow,
          PrefetchHooks Function({bool runId})
        > {
  $$SavedRecordsTableTableManager(_$LocalDatabase db, $SavedRecordsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SavedRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SavedRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SavedRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> runId = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<String?> sentBody = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SavedRecordsCompanion(
                id: id,
                runId: runId,
                payload: payload,
                sentBody: sentBody,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String runId,
                required String payload,
                Value<String?> sentBody = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => SavedRecordsCompanion.insert(
                id: id,
                runId: runId,
                payload: payload,
                sentBody: sentBody,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SavedRecordsTable, SavedRecordRow>(table),
                  $$SavedRecordsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({runId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (runId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.runId,
                        referencedTable: $$SavedRecordsTableReferences
                            ._runIdTable(db),
                        referencedColumn: $$SavedRecordsTableReferences
                            ._runIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SavedRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $SavedRecordsTable,
      SavedRecordRow,
      $$SavedRecordsTableFilterComposer,
      $$SavedRecordsTableOrderingComposer,
      $$SavedRecordsTableAnnotationComposer,
      $$SavedRecordsTableCreateCompanionBuilder,
      $$SavedRecordsTableUpdateCompanionBuilder,
      (SavedRecordRow, $$SavedRecordsTableReferences),
      SavedRecordRow,
      PrefetchHooks Function({bool runId})
    >;
typedef $$DraftsTableCreateCompanionBuilder = DraftsCompanion Function({
  required String runId,
  required bool correction,
  required String payload,
  required String sectionId,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$DraftsTableUpdateCompanionBuilder = DraftsCompanion Function({
  Value<String> runId,
  Value<bool> correction,
  Value<String> payload,
  Value<String> sectionId,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

final class $$DraftsTableReferences
    extends BaseReferences<_$LocalDatabase, $DraftsTable, DraftRow> {
  $$DraftsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ShiftRunsTable _runIdTable(_$LocalDatabase db) =>
      db.shiftRuns.createAlias('drafts__run_id__shift_runs__id');

  $$ShiftRunsTableProcessedTableManager get runId {
    final $_column = $_itemColumn<String>('run_id')!;

    final manager = $$ShiftRunsTableTableManager(
      $_db,
      $_db.shiftRuns,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_runIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$DraftsTableFilterComposer
    extends Composer<_$LocalDatabase, $DraftsTable> {
  $$DraftsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<bool> get correction => $composableBuilder(
    column: $table.correction,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sectionId => $composableBuilder(
    column: $table.sectionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ShiftRunsTableFilterComposer get runId {
    final $$ShiftRunsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.runId,
      referencedTable: $db.shiftRuns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ShiftRunsTableFilterComposer(
            $db: $db,
            $table: $db.shiftRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DraftsTableOrderingComposer
    extends Composer<_$LocalDatabase, $DraftsTable> {
  $$DraftsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<bool> get correction => $composableBuilder(
    column: $table.correction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sectionId => $composableBuilder(
    column: $table.sectionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ShiftRunsTableOrderingComposer get runId {
    final $$ShiftRunsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.runId,
      referencedTable: $db.shiftRuns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ShiftRunsTableOrderingComposer(
            $db: $db,
            $table: $db.shiftRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DraftsTableAnnotationComposer
    extends Composer<_$LocalDatabase, $DraftsTable> {
  $$DraftsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<bool> get correction => $composableBuilder(
    column: $table.correction,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get sectionId =>
      $composableBuilder(column: $table.sectionId, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$ShiftRunsTableAnnotationComposer get runId {
    final $$ShiftRunsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.runId,
      referencedTable: $db.shiftRuns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ShiftRunsTableAnnotationComposer(
            $db: $db,
            $table: $db.shiftRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DraftsTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $DraftsTable,
          DraftRow,
          $$DraftsTableFilterComposer,
          $$DraftsTableOrderingComposer,
          $$DraftsTableAnnotationComposer,
          $$DraftsTableCreateCompanionBuilder,
          $$DraftsTableUpdateCompanionBuilder,
          (DraftRow, $$DraftsTableReferences),
          DraftRow,
          PrefetchHooks Function({bool runId})
        > {
  $$DraftsTableTableManager(_$LocalDatabase db, $DraftsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DraftsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DraftsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DraftsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> runId = const Value.absent(),
                Value<bool> correction = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<String> sectionId = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DraftsCompanion(
                runId: runId,
                correction: correction,
                payload: payload,
                sectionId: sectionId,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String runId,
                required bool correction,
                required String payload,
                required String sectionId,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => DraftsCompanion.insert(
                runId: runId,
                correction: correction,
                payload: payload,
                sectionId: sectionId,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DraftsTable, DraftRow>(table),
                  $$DraftsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({runId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (runId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.runId,
                        referencedTable: $$DraftsTableReferences._runIdTable(
                          db,
                        ),
                        referencedColumn: $$DraftsTableReferences
                            ._runIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$DraftsTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $DraftsTable,
      DraftRow,
      $$DraftsTableFilterComposer,
      $$DraftsTableOrderingComposer,
      $$DraftsTableAnnotationComposer,
      $$DraftsTableCreateCompanionBuilder,
      $$DraftsTableUpdateCompanionBuilder,
      (DraftRow, $$DraftsTableReferences),
      DraftRow,
      PrefetchHooks Function({bool runId})
    >;
typedef $$OperationsTableCreateCompanionBuilder = OperationsCompanion Function({
  Value<int> seq,
  required String runId,
  Value<String?> recordId,
  required OperationType type,
  required String payload,
  required DateTime queuedAt,
  Value<String?> reason,
  Value<String?> detail,
});
typedef $$OperationsTableUpdateCompanionBuilder = OperationsCompanion Function({
  Value<int> seq,
  Value<String> runId,
  Value<String?> recordId,
  Value<OperationType> type,
  Value<String> payload,
  Value<DateTime> queuedAt,
  Value<String?> reason,
  Value<String?> detail,
});

final class $$OperationsTableReferences
    extends BaseReferences<_$LocalDatabase, $OperationsTable, OperationRow> {
  $$OperationsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ShiftRunsTable _runIdTable(_$LocalDatabase db) =>
      db.shiftRuns.createAlias('operations__run_id__shift_runs__id');

  $$ShiftRunsTableProcessedTableManager get runId {
    final $_column = $_itemColumn<String>('run_id')!;

    final manager = $$ShiftRunsTableTableManager(
      $_db,
      $_db.shiftRuns,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_runIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$OperationsTableFilterComposer
    extends Composer<_$LocalDatabase, $OperationsTable> {
  $$OperationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recordId => $composableBuilder(
    column: $table.recordId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<OperationType, OperationType, String>
  get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get queuedAt => $composableBuilder(
    column: $table.queuedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get detail => $composableBuilder(
    column: $table.detail,
    builder: (column) => ColumnFilters(column),
  );

  $$ShiftRunsTableFilterComposer get runId {
    final $$ShiftRunsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.runId,
      referencedTable: $db.shiftRuns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ShiftRunsTableFilterComposer(
            $db: $db,
            $table: $db.shiftRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OperationsTableOrderingComposer
    extends Composer<_$LocalDatabase, $OperationsTable> {
  $$OperationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recordId => $composableBuilder(
    column: $table.recordId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get queuedAt => $composableBuilder(
    column: $table.queuedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get detail => $composableBuilder(
    column: $table.detail,
    builder: (column) => ColumnOrderings(column),
  );

  $$ShiftRunsTableOrderingComposer get runId {
    final $$ShiftRunsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.runId,
      referencedTable: $db.shiftRuns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ShiftRunsTableOrderingComposer(
            $db: $db,
            $table: $db.shiftRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OperationsTableAnnotationComposer
    extends Composer<_$LocalDatabase, $OperationsTable> {
  $$OperationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get seq =>
      $composableBuilder(column: $table.seq, builder: (column) => column);

  GeneratedColumn<String> get recordId =>
      $composableBuilder(column: $table.recordId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<OperationType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<DateTime> get queuedAt =>
      $composableBuilder(column: $table.queuedAt, builder: (column) => column);

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<String> get detail =>
      $composableBuilder(column: $table.detail, builder: (column) => column);

  $$ShiftRunsTableAnnotationComposer get runId {
    final $$ShiftRunsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.runId,
      referencedTable: $db.shiftRuns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ShiftRunsTableAnnotationComposer(
            $db: $db,
            $table: $db.shiftRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OperationsTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $OperationsTable,
          OperationRow,
          $$OperationsTableFilterComposer,
          $$OperationsTableOrderingComposer,
          $$OperationsTableAnnotationComposer,
          $$OperationsTableCreateCompanionBuilder,
          $$OperationsTableUpdateCompanionBuilder,
          (OperationRow, $$OperationsTableReferences),
          OperationRow,
          PrefetchHooks Function({bool runId})
        > {
  $$OperationsTableTableManager(_$LocalDatabase db, $OperationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OperationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OperationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OperationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> seq = const Value.absent(),
                Value<String> runId = const Value.absent(),
                Value<String?> recordId = const Value.absent(),
                Value<OperationType> type = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<DateTime> queuedAt = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                Value<String?> detail = const Value.absent(),
              }) => OperationsCompanion(
                seq: seq,
                runId: runId,
                recordId: recordId,
                type: type,
                payload: payload,
                queuedAt: queuedAt,
                reason: reason,
                detail: detail,
              ),
          createCompanionCallback:
              ({
                Value<int> seq = const Value.absent(),
                required String runId,
                Value<String?> recordId = const Value.absent(),
                required OperationType type,
                required String payload,
                required DateTime queuedAt,
                Value<String?> reason = const Value.absent(),
                Value<String?> detail = const Value.absent(),
              }) => OperationsCompanion.insert(
                seq: seq,
                runId: runId,
                recordId: recordId,
                type: type,
                payload: payload,
                queuedAt: queuedAt,
                reason: reason,
                detail: detail,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OperationsTable, OperationRow>(table),
                  $$OperationsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({runId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (runId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.runId,
                        referencedTable: $$OperationsTableReferences
                            ._runIdTable(db),
                        referencedColumn: $$OperationsTableReferences
                            ._runIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$OperationsTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $OperationsTable,
      OperationRow,
      $$OperationsTableFilterComposer,
      $$OperationsTableOrderingComposer,
      $$OperationsTableAnnotationComposer,
      $$OperationsTableCreateCompanionBuilder,
      $$OperationsTableUpdateCompanionBuilder,
      (OperationRow, $$OperationsTableReferences),
      OperationRow,
      PrefetchHooks Function({bool runId})
    >;
typedef $$OrderMemoriesTableCreateCompanionBuilder =
    OrderMemoriesCompanion Function({
      required String formatId,
      required String orderNumber,
      required String payload,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$OrderMemoriesTableUpdateCompanionBuilder =
    OrderMemoriesCompanion Function({
      Value<String> formatId,
      Value<String> orderNumber,
      Value<String> payload,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$OrderMemoriesTableFilterComposer
    extends Composer<_$LocalDatabase, $OrderMemoriesTable> {
  $$OrderMemoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get formatId => $composableBuilder(
    column: $table.formatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orderNumber => $composableBuilder(
    column: $table.orderNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OrderMemoriesTableOrderingComposer
    extends Composer<_$LocalDatabase, $OrderMemoriesTable> {
  $$OrderMemoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get formatId => $composableBuilder(
    column: $table.formatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orderNumber => $composableBuilder(
    column: $table.orderNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OrderMemoriesTableAnnotationComposer
    extends Composer<_$LocalDatabase, $OrderMemoriesTable> {
  $$OrderMemoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get formatId =>
      $composableBuilder(column: $table.formatId, builder: (column) => column);

  GeneratedColumn<String> get orderNumber => $composableBuilder(
    column: $table.orderNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$OrderMemoriesTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $OrderMemoriesTable,
          OrderMemoryRow,
          $$OrderMemoriesTableFilterComposer,
          $$OrderMemoriesTableOrderingComposer,
          $$OrderMemoriesTableAnnotationComposer,
          $$OrderMemoriesTableCreateCompanionBuilder,
          $$OrderMemoriesTableUpdateCompanionBuilder,
          (
            OrderMemoryRow,
            BaseReferences<
              _$LocalDatabase,
              $OrderMemoriesTable,
              OrderMemoryRow
            >,
          ),
          OrderMemoryRow,
          PrefetchHooks Function()
        > {
  $$OrderMemoriesTableTableManager(
    _$LocalDatabase db,
    $OrderMemoriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OrderMemoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OrderMemoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OrderMemoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> formatId = const Value.absent(),
                Value<String> orderNumber = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OrderMemoriesCompanion(
                formatId: formatId,
                orderNumber: orderNumber,
                payload: payload,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String formatId,
                required String orderNumber,
                required String payload,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => OrderMemoriesCompanion.insert(
                formatId: formatId,
                orderNumber: orderNumber,
                payload: payload,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OrderMemoriesTable, OrderMemoryRow>(table),
                  BaseReferences<
                    _$LocalDatabase,
                    $OrderMemoriesTable,
                    OrderMemoryRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OrderMemoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $OrderMemoriesTable,
      OrderMemoryRow,
      $$OrderMemoriesTableFilterComposer,
      $$OrderMemoriesTableOrderingComposer,
      $$OrderMemoriesTableAnnotationComposer,
      $$OrderMemoriesTableCreateCompanionBuilder,
      $$OrderMemoriesTableUpdateCompanionBuilder,
      (
        OrderMemoryRow,
        BaseReferences<_$LocalDatabase, $OrderMemoriesTable, OrderMemoryRow>,
      ),
      OrderMemoryRow,
      PrefetchHooks Function()
    >;
typedef $$SapMemoriesTableCreateCompanionBuilder =
    SapMemoriesCompanion Function({
      required String formatId,
      required String sapCode,
      required String payload,
      required String capturedOn,
      Value<int> rowid,
    });
typedef $$SapMemoriesTableUpdateCompanionBuilder =
    SapMemoriesCompanion Function({
      Value<String> formatId,
      Value<String> sapCode,
      Value<String> payload,
      Value<String> capturedOn,
      Value<int> rowid,
    });

class $$SapMemoriesTableFilterComposer
    extends Composer<_$LocalDatabase, $SapMemoriesTable> {
  $$SapMemoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get formatId => $composableBuilder(
    column: $table.formatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sapCode => $composableBuilder(
    column: $table.sapCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get capturedOn => $composableBuilder(
    column: $table.capturedOn,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SapMemoriesTableOrderingComposer
    extends Composer<_$LocalDatabase, $SapMemoriesTable> {
  $$SapMemoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get formatId => $composableBuilder(
    column: $table.formatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sapCode => $composableBuilder(
    column: $table.sapCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get capturedOn => $composableBuilder(
    column: $table.capturedOn,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SapMemoriesTableAnnotationComposer
    extends Composer<_$LocalDatabase, $SapMemoriesTable> {
  $$SapMemoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get formatId =>
      $composableBuilder(column: $table.formatId, builder: (column) => column);

  GeneratedColumn<String> get sapCode =>
      $composableBuilder(column: $table.sapCode, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get capturedOn => $composableBuilder(
    column: $table.capturedOn,
    builder: (column) => column,
  );
}

class $$SapMemoriesTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $SapMemoriesTable,
          SapMemoryRow,
          $$SapMemoriesTableFilterComposer,
          $$SapMemoriesTableOrderingComposer,
          $$SapMemoriesTableAnnotationComposer,
          $$SapMemoriesTableCreateCompanionBuilder,
          $$SapMemoriesTableUpdateCompanionBuilder,
          (
            SapMemoryRow,
            BaseReferences<_$LocalDatabase, $SapMemoriesTable, SapMemoryRow>,
          ),
          SapMemoryRow,
          PrefetchHooks Function()
        > {
  $$SapMemoriesTableTableManager(_$LocalDatabase db, $SapMemoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SapMemoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SapMemoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SapMemoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> formatId = const Value.absent(),
                Value<String> sapCode = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<String> capturedOn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SapMemoriesCompanion(
                formatId: formatId,
                sapCode: sapCode,
                payload: payload,
                capturedOn: capturedOn,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String formatId,
                required String sapCode,
                required String payload,
                required String capturedOn,
                Value<int> rowid = const Value.absent(),
              }) => SapMemoriesCompanion.insert(
                formatId: formatId,
                sapCode: sapCode,
                payload: payload,
                capturedOn: capturedOn,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SapMemoriesTable, SapMemoryRow>(table),
                  BaseReferences<
                    _$LocalDatabase,
                    $SapMemoriesTable,
                    SapMemoryRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SapMemoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $SapMemoriesTable,
      SapMemoryRow,
      $$SapMemoriesTableFilterComposer,
      $$SapMemoriesTableOrderingComposer,
      $$SapMemoriesTableAnnotationComposer,
      $$SapMemoriesTableCreateCompanionBuilder,
      $$SapMemoriesTableUpdateCompanionBuilder,
      (
        SapMemoryRow,
        BaseReferences<_$LocalDatabase, $SapMemoriesTable, SapMemoryRow>,
      ),
      SapMemoryRow,
      PrefetchHooks Function()
    >;
typedef $$LearnedSapCodesTableCreateCompanionBuilder =
    LearnedSapCodesCompanion Function({
      required String code,
      required String description,
      required String unit,
      Value<int> rowid,
    });
typedef $$LearnedSapCodesTableUpdateCompanionBuilder =
    LearnedSapCodesCompanion Function({
      Value<String> code,
      Value<String> description,
      Value<String> unit,
      Value<int> rowid,
    });

class $$LearnedSapCodesTableFilterComposer
    extends Composer<_$LocalDatabase, $LearnedSapCodesTable> {
  $$LearnedSapCodesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LearnedSapCodesTableOrderingComposer
    extends Composer<_$LocalDatabase, $LearnedSapCodesTable> {
  $$LearnedSapCodesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LearnedSapCodesTableAnnotationComposer
    extends Composer<_$LocalDatabase, $LearnedSapCodesTable> {
  $$LearnedSapCodesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);
}

class $$LearnedSapCodesTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $LearnedSapCodesTable,
          LearnedSapCodeRow,
          $$LearnedSapCodesTableFilterComposer,
          $$LearnedSapCodesTableOrderingComposer,
          $$LearnedSapCodesTableAnnotationComposer,
          $$LearnedSapCodesTableCreateCompanionBuilder,
          $$LearnedSapCodesTableUpdateCompanionBuilder,
          (
            LearnedSapCodeRow,
            BaseReferences<
              _$LocalDatabase,
              $LearnedSapCodesTable,
              LearnedSapCodeRow
            >,
          ),
          LearnedSapCodeRow,
          PrefetchHooks Function()
        > {
  $$LearnedSapCodesTableTableManager(
    _$LocalDatabase db,
    $LearnedSapCodesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LearnedSapCodesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LearnedSapCodesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LearnedSapCodesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> code = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LearnedSapCodesCompanion(
                code: code,
                description: description,
                unit: unit,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String code,
                required String description,
                required String unit,
                Value<int> rowid = const Value.absent(),
              }) => LearnedSapCodesCompanion.insert(
                code: code,
                description: description,
                unit: unit,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LearnedSapCodesTable, LearnedSapCodeRow>(table),
                  BaseReferences<
                    _$LocalDatabase,
                    $LearnedSapCodesTable,
                    LearnedSapCodeRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LearnedSapCodesTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $LearnedSapCodesTable,
      LearnedSapCodeRow,
      $$LearnedSapCodesTableFilterComposer,
      $$LearnedSapCodesTableOrderingComposer,
      $$LearnedSapCodesTableAnnotationComposer,
      $$LearnedSapCodesTableCreateCompanionBuilder,
      $$LearnedSapCodesTableUpdateCompanionBuilder,
      (
        LearnedSapCodeRow,
        BaseReferences<
          _$LocalDatabase,
          $LearnedSapCodesTable,
          LearnedSapCodeRow
        >,
      ),
      LearnedSapCodeRow,
      PrefetchHooks Function()
    >;
typedef $$PreferencesTableCreateCompanionBuilder =
    PreferencesCompanion Function({
      required String name,
      required String value,
      Value<int> rowid,
    });
typedef $$PreferencesTableUpdateCompanionBuilder =
    PreferencesCompanion Function({
      Value<String> name,
      Value<String> value,
      Value<int> rowid,
    });

class $$PreferencesTableFilterComposer
    extends Composer<_$LocalDatabase, $PreferencesTable> {
  $$PreferencesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PreferencesTableOrderingComposer
    extends Composer<_$LocalDatabase, $PreferencesTable> {
  $$PreferencesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PreferencesTableAnnotationComposer
    extends Composer<_$LocalDatabase, $PreferencesTable> {
  $$PreferencesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$PreferencesTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $PreferencesTable,
          PreferenceRow,
          $$PreferencesTableFilterComposer,
          $$PreferencesTableOrderingComposer,
          $$PreferencesTableAnnotationComposer,
          $$PreferencesTableCreateCompanionBuilder,
          $$PreferencesTableUpdateCompanionBuilder,
          (
            PreferenceRow,
            BaseReferences<_$LocalDatabase, $PreferencesTable, PreferenceRow>,
          ),
          PreferenceRow,
          PrefetchHooks Function()
        > {
  $$PreferencesTableTableManager(_$LocalDatabase db, $PreferencesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PreferencesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PreferencesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PreferencesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> name = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => PreferencesCompanion(name: name, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String name,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => PreferencesCompanion.insert(
                name: name,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PreferencesTable, PreferenceRow>(table),
                  BaseReferences<
                    _$LocalDatabase,
                    $PreferencesTable,
                    PreferenceRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PreferencesTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $PreferencesTable,
      PreferenceRow,
      $$PreferencesTableFilterComposer,
      $$PreferencesTableOrderingComposer,
      $$PreferencesTableAnnotationComposer,
      $$PreferencesTableCreateCompanionBuilder,
      $$PreferencesTableUpdateCompanionBuilder,
      (
        PreferenceRow,
        BaseReferences<_$LocalDatabase, $PreferencesTable, PreferenceRow>,
      ),
      PreferenceRow,
      PrefetchHooks Function()
    >;

class $LocalDatabaseManager {
  final _$LocalDatabase _db;
  $LocalDatabaseManager(this._db);
  $$ConfigurationsTableTableManager get configurations =>
      $$ConfigurationsTableTableManager(_db, _db.configurations);
  $$AuthorizedUsersTableTableManager get authorizedUsers =>
      $$AuthorizedUsersTableTableManager(_db, _db.authorizedUsers);
  $$ShiftRunsTableTableManager get shiftRuns =>
      $$ShiftRunsTableTableManager(_db, _db.shiftRuns);
  $$SavedRecordsTableTableManager get savedRecords =>
      $$SavedRecordsTableTableManager(_db, _db.savedRecords);
  $$DraftsTableTableManager get drafts =>
      $$DraftsTableTableManager(_db, _db.drafts);
  $$OperationsTableTableManager get operations =>
      $$OperationsTableTableManager(_db, _db.operations);
  $$OrderMemoriesTableTableManager get orderMemories =>
      $$OrderMemoriesTableTableManager(_db, _db.orderMemories);
  $$SapMemoriesTableTableManager get sapMemories =>
      $$SapMemoriesTableTableManager(_db, _db.sapMemories);
  $$LearnedSapCodesTableTableManager get learnedSapCodes =>
      $$LearnedSapCodesTableTableManager(_db, _db.learnedSapCodes);
  $$PreferencesTableTableManager get preferences =>
      $$PreferencesTableTableManager(_db, _db.preferences);
}
