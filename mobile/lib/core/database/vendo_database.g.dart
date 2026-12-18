// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vendo_database.dart';

// ignore_for_file: type=lint
class $LocalStoresTable extends LocalStores
    with TableInfo<$LocalStoresTable, LocalStore> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalStoresTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _companyIdMeta =
      const VerificationMeta('companyId');
  @override
  late final GeneratedColumn<String> companyId = GeneratedColumn<String>(
      'company_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
      'code', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
      'role', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _isActiveMeta =
      const VerificationMeta('isActive');
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
      'is_active', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_active" IN (0, 1))'),
      defaultValue: const Constant(true));
  @override
  List<GeneratedColumn> get $columns =>
      [id, companyId, name, code, role, isActive];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_stores';
  @override
  VerificationContext validateIntegrity(Insertable<LocalStore> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('company_id')) {
      context.handle(_companyIdMeta,
          companyId.isAcceptableOrUnknown(data['company_id']!, _companyIdMeta));
    } else if (isInserting) {
      context.missing(_companyIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('code')) {
      context.handle(
          _codeMeta, code.isAcceptableOrUnknown(data['code']!, _codeMeta));
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
          _roleMeta, role.isAcceptableOrUnknown(data['role']!, _roleMeta));
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('is_active')) {
      context.handle(_isActiveMeta,
          isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalStore map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalStore(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      companyId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}company_id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      code: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}code'])!,
      role: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}role'])!,
      isActive: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_active'])!,
    );
  }

  @override
  $LocalStoresTable createAlias(String alias) {
    return $LocalStoresTable(attachedDatabase, alias);
  }
}

class LocalStore extends DataClass implements Insertable<LocalStore> {
  final String id;
  final String companyId;
  final String name;
  final String code;
  final String role;
  final bool isActive;
  const LocalStore(
      {required this.id,
      required this.companyId,
      required this.name,
      required this.code,
      required this.role,
      required this.isActive});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['company_id'] = Variable<String>(companyId);
    map['name'] = Variable<String>(name);
    map['code'] = Variable<String>(code);
    map['role'] = Variable<String>(role);
    map['is_active'] = Variable<bool>(isActive);
    return map;
  }

  LocalStoresCompanion toCompanion(bool nullToAbsent) {
    return LocalStoresCompanion(
      id: Value(id),
      companyId: Value(companyId),
      name: Value(name),
      code: Value(code),
      role: Value(role),
      isActive: Value(isActive),
    );
  }

  factory LocalStore.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalStore(
      id: serializer.fromJson<String>(json['id']),
      companyId: serializer.fromJson<String>(json['companyId']),
      name: serializer.fromJson<String>(json['name']),
      code: serializer.fromJson<String>(json['code']),
      role: serializer.fromJson<String>(json['role']),
      isActive: serializer.fromJson<bool>(json['isActive']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'companyId': serializer.toJson<String>(companyId),
      'name': serializer.toJson<String>(name),
      'code': serializer.toJson<String>(code),
      'role': serializer.toJson<String>(role),
      'isActive': serializer.toJson<bool>(isActive),
    };
  }

  LocalStore copyWith(
          {String? id,
          String? companyId,
          String? name,
          String? code,
          String? role,
          bool? isActive}) =>
      LocalStore(
        id: id ?? this.id,
        companyId: companyId ?? this.companyId,
        name: name ?? this.name,
        code: code ?? this.code,
        role: role ?? this.role,
        isActive: isActive ?? this.isActive,
      );
  LocalStore copyWithCompanion(LocalStoresCompanion data) {
    return LocalStore(
      id: data.id.present ? data.id.value : this.id,
      companyId: data.companyId.present ? data.companyId.value : this.companyId,
      name: data.name.present ? data.name.value : this.name,
      code: data.code.present ? data.code.value : this.code,
      role: data.role.present ? data.role.value : this.role,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalStore(')
          ..write('id: $id, ')
          ..write('companyId: $companyId, ')
          ..write('name: $name, ')
          ..write('code: $code, ')
          ..write('role: $role, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, companyId, name, code, role, isActive);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalStore &&
          other.id == this.id &&
          other.companyId == this.companyId &&
          other.name == this.name &&
          other.code == this.code &&
          other.role == this.role &&
          other.isActive == this.isActive);
}

class LocalStoresCompanion extends UpdateCompanion<LocalStore> {
  final Value<String> id;
  final Value<String> companyId;
  final Value<String> name;
  final Value<String> code;
  final Value<String> role;
  final Value<bool> isActive;
  final Value<int> rowid;
  const LocalStoresCompanion({
    this.id = const Value.absent(),
    this.companyId = const Value.absent(),
    this.name = const Value.absent(),
    this.code = const Value.absent(),
    this.role = const Value.absent(),
    this.isActive = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalStoresCompanion.insert({
    required String id,
    required String companyId,
    required String name,
    required String code,
    required String role,
    this.isActive = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        companyId = Value(companyId),
        name = Value(name),
        code = Value(code),
        role = Value(role);
  static Insertable<LocalStore> custom({
    Expression<String>? id,
    Expression<String>? companyId,
    Expression<String>? name,
    Expression<String>? code,
    Expression<String>? role,
    Expression<bool>? isActive,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (companyId != null) 'company_id': companyId,
      if (name != null) 'name': name,
      if (code != null) 'code': code,
      if (role != null) 'role': role,
      if (isActive != null) 'is_active': isActive,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalStoresCompanion copyWith(
      {Value<String>? id,
      Value<String>? companyId,
      Value<String>? name,
      Value<String>? code,
      Value<String>? role,
      Value<bool>? isActive,
      Value<int>? rowid}) {
    return LocalStoresCompanion(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      name: name ?? this.name,
      code: code ?? this.code,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (companyId.present) {
      map['company_id'] = Variable<String>(companyId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalStoresCompanion(')
          ..write('id: $id, ')
          ..write('companyId: $companyId, ')
          ..write('name: $name, ')
          ..write('code: $code, ')
          ..write('role: $role, ')
          ..write('isActive: $isActive, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalCategoriesTable extends LocalCategories
    with TableInfo<$LocalCategoriesTable, LocalCategory> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalCategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _companyIdMeta =
      const VerificationMeta('companyId');
  @override
  late final GeneratedColumn<String> companyId = GeneratedColumn<String>(
      'company_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _storeIdMeta =
      const VerificationMeta('storeId');
  @override
  late final GeneratedColumn<String> storeId = GeneratedColumn<String>(
      'store_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _versionMeta =
      const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
      'version', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns =>
      [id, companyId, storeId, name, version, createdAt, updatedAt, deletedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_categories';
  @override
  VerificationContext validateIntegrity(Insertable<LocalCategory> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('company_id')) {
      context.handle(_companyIdMeta,
          companyId.isAcceptableOrUnknown(data['company_id']!, _companyIdMeta));
    } else if (isInserting) {
      context.missing(_companyIdMeta);
    }
    if (data.containsKey('store_id')) {
      context.handle(_storeIdMeta,
          storeId.isAcceptableOrUnknown(data['store_id']!, _storeIdMeta));
    } else if (isInserting) {
      context.missing(_storeIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('version')) {
      context.handle(_versionMeta,
          version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalCategory map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalCategory(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      companyId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}company_id'])!,
      storeId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}store_id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      version: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}version'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deleted_at']),
    );
  }

  @override
  $LocalCategoriesTable createAlias(String alias) {
    return $LocalCategoriesTable(attachedDatabase, alias);
  }
}

class LocalCategory extends DataClass implements Insertable<LocalCategory> {
  final String id;
  final String companyId;
  final String storeId;
  final String name;
  final int version;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  const LocalCategory(
      {required this.id,
      required this.companyId,
      required this.storeId,
      required this.name,
      required this.version,
      required this.createdAt,
      required this.updatedAt,
      this.deletedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['company_id'] = Variable<String>(companyId);
    map['store_id'] = Variable<String>(storeId);
    map['name'] = Variable<String>(name);
    map['version'] = Variable<int>(version);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  LocalCategoriesCompanion toCompanion(bool nullToAbsent) {
    return LocalCategoriesCompanion(
      id: Value(id),
      companyId: Value(companyId),
      storeId: Value(storeId),
      name: Value(name),
      version: Value(version),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory LocalCategory.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalCategory(
      id: serializer.fromJson<String>(json['id']),
      companyId: serializer.fromJson<String>(json['companyId']),
      storeId: serializer.fromJson<String>(json['storeId']),
      name: serializer.fromJson<String>(json['name']),
      version: serializer.fromJson<int>(json['version']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'companyId': serializer.toJson<String>(companyId),
      'storeId': serializer.toJson<String>(storeId),
      'name': serializer.toJson<String>(name),
      'version': serializer.toJson<int>(version),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  LocalCategory copyWith(
          {String? id,
          String? companyId,
          String? storeId,
          String? name,
          int? version,
          DateTime? createdAt,
          DateTime? updatedAt,
          Value<DateTime?> deletedAt = const Value.absent()}) =>
      LocalCategory(
        id: id ?? this.id,
        companyId: companyId ?? this.companyId,
        storeId: storeId ?? this.storeId,
        name: name ?? this.name,
        version: version ?? this.version,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
      );
  LocalCategory copyWithCompanion(LocalCategoriesCompanion data) {
    return LocalCategory(
      id: data.id.present ? data.id.value : this.id,
      companyId: data.companyId.present ? data.companyId.value : this.companyId,
      storeId: data.storeId.present ? data.storeId.value : this.storeId,
      name: data.name.present ? data.name.value : this.name,
      version: data.version.present ? data.version.value : this.version,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalCategory(')
          ..write('id: $id, ')
          ..write('companyId: $companyId, ')
          ..write('storeId: $storeId, ')
          ..write('name: $name, ')
          ..write('version: $version, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, companyId, storeId, name, version, createdAt, updatedAt, deletedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalCategory &&
          other.id == this.id &&
          other.companyId == this.companyId &&
          other.storeId == this.storeId &&
          other.name == this.name &&
          other.version == this.version &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class LocalCategoriesCompanion extends UpdateCompanion<LocalCategory> {
  final Value<String> id;
  final Value<String> companyId;
  final Value<String> storeId;
  final Value<String> name;
  final Value<int> version;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const LocalCategoriesCompanion({
    this.id = const Value.absent(),
    this.companyId = const Value.absent(),
    this.storeId = const Value.absent(),
    this.name = const Value.absent(),
    this.version = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalCategoriesCompanion.insert({
    required String id,
    required String companyId,
    required String storeId,
    required String name,
    this.version = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        companyId = Value(companyId),
        storeId = Value(storeId),
        name = Value(name),
        createdAt = Value(createdAt),
        updatedAt = Value(updatedAt);
  static Insertable<LocalCategory> custom({
    Expression<String>? id,
    Expression<String>? companyId,
    Expression<String>? storeId,
    Expression<String>? name,
    Expression<int>? version,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (companyId != null) 'company_id': companyId,
      if (storeId != null) 'store_id': storeId,
      if (name != null) 'name': name,
      if (version != null) 'version': version,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalCategoriesCompanion copyWith(
      {Value<String>? id,
      Value<String>? companyId,
      Value<String>? storeId,
      Value<String>? name,
      Value<int>? version,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt,
      Value<DateTime?>? deletedAt,
      Value<int>? rowid}) {
    return LocalCategoriesCompanion(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      storeId: storeId ?? this.storeId,
      name: name ?? this.name,
      version: version ?? this.version,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (companyId.present) {
      map['company_id'] = Variable<String>(companyId.value);
    }
    if (storeId.present) {
      map['store_id'] = Variable<String>(storeId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalCategoriesCompanion(')
          ..write('id: $id, ')
          ..write('companyId: $companyId, ')
          ..write('storeId: $storeId, ')
          ..write('name: $name, ')
          ..write('version: $version, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalProductsTable extends LocalProducts
    with TableInfo<$LocalProductsTable, LocalProduct> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalProductsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _companyIdMeta =
      const VerificationMeta('companyId');
  @override
  late final GeneratedColumn<String> companyId = GeneratedColumn<String>(
      'company_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _storeIdMeta =
      const VerificationMeta('storeId');
  @override
  late final GeneratedColumn<String> storeId = GeneratedColumn<String>(
      'store_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _categoryIdMeta =
      const VerificationMeta('categoryId');
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
      'category_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _skuMeta = const VerificationMeta('sku');
  @override
  late final GeneratedColumn<String> sku = GeneratedColumn<String>(
      'sku', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _barcodeMeta =
      const VerificationMeta('barcode');
  @override
  late final GeneratedColumn<String> barcode = GeneratedColumn<String>(
      'barcode', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
      'unit', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('pieza'));
  static const VerificationMeta _quantityScaleMeta =
      const VerificationMeta('quantityScale');
  @override
  late final GeneratedColumn<int> quantityScale = GeneratedColumn<int>(
      'quantity_scale', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _salePriceCentsMeta =
      const VerificationMeta('salePriceCents');
  @override
  late final GeneratedColumn<int> salePriceCents = GeneratedColumn<int>(
      'sale_price_cents', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _costPriceCentsMeta =
      const VerificationMeta('costPriceCents');
  @override
  late final GeneratedColumn<int> costPriceCents = GeneratedColumn<int>(
      'cost_price_cents', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _stockQtyMeta =
      const VerificationMeta('stockQty');
  @override
  late final GeneratedColumn<int> stockQty = GeneratedColumn<int>(
      'stock_qty', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _minStockQtyMeta =
      const VerificationMeta('minStockQty');
  @override
  late final GeneratedColumn<int> minStockQty = GeneratedColumn<int>(
      'min_stock_qty', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _needsStockReviewMeta =
      const VerificationMeta('needsStockReview');
  @override
  late final GeneratedColumn<bool> needsStockReview = GeneratedColumn<bool>(
      'needs_stock_review', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("needs_stock_review" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _isActiveMeta =
      const VerificationMeta('isActive');
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
      'is_active', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_active" IN (0, 1))'),
      defaultValue: const Constant(true));
  static const VerificationMeta _versionMeta =
      const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
      'version', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        companyId,
        storeId,
        categoryId,
        name,
        sku,
        barcode,
        unit,
        quantityScale,
        salePriceCents,
        costPriceCents,
        stockQty,
        minStockQty,
        needsStockReview,
        isActive,
        version,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_products';
  @override
  VerificationContext validateIntegrity(Insertable<LocalProduct> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('company_id')) {
      context.handle(_companyIdMeta,
          companyId.isAcceptableOrUnknown(data['company_id']!, _companyIdMeta));
    } else if (isInserting) {
      context.missing(_companyIdMeta);
    }
    if (data.containsKey('store_id')) {
      context.handle(_storeIdMeta,
          storeId.isAcceptableOrUnknown(data['store_id']!, _storeIdMeta));
    } else if (isInserting) {
      context.missing(_storeIdMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
          _categoryIdMeta,
          categoryId.isAcceptableOrUnknown(
              data['category_id']!, _categoryIdMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('sku')) {
      context.handle(
          _skuMeta, sku.isAcceptableOrUnknown(data['sku']!, _skuMeta));
    } else if (isInserting) {
      context.missing(_skuMeta);
    }
    if (data.containsKey('barcode')) {
      context.handle(_barcodeMeta,
          barcode.isAcceptableOrUnknown(data['barcode']!, _barcodeMeta));
    }
    if (data.containsKey('unit')) {
      context.handle(
          _unitMeta, unit.isAcceptableOrUnknown(data['unit']!, _unitMeta));
    }
    if (data.containsKey('quantity_scale')) {
      context.handle(
          _quantityScaleMeta,
          quantityScale.isAcceptableOrUnknown(
              data['quantity_scale']!, _quantityScaleMeta));
    }
    if (data.containsKey('sale_price_cents')) {
      context.handle(
          _salePriceCentsMeta,
          salePriceCents.isAcceptableOrUnknown(
              data['sale_price_cents']!, _salePriceCentsMeta));
    } else if (isInserting) {
      context.missing(_salePriceCentsMeta);
    }
    if (data.containsKey('cost_price_cents')) {
      context.handle(
          _costPriceCentsMeta,
          costPriceCents.isAcceptableOrUnknown(
              data['cost_price_cents']!, _costPriceCentsMeta));
    }
    if (data.containsKey('stock_qty')) {
      context.handle(_stockQtyMeta,
          stockQty.isAcceptableOrUnknown(data['stock_qty']!, _stockQtyMeta));
    }
    if (data.containsKey('min_stock_qty')) {
      context.handle(
          _minStockQtyMeta,
          minStockQty.isAcceptableOrUnknown(
              data['min_stock_qty']!, _minStockQtyMeta));
    }
    if (data.containsKey('needs_stock_review')) {
      context.handle(
          _needsStockReviewMeta,
          needsStockReview.isAcceptableOrUnknown(
              data['needs_stock_review']!, _needsStockReviewMeta));
    }
    if (data.containsKey('is_active')) {
      context.handle(_isActiveMeta,
          isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta));
    }
    if (data.containsKey('version')) {
      context.handle(_versionMeta,
          version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalProduct map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalProduct(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      companyId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}company_id'])!,
      storeId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}store_id'])!,
      categoryId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category_id']),
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      sku: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sku'])!,
      barcode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}barcode']),
      unit: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}unit'])!,
      quantityScale: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}quantity_scale'])!,
      salePriceCents: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sale_price_cents'])!,
      costPriceCents: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}cost_price_cents']),
      stockQty: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}stock_qty'])!,
      minStockQty: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}min_stock_qty']),
      needsStockReview: attachedDatabase.typeMapping.read(
          DriftSqlType.bool, data['${effectivePrefix}needs_stock_review'])!,
      isActive: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_active'])!,
      version: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}version'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $LocalProductsTable createAlias(String alias) {
    return $LocalProductsTable(attachedDatabase, alias);
  }
}

class LocalProduct extends DataClass implements Insertable<LocalProduct> {
  final String id;
  final String companyId;
  final String storeId;
  final String? categoryId;
  final String name;
  final String sku;
  final String? barcode;
  final String unit;
  final int quantityScale;
  final int salePriceCents;
  final int? costPriceCents;
  final int stockQty;
  final int? minStockQty;
  final bool needsStockReview;
  final bool isActive;
  final int version;
  final DateTime createdAt;
  final DateTime updatedAt;
  const LocalProduct(
      {required this.id,
      required this.companyId,
      required this.storeId,
      this.categoryId,
      required this.name,
      required this.sku,
      this.barcode,
      required this.unit,
      required this.quantityScale,
      required this.salePriceCents,
      this.costPriceCents,
      required this.stockQty,
      this.minStockQty,
      required this.needsStockReview,
      required this.isActive,
      required this.version,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['company_id'] = Variable<String>(companyId);
    map['store_id'] = Variable<String>(storeId);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    map['name'] = Variable<String>(name);
    map['sku'] = Variable<String>(sku);
    if (!nullToAbsent || barcode != null) {
      map['barcode'] = Variable<String>(barcode);
    }
    map['unit'] = Variable<String>(unit);
    map['quantity_scale'] = Variable<int>(quantityScale);
    map['sale_price_cents'] = Variable<int>(salePriceCents);
    if (!nullToAbsent || costPriceCents != null) {
      map['cost_price_cents'] = Variable<int>(costPriceCents);
    }
    map['stock_qty'] = Variable<int>(stockQty);
    if (!nullToAbsent || minStockQty != null) {
      map['min_stock_qty'] = Variable<int>(minStockQty);
    }
    map['needs_stock_review'] = Variable<bool>(needsStockReview);
    map['is_active'] = Variable<bool>(isActive);
    map['version'] = Variable<int>(version);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  LocalProductsCompanion toCompanion(bool nullToAbsent) {
    return LocalProductsCompanion(
      id: Value(id),
      companyId: Value(companyId),
      storeId: Value(storeId),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      name: Value(name),
      sku: Value(sku),
      barcode: barcode == null && nullToAbsent
          ? const Value.absent()
          : Value(barcode),
      unit: Value(unit),
      quantityScale: Value(quantityScale),
      salePriceCents: Value(salePriceCents),
      costPriceCents: costPriceCents == null && nullToAbsent
          ? const Value.absent()
          : Value(costPriceCents),
      stockQty: Value(stockQty),
      minStockQty: minStockQty == null && nullToAbsent
          ? const Value.absent()
          : Value(minStockQty),
      needsStockReview: Value(needsStockReview),
      isActive: Value(isActive),
      version: Value(version),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory LocalProduct.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalProduct(
      id: serializer.fromJson<String>(json['id']),
      companyId: serializer.fromJson<String>(json['companyId']),
      storeId: serializer.fromJson<String>(json['storeId']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      name: serializer.fromJson<String>(json['name']),
      sku: serializer.fromJson<String>(json['sku']),
      barcode: serializer.fromJson<String?>(json['barcode']),
      unit: serializer.fromJson<String>(json['unit']),
      quantityScale: serializer.fromJson<int>(json['quantityScale']),
      salePriceCents: serializer.fromJson<int>(json['salePriceCents']),
      costPriceCents: serializer.fromJson<int?>(json['costPriceCents']),
      stockQty: serializer.fromJson<int>(json['stockQty']),
      minStockQty: serializer.fromJson<int?>(json['minStockQty']),
      needsStockReview: serializer.fromJson<bool>(json['needsStockReview']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      version: serializer.fromJson<int>(json['version']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'companyId': serializer.toJson<String>(companyId),
      'storeId': serializer.toJson<String>(storeId),
      'categoryId': serializer.toJson<String?>(categoryId),
      'name': serializer.toJson<String>(name),
      'sku': serializer.toJson<String>(sku),
      'barcode': serializer.toJson<String?>(barcode),
      'unit': serializer.toJson<String>(unit),
      'quantityScale': serializer.toJson<int>(quantityScale),
      'salePriceCents': serializer.toJson<int>(salePriceCents),
      'costPriceCents': serializer.toJson<int?>(costPriceCents),
      'stockQty': serializer.toJson<int>(stockQty),
      'minStockQty': serializer.toJson<int?>(minStockQty),
      'needsStockReview': serializer.toJson<bool>(needsStockReview),
      'isActive': serializer.toJson<bool>(isActive),
      'version': serializer.toJson<int>(version),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  LocalProduct copyWith(
          {String? id,
          String? companyId,
          String? storeId,
          Value<String?> categoryId = const Value.absent(),
          String? name,
          String? sku,
          Value<String?> barcode = const Value.absent(),
          String? unit,
          int? quantityScale,
          int? salePriceCents,
          Value<int?> costPriceCents = const Value.absent(),
          int? stockQty,
          Value<int?> minStockQty = const Value.absent(),
          bool? needsStockReview,
          bool? isActive,
          int? version,
          DateTime? createdAt,
          DateTime? updatedAt}) =>
      LocalProduct(
        id: id ?? this.id,
        companyId: companyId ?? this.companyId,
        storeId: storeId ?? this.storeId,
        categoryId: categoryId.present ? categoryId.value : this.categoryId,
        name: name ?? this.name,
        sku: sku ?? this.sku,
        barcode: barcode.present ? barcode.value : this.barcode,
        unit: unit ?? this.unit,
        quantityScale: quantityScale ?? this.quantityScale,
        salePriceCents: salePriceCents ?? this.salePriceCents,
        costPriceCents:
            costPriceCents.present ? costPriceCents.value : this.costPriceCents,
        stockQty: stockQty ?? this.stockQty,
        minStockQty: minStockQty.present ? minStockQty.value : this.minStockQty,
        needsStockReview: needsStockReview ?? this.needsStockReview,
        isActive: isActive ?? this.isActive,
        version: version ?? this.version,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  LocalProduct copyWithCompanion(LocalProductsCompanion data) {
    return LocalProduct(
      id: data.id.present ? data.id.value : this.id,
      companyId: data.companyId.present ? data.companyId.value : this.companyId,
      storeId: data.storeId.present ? data.storeId.value : this.storeId,
      categoryId:
          data.categoryId.present ? data.categoryId.value : this.categoryId,
      name: data.name.present ? data.name.value : this.name,
      sku: data.sku.present ? data.sku.value : this.sku,
      barcode: data.barcode.present ? data.barcode.value : this.barcode,
      unit: data.unit.present ? data.unit.value : this.unit,
      quantityScale: data.quantityScale.present
          ? data.quantityScale.value
          : this.quantityScale,
      salePriceCents: data.salePriceCents.present
          ? data.salePriceCents.value
          : this.salePriceCents,
      costPriceCents: data.costPriceCents.present
          ? data.costPriceCents.value
          : this.costPriceCents,
      stockQty: data.stockQty.present ? data.stockQty.value : this.stockQty,
      minStockQty:
          data.minStockQty.present ? data.minStockQty.value : this.minStockQty,
      needsStockReview: data.needsStockReview.present
          ? data.needsStockReview.value
          : this.needsStockReview,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      version: data.version.present ? data.version.value : this.version,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalProduct(')
          ..write('id: $id, ')
          ..write('companyId: $companyId, ')
          ..write('storeId: $storeId, ')
          ..write('categoryId: $categoryId, ')
          ..write('name: $name, ')
          ..write('sku: $sku, ')
          ..write('barcode: $barcode, ')
          ..write('unit: $unit, ')
          ..write('quantityScale: $quantityScale, ')
          ..write('salePriceCents: $salePriceCents, ')
          ..write('costPriceCents: $costPriceCents, ')
          ..write('stockQty: $stockQty, ')
          ..write('minStockQty: $minStockQty, ')
          ..write('needsStockReview: $needsStockReview, ')
          ..write('isActive: $isActive, ')
          ..write('version: $version, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      companyId,
      storeId,
      categoryId,
      name,
      sku,
      barcode,
      unit,
      quantityScale,
      salePriceCents,
      costPriceCents,
      stockQty,
      minStockQty,
      needsStockReview,
      isActive,
      version,
      createdAt,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalProduct &&
          other.id == this.id &&
          other.companyId == this.companyId &&
          other.storeId == this.storeId &&
          other.categoryId == this.categoryId &&
          other.name == this.name &&
          other.sku == this.sku &&
          other.barcode == this.barcode &&
          other.unit == this.unit &&
          other.quantityScale == this.quantityScale &&
          other.salePriceCents == this.salePriceCents &&
          other.costPriceCents == this.costPriceCents &&
          other.stockQty == this.stockQty &&
          other.minStockQty == this.minStockQty &&
          other.needsStockReview == this.needsStockReview &&
          other.isActive == this.isActive &&
          other.version == this.version &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class LocalProductsCompanion extends UpdateCompanion<LocalProduct> {
  final Value<String> id;
  final Value<String> companyId;
  final Value<String> storeId;
  final Value<String?> categoryId;
  final Value<String> name;
  final Value<String> sku;
  final Value<String?> barcode;
  final Value<String> unit;
  final Value<int> quantityScale;
  final Value<int> salePriceCents;
  final Value<int?> costPriceCents;
  final Value<int> stockQty;
  final Value<int?> minStockQty;
  final Value<bool> needsStockReview;
  final Value<bool> isActive;
  final Value<int> version;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const LocalProductsCompanion({
    this.id = const Value.absent(),
    this.companyId = const Value.absent(),
    this.storeId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.name = const Value.absent(),
    this.sku = const Value.absent(),
    this.barcode = const Value.absent(),
    this.unit = const Value.absent(),
    this.quantityScale = const Value.absent(),
    this.salePriceCents = const Value.absent(),
    this.costPriceCents = const Value.absent(),
    this.stockQty = const Value.absent(),
    this.minStockQty = const Value.absent(),
    this.needsStockReview = const Value.absent(),
    this.isActive = const Value.absent(),
    this.version = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalProductsCompanion.insert({
    required String id,
    required String companyId,
    required String storeId,
    this.categoryId = const Value.absent(),
    required String name,
    required String sku,
    this.barcode = const Value.absent(),
    this.unit = const Value.absent(),
    this.quantityScale = const Value.absent(),
    required int salePriceCents,
    this.costPriceCents = const Value.absent(),
    this.stockQty = const Value.absent(),
    this.minStockQty = const Value.absent(),
    this.needsStockReview = const Value.absent(),
    this.isActive = const Value.absent(),
    this.version = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        companyId = Value(companyId),
        storeId = Value(storeId),
        name = Value(name),
        sku = Value(sku),
        salePriceCents = Value(salePriceCents),
        createdAt = Value(createdAt),
        updatedAt = Value(updatedAt);
  static Insertable<LocalProduct> custom({
    Expression<String>? id,
    Expression<String>? companyId,
    Expression<String>? storeId,
    Expression<String>? categoryId,
    Expression<String>? name,
    Expression<String>? sku,
    Expression<String>? barcode,
    Expression<String>? unit,
    Expression<int>? quantityScale,
    Expression<int>? salePriceCents,
    Expression<int>? costPriceCents,
    Expression<int>? stockQty,
    Expression<int>? minStockQty,
    Expression<bool>? needsStockReview,
    Expression<bool>? isActive,
    Expression<int>? version,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (companyId != null) 'company_id': companyId,
      if (storeId != null) 'store_id': storeId,
      if (categoryId != null) 'category_id': categoryId,
      if (name != null) 'name': name,
      if (sku != null) 'sku': sku,
      if (barcode != null) 'barcode': barcode,
      if (unit != null) 'unit': unit,
      if (quantityScale != null) 'quantity_scale': quantityScale,
      if (salePriceCents != null) 'sale_price_cents': salePriceCents,
      if (costPriceCents != null) 'cost_price_cents': costPriceCents,
      if (stockQty != null) 'stock_qty': stockQty,
      if (minStockQty != null) 'min_stock_qty': minStockQty,
      if (needsStockReview != null) 'needs_stock_review': needsStockReview,
      if (isActive != null) 'is_active': isActive,
      if (version != null) 'version': version,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalProductsCompanion copyWith(
      {Value<String>? id,
      Value<String>? companyId,
      Value<String>? storeId,
      Value<String?>? categoryId,
      Value<String>? name,
      Value<String>? sku,
      Value<String?>? barcode,
      Value<String>? unit,
      Value<int>? quantityScale,
      Value<int>? salePriceCents,
      Value<int?>? costPriceCents,
      Value<int>? stockQty,
      Value<int?>? minStockQty,
      Value<bool>? needsStockReview,
      Value<bool>? isActive,
      Value<int>? version,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return LocalProductsCompanion(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      storeId: storeId ?? this.storeId,
      categoryId: categoryId ?? this.categoryId,
      name: name ?? this.name,
      sku: sku ?? this.sku,
      barcode: barcode ?? this.barcode,
      unit: unit ?? this.unit,
      quantityScale: quantityScale ?? this.quantityScale,
      salePriceCents: salePriceCents ?? this.salePriceCents,
      costPriceCents: costPriceCents ?? this.costPriceCents,
      stockQty: stockQty ?? this.stockQty,
      minStockQty: minStockQty ?? this.minStockQty,
      needsStockReview: needsStockReview ?? this.needsStockReview,
      isActive: isActive ?? this.isActive,
      version: version ?? this.version,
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
    if (companyId.present) {
      map['company_id'] = Variable<String>(companyId.value);
    }
    if (storeId.present) {
      map['store_id'] = Variable<String>(storeId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (sku.present) {
      map['sku'] = Variable<String>(sku.value);
    }
    if (barcode.present) {
      map['barcode'] = Variable<String>(barcode.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (quantityScale.present) {
      map['quantity_scale'] = Variable<int>(quantityScale.value);
    }
    if (salePriceCents.present) {
      map['sale_price_cents'] = Variable<int>(salePriceCents.value);
    }
    if (costPriceCents.present) {
      map['cost_price_cents'] = Variable<int>(costPriceCents.value);
    }
    if (stockQty.present) {
      map['stock_qty'] = Variable<int>(stockQty.value);
    }
    if (minStockQty.present) {
      map['min_stock_qty'] = Variable<int>(minStockQty.value);
    }
    if (needsStockReview.present) {
      map['needs_stock_review'] = Variable<bool>(needsStockReview.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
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
    return (StringBuffer('LocalProductsCompanion(')
          ..write('id: $id, ')
          ..write('companyId: $companyId, ')
          ..write('storeId: $storeId, ')
          ..write('categoryId: $categoryId, ')
          ..write('name: $name, ')
          ..write('sku: $sku, ')
          ..write('barcode: $barcode, ')
          ..write('unit: $unit, ')
          ..write('quantityScale: $quantityScale, ')
          ..write('salePriceCents: $salePriceCents, ')
          ..write('costPriceCents: $costPriceCents, ')
          ..write('stockQty: $stockQty, ')
          ..write('minStockQty: $minStockQty, ')
          ..write('needsStockReview: $needsStockReview, ')
          ..write('isActive: $isActive, ')
          ..write('version: $version, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalStockMovementsTable extends LocalStockMovements
    with TableInfo<$LocalStockMovementsTable, LocalStockMovement> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalStockMovementsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _companyIdMeta =
      const VerificationMeta('companyId');
  @override
  late final GeneratedColumn<String> companyId = GeneratedColumn<String>(
      'company_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _storeIdMeta =
      const VerificationMeta('storeId');
  @override
  late final GeneratedColumn<String> storeId = GeneratedColumn<String>(
      'store_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _productIdMeta =
      const VerificationMeta('productId');
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
      'product_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _saleIdMeta = const VerificationMeta('saleId');
  @override
  late final GeneratedColumn<String> saleId = GeneratedColumn<String>(
      'sale_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _saleItemIdMeta =
      const VerificationMeta('saleItemId');
  @override
  late final GeneratedColumn<String> saleItemId = GeneratedColumn<String>(
      'sale_item_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
      'type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _quantityDeltaMeta =
      const VerificationMeta('quantityDelta');
  @override
  late final GeneratedColumn<int> quantityDelta = GeneratedColumn<int>(
      'quantity_delta', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
      'reason', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _operationIdMeta =
      const VerificationMeta('operationId');
  @override
  late final GeneratedColumn<String> operationId = GeneratedColumn<String>(
      'operation_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        companyId,
        storeId,
        productId,
        saleId,
        saleItemId,
        type,
        quantityDelta,
        reason,
        operationId,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_stock_movements';
  @override
  VerificationContext validateIntegrity(Insertable<LocalStockMovement> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('company_id')) {
      context.handle(_companyIdMeta,
          companyId.isAcceptableOrUnknown(data['company_id']!, _companyIdMeta));
    } else if (isInserting) {
      context.missing(_companyIdMeta);
    }
    if (data.containsKey('store_id')) {
      context.handle(_storeIdMeta,
          storeId.isAcceptableOrUnknown(data['store_id']!, _storeIdMeta));
    } else if (isInserting) {
      context.missing(_storeIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(_productIdMeta,
          productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta));
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('sale_id')) {
      context.handle(_saleIdMeta,
          saleId.isAcceptableOrUnknown(data['sale_id']!, _saleIdMeta));
    }
    if (data.containsKey('sale_item_id')) {
      context.handle(
          _saleItemIdMeta,
          saleItemId.isAcceptableOrUnknown(
              data['sale_item_id']!, _saleItemIdMeta));
    }
    if (data.containsKey('type')) {
      context.handle(
          _typeMeta, type.isAcceptableOrUnknown(data['type']!, _typeMeta));
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('quantity_delta')) {
      context.handle(
          _quantityDeltaMeta,
          quantityDelta.isAcceptableOrUnknown(
              data['quantity_delta']!, _quantityDeltaMeta));
    } else if (isInserting) {
      context.missing(_quantityDeltaMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(_reasonMeta,
          reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta));
    }
    if (data.containsKey('operation_id')) {
      context.handle(
          _operationIdMeta,
          operationId.isAcceptableOrUnknown(
              data['operation_id']!, _operationIdMeta));
    } else if (isInserting) {
      context.missing(_operationIdMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalStockMovement map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalStockMovement(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      companyId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}company_id'])!,
      storeId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}store_id'])!,
      productId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}product_id'])!,
      saleId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sale_id']),
      saleItemId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sale_item_id']),
      type: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}type'])!,
      quantityDelta: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}quantity_delta'])!,
      reason: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}reason']),
      operationId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}operation_id'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $LocalStockMovementsTable createAlias(String alias) {
    return $LocalStockMovementsTable(attachedDatabase, alias);
  }
}

class LocalStockMovement extends DataClass
    implements Insertable<LocalStockMovement> {
  final String id;
  final String companyId;
  final String storeId;
  final String productId;
  final String? saleId;
  final String? saleItemId;
  final String type;
  final int quantityDelta;
  final String? reason;
  final String operationId;
  final DateTime createdAt;
  const LocalStockMovement(
      {required this.id,
      required this.companyId,
      required this.storeId,
      required this.productId,
      this.saleId,
      this.saleItemId,
      required this.type,
      required this.quantityDelta,
      this.reason,
      required this.operationId,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['company_id'] = Variable<String>(companyId);
    map['store_id'] = Variable<String>(storeId);
    map['product_id'] = Variable<String>(productId);
    if (!nullToAbsent || saleId != null) {
      map['sale_id'] = Variable<String>(saleId);
    }
    if (!nullToAbsent || saleItemId != null) {
      map['sale_item_id'] = Variable<String>(saleItemId);
    }
    map['type'] = Variable<String>(type);
    map['quantity_delta'] = Variable<int>(quantityDelta);
    if (!nullToAbsent || reason != null) {
      map['reason'] = Variable<String>(reason);
    }
    map['operation_id'] = Variable<String>(operationId);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  LocalStockMovementsCompanion toCompanion(bool nullToAbsent) {
    return LocalStockMovementsCompanion(
      id: Value(id),
      companyId: Value(companyId),
      storeId: Value(storeId),
      productId: Value(productId),
      saleId:
          saleId == null && nullToAbsent ? const Value.absent() : Value(saleId),
      saleItemId: saleItemId == null && nullToAbsent
          ? const Value.absent()
          : Value(saleItemId),
      type: Value(type),
      quantityDelta: Value(quantityDelta),
      reason:
          reason == null && nullToAbsent ? const Value.absent() : Value(reason),
      operationId: Value(operationId),
      createdAt: Value(createdAt),
    );
  }

  factory LocalStockMovement.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalStockMovement(
      id: serializer.fromJson<String>(json['id']),
      companyId: serializer.fromJson<String>(json['companyId']),
      storeId: serializer.fromJson<String>(json['storeId']),
      productId: serializer.fromJson<String>(json['productId']),
      saleId: serializer.fromJson<String?>(json['saleId']),
      saleItemId: serializer.fromJson<String?>(json['saleItemId']),
      type: serializer.fromJson<String>(json['type']),
      quantityDelta: serializer.fromJson<int>(json['quantityDelta']),
      reason: serializer.fromJson<String?>(json['reason']),
      operationId: serializer.fromJson<String>(json['operationId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'companyId': serializer.toJson<String>(companyId),
      'storeId': serializer.toJson<String>(storeId),
      'productId': serializer.toJson<String>(productId),
      'saleId': serializer.toJson<String?>(saleId),
      'saleItemId': serializer.toJson<String?>(saleItemId),
      'type': serializer.toJson<String>(type),
      'quantityDelta': serializer.toJson<int>(quantityDelta),
      'reason': serializer.toJson<String?>(reason),
      'operationId': serializer.toJson<String>(operationId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  LocalStockMovement copyWith(
          {String? id,
          String? companyId,
          String? storeId,
          String? productId,
          Value<String?> saleId = const Value.absent(),
          Value<String?> saleItemId = const Value.absent(),
          String? type,
          int? quantityDelta,
          Value<String?> reason = const Value.absent(),
          String? operationId,
          DateTime? createdAt}) =>
      LocalStockMovement(
        id: id ?? this.id,
        companyId: companyId ?? this.companyId,
        storeId: storeId ?? this.storeId,
        productId: productId ?? this.productId,
        saleId: saleId.present ? saleId.value : this.saleId,
        saleItemId: saleItemId.present ? saleItemId.value : this.saleItemId,
        type: type ?? this.type,
        quantityDelta: quantityDelta ?? this.quantityDelta,
        reason: reason.present ? reason.value : this.reason,
        operationId: operationId ?? this.operationId,
        createdAt: createdAt ?? this.createdAt,
      );
  LocalStockMovement copyWithCompanion(LocalStockMovementsCompanion data) {
    return LocalStockMovement(
      id: data.id.present ? data.id.value : this.id,
      companyId: data.companyId.present ? data.companyId.value : this.companyId,
      storeId: data.storeId.present ? data.storeId.value : this.storeId,
      productId: data.productId.present ? data.productId.value : this.productId,
      saleId: data.saleId.present ? data.saleId.value : this.saleId,
      saleItemId:
          data.saleItemId.present ? data.saleItemId.value : this.saleItemId,
      type: data.type.present ? data.type.value : this.type,
      quantityDelta: data.quantityDelta.present
          ? data.quantityDelta.value
          : this.quantityDelta,
      reason: data.reason.present ? data.reason.value : this.reason,
      operationId:
          data.operationId.present ? data.operationId.value : this.operationId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalStockMovement(')
          ..write('id: $id, ')
          ..write('companyId: $companyId, ')
          ..write('storeId: $storeId, ')
          ..write('productId: $productId, ')
          ..write('saleId: $saleId, ')
          ..write('saleItemId: $saleItemId, ')
          ..write('type: $type, ')
          ..write('quantityDelta: $quantityDelta, ')
          ..write('reason: $reason, ')
          ..write('operationId: $operationId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, companyId, storeId, productId, saleId,
      saleItemId, type, quantityDelta, reason, operationId, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalStockMovement &&
          other.id == this.id &&
          other.companyId == this.companyId &&
          other.storeId == this.storeId &&
          other.productId == this.productId &&
          other.saleId == this.saleId &&
          other.saleItemId == this.saleItemId &&
          other.type == this.type &&
          other.quantityDelta == this.quantityDelta &&
          other.reason == this.reason &&
          other.operationId == this.operationId &&
          other.createdAt == this.createdAt);
}

class LocalStockMovementsCompanion extends UpdateCompanion<LocalStockMovement> {
  final Value<String> id;
  final Value<String> companyId;
  final Value<String> storeId;
  final Value<String> productId;
  final Value<String?> saleId;
  final Value<String?> saleItemId;
  final Value<String> type;
  final Value<int> quantityDelta;
  final Value<String?> reason;
  final Value<String> operationId;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const LocalStockMovementsCompanion({
    this.id = const Value.absent(),
    this.companyId = const Value.absent(),
    this.storeId = const Value.absent(),
    this.productId = const Value.absent(),
    this.saleId = const Value.absent(),
    this.saleItemId = const Value.absent(),
    this.type = const Value.absent(),
    this.quantityDelta = const Value.absent(),
    this.reason = const Value.absent(),
    this.operationId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalStockMovementsCompanion.insert({
    required String id,
    required String companyId,
    required String storeId,
    required String productId,
    this.saleId = const Value.absent(),
    this.saleItemId = const Value.absent(),
    required String type,
    required int quantityDelta,
    this.reason = const Value.absent(),
    required String operationId,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        companyId = Value(companyId),
        storeId = Value(storeId),
        productId = Value(productId),
        type = Value(type),
        quantityDelta = Value(quantityDelta),
        operationId = Value(operationId),
        createdAt = Value(createdAt);
  static Insertable<LocalStockMovement> custom({
    Expression<String>? id,
    Expression<String>? companyId,
    Expression<String>? storeId,
    Expression<String>? productId,
    Expression<String>? saleId,
    Expression<String>? saleItemId,
    Expression<String>? type,
    Expression<int>? quantityDelta,
    Expression<String>? reason,
    Expression<String>? operationId,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (companyId != null) 'company_id': companyId,
      if (storeId != null) 'store_id': storeId,
      if (productId != null) 'product_id': productId,
      if (saleId != null) 'sale_id': saleId,
      if (saleItemId != null) 'sale_item_id': saleItemId,
      if (type != null) 'type': type,
      if (quantityDelta != null) 'quantity_delta': quantityDelta,
      if (reason != null) 'reason': reason,
      if (operationId != null) 'operation_id': operationId,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalStockMovementsCompanion copyWith(
      {Value<String>? id,
      Value<String>? companyId,
      Value<String>? storeId,
      Value<String>? productId,
      Value<String?>? saleId,
      Value<String?>? saleItemId,
      Value<String>? type,
      Value<int>? quantityDelta,
      Value<String?>? reason,
      Value<String>? operationId,
      Value<DateTime>? createdAt,
      Value<int>? rowid}) {
    return LocalStockMovementsCompanion(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      storeId: storeId ?? this.storeId,
      productId: productId ?? this.productId,
      saleId: saleId ?? this.saleId,
      saleItemId: saleItemId ?? this.saleItemId,
      type: type ?? this.type,
      quantityDelta: quantityDelta ?? this.quantityDelta,
      reason: reason ?? this.reason,
      operationId: operationId ?? this.operationId,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (companyId.present) {
      map['company_id'] = Variable<String>(companyId.value);
    }
    if (storeId.present) {
      map['store_id'] = Variable<String>(storeId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (saleId.present) {
      map['sale_id'] = Variable<String>(saleId.value);
    }
    if (saleItemId.present) {
      map['sale_item_id'] = Variable<String>(saleItemId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (quantityDelta.present) {
      map['quantity_delta'] = Variable<int>(quantityDelta.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (operationId.present) {
      map['operation_id'] = Variable<String>(operationId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalStockMovementsCompanion(')
          ..write('id: $id, ')
          ..write('companyId: $companyId, ')
          ..write('storeId: $storeId, ')
          ..write('productId: $productId, ')
          ..write('saleId: $saleId, ')
          ..write('saleItemId: $saleItemId, ')
          ..write('type: $type, ')
          ..write('quantityDelta: $quantityDelta, ')
          ..write('reason: $reason, ')
          ..write('operationId: $operationId, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalSalesTable extends LocalSales
    with TableInfo<$LocalSalesTable, LocalSale> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalSalesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _companyIdMeta =
      const VerificationMeta('companyId');
  @override
  late final GeneratedColumn<String> companyId = GeneratedColumn<String>(
      'company_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _storeIdMeta =
      const VerificationMeta('storeId');
  @override
  late final GeneratedColumn<String> storeId = GeneratedColumn<String>(
      'store_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _createdByUserIdMeta =
      const VerificationMeta('createdByUserId');
  @override
  late final GeneratedColumn<String> createdByUserId = GeneratedColumn<String>(
      'created_by_user_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _createdByUserNameMeta =
      const VerificationMeta('createdByUserName');
  @override
  late final GeneratedColumn<String> createdByUserName =
      GeneratedColumn<String>('created_by_user_name', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _folioMeta = const VerificationMeta('folio');
  @override
  late final GeneratedColumn<String> folio = GeneratedColumn<String>(
      'folio', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('completed'));
  static const VerificationMeta _paymentMethodMeta =
      const VerificationMeta('paymentMethod');
  @override
  late final GeneratedColumn<String> paymentMethod = GeneratedColumn<String>(
      'payment_method', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('cash'));
  static const VerificationMeta _totalCentsMeta =
      const VerificationMeta('totalCents');
  @override
  late final GeneratedColumn<int> totalCents = GeneratedColumn<int>(
      'total_cents', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
      'notes', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _cancellationReasonMeta =
      const VerificationMeta('cancellationReason');
  @override
  late final GeneratedColumn<String> cancellationReason =
      GeneratedColumn<String>('cancellation_reason', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _operationIdMeta =
      const VerificationMeta('operationId');
  @override
  late final GeneratedColumn<String> operationId = GeneratedColumn<String>(
      'operation_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _cancelledAtMeta =
      const VerificationMeta('cancelledAt');
  @override
  late final GeneratedColumn<DateTime> cancelledAt = GeneratedColumn<DateTime>(
      'cancelled_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _syncedAtMeta =
      const VerificationMeta('syncedAt');
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
      'synced_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        companyId,
        storeId,
        createdByUserId,
        createdByUserName,
        folio,
        status,
        paymentMethod,
        totalCents,
        notes,
        cancellationReason,
        operationId,
        createdAt,
        cancelledAt,
        syncedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_sales';
  @override
  VerificationContext validateIntegrity(Insertable<LocalSale> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('company_id')) {
      context.handle(_companyIdMeta,
          companyId.isAcceptableOrUnknown(data['company_id']!, _companyIdMeta));
    } else if (isInserting) {
      context.missing(_companyIdMeta);
    }
    if (data.containsKey('store_id')) {
      context.handle(_storeIdMeta,
          storeId.isAcceptableOrUnknown(data['store_id']!, _storeIdMeta));
    } else if (isInserting) {
      context.missing(_storeIdMeta);
    }
    if (data.containsKey('created_by_user_id')) {
      context.handle(
          _createdByUserIdMeta,
          createdByUserId.isAcceptableOrUnknown(
              data['created_by_user_id']!, _createdByUserIdMeta));
    } else if (isInserting) {
      context.missing(_createdByUserIdMeta);
    }
    if (data.containsKey('created_by_user_name')) {
      context.handle(
          _createdByUserNameMeta,
          createdByUserName.isAcceptableOrUnknown(
              data['created_by_user_name']!, _createdByUserNameMeta));
    }
    if (data.containsKey('folio')) {
      context.handle(
          _folioMeta, folio.isAcceptableOrUnknown(data['folio']!, _folioMeta));
    } else if (isInserting) {
      context.missing(_folioMeta);
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('payment_method')) {
      context.handle(
          _paymentMethodMeta,
          paymentMethod.isAcceptableOrUnknown(
              data['payment_method']!, _paymentMethodMeta));
    }
    if (data.containsKey('total_cents')) {
      context.handle(
          _totalCentsMeta,
          totalCents.isAcceptableOrUnknown(
              data['total_cents']!, _totalCentsMeta));
    } else if (isInserting) {
      context.missing(_totalCentsMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(
          _notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('cancellation_reason')) {
      context.handle(
          _cancellationReasonMeta,
          cancellationReason.isAcceptableOrUnknown(
              data['cancellation_reason']!, _cancellationReasonMeta));
    }
    if (data.containsKey('operation_id')) {
      context.handle(
          _operationIdMeta,
          operationId.isAcceptableOrUnknown(
              data['operation_id']!, _operationIdMeta));
    } else if (isInserting) {
      context.missing(_operationIdMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('cancelled_at')) {
      context.handle(
          _cancelledAtMeta,
          cancelledAt.isAcceptableOrUnknown(
              data['cancelled_at']!, _cancelledAtMeta));
    }
    if (data.containsKey('synced_at')) {
      context.handle(_syncedAtMeta,
          syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalSale map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalSale(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      companyId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}company_id'])!,
      storeId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}store_id'])!,
      createdByUserId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}created_by_user_id'])!,
      createdByUserName: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}created_by_user_name']),
      folio: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}folio'])!,
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      paymentMethod: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}payment_method'])!,
      totalCents: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}total_cents'])!,
      notes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}notes']),
      cancellationReason: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}cancellation_reason']),
      operationId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}operation_id'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      cancelledAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}cancelled_at']),
      syncedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}synced_at']),
    );
  }

  @override
  $LocalSalesTable createAlias(String alias) {
    return $LocalSalesTable(attachedDatabase, alias);
  }
}

class LocalSale extends DataClass implements Insertable<LocalSale> {
  final String id;
  final String companyId;
  final String storeId;
  final String createdByUserId;
  final String? createdByUserName;
  final String folio;
  final String status;
  final String paymentMethod;
  final int totalCents;
  final String? notes;
  final String? cancellationReason;
  final String operationId;
  final DateTime createdAt;
  final DateTime? cancelledAt;
  final DateTime? syncedAt;
  const LocalSale(
      {required this.id,
      required this.companyId,
      required this.storeId,
      required this.createdByUserId,
      this.createdByUserName,
      required this.folio,
      required this.status,
      required this.paymentMethod,
      required this.totalCents,
      this.notes,
      this.cancellationReason,
      required this.operationId,
      required this.createdAt,
      this.cancelledAt,
      this.syncedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['company_id'] = Variable<String>(companyId);
    map['store_id'] = Variable<String>(storeId);
    map['created_by_user_id'] = Variable<String>(createdByUserId);
    if (!nullToAbsent || createdByUserName != null) {
      map['created_by_user_name'] = Variable<String>(createdByUserName);
    }
    map['folio'] = Variable<String>(folio);
    map['status'] = Variable<String>(status);
    map['payment_method'] = Variable<String>(paymentMethod);
    map['total_cents'] = Variable<int>(totalCents);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || cancellationReason != null) {
      map['cancellation_reason'] = Variable<String>(cancellationReason);
    }
    map['operation_id'] = Variable<String>(operationId);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || cancelledAt != null) {
      map['cancelled_at'] = Variable<DateTime>(cancelledAt);
    }
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<DateTime>(syncedAt);
    }
    return map;
  }

  LocalSalesCompanion toCompanion(bool nullToAbsent) {
    return LocalSalesCompanion(
      id: Value(id),
      companyId: Value(companyId),
      storeId: Value(storeId),
      createdByUserId: Value(createdByUserId),
      createdByUserName: createdByUserName == null && nullToAbsent
          ? const Value.absent()
          : Value(createdByUserName),
      folio: Value(folio),
      status: Value(status),
      paymentMethod: Value(paymentMethod),
      totalCents: Value(totalCents),
      notes:
          notes == null && nullToAbsent ? const Value.absent() : Value(notes),
      cancellationReason: cancellationReason == null && nullToAbsent
          ? const Value.absent()
          : Value(cancellationReason),
      operationId: Value(operationId),
      createdAt: Value(createdAt),
      cancelledAt: cancelledAt == null && nullToAbsent
          ? const Value.absent()
          : Value(cancelledAt),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
    );
  }

  factory LocalSale.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalSale(
      id: serializer.fromJson<String>(json['id']),
      companyId: serializer.fromJson<String>(json['companyId']),
      storeId: serializer.fromJson<String>(json['storeId']),
      createdByUserId: serializer.fromJson<String>(json['createdByUserId']),
      createdByUserName:
          serializer.fromJson<String?>(json['createdByUserName']),
      folio: serializer.fromJson<String>(json['folio']),
      status: serializer.fromJson<String>(json['status']),
      paymentMethod: serializer.fromJson<String>(json['paymentMethod']),
      totalCents: serializer.fromJson<int>(json['totalCents']),
      notes: serializer.fromJson<String?>(json['notes']),
      cancellationReason:
          serializer.fromJson<String?>(json['cancellationReason']),
      operationId: serializer.fromJson<String>(json['operationId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      cancelledAt: serializer.fromJson<DateTime?>(json['cancelledAt']),
      syncedAt: serializer.fromJson<DateTime?>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'companyId': serializer.toJson<String>(companyId),
      'storeId': serializer.toJson<String>(storeId),
      'createdByUserId': serializer.toJson<String>(createdByUserId),
      'createdByUserName': serializer.toJson<String?>(createdByUserName),
      'folio': serializer.toJson<String>(folio),
      'status': serializer.toJson<String>(status),
      'paymentMethod': serializer.toJson<String>(paymentMethod),
      'totalCents': serializer.toJson<int>(totalCents),
      'notes': serializer.toJson<String?>(notes),
      'cancellationReason': serializer.toJson<String?>(cancellationReason),
      'operationId': serializer.toJson<String>(operationId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'cancelledAt': serializer.toJson<DateTime?>(cancelledAt),
      'syncedAt': serializer.toJson<DateTime?>(syncedAt),
    };
  }

  LocalSale copyWith(
          {String? id,
          String? companyId,
          String? storeId,
          String? createdByUserId,
          Value<String?> createdByUserName = const Value.absent(),
          String? folio,
          String? status,
          String? paymentMethod,
          int? totalCents,
          Value<String?> notes = const Value.absent(),
          Value<String?> cancellationReason = const Value.absent(),
          String? operationId,
          DateTime? createdAt,
          Value<DateTime?> cancelledAt = const Value.absent(),
          Value<DateTime?> syncedAt = const Value.absent()}) =>
      LocalSale(
        id: id ?? this.id,
        companyId: companyId ?? this.companyId,
        storeId: storeId ?? this.storeId,
        createdByUserId: createdByUserId ?? this.createdByUserId,
        createdByUserName: createdByUserName.present
            ? createdByUserName.value
            : this.createdByUserName,
        folio: folio ?? this.folio,
        status: status ?? this.status,
        paymentMethod: paymentMethod ?? this.paymentMethod,
        totalCents: totalCents ?? this.totalCents,
        notes: notes.present ? notes.value : this.notes,
        cancellationReason: cancellationReason.present
            ? cancellationReason.value
            : this.cancellationReason,
        operationId: operationId ?? this.operationId,
        createdAt: createdAt ?? this.createdAt,
        cancelledAt: cancelledAt.present ? cancelledAt.value : this.cancelledAt,
        syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
      );
  LocalSale copyWithCompanion(LocalSalesCompanion data) {
    return LocalSale(
      id: data.id.present ? data.id.value : this.id,
      companyId: data.companyId.present ? data.companyId.value : this.companyId,
      storeId: data.storeId.present ? data.storeId.value : this.storeId,
      createdByUserId: data.createdByUserId.present
          ? data.createdByUserId.value
          : this.createdByUserId,
      createdByUserName: data.createdByUserName.present
          ? data.createdByUserName.value
          : this.createdByUserName,
      folio: data.folio.present ? data.folio.value : this.folio,
      status: data.status.present ? data.status.value : this.status,
      paymentMethod: data.paymentMethod.present
          ? data.paymentMethod.value
          : this.paymentMethod,
      totalCents:
          data.totalCents.present ? data.totalCents.value : this.totalCents,
      notes: data.notes.present ? data.notes.value : this.notes,
      cancellationReason: data.cancellationReason.present
          ? data.cancellationReason.value
          : this.cancellationReason,
      operationId:
          data.operationId.present ? data.operationId.value : this.operationId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      cancelledAt:
          data.cancelledAt.present ? data.cancelledAt.value : this.cancelledAt,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalSale(')
          ..write('id: $id, ')
          ..write('companyId: $companyId, ')
          ..write('storeId: $storeId, ')
          ..write('createdByUserId: $createdByUserId, ')
          ..write('createdByUserName: $createdByUserName, ')
          ..write('folio: $folio, ')
          ..write('status: $status, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('totalCents: $totalCents, ')
          ..write('notes: $notes, ')
          ..write('cancellationReason: $cancellationReason, ')
          ..write('operationId: $operationId, ')
          ..write('createdAt: $createdAt, ')
          ..write('cancelledAt: $cancelledAt, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      companyId,
      storeId,
      createdByUserId,
      createdByUserName,
      folio,
      status,
      paymentMethod,
      totalCents,
      notes,
      cancellationReason,
      operationId,
      createdAt,
      cancelledAt,
      syncedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalSale &&
          other.id == this.id &&
          other.companyId == this.companyId &&
          other.storeId == this.storeId &&
          other.createdByUserId == this.createdByUserId &&
          other.createdByUserName == this.createdByUserName &&
          other.folio == this.folio &&
          other.status == this.status &&
          other.paymentMethod == this.paymentMethod &&
          other.totalCents == this.totalCents &&
          other.notes == this.notes &&
          other.cancellationReason == this.cancellationReason &&
          other.operationId == this.operationId &&
          other.createdAt == this.createdAt &&
          other.cancelledAt == this.cancelledAt &&
          other.syncedAt == this.syncedAt);
}

class LocalSalesCompanion extends UpdateCompanion<LocalSale> {
  final Value<String> id;
  final Value<String> companyId;
  final Value<String> storeId;
  final Value<String> createdByUserId;
  final Value<String?> createdByUserName;
  final Value<String> folio;
  final Value<String> status;
  final Value<String> paymentMethod;
  final Value<int> totalCents;
  final Value<String?> notes;
  final Value<String?> cancellationReason;
  final Value<String> operationId;
  final Value<DateTime> createdAt;
  final Value<DateTime?> cancelledAt;
  final Value<DateTime?> syncedAt;
  final Value<int> rowid;
  const LocalSalesCompanion({
    this.id = const Value.absent(),
    this.companyId = const Value.absent(),
    this.storeId = const Value.absent(),
    this.createdByUserId = const Value.absent(),
    this.createdByUserName = const Value.absent(),
    this.folio = const Value.absent(),
    this.status = const Value.absent(),
    this.paymentMethod = const Value.absent(),
    this.totalCents = const Value.absent(),
    this.notes = const Value.absent(),
    this.cancellationReason = const Value.absent(),
    this.operationId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.cancelledAt = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalSalesCompanion.insert({
    required String id,
    required String companyId,
    required String storeId,
    required String createdByUserId,
    this.createdByUserName = const Value.absent(),
    required String folio,
    this.status = const Value.absent(),
    this.paymentMethod = const Value.absent(),
    required int totalCents,
    this.notes = const Value.absent(),
    this.cancellationReason = const Value.absent(),
    required String operationId,
    required DateTime createdAt,
    this.cancelledAt = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        companyId = Value(companyId),
        storeId = Value(storeId),
        createdByUserId = Value(createdByUserId),
        folio = Value(folio),
        totalCents = Value(totalCents),
        operationId = Value(operationId),
        createdAt = Value(createdAt);
  static Insertable<LocalSale> custom({
    Expression<String>? id,
    Expression<String>? companyId,
    Expression<String>? storeId,
    Expression<String>? createdByUserId,
    Expression<String>? createdByUserName,
    Expression<String>? folio,
    Expression<String>? status,
    Expression<String>? paymentMethod,
    Expression<int>? totalCents,
    Expression<String>? notes,
    Expression<String>? cancellationReason,
    Expression<String>? operationId,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? cancelledAt,
    Expression<DateTime>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (companyId != null) 'company_id': companyId,
      if (storeId != null) 'store_id': storeId,
      if (createdByUserId != null) 'created_by_user_id': createdByUserId,
      if (createdByUserName != null) 'created_by_user_name': createdByUserName,
      if (folio != null) 'folio': folio,
      if (status != null) 'status': status,
      if (paymentMethod != null) 'payment_method': paymentMethod,
      if (totalCents != null) 'total_cents': totalCents,
      if (notes != null) 'notes': notes,
      if (cancellationReason != null) 'cancellation_reason': cancellationReason,
      if (operationId != null) 'operation_id': operationId,
      if (createdAt != null) 'created_at': createdAt,
      if (cancelledAt != null) 'cancelled_at': cancelledAt,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalSalesCompanion copyWith(
      {Value<String>? id,
      Value<String>? companyId,
      Value<String>? storeId,
      Value<String>? createdByUserId,
      Value<String?>? createdByUserName,
      Value<String>? folio,
      Value<String>? status,
      Value<String>? paymentMethod,
      Value<int>? totalCents,
      Value<String?>? notes,
      Value<String?>? cancellationReason,
      Value<String>? operationId,
      Value<DateTime>? createdAt,
      Value<DateTime?>? cancelledAt,
      Value<DateTime?>? syncedAt,
      Value<int>? rowid}) {
    return LocalSalesCompanion(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      storeId: storeId ?? this.storeId,
      createdByUserId: createdByUserId ?? this.createdByUserId,
      createdByUserName: createdByUserName ?? this.createdByUserName,
      folio: folio ?? this.folio,
      status: status ?? this.status,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      totalCents: totalCents ?? this.totalCents,
      notes: notes ?? this.notes,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      operationId: operationId ?? this.operationId,
      createdAt: createdAt ?? this.createdAt,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (companyId.present) {
      map['company_id'] = Variable<String>(companyId.value);
    }
    if (storeId.present) {
      map['store_id'] = Variable<String>(storeId.value);
    }
    if (createdByUserId.present) {
      map['created_by_user_id'] = Variable<String>(createdByUserId.value);
    }
    if (createdByUserName.present) {
      map['created_by_user_name'] = Variable<String>(createdByUserName.value);
    }
    if (folio.present) {
      map['folio'] = Variable<String>(folio.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (paymentMethod.present) {
      map['payment_method'] = Variable<String>(paymentMethod.value);
    }
    if (totalCents.present) {
      map['total_cents'] = Variable<int>(totalCents.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (cancellationReason.present) {
      map['cancellation_reason'] = Variable<String>(cancellationReason.value);
    }
    if (operationId.present) {
      map['operation_id'] = Variable<String>(operationId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (cancelledAt.present) {
      map['cancelled_at'] = Variable<DateTime>(cancelledAt.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalSalesCompanion(')
          ..write('id: $id, ')
          ..write('companyId: $companyId, ')
          ..write('storeId: $storeId, ')
          ..write('createdByUserId: $createdByUserId, ')
          ..write('createdByUserName: $createdByUserName, ')
          ..write('folio: $folio, ')
          ..write('status: $status, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('totalCents: $totalCents, ')
          ..write('notes: $notes, ')
          ..write('cancellationReason: $cancellationReason, ')
          ..write('operationId: $operationId, ')
          ..write('createdAt: $createdAt, ')
          ..write('cancelledAt: $cancelledAt, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalSaleItemsTable extends LocalSaleItems
    with TableInfo<$LocalSaleItemsTable, LocalSaleItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalSaleItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _companyIdMeta =
      const VerificationMeta('companyId');
  @override
  late final GeneratedColumn<String> companyId = GeneratedColumn<String>(
      'company_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _storeIdMeta =
      const VerificationMeta('storeId');
  @override
  late final GeneratedColumn<String> storeId = GeneratedColumn<String>(
      'store_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _saleIdMeta = const VerificationMeta('saleId');
  @override
  late final GeneratedColumn<String> saleId = GeneratedColumn<String>(
      'sale_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _productIdMeta =
      const VerificationMeta('productId');
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
      'product_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _productNameSnapshotMeta =
      const VerificationMeta('productNameSnapshot');
  @override
  late final GeneratedColumn<String> productNameSnapshot =
      GeneratedColumn<String>('product_name_snapshot', aliasedName, false,
          type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _skuSnapshotMeta =
      const VerificationMeta('skuSnapshot');
  @override
  late final GeneratedColumn<String> skuSnapshot = GeneratedColumn<String>(
      'sku_snapshot', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _unitSnapshotMeta =
      const VerificationMeta('unitSnapshot');
  @override
  late final GeneratedColumn<String> unitSnapshot = GeneratedColumn<String>(
      'unit_snapshot', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _quantityMeta =
      const VerificationMeta('quantity');
  @override
  late final GeneratedColumn<int> quantity = GeneratedColumn<int>(
      'quantity', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _quantityScaleMeta =
      const VerificationMeta('quantityScale');
  @override
  late final GeneratedColumn<int> quantityScale = GeneratedColumn<int>(
      'quantity_scale', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _unitPriceCentsMeta =
      const VerificationMeta('unitPriceCents');
  @override
  late final GeneratedColumn<int> unitPriceCents = GeneratedColumn<int>(
      'unit_price_cents', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _unitCostCentsMeta =
      const VerificationMeta('unitCostCents');
  @override
  late final GeneratedColumn<int> unitCostCents = GeneratedColumn<int>(
      'unit_cost_cents', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _subtotalCentsMeta =
      const VerificationMeta('subtotalCents');
  @override
  late final GeneratedColumn<int> subtotalCents = GeneratedColumn<int>(
      'subtotal_cents', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        companyId,
        storeId,
        saleId,
        productId,
        productNameSnapshot,
        skuSnapshot,
        unitSnapshot,
        quantity,
        quantityScale,
        unitPriceCents,
        unitCostCents,
        subtotalCents
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_sale_items';
  @override
  VerificationContext validateIntegrity(Insertable<LocalSaleItem> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('company_id')) {
      context.handle(_companyIdMeta,
          companyId.isAcceptableOrUnknown(data['company_id']!, _companyIdMeta));
    } else if (isInserting) {
      context.missing(_companyIdMeta);
    }
    if (data.containsKey('store_id')) {
      context.handle(_storeIdMeta,
          storeId.isAcceptableOrUnknown(data['store_id']!, _storeIdMeta));
    } else if (isInserting) {
      context.missing(_storeIdMeta);
    }
    if (data.containsKey('sale_id')) {
      context.handle(_saleIdMeta,
          saleId.isAcceptableOrUnknown(data['sale_id']!, _saleIdMeta));
    } else if (isInserting) {
      context.missing(_saleIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(_productIdMeta,
          productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta));
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('product_name_snapshot')) {
      context.handle(
          _productNameSnapshotMeta,
          productNameSnapshot.isAcceptableOrUnknown(
              data['product_name_snapshot']!, _productNameSnapshotMeta));
    } else if (isInserting) {
      context.missing(_productNameSnapshotMeta);
    }
    if (data.containsKey('sku_snapshot')) {
      context.handle(
          _skuSnapshotMeta,
          skuSnapshot.isAcceptableOrUnknown(
              data['sku_snapshot']!, _skuSnapshotMeta));
    } else if (isInserting) {
      context.missing(_skuSnapshotMeta);
    }
    if (data.containsKey('unit_snapshot')) {
      context.handle(
          _unitSnapshotMeta,
          unitSnapshot.isAcceptableOrUnknown(
              data['unit_snapshot']!, _unitSnapshotMeta));
    } else if (isInserting) {
      context.missing(_unitSnapshotMeta);
    }
    if (data.containsKey('quantity')) {
      context.handle(_quantityMeta,
          quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta));
    } else if (isInserting) {
      context.missing(_quantityMeta);
    }
    if (data.containsKey('quantity_scale')) {
      context.handle(
          _quantityScaleMeta,
          quantityScale.isAcceptableOrUnknown(
              data['quantity_scale']!, _quantityScaleMeta));
    }
    if (data.containsKey('unit_price_cents')) {
      context.handle(
          _unitPriceCentsMeta,
          unitPriceCents.isAcceptableOrUnknown(
              data['unit_price_cents']!, _unitPriceCentsMeta));
    } else if (isInserting) {
      context.missing(_unitPriceCentsMeta);
    }
    if (data.containsKey('unit_cost_cents')) {
      context.handle(
          _unitCostCentsMeta,
          unitCostCents.isAcceptableOrUnknown(
              data['unit_cost_cents']!, _unitCostCentsMeta));
    }
    if (data.containsKey('subtotal_cents')) {
      context.handle(
          _subtotalCentsMeta,
          subtotalCents.isAcceptableOrUnknown(
              data['subtotal_cents']!, _subtotalCentsMeta));
    } else if (isInserting) {
      context.missing(_subtotalCentsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalSaleItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalSaleItem(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      companyId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}company_id'])!,
      storeId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}store_id'])!,
      saleId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sale_id'])!,
      productId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}product_id'])!,
      productNameSnapshot: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}product_name_snapshot'])!,
      skuSnapshot: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sku_snapshot'])!,
      unitSnapshot: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}unit_snapshot'])!,
      quantity: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}quantity'])!,
      quantityScale: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}quantity_scale'])!,
      unitPriceCents: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}unit_price_cents'])!,
      unitCostCents: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}unit_cost_cents']),
      subtotalCents: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}subtotal_cents'])!,
    );
  }

  @override
  $LocalSaleItemsTable createAlias(String alias) {
    return $LocalSaleItemsTable(attachedDatabase, alias);
  }
}

class LocalSaleItem extends DataClass implements Insertable<LocalSaleItem> {
  final String id;
  final String companyId;
  final String storeId;
  final String saleId;
  final String productId;
  final String productNameSnapshot;
  final String skuSnapshot;
  final String unitSnapshot;
  final int quantity;
  final int quantityScale;
  final int unitPriceCents;
  final int? unitCostCents;
  final int subtotalCents;
  const LocalSaleItem(
      {required this.id,
      required this.companyId,
      required this.storeId,
      required this.saleId,
      required this.productId,
      required this.productNameSnapshot,
      required this.skuSnapshot,
      required this.unitSnapshot,
      required this.quantity,
      required this.quantityScale,
      required this.unitPriceCents,
      this.unitCostCents,
      required this.subtotalCents});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['company_id'] = Variable<String>(companyId);
    map['store_id'] = Variable<String>(storeId);
    map['sale_id'] = Variable<String>(saleId);
    map['product_id'] = Variable<String>(productId);
    map['product_name_snapshot'] = Variable<String>(productNameSnapshot);
    map['sku_snapshot'] = Variable<String>(skuSnapshot);
    map['unit_snapshot'] = Variable<String>(unitSnapshot);
    map['quantity'] = Variable<int>(quantity);
    map['quantity_scale'] = Variable<int>(quantityScale);
    map['unit_price_cents'] = Variable<int>(unitPriceCents);
    if (!nullToAbsent || unitCostCents != null) {
      map['unit_cost_cents'] = Variable<int>(unitCostCents);
    }
    map['subtotal_cents'] = Variable<int>(subtotalCents);
    return map;
  }

  LocalSaleItemsCompanion toCompanion(bool nullToAbsent) {
    return LocalSaleItemsCompanion(
      id: Value(id),
      companyId: Value(companyId),
      storeId: Value(storeId),
      saleId: Value(saleId),
      productId: Value(productId),
      productNameSnapshot: Value(productNameSnapshot),
      skuSnapshot: Value(skuSnapshot),
      unitSnapshot: Value(unitSnapshot),
      quantity: Value(quantity),
      quantityScale: Value(quantityScale),
      unitPriceCents: Value(unitPriceCents),
      unitCostCents: unitCostCents == null && nullToAbsent
          ? const Value.absent()
          : Value(unitCostCents),
      subtotalCents: Value(subtotalCents),
    );
  }

  factory LocalSaleItem.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalSaleItem(
      id: serializer.fromJson<String>(json['id']),
      companyId: serializer.fromJson<String>(json['companyId']),
      storeId: serializer.fromJson<String>(json['storeId']),
      saleId: serializer.fromJson<String>(json['saleId']),
      productId: serializer.fromJson<String>(json['productId']),
      productNameSnapshot:
          serializer.fromJson<String>(json['productNameSnapshot']),
      skuSnapshot: serializer.fromJson<String>(json['skuSnapshot']),
      unitSnapshot: serializer.fromJson<String>(json['unitSnapshot']),
      quantity: serializer.fromJson<int>(json['quantity']),
      quantityScale: serializer.fromJson<int>(json['quantityScale']),
      unitPriceCents: serializer.fromJson<int>(json['unitPriceCents']),
      unitCostCents: serializer.fromJson<int?>(json['unitCostCents']),
      subtotalCents: serializer.fromJson<int>(json['subtotalCents']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'companyId': serializer.toJson<String>(companyId),
      'storeId': serializer.toJson<String>(storeId),
      'saleId': serializer.toJson<String>(saleId),
      'productId': serializer.toJson<String>(productId),
      'productNameSnapshot': serializer.toJson<String>(productNameSnapshot),
      'skuSnapshot': serializer.toJson<String>(skuSnapshot),
      'unitSnapshot': serializer.toJson<String>(unitSnapshot),
      'quantity': serializer.toJson<int>(quantity),
      'quantityScale': serializer.toJson<int>(quantityScale),
      'unitPriceCents': serializer.toJson<int>(unitPriceCents),
      'unitCostCents': serializer.toJson<int?>(unitCostCents),
      'subtotalCents': serializer.toJson<int>(subtotalCents),
    };
  }

  LocalSaleItem copyWith(
          {String? id,
          String? companyId,
          String? storeId,
          String? saleId,
          String? productId,
          String? productNameSnapshot,
          String? skuSnapshot,
          String? unitSnapshot,
          int? quantity,
          int? quantityScale,
          int? unitPriceCents,
          Value<int?> unitCostCents = const Value.absent(),
          int? subtotalCents}) =>
      LocalSaleItem(
        id: id ?? this.id,
        companyId: companyId ?? this.companyId,
        storeId: storeId ?? this.storeId,
        saleId: saleId ?? this.saleId,
        productId: productId ?? this.productId,
        productNameSnapshot: productNameSnapshot ?? this.productNameSnapshot,
        skuSnapshot: skuSnapshot ?? this.skuSnapshot,
        unitSnapshot: unitSnapshot ?? this.unitSnapshot,
        quantity: quantity ?? this.quantity,
        quantityScale: quantityScale ?? this.quantityScale,
        unitPriceCents: unitPriceCents ?? this.unitPriceCents,
        unitCostCents:
            unitCostCents.present ? unitCostCents.value : this.unitCostCents,
        subtotalCents: subtotalCents ?? this.subtotalCents,
      );
  LocalSaleItem copyWithCompanion(LocalSaleItemsCompanion data) {
    return LocalSaleItem(
      id: data.id.present ? data.id.value : this.id,
      companyId: data.companyId.present ? data.companyId.value : this.companyId,
      storeId: data.storeId.present ? data.storeId.value : this.storeId,
      saleId: data.saleId.present ? data.saleId.value : this.saleId,
      productId: data.productId.present ? data.productId.value : this.productId,
      productNameSnapshot: data.productNameSnapshot.present
          ? data.productNameSnapshot.value
          : this.productNameSnapshot,
      skuSnapshot:
          data.skuSnapshot.present ? data.skuSnapshot.value : this.skuSnapshot,
      unitSnapshot: data.unitSnapshot.present
          ? data.unitSnapshot.value
          : this.unitSnapshot,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
      quantityScale: data.quantityScale.present
          ? data.quantityScale.value
          : this.quantityScale,
      unitPriceCents: data.unitPriceCents.present
          ? data.unitPriceCents.value
          : this.unitPriceCents,
      unitCostCents: data.unitCostCents.present
          ? data.unitCostCents.value
          : this.unitCostCents,
      subtotalCents: data.subtotalCents.present
          ? data.subtotalCents.value
          : this.subtotalCents,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalSaleItem(')
          ..write('id: $id, ')
          ..write('companyId: $companyId, ')
          ..write('storeId: $storeId, ')
          ..write('saleId: $saleId, ')
          ..write('productId: $productId, ')
          ..write('productNameSnapshot: $productNameSnapshot, ')
          ..write('skuSnapshot: $skuSnapshot, ')
          ..write('unitSnapshot: $unitSnapshot, ')
          ..write('quantity: $quantity, ')
          ..write('quantityScale: $quantityScale, ')
          ..write('unitPriceCents: $unitPriceCents, ')
          ..write('unitCostCents: $unitCostCents, ')
          ..write('subtotalCents: $subtotalCents')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      companyId,
      storeId,
      saleId,
      productId,
      productNameSnapshot,
      skuSnapshot,
      unitSnapshot,
      quantity,
      quantityScale,
      unitPriceCents,
      unitCostCents,
      subtotalCents);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalSaleItem &&
          other.id == this.id &&
          other.companyId == this.companyId &&
          other.storeId == this.storeId &&
          other.saleId == this.saleId &&
          other.productId == this.productId &&
          other.productNameSnapshot == this.productNameSnapshot &&
          other.skuSnapshot == this.skuSnapshot &&
          other.unitSnapshot == this.unitSnapshot &&
          other.quantity == this.quantity &&
          other.quantityScale == this.quantityScale &&
          other.unitPriceCents == this.unitPriceCents &&
          other.unitCostCents == this.unitCostCents &&
          other.subtotalCents == this.subtotalCents);
}

class LocalSaleItemsCompanion extends UpdateCompanion<LocalSaleItem> {
  final Value<String> id;
  final Value<String> companyId;
  final Value<String> storeId;
  final Value<String> saleId;
  final Value<String> productId;
  final Value<String> productNameSnapshot;
  final Value<String> skuSnapshot;
  final Value<String> unitSnapshot;
  final Value<int> quantity;
  final Value<int> quantityScale;
  final Value<int> unitPriceCents;
  final Value<int?> unitCostCents;
  final Value<int> subtotalCents;
  final Value<int> rowid;
  const LocalSaleItemsCompanion({
    this.id = const Value.absent(),
    this.companyId = const Value.absent(),
    this.storeId = const Value.absent(),
    this.saleId = const Value.absent(),
    this.productId = const Value.absent(),
    this.productNameSnapshot = const Value.absent(),
    this.skuSnapshot = const Value.absent(),
    this.unitSnapshot = const Value.absent(),
    this.quantity = const Value.absent(),
    this.quantityScale = const Value.absent(),
    this.unitPriceCents = const Value.absent(),
    this.unitCostCents = const Value.absent(),
    this.subtotalCents = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalSaleItemsCompanion.insert({
    required String id,
    required String companyId,
    required String storeId,
    required String saleId,
    required String productId,
    required String productNameSnapshot,
    required String skuSnapshot,
    required String unitSnapshot,
    required int quantity,
    this.quantityScale = const Value.absent(),
    required int unitPriceCents,
    this.unitCostCents = const Value.absent(),
    required int subtotalCents,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        companyId = Value(companyId),
        storeId = Value(storeId),
        saleId = Value(saleId),
        productId = Value(productId),
        productNameSnapshot = Value(productNameSnapshot),
        skuSnapshot = Value(skuSnapshot),
        unitSnapshot = Value(unitSnapshot),
        quantity = Value(quantity),
        unitPriceCents = Value(unitPriceCents),
        subtotalCents = Value(subtotalCents);
  static Insertable<LocalSaleItem> custom({
    Expression<String>? id,
    Expression<String>? companyId,
    Expression<String>? storeId,
    Expression<String>? saleId,
    Expression<String>? productId,
    Expression<String>? productNameSnapshot,
    Expression<String>? skuSnapshot,
    Expression<String>? unitSnapshot,
    Expression<int>? quantity,
    Expression<int>? quantityScale,
    Expression<int>? unitPriceCents,
    Expression<int>? unitCostCents,
    Expression<int>? subtotalCents,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (companyId != null) 'company_id': companyId,
      if (storeId != null) 'store_id': storeId,
      if (saleId != null) 'sale_id': saleId,
      if (productId != null) 'product_id': productId,
      if (productNameSnapshot != null)
        'product_name_snapshot': productNameSnapshot,
      if (skuSnapshot != null) 'sku_snapshot': skuSnapshot,
      if (unitSnapshot != null) 'unit_snapshot': unitSnapshot,
      if (quantity != null) 'quantity': quantity,
      if (quantityScale != null) 'quantity_scale': quantityScale,
      if (unitPriceCents != null) 'unit_price_cents': unitPriceCents,
      if (unitCostCents != null) 'unit_cost_cents': unitCostCents,
      if (subtotalCents != null) 'subtotal_cents': subtotalCents,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalSaleItemsCompanion copyWith(
      {Value<String>? id,
      Value<String>? companyId,
      Value<String>? storeId,
      Value<String>? saleId,
      Value<String>? productId,
      Value<String>? productNameSnapshot,
      Value<String>? skuSnapshot,
      Value<String>? unitSnapshot,
      Value<int>? quantity,
      Value<int>? quantityScale,
      Value<int>? unitPriceCents,
      Value<int?>? unitCostCents,
      Value<int>? subtotalCents,
      Value<int>? rowid}) {
    return LocalSaleItemsCompanion(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      storeId: storeId ?? this.storeId,
      saleId: saleId ?? this.saleId,
      productId: productId ?? this.productId,
      productNameSnapshot: productNameSnapshot ?? this.productNameSnapshot,
      skuSnapshot: skuSnapshot ?? this.skuSnapshot,
      unitSnapshot: unitSnapshot ?? this.unitSnapshot,
      quantity: quantity ?? this.quantity,
      quantityScale: quantityScale ?? this.quantityScale,
      unitPriceCents: unitPriceCents ?? this.unitPriceCents,
      unitCostCents: unitCostCents ?? this.unitCostCents,
      subtotalCents: subtotalCents ?? this.subtotalCents,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (companyId.present) {
      map['company_id'] = Variable<String>(companyId.value);
    }
    if (storeId.present) {
      map['store_id'] = Variable<String>(storeId.value);
    }
    if (saleId.present) {
      map['sale_id'] = Variable<String>(saleId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (productNameSnapshot.present) {
      map['product_name_snapshot'] =
          Variable<String>(productNameSnapshot.value);
    }
    if (skuSnapshot.present) {
      map['sku_snapshot'] = Variable<String>(skuSnapshot.value);
    }
    if (unitSnapshot.present) {
      map['unit_snapshot'] = Variable<String>(unitSnapshot.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<int>(quantity.value);
    }
    if (quantityScale.present) {
      map['quantity_scale'] = Variable<int>(quantityScale.value);
    }
    if (unitPriceCents.present) {
      map['unit_price_cents'] = Variable<int>(unitPriceCents.value);
    }
    if (unitCostCents.present) {
      map['unit_cost_cents'] = Variable<int>(unitCostCents.value);
    }
    if (subtotalCents.present) {
      map['subtotal_cents'] = Variable<int>(subtotalCents.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalSaleItemsCompanion(')
          ..write('id: $id, ')
          ..write('companyId: $companyId, ')
          ..write('storeId: $storeId, ')
          ..write('saleId: $saleId, ')
          ..write('productId: $productId, ')
          ..write('productNameSnapshot: $productNameSnapshot, ')
          ..write('skuSnapshot: $skuSnapshot, ')
          ..write('unitSnapshot: $unitSnapshot, ')
          ..write('quantity: $quantity, ')
          ..write('quantityScale: $quantityScale, ')
          ..write('unitPriceCents: $unitPriceCents, ')
          ..write('unitCostCents: $unitCostCents, ')
          ..write('subtotalCents: $subtotalCents, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncOutboxTable extends SyncOutbox
    with TableInfo<$SyncOutboxTable, SyncOutboxData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncOutboxTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _operationIdMeta =
      const VerificationMeta('operationId');
  @override
  late final GeneratedColumn<String> operationId = GeneratedColumn<String>(
      'operation_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _companyIdMeta =
      const VerificationMeta('companyId');
  @override
  late final GeneratedColumn<String> companyId = GeneratedColumn<String>(
      'company_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _storeIdMeta =
      const VerificationMeta('storeId');
  @override
  late final GeneratedColumn<String> storeId = GeneratedColumn<String>(
      'store_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _entityTypeMeta =
      const VerificationMeta('entityType');
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
      'entity_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _entityIdMeta =
      const VerificationMeta('entityId');
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
      'entity_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _payloadJsonMeta =
      const VerificationMeta('payloadJson');
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
      'payload_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _retryCountMeta =
      const VerificationMeta('retryCount');
  @override
  late final GeneratedColumn<int> retryCount = GeneratedColumn<int>(
      'retry_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _lastErrorMeta =
      const VerificationMeta('lastError');
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
      'last_error', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _syncedAtMeta =
      const VerificationMeta('syncedAt');
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
      'synced_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        operationId,
        companyId,
        storeId,
        entityType,
        entityId,
        payloadJson,
        retryCount,
        lastError,
        createdAt,
        syncedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_outbox';
  @override
  VerificationContext validateIntegrity(Insertable<SyncOutboxData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('operation_id')) {
      context.handle(
          _operationIdMeta,
          operationId.isAcceptableOrUnknown(
              data['operation_id']!, _operationIdMeta));
    } else if (isInserting) {
      context.missing(_operationIdMeta);
    }
    if (data.containsKey('company_id')) {
      context.handle(_companyIdMeta,
          companyId.isAcceptableOrUnknown(data['company_id']!, _companyIdMeta));
    } else if (isInserting) {
      context.missing(_companyIdMeta);
    }
    if (data.containsKey('store_id')) {
      context.handle(_storeIdMeta,
          storeId.isAcceptableOrUnknown(data['store_id']!, _storeIdMeta));
    } else if (isInserting) {
      context.missing(_storeIdMeta);
    }
    if (data.containsKey('entity_type')) {
      context.handle(
          _entityTypeMeta,
          entityType.isAcceptableOrUnknown(
              data['entity_type']!, _entityTypeMeta));
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(_entityIdMeta,
          entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta));
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
          _payloadJsonMeta,
          payloadJson.isAcceptableOrUnknown(
              data['payload_json']!, _payloadJsonMeta));
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('retry_count')) {
      context.handle(
          _retryCountMeta,
          retryCount.isAcceptableOrUnknown(
              data['retry_count']!, _retryCountMeta));
    }
    if (data.containsKey('last_error')) {
      context.handle(_lastErrorMeta,
          lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('synced_at')) {
      context.handle(_syncedAtMeta,
          syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {operationId};
  @override
  SyncOutboxData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncOutboxData(
      operationId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}operation_id'])!,
      companyId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}company_id'])!,
      storeId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}store_id'])!,
      entityType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}entity_type'])!,
      entityId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}entity_id'])!,
      payloadJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}payload_json'])!,
      retryCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}retry_count'])!,
      lastError: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_error']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      syncedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}synced_at']),
    );
  }

  @override
  $SyncOutboxTable createAlias(String alias) {
    return $SyncOutboxTable(attachedDatabase, alias);
  }
}

class SyncOutboxData extends DataClass implements Insertable<SyncOutboxData> {
  final String operationId;
  final String companyId;
  final String storeId;
  final String entityType;
  final String entityId;
  final String payloadJson;
  final int retryCount;
  final String? lastError;
  final DateTime createdAt;
  final DateTime? syncedAt;
  const SyncOutboxData(
      {required this.operationId,
      required this.companyId,
      required this.storeId,
      required this.entityType,
      required this.entityId,
      required this.payloadJson,
      required this.retryCount,
      this.lastError,
      required this.createdAt,
      this.syncedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['operation_id'] = Variable<String>(operationId);
    map['company_id'] = Variable<String>(companyId);
    map['store_id'] = Variable<String>(storeId);
    map['entity_type'] = Variable<String>(entityType);
    map['entity_id'] = Variable<String>(entityId);
    map['payload_json'] = Variable<String>(payloadJson);
    map['retry_count'] = Variable<int>(retryCount);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<DateTime>(syncedAt);
    }
    return map;
  }

  SyncOutboxCompanion toCompanion(bool nullToAbsent) {
    return SyncOutboxCompanion(
      operationId: Value(operationId),
      companyId: Value(companyId),
      storeId: Value(storeId),
      entityType: Value(entityType),
      entityId: Value(entityId),
      payloadJson: Value(payloadJson),
      retryCount: Value(retryCount),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      createdAt: Value(createdAt),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
    );
  }

  factory SyncOutboxData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncOutboxData(
      operationId: serializer.fromJson<String>(json['operationId']),
      companyId: serializer.fromJson<String>(json['companyId']),
      storeId: serializer.fromJson<String>(json['storeId']),
      entityType: serializer.fromJson<String>(json['entityType']),
      entityId: serializer.fromJson<String>(json['entityId']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      retryCount: serializer.fromJson<int>(json['retryCount']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      syncedAt: serializer.fromJson<DateTime?>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'operationId': serializer.toJson<String>(operationId),
      'companyId': serializer.toJson<String>(companyId),
      'storeId': serializer.toJson<String>(storeId),
      'entityType': serializer.toJson<String>(entityType),
      'entityId': serializer.toJson<String>(entityId),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'retryCount': serializer.toJson<int>(retryCount),
      'lastError': serializer.toJson<String?>(lastError),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'syncedAt': serializer.toJson<DateTime?>(syncedAt),
    };
  }

  SyncOutboxData copyWith(
          {String? operationId,
          String? companyId,
          String? storeId,
          String? entityType,
          String? entityId,
          String? payloadJson,
          int? retryCount,
          Value<String?> lastError = const Value.absent(),
          DateTime? createdAt,
          Value<DateTime?> syncedAt = const Value.absent()}) =>
      SyncOutboxData(
        operationId: operationId ?? this.operationId,
        companyId: companyId ?? this.companyId,
        storeId: storeId ?? this.storeId,
        entityType: entityType ?? this.entityType,
        entityId: entityId ?? this.entityId,
        payloadJson: payloadJson ?? this.payloadJson,
        retryCount: retryCount ?? this.retryCount,
        lastError: lastError.present ? lastError.value : this.lastError,
        createdAt: createdAt ?? this.createdAt,
        syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
      );
  SyncOutboxData copyWithCompanion(SyncOutboxCompanion data) {
    return SyncOutboxData(
      operationId:
          data.operationId.present ? data.operationId.value : this.operationId,
      companyId: data.companyId.present ? data.companyId.value : this.companyId,
      storeId: data.storeId.present ? data.storeId.value : this.storeId,
      entityType:
          data.entityType.present ? data.entityType.value : this.entityType,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      payloadJson:
          data.payloadJson.present ? data.payloadJson.value : this.payloadJson,
      retryCount:
          data.retryCount.present ? data.retryCount.value : this.retryCount,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxData(')
          ..write('operationId: $operationId, ')
          ..write('companyId: $companyId, ')
          ..write('storeId: $storeId, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('retryCount: $retryCount, ')
          ..write('lastError: $lastError, ')
          ..write('createdAt: $createdAt, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(operationId, companyId, storeId, entityType,
      entityId, payloadJson, retryCount, lastError, createdAt, syncedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncOutboxData &&
          other.operationId == this.operationId &&
          other.companyId == this.companyId &&
          other.storeId == this.storeId &&
          other.entityType == this.entityType &&
          other.entityId == this.entityId &&
          other.payloadJson == this.payloadJson &&
          other.retryCount == this.retryCount &&
          other.lastError == this.lastError &&
          other.createdAt == this.createdAt &&
          other.syncedAt == this.syncedAt);
}

class SyncOutboxCompanion extends UpdateCompanion<SyncOutboxData> {
  final Value<String> operationId;
  final Value<String> companyId;
  final Value<String> storeId;
  final Value<String> entityType;
  final Value<String> entityId;
  final Value<String> payloadJson;
  final Value<int> retryCount;
  final Value<String?> lastError;
  final Value<DateTime> createdAt;
  final Value<DateTime?> syncedAt;
  final Value<int> rowid;
  const SyncOutboxCompanion({
    this.operationId = const Value.absent(),
    this.companyId = const Value.absent(),
    this.storeId = const Value.absent(),
    this.entityType = const Value.absent(),
    this.entityId = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.lastError = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncOutboxCompanion.insert({
    required String operationId,
    required String companyId,
    required String storeId,
    required String entityType,
    required String entityId,
    required String payloadJson,
    this.retryCount = const Value.absent(),
    this.lastError = const Value.absent(),
    required DateTime createdAt,
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : operationId = Value(operationId),
        companyId = Value(companyId),
        storeId = Value(storeId),
        entityType = Value(entityType),
        entityId = Value(entityId),
        payloadJson = Value(payloadJson),
        createdAt = Value(createdAt);
  static Insertable<SyncOutboxData> custom({
    Expression<String>? operationId,
    Expression<String>? companyId,
    Expression<String>? storeId,
    Expression<String>? entityType,
    Expression<String>? entityId,
    Expression<String>? payloadJson,
    Expression<int>? retryCount,
    Expression<String>? lastError,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (operationId != null) 'operation_id': operationId,
      if (companyId != null) 'company_id': companyId,
      if (storeId != null) 'store_id': storeId,
      if (entityType != null) 'entity_type': entityType,
      if (entityId != null) 'entity_id': entityId,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (retryCount != null) 'retry_count': retryCount,
      if (lastError != null) 'last_error': lastError,
      if (createdAt != null) 'created_at': createdAt,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncOutboxCompanion copyWith(
      {Value<String>? operationId,
      Value<String>? companyId,
      Value<String>? storeId,
      Value<String>? entityType,
      Value<String>? entityId,
      Value<String>? payloadJson,
      Value<int>? retryCount,
      Value<String?>? lastError,
      Value<DateTime>? createdAt,
      Value<DateTime?>? syncedAt,
      Value<int>? rowid}) {
    return SyncOutboxCompanion(
      operationId: operationId ?? this.operationId,
      companyId: companyId ?? this.companyId,
      storeId: storeId ?? this.storeId,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      payloadJson: payloadJson ?? this.payloadJson,
      retryCount: retryCount ?? this.retryCount,
      lastError: lastError ?? this.lastError,
      createdAt: createdAt ?? this.createdAt,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (operationId.present) {
      map['operation_id'] = Variable<String>(operationId.value);
    }
    if (companyId.present) {
      map['company_id'] = Variable<String>(companyId.value);
    }
    if (storeId.present) {
      map['store_id'] = Variable<String>(storeId.value);
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (retryCount.present) {
      map['retry_count'] = Variable<int>(retryCount.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxCompanion(')
          ..write('operationId: $operationId, ')
          ..write('companyId: $companyId, ')
          ..write('storeId: $storeId, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('retryCount: $retryCount, ')
          ..write('lastError: $lastError, ')
          ..write('createdAt: $createdAt, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncCheckpointsTable extends SyncCheckpoints
    with TableInfo<$SyncCheckpointsTable, SyncCheckpoint> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncCheckpointsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _storeIdMeta =
      const VerificationMeta('storeId');
  @override
  late final GeneratedColumn<String> storeId = GeneratedColumn<String>(
      'store_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _companyIdMeta =
      const VerificationMeta('companyId');
  @override
  late final GeneratedColumn<String> companyId = GeneratedColumn<String>(
      'company_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _lastPullAtMeta =
      const VerificationMeta('lastPullAt');
  @override
  late final GeneratedColumn<DateTime> lastPullAt = GeneratedColumn<DateTime>(
      'last_pull_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _lastSalesPullAtMeta =
      const VerificationMeta('lastSalesPullAt');
  @override
  late final GeneratedColumn<DateTime> lastSalesPullAt =
      GeneratedColumn<DateTime>('last_sales_pull_at', aliasedName, true,
          type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns =>
      [storeId, companyId, lastPullAt, lastSalesPullAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_checkpoints';
  @override
  VerificationContext validateIntegrity(Insertable<SyncCheckpoint> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('store_id')) {
      context.handle(_storeIdMeta,
          storeId.isAcceptableOrUnknown(data['store_id']!, _storeIdMeta));
    } else if (isInserting) {
      context.missing(_storeIdMeta);
    }
    if (data.containsKey('company_id')) {
      context.handle(_companyIdMeta,
          companyId.isAcceptableOrUnknown(data['company_id']!, _companyIdMeta));
    } else if (isInserting) {
      context.missing(_companyIdMeta);
    }
    if (data.containsKey('last_pull_at')) {
      context.handle(
          _lastPullAtMeta,
          lastPullAt.isAcceptableOrUnknown(
              data['last_pull_at']!, _lastPullAtMeta));
    }
    if (data.containsKey('last_sales_pull_at')) {
      context.handle(
          _lastSalesPullAtMeta,
          lastSalesPullAt.isAcceptableOrUnknown(
              data['last_sales_pull_at']!, _lastSalesPullAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {storeId};
  @override
  SyncCheckpoint map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncCheckpoint(
      storeId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}store_id'])!,
      companyId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}company_id'])!,
      lastPullAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}last_pull_at']),
      lastSalesPullAt: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}last_sales_pull_at']),
    );
  }

  @override
  $SyncCheckpointsTable createAlias(String alias) {
    return $SyncCheckpointsTable(attachedDatabase, alias);
  }
}

class SyncCheckpoint extends DataClass implements Insertable<SyncCheckpoint> {
  final String storeId;
  final String companyId;
  final DateTime? lastPullAt;
  final DateTime? lastSalesPullAt;
  const SyncCheckpoint(
      {required this.storeId,
      required this.companyId,
      this.lastPullAt,
      this.lastSalesPullAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['store_id'] = Variable<String>(storeId);
    map['company_id'] = Variable<String>(companyId);
    if (!nullToAbsent || lastPullAt != null) {
      map['last_pull_at'] = Variable<DateTime>(lastPullAt);
    }
    if (!nullToAbsent || lastSalesPullAt != null) {
      map['last_sales_pull_at'] = Variable<DateTime>(lastSalesPullAt);
    }
    return map;
  }

  SyncCheckpointsCompanion toCompanion(bool nullToAbsent) {
    return SyncCheckpointsCompanion(
      storeId: Value(storeId),
      companyId: Value(companyId),
      lastPullAt: lastPullAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastPullAt),
      lastSalesPullAt: lastSalesPullAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSalesPullAt),
    );
  }

  factory SyncCheckpoint.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncCheckpoint(
      storeId: serializer.fromJson<String>(json['storeId']),
      companyId: serializer.fromJson<String>(json['companyId']),
      lastPullAt: serializer.fromJson<DateTime?>(json['lastPullAt']),
      lastSalesPullAt: serializer.fromJson<DateTime?>(json['lastSalesPullAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'storeId': serializer.toJson<String>(storeId),
      'companyId': serializer.toJson<String>(companyId),
      'lastPullAt': serializer.toJson<DateTime?>(lastPullAt),
      'lastSalesPullAt': serializer.toJson<DateTime?>(lastSalesPullAt),
    };
  }

  SyncCheckpoint copyWith(
          {String? storeId,
          String? companyId,
          Value<DateTime?> lastPullAt = const Value.absent(),
          Value<DateTime?> lastSalesPullAt = const Value.absent()}) =>
      SyncCheckpoint(
        storeId: storeId ?? this.storeId,
        companyId: companyId ?? this.companyId,
        lastPullAt: lastPullAt.present ? lastPullAt.value : this.lastPullAt,
        lastSalesPullAt: lastSalesPullAt.present
            ? lastSalesPullAt.value
            : this.lastSalesPullAt,
      );
  SyncCheckpoint copyWithCompanion(SyncCheckpointsCompanion data) {
    return SyncCheckpoint(
      storeId: data.storeId.present ? data.storeId.value : this.storeId,
      companyId: data.companyId.present ? data.companyId.value : this.companyId,
      lastPullAt:
          data.lastPullAt.present ? data.lastPullAt.value : this.lastPullAt,
      lastSalesPullAt: data.lastSalesPullAt.present
          ? data.lastSalesPullAt.value
          : this.lastSalesPullAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncCheckpoint(')
          ..write('storeId: $storeId, ')
          ..write('companyId: $companyId, ')
          ..write('lastPullAt: $lastPullAt, ')
          ..write('lastSalesPullAt: $lastSalesPullAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(storeId, companyId, lastPullAt, lastSalesPullAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncCheckpoint &&
          other.storeId == this.storeId &&
          other.companyId == this.companyId &&
          other.lastPullAt == this.lastPullAt &&
          other.lastSalesPullAt == this.lastSalesPullAt);
}

class SyncCheckpointsCompanion extends UpdateCompanion<SyncCheckpoint> {
  final Value<String> storeId;
  final Value<String> companyId;
  final Value<DateTime?> lastPullAt;
  final Value<DateTime?> lastSalesPullAt;
  final Value<int> rowid;
  const SyncCheckpointsCompanion({
    this.storeId = const Value.absent(),
    this.companyId = const Value.absent(),
    this.lastPullAt = const Value.absent(),
    this.lastSalesPullAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncCheckpointsCompanion.insert({
    required String storeId,
    required String companyId,
    this.lastPullAt = const Value.absent(),
    this.lastSalesPullAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : storeId = Value(storeId),
        companyId = Value(companyId);
  static Insertable<SyncCheckpoint> custom({
    Expression<String>? storeId,
    Expression<String>? companyId,
    Expression<DateTime>? lastPullAt,
    Expression<DateTime>? lastSalesPullAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (storeId != null) 'store_id': storeId,
      if (companyId != null) 'company_id': companyId,
      if (lastPullAt != null) 'last_pull_at': lastPullAt,
      if (lastSalesPullAt != null) 'last_sales_pull_at': lastSalesPullAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncCheckpointsCompanion copyWith(
      {Value<String>? storeId,
      Value<String>? companyId,
      Value<DateTime?>? lastPullAt,
      Value<DateTime?>? lastSalesPullAt,
      Value<int>? rowid}) {
    return SyncCheckpointsCompanion(
      storeId: storeId ?? this.storeId,
      companyId: companyId ?? this.companyId,
      lastPullAt: lastPullAt ?? this.lastPullAt,
      lastSalesPullAt: lastSalesPullAt ?? this.lastSalesPullAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (storeId.present) {
      map['store_id'] = Variable<String>(storeId.value);
    }
    if (companyId.present) {
      map['company_id'] = Variable<String>(companyId.value);
    }
    if (lastPullAt.present) {
      map['last_pull_at'] = Variable<DateTime>(lastPullAt.value);
    }
    if (lastSalesPullAt.present) {
      map['last_sales_pull_at'] = Variable<DateTime>(lastSalesPullAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncCheckpointsCompanion(')
          ..write('storeId: $storeId, ')
          ..write('companyId: $companyId, ')
          ..write('lastPullAt: $lastPullAt, ')
          ..write('lastSalesPullAt: $lastSalesPullAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalQuickSaleSectionsTable extends LocalQuickSaleSections
    with TableInfo<$LocalQuickSaleSectionsTable, LocalQuickSaleSection> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalQuickSaleSectionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _companyIdMeta =
      const VerificationMeta('companyId');
  @override
  late final GeneratedColumn<String> companyId = GeneratedColumn<String>(
      'company_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _storeIdMeta =
      const VerificationMeta('storeId');
  @override
  late final GeneratedColumn<String> storeId = GeneratedColumn<String>(
      'store_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _iconEmojiMeta =
      const VerificationMeta('iconEmoji');
  @override
  late final GeneratedColumn<String> iconEmoji = GeneratedColumn<String>(
      'icon_emoji', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _sortOrderMeta =
      const VerificationMeta('sortOrder');
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
      'sort_order', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        companyId,
        storeId,
        name,
        iconEmoji,
        sortOrder,
        createdAt,
        updatedAt,
        deletedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_quick_sale_sections';
  @override
  VerificationContext validateIntegrity(
      Insertable<LocalQuickSaleSection> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('company_id')) {
      context.handle(_companyIdMeta,
          companyId.isAcceptableOrUnknown(data['company_id']!, _companyIdMeta));
    } else if (isInserting) {
      context.missing(_companyIdMeta);
    }
    if (data.containsKey('store_id')) {
      context.handle(_storeIdMeta,
          storeId.isAcceptableOrUnknown(data['store_id']!, _storeIdMeta));
    } else if (isInserting) {
      context.missing(_storeIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('icon_emoji')) {
      context.handle(_iconEmojiMeta,
          iconEmoji.isAcceptableOrUnknown(data['icon_emoji']!, _iconEmojiMeta));
    }
    if (data.containsKey('sort_order')) {
      context.handle(_sortOrderMeta,
          sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalQuickSaleSection map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalQuickSaleSection(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      companyId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}company_id'])!,
      storeId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}store_id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      iconEmoji: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}icon_emoji']),
      sortOrder: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sort_order'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at']),
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deleted_at']),
    );
  }

  @override
  $LocalQuickSaleSectionsTable createAlias(String alias) {
    return $LocalQuickSaleSectionsTable(attachedDatabase, alias);
  }
}

class LocalQuickSaleSection extends DataClass
    implements Insertable<LocalQuickSaleSection> {
  final String id;
  final String companyId;
  final String storeId;
  final String name;
  final String? iconEmoji;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? deletedAt;
  const LocalQuickSaleSection(
      {required this.id,
      required this.companyId,
      required this.storeId,
      required this.name,
      this.iconEmoji,
      required this.sortOrder,
      required this.createdAt,
      this.updatedAt,
      this.deletedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['company_id'] = Variable<String>(companyId);
    map['store_id'] = Variable<String>(storeId);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || iconEmoji != null) {
      map['icon_emoji'] = Variable<String>(iconEmoji);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  LocalQuickSaleSectionsCompanion toCompanion(bool nullToAbsent) {
    return LocalQuickSaleSectionsCompanion(
      id: Value(id),
      companyId: Value(companyId),
      storeId: Value(storeId),
      name: Value(name),
      iconEmoji: iconEmoji == null && nullToAbsent
          ? const Value.absent()
          : Value(iconEmoji),
      sortOrder: Value(sortOrder),
      createdAt: Value(createdAt),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory LocalQuickSaleSection.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalQuickSaleSection(
      id: serializer.fromJson<String>(json['id']),
      companyId: serializer.fromJson<String>(json['companyId']),
      storeId: serializer.fromJson<String>(json['storeId']),
      name: serializer.fromJson<String>(json['name']),
      iconEmoji: serializer.fromJson<String?>(json['iconEmoji']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'companyId': serializer.toJson<String>(companyId),
      'storeId': serializer.toJson<String>(storeId),
      'name': serializer.toJson<String>(name),
      'iconEmoji': serializer.toJson<String?>(iconEmoji),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  LocalQuickSaleSection copyWith(
          {String? id,
          String? companyId,
          String? storeId,
          String? name,
          Value<String?> iconEmoji = const Value.absent(),
          int? sortOrder,
          DateTime? createdAt,
          Value<DateTime?> updatedAt = const Value.absent(),
          Value<DateTime?> deletedAt = const Value.absent()}) =>
      LocalQuickSaleSection(
        id: id ?? this.id,
        companyId: companyId ?? this.companyId,
        storeId: storeId ?? this.storeId,
        name: name ?? this.name,
        iconEmoji: iconEmoji.present ? iconEmoji.value : this.iconEmoji,
        sortOrder: sortOrder ?? this.sortOrder,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
      );
  LocalQuickSaleSection copyWithCompanion(
      LocalQuickSaleSectionsCompanion data) {
    return LocalQuickSaleSection(
      id: data.id.present ? data.id.value : this.id,
      companyId: data.companyId.present ? data.companyId.value : this.companyId,
      storeId: data.storeId.present ? data.storeId.value : this.storeId,
      name: data.name.present ? data.name.value : this.name,
      iconEmoji: data.iconEmoji.present ? data.iconEmoji.value : this.iconEmoji,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalQuickSaleSection(')
          ..write('id: $id, ')
          ..write('companyId: $companyId, ')
          ..write('storeId: $storeId, ')
          ..write('name: $name, ')
          ..write('iconEmoji: $iconEmoji, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, companyId, storeId, name, iconEmoji,
      sortOrder, createdAt, updatedAt, deletedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalQuickSaleSection &&
          other.id == this.id &&
          other.companyId == this.companyId &&
          other.storeId == this.storeId &&
          other.name == this.name &&
          other.iconEmoji == this.iconEmoji &&
          other.sortOrder == this.sortOrder &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class LocalQuickSaleSectionsCompanion
    extends UpdateCompanion<LocalQuickSaleSection> {
  final Value<String> id;
  final Value<String> companyId;
  final Value<String> storeId;
  final Value<String> name;
  final Value<String?> iconEmoji;
  final Value<int> sortOrder;
  final Value<DateTime> createdAt;
  final Value<DateTime?> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const LocalQuickSaleSectionsCompanion({
    this.id = const Value.absent(),
    this.companyId = const Value.absent(),
    this.storeId = const Value.absent(),
    this.name = const Value.absent(),
    this.iconEmoji = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalQuickSaleSectionsCompanion.insert({
    required String id,
    required String companyId,
    required String storeId,
    required String name,
    this.iconEmoji = const Value.absent(),
    this.sortOrder = const Value.absent(),
    required DateTime createdAt,
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        companyId = Value(companyId),
        storeId = Value(storeId),
        name = Value(name),
        createdAt = Value(createdAt);
  static Insertable<LocalQuickSaleSection> custom({
    Expression<String>? id,
    Expression<String>? companyId,
    Expression<String>? storeId,
    Expression<String>? name,
    Expression<String>? iconEmoji,
    Expression<int>? sortOrder,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (companyId != null) 'company_id': companyId,
      if (storeId != null) 'store_id': storeId,
      if (name != null) 'name': name,
      if (iconEmoji != null) 'icon_emoji': iconEmoji,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalQuickSaleSectionsCompanion copyWith(
      {Value<String>? id,
      Value<String>? companyId,
      Value<String>? storeId,
      Value<String>? name,
      Value<String?>? iconEmoji,
      Value<int>? sortOrder,
      Value<DateTime>? createdAt,
      Value<DateTime?>? updatedAt,
      Value<DateTime?>? deletedAt,
      Value<int>? rowid}) {
    return LocalQuickSaleSectionsCompanion(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      storeId: storeId ?? this.storeId,
      name: name ?? this.name,
      iconEmoji: iconEmoji ?? this.iconEmoji,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (companyId.present) {
      map['company_id'] = Variable<String>(companyId.value);
    }
    if (storeId.present) {
      map['store_id'] = Variable<String>(storeId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (iconEmoji.present) {
      map['icon_emoji'] = Variable<String>(iconEmoji.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalQuickSaleSectionsCompanion(')
          ..write('id: $id, ')
          ..write('companyId: $companyId, ')
          ..write('storeId: $storeId, ')
          ..write('name: $name, ')
          ..write('iconEmoji: $iconEmoji, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalQuickSaleProductsTable extends LocalQuickSaleProducts
    with TableInfo<$LocalQuickSaleProductsTable, LocalQuickSaleProduct> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalQuickSaleProductsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _productIdMeta =
      const VerificationMeta('productId');
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
      'product_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _companyIdMeta =
      const VerificationMeta('companyId');
  @override
  late final GeneratedColumn<String> companyId = GeneratedColumn<String>(
      'company_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _storeIdMeta =
      const VerificationMeta('storeId');
  @override
  late final GeneratedColumn<String> storeId = GeneratedColumn<String>(
      'store_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _sectionIdMeta =
      const VerificationMeta('sectionId');
  @override
  late final GeneratedColumn<String> sectionId = GeneratedColumn<String>(
      'section_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isQuickSaleMeta =
      const VerificationMeta('isQuickSale');
  @override
  late final GeneratedColumn<bool> isQuickSale = GeneratedColumn<bool>(
      'is_quick_sale', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("is_quick_sale" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _isFavoriteMeta =
      const VerificationMeta('isFavorite');
  @override
  late final GeneratedColumn<bool> isFavorite = GeneratedColumn<bool>(
      'is_favorite', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_favorite" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _appliedCountMeta =
      const VerificationMeta('appliedCount');
  @override
  late final GeneratedColumn<int> appliedCount = GeneratedColumn<int>(
      'applied_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _lastAppliedAtMeta =
      const VerificationMeta('lastAppliedAt');
  @override
  late final GeneratedColumn<DateTime> lastAppliedAt =
      GeneratedColumn<DateTime>('last_applied_at', aliasedName, true,
          type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _favoritedAtMeta =
      const VerificationMeta('favoritedAt');
  @override
  late final GeneratedColumn<DateTime> favoritedAt = GeneratedColumn<DateTime>(
      'favorited_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        productId,
        companyId,
        storeId,
        sectionId,
        isQuickSale,
        isFavorite,
        appliedCount,
        lastAppliedAt,
        favoritedAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_quick_sale_products';
  @override
  VerificationContext validateIntegrity(
      Insertable<LocalQuickSaleProduct> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('product_id')) {
      context.handle(_productIdMeta,
          productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta));
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('company_id')) {
      context.handle(_companyIdMeta,
          companyId.isAcceptableOrUnknown(data['company_id']!, _companyIdMeta));
    } else if (isInserting) {
      context.missing(_companyIdMeta);
    }
    if (data.containsKey('store_id')) {
      context.handle(_storeIdMeta,
          storeId.isAcceptableOrUnknown(data['store_id']!, _storeIdMeta));
    } else if (isInserting) {
      context.missing(_storeIdMeta);
    }
    if (data.containsKey('section_id')) {
      context.handle(_sectionIdMeta,
          sectionId.isAcceptableOrUnknown(data['section_id']!, _sectionIdMeta));
    }
    if (data.containsKey('is_quick_sale')) {
      context.handle(
          _isQuickSaleMeta,
          isQuickSale.isAcceptableOrUnknown(
              data['is_quick_sale']!, _isQuickSaleMeta));
    }
    if (data.containsKey('is_favorite')) {
      context.handle(
          _isFavoriteMeta,
          isFavorite.isAcceptableOrUnknown(
              data['is_favorite']!, _isFavoriteMeta));
    }
    if (data.containsKey('applied_count')) {
      context.handle(
          _appliedCountMeta,
          appliedCount.isAcceptableOrUnknown(
              data['applied_count']!, _appliedCountMeta));
    }
    if (data.containsKey('last_applied_at')) {
      context.handle(
          _lastAppliedAtMeta,
          lastAppliedAt.isAcceptableOrUnknown(
              data['last_applied_at']!, _lastAppliedAtMeta));
    }
    if (data.containsKey('favorited_at')) {
      context.handle(
          _favoritedAtMeta,
          favoritedAt.isAcceptableOrUnknown(
              data['favorited_at']!, _favoritedAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {productId};
  @override
  LocalQuickSaleProduct map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalQuickSaleProduct(
      productId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}product_id'])!,
      companyId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}company_id'])!,
      storeId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}store_id'])!,
      sectionId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}section_id']),
      isQuickSale: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_quick_sale'])!,
      isFavorite: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_favorite'])!,
      appliedCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}applied_count'])!,
      lastAppliedAt: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}last_applied_at']),
      favoritedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}favorited_at']),
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at']),
    );
  }

  @override
  $LocalQuickSaleProductsTable createAlias(String alias) {
    return $LocalQuickSaleProductsTable(attachedDatabase, alias);
  }
}

class LocalQuickSaleProduct extends DataClass
    implements Insertable<LocalQuickSaleProduct> {
  final String productId;
  final String companyId;
  final String storeId;
  final String? sectionId;
  final bool isQuickSale;
  final bool isFavorite;
  final int appliedCount;
  final DateTime? lastAppliedAt;
  final DateTime? favoritedAt;
  final DateTime? updatedAt;
  const LocalQuickSaleProduct(
      {required this.productId,
      required this.companyId,
      required this.storeId,
      this.sectionId,
      required this.isQuickSale,
      required this.isFavorite,
      required this.appliedCount,
      this.lastAppliedAt,
      this.favoritedAt,
      this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['product_id'] = Variable<String>(productId);
    map['company_id'] = Variable<String>(companyId);
    map['store_id'] = Variable<String>(storeId);
    if (!nullToAbsent || sectionId != null) {
      map['section_id'] = Variable<String>(sectionId);
    }
    map['is_quick_sale'] = Variable<bool>(isQuickSale);
    map['is_favorite'] = Variable<bool>(isFavorite);
    map['applied_count'] = Variable<int>(appliedCount);
    if (!nullToAbsent || lastAppliedAt != null) {
      map['last_applied_at'] = Variable<DateTime>(lastAppliedAt);
    }
    if (!nullToAbsent || favoritedAt != null) {
      map['favorited_at'] = Variable<DateTime>(favoritedAt);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  LocalQuickSaleProductsCompanion toCompanion(bool nullToAbsent) {
    return LocalQuickSaleProductsCompanion(
      productId: Value(productId),
      companyId: Value(companyId),
      storeId: Value(storeId),
      sectionId: sectionId == null && nullToAbsent
          ? const Value.absent()
          : Value(sectionId),
      isQuickSale: Value(isQuickSale),
      isFavorite: Value(isFavorite),
      appliedCount: Value(appliedCount),
      lastAppliedAt: lastAppliedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastAppliedAt),
      favoritedAt: favoritedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(favoritedAt),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory LocalQuickSaleProduct.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalQuickSaleProduct(
      productId: serializer.fromJson<String>(json['productId']),
      companyId: serializer.fromJson<String>(json['companyId']),
      storeId: serializer.fromJson<String>(json['storeId']),
      sectionId: serializer.fromJson<String?>(json['sectionId']),
      isQuickSale: serializer.fromJson<bool>(json['isQuickSale']),
      isFavorite: serializer.fromJson<bool>(json['isFavorite']),
      appliedCount: serializer.fromJson<int>(json['appliedCount']),
      lastAppliedAt: serializer.fromJson<DateTime?>(json['lastAppliedAt']),
      favoritedAt: serializer.fromJson<DateTime?>(json['favoritedAt']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'productId': serializer.toJson<String>(productId),
      'companyId': serializer.toJson<String>(companyId),
      'storeId': serializer.toJson<String>(storeId),
      'sectionId': serializer.toJson<String?>(sectionId),
      'isQuickSale': serializer.toJson<bool>(isQuickSale),
      'isFavorite': serializer.toJson<bool>(isFavorite),
      'appliedCount': serializer.toJson<int>(appliedCount),
      'lastAppliedAt': serializer.toJson<DateTime?>(lastAppliedAt),
      'favoritedAt': serializer.toJson<DateTime?>(favoritedAt),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  LocalQuickSaleProduct copyWith(
          {String? productId,
          String? companyId,
          String? storeId,
          Value<String?> sectionId = const Value.absent(),
          bool? isQuickSale,
          bool? isFavorite,
          int? appliedCount,
          Value<DateTime?> lastAppliedAt = const Value.absent(),
          Value<DateTime?> favoritedAt = const Value.absent(),
          Value<DateTime?> updatedAt = const Value.absent()}) =>
      LocalQuickSaleProduct(
        productId: productId ?? this.productId,
        companyId: companyId ?? this.companyId,
        storeId: storeId ?? this.storeId,
        sectionId: sectionId.present ? sectionId.value : this.sectionId,
        isQuickSale: isQuickSale ?? this.isQuickSale,
        isFavorite: isFavorite ?? this.isFavorite,
        appliedCount: appliedCount ?? this.appliedCount,
        lastAppliedAt:
            lastAppliedAt.present ? lastAppliedAt.value : this.lastAppliedAt,
        favoritedAt: favoritedAt.present ? favoritedAt.value : this.favoritedAt,
        updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
      );
  LocalQuickSaleProduct copyWithCompanion(
      LocalQuickSaleProductsCompanion data) {
    return LocalQuickSaleProduct(
      productId: data.productId.present ? data.productId.value : this.productId,
      companyId: data.companyId.present ? data.companyId.value : this.companyId,
      storeId: data.storeId.present ? data.storeId.value : this.storeId,
      sectionId: data.sectionId.present ? data.sectionId.value : this.sectionId,
      isQuickSale:
          data.isQuickSale.present ? data.isQuickSale.value : this.isQuickSale,
      isFavorite:
          data.isFavorite.present ? data.isFavorite.value : this.isFavorite,
      appliedCount: data.appliedCount.present
          ? data.appliedCount.value
          : this.appliedCount,
      lastAppliedAt: data.lastAppliedAt.present
          ? data.lastAppliedAt.value
          : this.lastAppliedAt,
      favoritedAt:
          data.favoritedAt.present ? data.favoritedAt.value : this.favoritedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalQuickSaleProduct(')
          ..write('productId: $productId, ')
          ..write('companyId: $companyId, ')
          ..write('storeId: $storeId, ')
          ..write('sectionId: $sectionId, ')
          ..write('isQuickSale: $isQuickSale, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('appliedCount: $appliedCount, ')
          ..write('lastAppliedAt: $lastAppliedAt, ')
          ..write('favoritedAt: $favoritedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      productId,
      companyId,
      storeId,
      sectionId,
      isQuickSale,
      isFavorite,
      appliedCount,
      lastAppliedAt,
      favoritedAt,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalQuickSaleProduct &&
          other.productId == this.productId &&
          other.companyId == this.companyId &&
          other.storeId == this.storeId &&
          other.sectionId == this.sectionId &&
          other.isQuickSale == this.isQuickSale &&
          other.isFavorite == this.isFavorite &&
          other.appliedCount == this.appliedCount &&
          other.lastAppliedAt == this.lastAppliedAt &&
          other.favoritedAt == this.favoritedAt &&
          other.updatedAt == this.updatedAt);
}

class LocalQuickSaleProductsCompanion
    extends UpdateCompanion<LocalQuickSaleProduct> {
  final Value<String> productId;
  final Value<String> companyId;
  final Value<String> storeId;
  final Value<String?> sectionId;
  final Value<bool> isQuickSale;
  final Value<bool> isFavorite;
  final Value<int> appliedCount;
  final Value<DateTime?> lastAppliedAt;
  final Value<DateTime?> favoritedAt;
  final Value<DateTime?> updatedAt;
  final Value<int> rowid;
  const LocalQuickSaleProductsCompanion({
    this.productId = const Value.absent(),
    this.companyId = const Value.absent(),
    this.storeId = const Value.absent(),
    this.sectionId = const Value.absent(),
    this.isQuickSale = const Value.absent(),
    this.isFavorite = const Value.absent(),
    this.appliedCount = const Value.absent(),
    this.lastAppliedAt = const Value.absent(),
    this.favoritedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalQuickSaleProductsCompanion.insert({
    required String productId,
    required String companyId,
    required String storeId,
    this.sectionId = const Value.absent(),
    this.isQuickSale = const Value.absent(),
    this.isFavorite = const Value.absent(),
    this.appliedCount = const Value.absent(),
    this.lastAppliedAt = const Value.absent(),
    this.favoritedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : productId = Value(productId),
        companyId = Value(companyId),
        storeId = Value(storeId);
  static Insertable<LocalQuickSaleProduct> custom({
    Expression<String>? productId,
    Expression<String>? companyId,
    Expression<String>? storeId,
    Expression<String>? sectionId,
    Expression<bool>? isQuickSale,
    Expression<bool>? isFavorite,
    Expression<int>? appliedCount,
    Expression<DateTime>? lastAppliedAt,
    Expression<DateTime>? favoritedAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (productId != null) 'product_id': productId,
      if (companyId != null) 'company_id': companyId,
      if (storeId != null) 'store_id': storeId,
      if (sectionId != null) 'section_id': sectionId,
      if (isQuickSale != null) 'is_quick_sale': isQuickSale,
      if (isFavorite != null) 'is_favorite': isFavorite,
      if (appliedCount != null) 'applied_count': appliedCount,
      if (lastAppliedAt != null) 'last_applied_at': lastAppliedAt,
      if (favoritedAt != null) 'favorited_at': favoritedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalQuickSaleProductsCompanion copyWith(
      {Value<String>? productId,
      Value<String>? companyId,
      Value<String>? storeId,
      Value<String?>? sectionId,
      Value<bool>? isQuickSale,
      Value<bool>? isFavorite,
      Value<int>? appliedCount,
      Value<DateTime?>? lastAppliedAt,
      Value<DateTime?>? favoritedAt,
      Value<DateTime?>? updatedAt,
      Value<int>? rowid}) {
    return LocalQuickSaleProductsCompanion(
      productId: productId ?? this.productId,
      companyId: companyId ?? this.companyId,
      storeId: storeId ?? this.storeId,
      sectionId: sectionId ?? this.sectionId,
      isQuickSale: isQuickSale ?? this.isQuickSale,
      isFavorite: isFavorite ?? this.isFavorite,
      appliedCount: appliedCount ?? this.appliedCount,
      lastAppliedAt: lastAppliedAt ?? this.lastAppliedAt,
      favoritedAt: favoritedAt ?? this.favoritedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (companyId.present) {
      map['company_id'] = Variable<String>(companyId.value);
    }
    if (storeId.present) {
      map['store_id'] = Variable<String>(storeId.value);
    }
    if (sectionId.present) {
      map['section_id'] = Variable<String>(sectionId.value);
    }
    if (isQuickSale.present) {
      map['is_quick_sale'] = Variable<bool>(isQuickSale.value);
    }
    if (isFavorite.present) {
      map['is_favorite'] = Variable<bool>(isFavorite.value);
    }
    if (appliedCount.present) {
      map['applied_count'] = Variable<int>(appliedCount.value);
    }
    if (lastAppliedAt.present) {
      map['last_applied_at'] = Variable<DateTime>(lastAppliedAt.value);
    }
    if (favoritedAt.present) {
      map['favorited_at'] = Variable<DateTime>(favoritedAt.value);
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
    return (StringBuffer('LocalQuickSaleProductsCompanion(')
          ..write('productId: $productId, ')
          ..write('companyId: $companyId, ')
          ..write('storeId: $storeId, ')
          ..write('sectionId: $sectionId, ')
          ..write('isQuickSale: $isQuickSale, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('appliedCount: $appliedCount, ')
          ..write('lastAppliedAt: $lastAppliedAt, ')
          ..write('favoritedAt: $favoritedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalQuickSaleUserFavoritesTable extends LocalQuickSaleUserFavorites
    with
        TableInfo<$LocalQuickSaleUserFavoritesTable,
            LocalQuickSaleUserFavorite> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalQuickSaleUserFavoritesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _productIdMeta =
      const VerificationMeta('productId');
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
      'product_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
      'user_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _companyIdMeta =
      const VerificationMeta('companyId');
  @override
  late final GeneratedColumn<String> companyId = GeneratedColumn<String>(
      'company_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _storeIdMeta =
      const VerificationMeta('storeId');
  @override
  late final GeneratedColumn<String> storeId = GeneratedColumn<String>(
      'store_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _isFavoriteMeta =
      const VerificationMeta('isFavorite');
  @override
  late final GeneratedColumn<bool> isFavorite = GeneratedColumn<bool>(
      'is_favorite', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_favorite" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _appliedCountMeta =
      const VerificationMeta('appliedCount');
  @override
  late final GeneratedColumn<int> appliedCount = GeneratedColumn<int>(
      'applied_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _lastAppliedAtMeta =
      const VerificationMeta('lastAppliedAt');
  @override
  late final GeneratedColumn<DateTime> lastAppliedAt =
      GeneratedColumn<DateTime>('last_applied_at', aliasedName, true,
          type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _favoritedAtMeta =
      const VerificationMeta('favoritedAt');
  @override
  late final GeneratedColumn<DateTime> favoritedAt = GeneratedColumn<DateTime>(
      'favorited_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        productId,
        userId,
        companyId,
        storeId,
        isFavorite,
        appliedCount,
        lastAppliedAt,
        favoritedAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_quick_sale_user_favorites';
  @override
  VerificationContext validateIntegrity(
      Insertable<LocalQuickSaleUserFavorite> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('product_id')) {
      context.handle(_productIdMeta,
          productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta));
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(_userIdMeta,
          userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta));
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('company_id')) {
      context.handle(_companyIdMeta,
          companyId.isAcceptableOrUnknown(data['company_id']!, _companyIdMeta));
    } else if (isInserting) {
      context.missing(_companyIdMeta);
    }
    if (data.containsKey('store_id')) {
      context.handle(_storeIdMeta,
          storeId.isAcceptableOrUnknown(data['store_id']!, _storeIdMeta));
    } else if (isInserting) {
      context.missing(_storeIdMeta);
    }
    if (data.containsKey('is_favorite')) {
      context.handle(
          _isFavoriteMeta,
          isFavorite.isAcceptableOrUnknown(
              data['is_favorite']!, _isFavoriteMeta));
    }
    if (data.containsKey('applied_count')) {
      context.handle(
          _appliedCountMeta,
          appliedCount.isAcceptableOrUnknown(
              data['applied_count']!, _appliedCountMeta));
    }
    if (data.containsKey('last_applied_at')) {
      context.handle(
          _lastAppliedAtMeta,
          lastAppliedAt.isAcceptableOrUnknown(
              data['last_applied_at']!, _lastAppliedAtMeta));
    }
    if (data.containsKey('favorited_at')) {
      context.handle(
          _favoritedAtMeta,
          favoritedAt.isAcceptableOrUnknown(
              data['favorited_at']!, _favoritedAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {productId, userId};
  @override
  LocalQuickSaleUserFavorite map(Map<String, dynamic> data,
      {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalQuickSaleUserFavorite(
      productId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}product_id'])!,
      userId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}user_id'])!,
      companyId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}company_id'])!,
      storeId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}store_id'])!,
      isFavorite: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_favorite'])!,
      appliedCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}applied_count'])!,
      lastAppliedAt: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}last_applied_at']),
      favoritedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}favorited_at']),
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at']),
    );
  }

  @override
  $LocalQuickSaleUserFavoritesTable createAlias(String alias) {
    return $LocalQuickSaleUserFavoritesTable(attachedDatabase, alias);
  }
}

class LocalQuickSaleUserFavorite extends DataClass
    implements Insertable<LocalQuickSaleUserFavorite> {
  final String productId;
  final String userId;
  final String companyId;
  final String storeId;
  final bool isFavorite;
  final int appliedCount;
  final DateTime? lastAppliedAt;
  final DateTime? favoritedAt;
  final DateTime? updatedAt;
  const LocalQuickSaleUserFavorite(
      {required this.productId,
      required this.userId,
      required this.companyId,
      required this.storeId,
      required this.isFavorite,
      required this.appliedCount,
      this.lastAppliedAt,
      this.favoritedAt,
      this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['product_id'] = Variable<String>(productId);
    map['user_id'] = Variable<String>(userId);
    map['company_id'] = Variable<String>(companyId);
    map['store_id'] = Variable<String>(storeId);
    map['is_favorite'] = Variable<bool>(isFavorite);
    map['applied_count'] = Variable<int>(appliedCount);
    if (!nullToAbsent || lastAppliedAt != null) {
      map['last_applied_at'] = Variable<DateTime>(lastAppliedAt);
    }
    if (!nullToAbsent || favoritedAt != null) {
      map['favorited_at'] = Variable<DateTime>(favoritedAt);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  LocalQuickSaleUserFavoritesCompanion toCompanion(bool nullToAbsent) {
    return LocalQuickSaleUserFavoritesCompanion(
      productId: Value(productId),
      userId: Value(userId),
      companyId: Value(companyId),
      storeId: Value(storeId),
      isFavorite: Value(isFavorite),
      appliedCount: Value(appliedCount),
      lastAppliedAt: lastAppliedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastAppliedAt),
      favoritedAt: favoritedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(favoritedAt),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory LocalQuickSaleUserFavorite.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalQuickSaleUserFavorite(
      productId: serializer.fromJson<String>(json['productId']),
      userId: serializer.fromJson<String>(json['userId']),
      companyId: serializer.fromJson<String>(json['companyId']),
      storeId: serializer.fromJson<String>(json['storeId']),
      isFavorite: serializer.fromJson<bool>(json['isFavorite']),
      appliedCount: serializer.fromJson<int>(json['appliedCount']),
      lastAppliedAt: serializer.fromJson<DateTime?>(json['lastAppliedAt']),
      favoritedAt: serializer.fromJson<DateTime?>(json['favoritedAt']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'productId': serializer.toJson<String>(productId),
      'userId': serializer.toJson<String>(userId),
      'companyId': serializer.toJson<String>(companyId),
      'storeId': serializer.toJson<String>(storeId),
      'isFavorite': serializer.toJson<bool>(isFavorite),
      'appliedCount': serializer.toJson<int>(appliedCount),
      'lastAppliedAt': serializer.toJson<DateTime?>(lastAppliedAt),
      'favoritedAt': serializer.toJson<DateTime?>(favoritedAt),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  LocalQuickSaleUserFavorite copyWith(
          {String? productId,
          String? userId,
          String? companyId,
          String? storeId,
          bool? isFavorite,
          int? appliedCount,
          Value<DateTime?> lastAppliedAt = const Value.absent(),
          Value<DateTime?> favoritedAt = const Value.absent(),
          Value<DateTime?> updatedAt = const Value.absent()}) =>
      LocalQuickSaleUserFavorite(
        productId: productId ?? this.productId,
        userId: userId ?? this.userId,
        companyId: companyId ?? this.companyId,
        storeId: storeId ?? this.storeId,
        isFavorite: isFavorite ?? this.isFavorite,
        appliedCount: appliedCount ?? this.appliedCount,
        lastAppliedAt:
            lastAppliedAt.present ? lastAppliedAt.value : this.lastAppliedAt,
        favoritedAt: favoritedAt.present ? favoritedAt.value : this.favoritedAt,
        updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
      );
  LocalQuickSaleUserFavorite copyWithCompanion(
      LocalQuickSaleUserFavoritesCompanion data) {
    return LocalQuickSaleUserFavorite(
      productId: data.productId.present ? data.productId.value : this.productId,
      userId: data.userId.present ? data.userId.value : this.userId,
      companyId: data.companyId.present ? data.companyId.value : this.companyId,
      storeId: data.storeId.present ? data.storeId.value : this.storeId,
      isFavorite:
          data.isFavorite.present ? data.isFavorite.value : this.isFavorite,
      appliedCount: data.appliedCount.present
          ? data.appliedCount.value
          : this.appliedCount,
      lastAppliedAt: data.lastAppliedAt.present
          ? data.lastAppliedAt.value
          : this.lastAppliedAt,
      favoritedAt:
          data.favoritedAt.present ? data.favoritedAt.value : this.favoritedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalQuickSaleUserFavorite(')
          ..write('productId: $productId, ')
          ..write('userId: $userId, ')
          ..write('companyId: $companyId, ')
          ..write('storeId: $storeId, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('appliedCount: $appliedCount, ')
          ..write('lastAppliedAt: $lastAppliedAt, ')
          ..write('favoritedAt: $favoritedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(productId, userId, companyId, storeId,
      isFavorite, appliedCount, lastAppliedAt, favoritedAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalQuickSaleUserFavorite &&
          other.productId == this.productId &&
          other.userId == this.userId &&
          other.companyId == this.companyId &&
          other.storeId == this.storeId &&
          other.isFavorite == this.isFavorite &&
          other.appliedCount == this.appliedCount &&
          other.lastAppliedAt == this.lastAppliedAt &&
          other.favoritedAt == this.favoritedAt &&
          other.updatedAt == this.updatedAt);
}

class LocalQuickSaleUserFavoritesCompanion
    extends UpdateCompanion<LocalQuickSaleUserFavorite> {
  final Value<String> productId;
  final Value<String> userId;
  final Value<String> companyId;
  final Value<String> storeId;
  final Value<bool> isFavorite;
  final Value<int> appliedCount;
  final Value<DateTime?> lastAppliedAt;
  final Value<DateTime?> favoritedAt;
  final Value<DateTime?> updatedAt;
  final Value<int> rowid;
  const LocalQuickSaleUserFavoritesCompanion({
    this.productId = const Value.absent(),
    this.userId = const Value.absent(),
    this.companyId = const Value.absent(),
    this.storeId = const Value.absent(),
    this.isFavorite = const Value.absent(),
    this.appliedCount = const Value.absent(),
    this.lastAppliedAt = const Value.absent(),
    this.favoritedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalQuickSaleUserFavoritesCompanion.insert({
    required String productId,
    required String userId,
    required String companyId,
    required String storeId,
    this.isFavorite = const Value.absent(),
    this.appliedCount = const Value.absent(),
    this.lastAppliedAt = const Value.absent(),
    this.favoritedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : productId = Value(productId),
        userId = Value(userId),
        companyId = Value(companyId),
        storeId = Value(storeId);
  static Insertable<LocalQuickSaleUserFavorite> custom({
    Expression<String>? productId,
    Expression<String>? userId,
    Expression<String>? companyId,
    Expression<String>? storeId,
    Expression<bool>? isFavorite,
    Expression<int>? appliedCount,
    Expression<DateTime>? lastAppliedAt,
    Expression<DateTime>? favoritedAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (productId != null) 'product_id': productId,
      if (userId != null) 'user_id': userId,
      if (companyId != null) 'company_id': companyId,
      if (storeId != null) 'store_id': storeId,
      if (isFavorite != null) 'is_favorite': isFavorite,
      if (appliedCount != null) 'applied_count': appliedCount,
      if (lastAppliedAt != null) 'last_applied_at': lastAppliedAt,
      if (favoritedAt != null) 'favorited_at': favoritedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalQuickSaleUserFavoritesCompanion copyWith(
      {Value<String>? productId,
      Value<String>? userId,
      Value<String>? companyId,
      Value<String>? storeId,
      Value<bool>? isFavorite,
      Value<int>? appliedCount,
      Value<DateTime?>? lastAppliedAt,
      Value<DateTime?>? favoritedAt,
      Value<DateTime?>? updatedAt,
      Value<int>? rowid}) {
    return LocalQuickSaleUserFavoritesCompanion(
      productId: productId ?? this.productId,
      userId: userId ?? this.userId,
      companyId: companyId ?? this.companyId,
      storeId: storeId ?? this.storeId,
      isFavorite: isFavorite ?? this.isFavorite,
      appliedCount: appliedCount ?? this.appliedCount,
      lastAppliedAt: lastAppliedAt ?? this.lastAppliedAt,
      favoritedAt: favoritedAt ?? this.favoritedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (companyId.present) {
      map['company_id'] = Variable<String>(companyId.value);
    }
    if (storeId.present) {
      map['store_id'] = Variable<String>(storeId.value);
    }
    if (isFavorite.present) {
      map['is_favorite'] = Variable<bool>(isFavorite.value);
    }
    if (appliedCount.present) {
      map['applied_count'] = Variable<int>(appliedCount.value);
    }
    if (lastAppliedAt.present) {
      map['last_applied_at'] = Variable<DateTime>(lastAppliedAt.value);
    }
    if (favoritedAt.present) {
      map['favorited_at'] = Variable<DateTime>(favoritedAt.value);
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
    return (StringBuffer('LocalQuickSaleUserFavoritesCompanion(')
          ..write('productId: $productId, ')
          ..write('userId: $userId, ')
          ..write('companyId: $companyId, ')
          ..write('storeId: $storeId, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('appliedCount: $appliedCount, ')
          ..write('lastAppliedAt: $lastAppliedAt, ')
          ..write('favoritedAt: $favoritedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalAppSettingsTable extends LocalAppSettings
    with TableInfo<$LocalAppSettingsTable, LocalAppSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalAppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
      'key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
      'value', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [key, value, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_app_settings';
  @override
  VerificationContext validateIntegrity(Insertable<LocalAppSetting> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
          _keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
          _valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  LocalAppSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalAppSetting(
      key: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}value'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $LocalAppSettingsTable createAlias(String alias) {
    return $LocalAppSettingsTable(attachedDatabase, alias);
  }
}

class LocalAppSetting extends DataClass implements Insertable<LocalAppSetting> {
  final String key;
  final String value;
  final DateTime updatedAt;
  const LocalAppSetting(
      {required this.key, required this.value, required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  LocalAppSettingsCompanion toCompanion(bool nullToAbsent) {
    return LocalAppSettingsCompanion(
      key: Value(key),
      value: Value(value),
      updatedAt: Value(updatedAt),
    );
  }

  factory LocalAppSetting.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalAppSetting(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  LocalAppSetting copyWith({String? key, String? value, DateTime? updatedAt}) =>
      LocalAppSetting(
        key: key ?? this.key,
        value: value ?? this.value,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  LocalAppSetting copyWithCompanion(LocalAppSettingsCompanion data) {
    return LocalAppSetting(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalAppSetting(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalAppSetting &&
          other.key == this.key &&
          other.value == this.value &&
          other.updatedAt == this.updatedAt);
}

class LocalAppSettingsCompanion extends UpdateCompanion<LocalAppSetting> {
  final Value<String> key;
  final Value<String> value;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const LocalAppSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalAppSettingsCompanion.insert({
    required String key,
    required String value,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  })  : key = Value(key),
        value = Value(value),
        updatedAt = Value(updatedAt);
  static Insertable<LocalAppSetting> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalAppSettingsCompanion copyWith(
      {Value<String>? key,
      Value<String>? value,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return LocalAppSettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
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
    return (StringBuffer('LocalAppSettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$VendoDatabase extends GeneratedDatabase {
  _$VendoDatabase(QueryExecutor e) : super(e);
  $VendoDatabaseManager get managers => $VendoDatabaseManager(this);
  late final $LocalStoresTable localStores = $LocalStoresTable(this);
  late final $LocalCategoriesTable localCategories =
      $LocalCategoriesTable(this);
  late final $LocalProductsTable localProducts = $LocalProductsTable(this);
  late final $LocalStockMovementsTable localStockMovements =
      $LocalStockMovementsTable(this);
  late final $LocalSalesTable localSales = $LocalSalesTable(this);
  late final $LocalSaleItemsTable localSaleItems = $LocalSaleItemsTable(this);
  late final $SyncOutboxTable syncOutbox = $SyncOutboxTable(this);
  late final $SyncCheckpointsTable syncCheckpoints =
      $SyncCheckpointsTable(this);
  late final $LocalQuickSaleSectionsTable localQuickSaleSections =
      $LocalQuickSaleSectionsTable(this);
  late final $LocalQuickSaleProductsTable localQuickSaleProducts =
      $LocalQuickSaleProductsTable(this);
  late final $LocalQuickSaleUserFavoritesTable localQuickSaleUserFavorites =
      $LocalQuickSaleUserFavoritesTable(this);
  late final $LocalAppSettingsTable localAppSettings =
      $LocalAppSettingsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        localStores,
        localCategories,
        localProducts,
        localStockMovements,
        localSales,
        localSaleItems,
        syncOutbox,
        syncCheckpoints,
        localQuickSaleSections,
        localQuickSaleProducts,
        localQuickSaleUserFavorites,
        localAppSettings
      ];
}

typedef $$LocalStoresTableCreateCompanionBuilder = LocalStoresCompanion
    Function({
  required String id,
  required String companyId,
  required String name,
  required String code,
  required String role,
  Value<bool> isActive,
  Value<int> rowid,
});
typedef $$LocalStoresTableUpdateCompanionBuilder = LocalStoresCompanion
    Function({
  Value<String> id,
  Value<String> companyId,
  Value<String> name,
  Value<String> code,
  Value<String> role,
  Value<bool> isActive,
  Value<int> rowid,
});

class $$LocalStoresTableFilterComposer
    extends Composer<_$VendoDatabase, $LocalStoresTable> {
  $$LocalStoresTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get companyId => $composableBuilder(
      column: $table.companyId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get code => $composableBuilder(
      column: $table.code, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get role => $composableBuilder(
      column: $table.role, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnFilters(column));
}

class $$LocalStoresTableOrderingComposer
    extends Composer<_$VendoDatabase, $LocalStoresTable> {
  $$LocalStoresTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get companyId => $composableBuilder(
      column: $table.companyId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get code => $composableBuilder(
      column: $table.code, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get role => $composableBuilder(
      column: $table.role, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnOrderings(column));
}

class $$LocalStoresTableAnnotationComposer
    extends Composer<_$VendoDatabase, $LocalStoresTable> {
  $$LocalStoresTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get companyId =>
      $composableBuilder(column: $table.companyId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);
}

class $$LocalStoresTableTableManager extends RootTableManager<
    _$VendoDatabase,
    $LocalStoresTable,
    LocalStore,
    $$LocalStoresTableFilterComposer,
    $$LocalStoresTableOrderingComposer,
    $$LocalStoresTableAnnotationComposer,
    $$LocalStoresTableCreateCompanionBuilder,
    $$LocalStoresTableUpdateCompanionBuilder,
    (
      LocalStore,
      BaseReferences<_$VendoDatabase, $LocalStoresTable, LocalStore>
    ),
    LocalStore,
    PrefetchHooks Function()> {
  $$LocalStoresTableTableManager(_$VendoDatabase db, $LocalStoresTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalStoresTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalStoresTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalStoresTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> companyId = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> code = const Value.absent(),
            Value<String> role = const Value.absent(),
            Value<bool> isActive = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalStoresCompanion(
            id: id,
            companyId: companyId,
            name: name,
            code: code,
            role: role,
            isActive: isActive,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String companyId,
            required String name,
            required String code,
            required String role,
            Value<bool> isActive = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalStoresCompanion.insert(
            id: id,
            companyId: companyId,
            name: name,
            code: code,
            role: role,
            isActive: isActive,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$LocalStoresTable, LocalStore>(table),
                    BaseReferences<_$VendoDatabase, $LocalStoresTable,
                        LocalStore>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LocalStoresTableProcessedTableManager = ProcessedTableManager<
    _$VendoDatabase,
    $LocalStoresTable,
    LocalStore,
    $$LocalStoresTableFilterComposer,
    $$LocalStoresTableOrderingComposer,
    $$LocalStoresTableAnnotationComposer,
    $$LocalStoresTableCreateCompanionBuilder,
    $$LocalStoresTableUpdateCompanionBuilder,
    (
      LocalStore,
      BaseReferences<_$VendoDatabase, $LocalStoresTable, LocalStore>
    ),
    LocalStore,
    PrefetchHooks Function()>;
typedef $$LocalCategoriesTableCreateCompanionBuilder = LocalCategoriesCompanion
    Function({
  required String id,
  required String companyId,
  required String storeId,
  required String name,
  Value<int> version,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<DateTime?> deletedAt,
  Value<int> rowid,
});
typedef $$LocalCategoriesTableUpdateCompanionBuilder = LocalCategoriesCompanion
    Function({
  Value<String> id,
  Value<String> companyId,
  Value<String> storeId,
  Value<String> name,
  Value<int> version,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<DateTime?> deletedAt,
  Value<int> rowid,
});

class $$LocalCategoriesTableFilterComposer
    extends Composer<_$VendoDatabase, $LocalCategoriesTable> {
  $$LocalCategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get companyId => $composableBuilder(
      column: $table.companyId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get storeId => $composableBuilder(
      column: $table.storeId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));
}

class $$LocalCategoriesTableOrderingComposer
    extends Composer<_$VendoDatabase, $LocalCategoriesTable> {
  $$LocalCategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get companyId => $composableBuilder(
      column: $table.companyId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get storeId => $composableBuilder(
      column: $table.storeId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));
}

class $$LocalCategoriesTableAnnotationComposer
    extends Composer<_$VendoDatabase, $LocalCategoriesTable> {
  $$LocalCategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get companyId =>
      $composableBuilder(column: $table.companyId, builder: (column) => column);

  GeneratedColumn<String> get storeId =>
      $composableBuilder(column: $table.storeId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$LocalCategoriesTableTableManager extends RootTableManager<
    _$VendoDatabase,
    $LocalCategoriesTable,
    LocalCategory,
    $$LocalCategoriesTableFilterComposer,
    $$LocalCategoriesTableOrderingComposer,
    $$LocalCategoriesTableAnnotationComposer,
    $$LocalCategoriesTableCreateCompanionBuilder,
    $$LocalCategoriesTableUpdateCompanionBuilder,
    (
      LocalCategory,
      BaseReferences<_$VendoDatabase, $LocalCategoriesTable, LocalCategory>
    ),
    LocalCategory,
    PrefetchHooks Function()> {
  $$LocalCategoriesTableTableManager(
      _$VendoDatabase db, $LocalCategoriesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalCategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalCategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalCategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> companyId = const Value.absent(),
            Value<String> storeId = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<int> version = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalCategoriesCompanion(
            id: id,
            companyId: companyId,
            storeId: storeId,
            name: name,
            version: version,
            createdAt: createdAt,
            updatedAt: updatedAt,
            deletedAt: deletedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String companyId,
            required String storeId,
            required String name,
            Value<int> version = const Value.absent(),
            required DateTime createdAt,
            required DateTime updatedAt,
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalCategoriesCompanion.insert(
            id: id,
            companyId: companyId,
            storeId: storeId,
            name: name,
            version: version,
            createdAt: createdAt,
            updatedAt: updatedAt,
            deletedAt: deletedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$LocalCategoriesTable, LocalCategory>(table),
                    BaseReferences<_$VendoDatabase, $LocalCategoriesTable,
                        LocalCategory>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LocalCategoriesTableProcessedTableManager = ProcessedTableManager<
    _$VendoDatabase,
    $LocalCategoriesTable,
    LocalCategory,
    $$LocalCategoriesTableFilterComposer,
    $$LocalCategoriesTableOrderingComposer,
    $$LocalCategoriesTableAnnotationComposer,
    $$LocalCategoriesTableCreateCompanionBuilder,
    $$LocalCategoriesTableUpdateCompanionBuilder,
    (
      LocalCategory,
      BaseReferences<_$VendoDatabase, $LocalCategoriesTable, LocalCategory>
    ),
    LocalCategory,
    PrefetchHooks Function()>;
typedef $$LocalProductsTableCreateCompanionBuilder = LocalProductsCompanion
    Function({
  required String id,
  required String companyId,
  required String storeId,
  Value<String?> categoryId,
  required String name,
  required String sku,
  Value<String?> barcode,
  Value<String> unit,
  Value<int> quantityScale,
  required int salePriceCents,
  Value<int?> costPriceCents,
  Value<int> stockQty,
  Value<int?> minStockQty,
  Value<bool> needsStockReview,
  Value<bool> isActive,
  Value<int> version,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$LocalProductsTableUpdateCompanionBuilder = LocalProductsCompanion
    Function({
  Value<String> id,
  Value<String> companyId,
  Value<String> storeId,
  Value<String?> categoryId,
  Value<String> name,
  Value<String> sku,
  Value<String?> barcode,
  Value<String> unit,
  Value<int> quantityScale,
  Value<int> salePriceCents,
  Value<int?> costPriceCents,
  Value<int> stockQty,
  Value<int?> minStockQty,
  Value<bool> needsStockReview,
  Value<bool> isActive,
  Value<int> version,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$LocalProductsTableFilterComposer
    extends Composer<_$VendoDatabase, $LocalProductsTable> {
  $$LocalProductsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get companyId => $composableBuilder(
      column: $table.companyId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get storeId => $composableBuilder(
      column: $table.storeId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sku => $composableBuilder(
      column: $table.sku, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get barcode => $composableBuilder(
      column: $table.barcode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get unit => $composableBuilder(
      column: $table.unit, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get quantityScale => $composableBuilder(
      column: $table.quantityScale, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get salePriceCents => $composableBuilder(
      column: $table.salePriceCents,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get costPriceCents => $composableBuilder(
      column: $table.costPriceCents,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get stockQty => $composableBuilder(
      column: $table.stockQty, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get minStockQty => $composableBuilder(
      column: $table.minStockQty, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get needsStockReview => $composableBuilder(
      column: $table.needsStockReview,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$LocalProductsTableOrderingComposer
    extends Composer<_$VendoDatabase, $LocalProductsTable> {
  $$LocalProductsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get companyId => $composableBuilder(
      column: $table.companyId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get storeId => $composableBuilder(
      column: $table.storeId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sku => $composableBuilder(
      column: $table.sku, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get barcode => $composableBuilder(
      column: $table.barcode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get unit => $composableBuilder(
      column: $table.unit, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get quantityScale => $composableBuilder(
      column: $table.quantityScale,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get salePriceCents => $composableBuilder(
      column: $table.salePriceCents,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get costPriceCents => $composableBuilder(
      column: $table.costPriceCents,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get stockQty => $composableBuilder(
      column: $table.stockQty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get minStockQty => $composableBuilder(
      column: $table.minStockQty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get needsStockReview => $composableBuilder(
      column: $table.needsStockReview,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$LocalProductsTableAnnotationComposer
    extends Composer<_$VendoDatabase, $LocalProductsTable> {
  $$LocalProductsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get companyId =>
      $composableBuilder(column: $table.companyId, builder: (column) => column);

  GeneratedColumn<String> get storeId =>
      $composableBuilder(column: $table.storeId, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
      column: $table.categoryId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get sku =>
      $composableBuilder(column: $table.sku, builder: (column) => column);

  GeneratedColumn<String> get barcode =>
      $composableBuilder(column: $table.barcode, builder: (column) => column);

  GeneratedColumn<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<int> get quantityScale => $composableBuilder(
      column: $table.quantityScale, builder: (column) => column);

  GeneratedColumn<int> get salePriceCents => $composableBuilder(
      column: $table.salePriceCents, builder: (column) => column);

  GeneratedColumn<int> get costPriceCents => $composableBuilder(
      column: $table.costPriceCents, builder: (column) => column);

  GeneratedColumn<int> get stockQty =>
      $composableBuilder(column: $table.stockQty, builder: (column) => column);

  GeneratedColumn<int> get minStockQty => $composableBuilder(
      column: $table.minStockQty, builder: (column) => column);

  GeneratedColumn<bool> get needsStockReview => $composableBuilder(
      column: $table.needsStockReview, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LocalProductsTableTableManager extends RootTableManager<
    _$VendoDatabase,
    $LocalProductsTable,
    LocalProduct,
    $$LocalProductsTableFilterComposer,
    $$LocalProductsTableOrderingComposer,
    $$LocalProductsTableAnnotationComposer,
    $$LocalProductsTableCreateCompanionBuilder,
    $$LocalProductsTableUpdateCompanionBuilder,
    (
      LocalProduct,
      BaseReferences<_$VendoDatabase, $LocalProductsTable, LocalProduct>
    ),
    LocalProduct,
    PrefetchHooks Function()> {
  $$LocalProductsTableTableManager(
      _$VendoDatabase db, $LocalProductsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalProductsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalProductsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalProductsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> companyId = const Value.absent(),
            Value<String> storeId = const Value.absent(),
            Value<String?> categoryId = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> sku = const Value.absent(),
            Value<String?> barcode = const Value.absent(),
            Value<String> unit = const Value.absent(),
            Value<int> quantityScale = const Value.absent(),
            Value<int> salePriceCents = const Value.absent(),
            Value<int?> costPriceCents = const Value.absent(),
            Value<int> stockQty = const Value.absent(),
            Value<int?> minStockQty = const Value.absent(),
            Value<bool> needsStockReview = const Value.absent(),
            Value<bool> isActive = const Value.absent(),
            Value<int> version = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalProductsCompanion(
            id: id,
            companyId: companyId,
            storeId: storeId,
            categoryId: categoryId,
            name: name,
            sku: sku,
            barcode: barcode,
            unit: unit,
            quantityScale: quantityScale,
            salePriceCents: salePriceCents,
            costPriceCents: costPriceCents,
            stockQty: stockQty,
            minStockQty: minStockQty,
            needsStockReview: needsStockReview,
            isActive: isActive,
            version: version,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String companyId,
            required String storeId,
            Value<String?> categoryId = const Value.absent(),
            required String name,
            required String sku,
            Value<String?> barcode = const Value.absent(),
            Value<String> unit = const Value.absent(),
            Value<int> quantityScale = const Value.absent(),
            required int salePriceCents,
            Value<int?> costPriceCents = const Value.absent(),
            Value<int> stockQty = const Value.absent(),
            Value<int?> minStockQty = const Value.absent(),
            Value<bool> needsStockReview = const Value.absent(),
            Value<bool> isActive = const Value.absent(),
            Value<int> version = const Value.absent(),
            required DateTime createdAt,
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalProductsCompanion.insert(
            id: id,
            companyId: companyId,
            storeId: storeId,
            categoryId: categoryId,
            name: name,
            sku: sku,
            barcode: barcode,
            unit: unit,
            quantityScale: quantityScale,
            salePriceCents: salePriceCents,
            costPriceCents: costPriceCents,
            stockQty: stockQty,
            minStockQty: minStockQty,
            needsStockReview: needsStockReview,
            isActive: isActive,
            version: version,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$LocalProductsTable, LocalProduct>(table),
                    BaseReferences<_$VendoDatabase, $LocalProductsTable,
                        LocalProduct>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LocalProductsTableProcessedTableManager = ProcessedTableManager<
    _$VendoDatabase,
    $LocalProductsTable,
    LocalProduct,
    $$LocalProductsTableFilterComposer,
    $$LocalProductsTableOrderingComposer,
    $$LocalProductsTableAnnotationComposer,
    $$LocalProductsTableCreateCompanionBuilder,
    $$LocalProductsTableUpdateCompanionBuilder,
    (
      LocalProduct,
      BaseReferences<_$VendoDatabase, $LocalProductsTable, LocalProduct>
    ),
    LocalProduct,
    PrefetchHooks Function()>;
typedef $$LocalStockMovementsTableCreateCompanionBuilder
    = LocalStockMovementsCompanion Function({
  required String id,
  required String companyId,
  required String storeId,
  required String productId,
  Value<String?> saleId,
  Value<String?> saleItemId,
  required String type,
  required int quantityDelta,
  Value<String?> reason,
  required String operationId,
  required DateTime createdAt,
  Value<int> rowid,
});
typedef $$LocalStockMovementsTableUpdateCompanionBuilder
    = LocalStockMovementsCompanion Function({
  Value<String> id,
  Value<String> companyId,
  Value<String> storeId,
  Value<String> productId,
  Value<String?> saleId,
  Value<String?> saleItemId,
  Value<String> type,
  Value<int> quantityDelta,
  Value<String?> reason,
  Value<String> operationId,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

class $$LocalStockMovementsTableFilterComposer
    extends Composer<_$VendoDatabase, $LocalStockMovementsTable> {
  $$LocalStockMovementsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get companyId => $composableBuilder(
      column: $table.companyId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get storeId => $composableBuilder(
      column: $table.storeId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get productId => $composableBuilder(
      column: $table.productId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get saleId => $composableBuilder(
      column: $table.saleId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get saleItemId => $composableBuilder(
      column: $table.saleItemId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get quantityDelta => $composableBuilder(
      column: $table.quantityDelta, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get reason => $composableBuilder(
      column: $table.reason, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get operationId => $composableBuilder(
      column: $table.operationId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$LocalStockMovementsTableOrderingComposer
    extends Composer<_$VendoDatabase, $LocalStockMovementsTable> {
  $$LocalStockMovementsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get companyId => $composableBuilder(
      column: $table.companyId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get storeId => $composableBuilder(
      column: $table.storeId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get productId => $composableBuilder(
      column: $table.productId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get saleId => $composableBuilder(
      column: $table.saleId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get saleItemId => $composableBuilder(
      column: $table.saleItemId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get quantityDelta => $composableBuilder(
      column: $table.quantityDelta,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get reason => $composableBuilder(
      column: $table.reason, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get operationId => $composableBuilder(
      column: $table.operationId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$LocalStockMovementsTableAnnotationComposer
    extends Composer<_$VendoDatabase, $LocalStockMovementsTable> {
  $$LocalStockMovementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get companyId =>
      $composableBuilder(column: $table.companyId, builder: (column) => column);

  GeneratedColumn<String> get storeId =>
      $composableBuilder(column: $table.storeId, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<String> get saleId =>
      $composableBuilder(column: $table.saleId, builder: (column) => column);

  GeneratedColumn<String> get saleItemId => $composableBuilder(
      column: $table.saleItemId, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<int> get quantityDelta => $composableBuilder(
      column: $table.quantityDelta, builder: (column) => column);

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<String> get operationId => $composableBuilder(
      column: $table.operationId, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$LocalStockMovementsTableTableManager extends RootTableManager<
    _$VendoDatabase,
    $LocalStockMovementsTable,
    LocalStockMovement,
    $$LocalStockMovementsTableFilterComposer,
    $$LocalStockMovementsTableOrderingComposer,
    $$LocalStockMovementsTableAnnotationComposer,
    $$LocalStockMovementsTableCreateCompanionBuilder,
    $$LocalStockMovementsTableUpdateCompanionBuilder,
    (
      LocalStockMovement,
      BaseReferences<_$VendoDatabase, $LocalStockMovementsTable,
          LocalStockMovement>
    ),
    LocalStockMovement,
    PrefetchHooks Function()> {
  $$LocalStockMovementsTableTableManager(
      _$VendoDatabase db, $LocalStockMovementsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalStockMovementsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalStockMovementsTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalStockMovementsTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> companyId = const Value.absent(),
            Value<String> storeId = const Value.absent(),
            Value<String> productId = const Value.absent(),
            Value<String?> saleId = const Value.absent(),
            Value<String?> saleItemId = const Value.absent(),
            Value<String> type = const Value.absent(),
            Value<int> quantityDelta = const Value.absent(),
            Value<String?> reason = const Value.absent(),
            Value<String> operationId = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalStockMovementsCompanion(
            id: id,
            companyId: companyId,
            storeId: storeId,
            productId: productId,
            saleId: saleId,
            saleItemId: saleItemId,
            type: type,
            quantityDelta: quantityDelta,
            reason: reason,
            operationId: operationId,
            createdAt: createdAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String companyId,
            required String storeId,
            required String productId,
            Value<String?> saleId = const Value.absent(),
            Value<String?> saleItemId = const Value.absent(),
            required String type,
            required int quantityDelta,
            Value<String?> reason = const Value.absent(),
            required String operationId,
            required DateTime createdAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalStockMovementsCompanion.insert(
            id: id,
            companyId: companyId,
            storeId: storeId,
            productId: productId,
            saleId: saleId,
            saleItemId: saleItemId,
            type: type,
            quantityDelta: quantityDelta,
            reason: reason,
            operationId: operationId,
            createdAt: createdAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$LocalStockMovementsTable, LocalStockMovement>(
                        table),
                    BaseReferences<_$VendoDatabase, $LocalStockMovementsTable,
                        LocalStockMovement>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LocalStockMovementsTableProcessedTableManager = ProcessedTableManager<
    _$VendoDatabase,
    $LocalStockMovementsTable,
    LocalStockMovement,
    $$LocalStockMovementsTableFilterComposer,
    $$LocalStockMovementsTableOrderingComposer,
    $$LocalStockMovementsTableAnnotationComposer,
    $$LocalStockMovementsTableCreateCompanionBuilder,
    $$LocalStockMovementsTableUpdateCompanionBuilder,
    (
      LocalStockMovement,
      BaseReferences<_$VendoDatabase, $LocalStockMovementsTable,
          LocalStockMovement>
    ),
    LocalStockMovement,
    PrefetchHooks Function()>;
typedef $$LocalSalesTableCreateCompanionBuilder = LocalSalesCompanion Function({
  required String id,
  required String companyId,
  required String storeId,
  required String createdByUserId,
  Value<String?> createdByUserName,
  required String folio,
  Value<String> status,
  Value<String> paymentMethod,
  required int totalCents,
  Value<String?> notes,
  Value<String?> cancellationReason,
  required String operationId,
  required DateTime createdAt,
  Value<DateTime?> cancelledAt,
  Value<DateTime?> syncedAt,
  Value<int> rowid,
});
typedef $$LocalSalesTableUpdateCompanionBuilder = LocalSalesCompanion Function({
  Value<String> id,
  Value<String> companyId,
  Value<String> storeId,
  Value<String> createdByUserId,
  Value<String?> createdByUserName,
  Value<String> folio,
  Value<String> status,
  Value<String> paymentMethod,
  Value<int> totalCents,
  Value<String?> notes,
  Value<String?> cancellationReason,
  Value<String> operationId,
  Value<DateTime> createdAt,
  Value<DateTime?> cancelledAt,
  Value<DateTime?> syncedAt,
  Value<int> rowid,
});

class $$LocalSalesTableFilterComposer
    extends Composer<_$VendoDatabase, $LocalSalesTable> {
  $$LocalSalesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get companyId => $composableBuilder(
      column: $table.companyId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get storeId => $composableBuilder(
      column: $table.storeId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get createdByUserId => $composableBuilder(
      column: $table.createdByUserId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get createdByUserName => $composableBuilder(
      column: $table.createdByUserName,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get folio => $composableBuilder(
      column: $table.folio, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get paymentMethod => $composableBuilder(
      column: $table.paymentMethod, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get totalCents => $composableBuilder(
      column: $table.totalCents, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get cancellationReason => $composableBuilder(
      column: $table.cancellationReason,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get operationId => $composableBuilder(
      column: $table.operationId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get cancelledAt => $composableBuilder(
      column: $table.cancelledAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
      column: $table.syncedAt, builder: (column) => ColumnFilters(column));
}

class $$LocalSalesTableOrderingComposer
    extends Composer<_$VendoDatabase, $LocalSalesTable> {
  $$LocalSalesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get companyId => $composableBuilder(
      column: $table.companyId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get storeId => $composableBuilder(
      column: $table.storeId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get createdByUserId => $composableBuilder(
      column: $table.createdByUserId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get createdByUserName => $composableBuilder(
      column: $table.createdByUserName,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get folio => $composableBuilder(
      column: $table.folio, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get paymentMethod => $composableBuilder(
      column: $table.paymentMethod,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalCents => $composableBuilder(
      column: $table.totalCents, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get cancellationReason => $composableBuilder(
      column: $table.cancellationReason,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get operationId => $composableBuilder(
      column: $table.operationId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get cancelledAt => $composableBuilder(
      column: $table.cancelledAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
      column: $table.syncedAt, builder: (column) => ColumnOrderings(column));
}

class $$LocalSalesTableAnnotationComposer
    extends Composer<_$VendoDatabase, $LocalSalesTable> {
  $$LocalSalesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get companyId =>
      $composableBuilder(column: $table.companyId, builder: (column) => column);

  GeneratedColumn<String> get storeId =>
      $composableBuilder(column: $table.storeId, builder: (column) => column);

  GeneratedColumn<String> get createdByUserId => $composableBuilder(
      column: $table.createdByUserId, builder: (column) => column);

  GeneratedColumn<String> get createdByUserName => $composableBuilder(
      column: $table.createdByUserName, builder: (column) => column);

  GeneratedColumn<String> get folio =>
      $composableBuilder(column: $table.folio, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get paymentMethod => $composableBuilder(
      column: $table.paymentMethod, builder: (column) => column);

  GeneratedColumn<int> get totalCents => $composableBuilder(
      column: $table.totalCents, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get cancellationReason => $composableBuilder(
      column: $table.cancellationReason, builder: (column) => column);

  GeneratedColumn<String> get operationId => $composableBuilder(
      column: $table.operationId, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get cancelledAt => $composableBuilder(
      column: $table.cancelledAt, builder: (column) => column);

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);
}

class $$LocalSalesTableTableManager extends RootTableManager<
    _$VendoDatabase,
    $LocalSalesTable,
    LocalSale,
    $$LocalSalesTableFilterComposer,
    $$LocalSalesTableOrderingComposer,
    $$LocalSalesTableAnnotationComposer,
    $$LocalSalesTableCreateCompanionBuilder,
    $$LocalSalesTableUpdateCompanionBuilder,
    (LocalSale, BaseReferences<_$VendoDatabase, $LocalSalesTable, LocalSale>),
    LocalSale,
    PrefetchHooks Function()> {
  $$LocalSalesTableTableManager(_$VendoDatabase db, $LocalSalesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalSalesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalSalesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalSalesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> companyId = const Value.absent(),
            Value<String> storeId = const Value.absent(),
            Value<String> createdByUserId = const Value.absent(),
            Value<String?> createdByUserName = const Value.absent(),
            Value<String> folio = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<String> paymentMethod = const Value.absent(),
            Value<int> totalCents = const Value.absent(),
            Value<String?> notes = const Value.absent(),
            Value<String?> cancellationReason = const Value.absent(),
            Value<String> operationId = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime?> cancelledAt = const Value.absent(),
            Value<DateTime?> syncedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalSalesCompanion(
            id: id,
            companyId: companyId,
            storeId: storeId,
            createdByUserId: createdByUserId,
            createdByUserName: createdByUserName,
            folio: folio,
            status: status,
            paymentMethod: paymentMethod,
            totalCents: totalCents,
            notes: notes,
            cancellationReason: cancellationReason,
            operationId: operationId,
            createdAt: createdAt,
            cancelledAt: cancelledAt,
            syncedAt: syncedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String companyId,
            required String storeId,
            required String createdByUserId,
            Value<String?> createdByUserName = const Value.absent(),
            required String folio,
            Value<String> status = const Value.absent(),
            Value<String> paymentMethod = const Value.absent(),
            required int totalCents,
            Value<String?> notes = const Value.absent(),
            Value<String?> cancellationReason = const Value.absent(),
            required String operationId,
            required DateTime createdAt,
            Value<DateTime?> cancelledAt = const Value.absent(),
            Value<DateTime?> syncedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalSalesCompanion.insert(
            id: id,
            companyId: companyId,
            storeId: storeId,
            createdByUserId: createdByUserId,
            createdByUserName: createdByUserName,
            folio: folio,
            status: status,
            paymentMethod: paymentMethod,
            totalCents: totalCents,
            notes: notes,
            cancellationReason: cancellationReason,
            operationId: operationId,
            createdAt: createdAt,
            cancelledAt: cancelledAt,
            syncedAt: syncedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$LocalSalesTable, LocalSale>(table),
                    BaseReferences<_$VendoDatabase, $LocalSalesTable,
                        LocalSale>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LocalSalesTableProcessedTableManager = ProcessedTableManager<
    _$VendoDatabase,
    $LocalSalesTable,
    LocalSale,
    $$LocalSalesTableFilterComposer,
    $$LocalSalesTableOrderingComposer,
    $$LocalSalesTableAnnotationComposer,
    $$LocalSalesTableCreateCompanionBuilder,
    $$LocalSalesTableUpdateCompanionBuilder,
    (LocalSale, BaseReferences<_$VendoDatabase, $LocalSalesTable, LocalSale>),
    LocalSale,
    PrefetchHooks Function()>;
typedef $$LocalSaleItemsTableCreateCompanionBuilder = LocalSaleItemsCompanion
    Function({
  required String id,
  required String companyId,
  required String storeId,
  required String saleId,
  required String productId,
  required String productNameSnapshot,
  required String skuSnapshot,
  required String unitSnapshot,
  required int quantity,
  Value<int> quantityScale,
  required int unitPriceCents,
  Value<int?> unitCostCents,
  required int subtotalCents,
  Value<int> rowid,
});
typedef $$LocalSaleItemsTableUpdateCompanionBuilder = LocalSaleItemsCompanion
    Function({
  Value<String> id,
  Value<String> companyId,
  Value<String> storeId,
  Value<String> saleId,
  Value<String> productId,
  Value<String> productNameSnapshot,
  Value<String> skuSnapshot,
  Value<String> unitSnapshot,
  Value<int> quantity,
  Value<int> quantityScale,
  Value<int> unitPriceCents,
  Value<int?> unitCostCents,
  Value<int> subtotalCents,
  Value<int> rowid,
});

class $$LocalSaleItemsTableFilterComposer
    extends Composer<_$VendoDatabase, $LocalSaleItemsTable> {
  $$LocalSaleItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get companyId => $composableBuilder(
      column: $table.companyId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get storeId => $composableBuilder(
      column: $table.storeId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get saleId => $composableBuilder(
      column: $table.saleId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get productId => $composableBuilder(
      column: $table.productId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get productNameSnapshot => $composableBuilder(
      column: $table.productNameSnapshot,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get skuSnapshot => $composableBuilder(
      column: $table.skuSnapshot, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get unitSnapshot => $composableBuilder(
      column: $table.unitSnapshot, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get quantity => $composableBuilder(
      column: $table.quantity, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get quantityScale => $composableBuilder(
      column: $table.quantityScale, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get unitPriceCents => $composableBuilder(
      column: $table.unitPriceCents,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get unitCostCents => $composableBuilder(
      column: $table.unitCostCents, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get subtotalCents => $composableBuilder(
      column: $table.subtotalCents, builder: (column) => ColumnFilters(column));
}

class $$LocalSaleItemsTableOrderingComposer
    extends Composer<_$VendoDatabase, $LocalSaleItemsTable> {
  $$LocalSaleItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get companyId => $composableBuilder(
      column: $table.companyId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get storeId => $composableBuilder(
      column: $table.storeId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get saleId => $composableBuilder(
      column: $table.saleId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get productId => $composableBuilder(
      column: $table.productId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get productNameSnapshot => $composableBuilder(
      column: $table.productNameSnapshot,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get skuSnapshot => $composableBuilder(
      column: $table.skuSnapshot, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get unitSnapshot => $composableBuilder(
      column: $table.unitSnapshot,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get quantity => $composableBuilder(
      column: $table.quantity, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get quantityScale => $composableBuilder(
      column: $table.quantityScale,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get unitPriceCents => $composableBuilder(
      column: $table.unitPriceCents,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get unitCostCents => $composableBuilder(
      column: $table.unitCostCents,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get subtotalCents => $composableBuilder(
      column: $table.subtotalCents,
      builder: (column) => ColumnOrderings(column));
}

class $$LocalSaleItemsTableAnnotationComposer
    extends Composer<_$VendoDatabase, $LocalSaleItemsTable> {
  $$LocalSaleItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get companyId =>
      $composableBuilder(column: $table.companyId, builder: (column) => column);

  GeneratedColumn<String> get storeId =>
      $composableBuilder(column: $table.storeId, builder: (column) => column);

  GeneratedColumn<String> get saleId =>
      $composableBuilder(column: $table.saleId, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<String> get productNameSnapshot => $composableBuilder(
      column: $table.productNameSnapshot, builder: (column) => column);

  GeneratedColumn<String> get skuSnapshot => $composableBuilder(
      column: $table.skuSnapshot, builder: (column) => column);

  GeneratedColumn<String> get unitSnapshot => $composableBuilder(
      column: $table.unitSnapshot, builder: (column) => column);

  GeneratedColumn<int> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => column);

  GeneratedColumn<int> get quantityScale => $composableBuilder(
      column: $table.quantityScale, builder: (column) => column);

  GeneratedColumn<int> get unitPriceCents => $composableBuilder(
      column: $table.unitPriceCents, builder: (column) => column);

  GeneratedColumn<int> get unitCostCents => $composableBuilder(
      column: $table.unitCostCents, builder: (column) => column);

  GeneratedColumn<int> get subtotalCents => $composableBuilder(
      column: $table.subtotalCents, builder: (column) => column);
}

class $$LocalSaleItemsTableTableManager extends RootTableManager<
    _$VendoDatabase,
    $LocalSaleItemsTable,
    LocalSaleItem,
    $$LocalSaleItemsTableFilterComposer,
    $$LocalSaleItemsTableOrderingComposer,
    $$LocalSaleItemsTableAnnotationComposer,
    $$LocalSaleItemsTableCreateCompanionBuilder,
    $$LocalSaleItemsTableUpdateCompanionBuilder,
    (
      LocalSaleItem,
      BaseReferences<_$VendoDatabase, $LocalSaleItemsTable, LocalSaleItem>
    ),
    LocalSaleItem,
    PrefetchHooks Function()> {
  $$LocalSaleItemsTableTableManager(
      _$VendoDatabase db, $LocalSaleItemsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalSaleItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalSaleItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalSaleItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> companyId = const Value.absent(),
            Value<String> storeId = const Value.absent(),
            Value<String> saleId = const Value.absent(),
            Value<String> productId = const Value.absent(),
            Value<String> productNameSnapshot = const Value.absent(),
            Value<String> skuSnapshot = const Value.absent(),
            Value<String> unitSnapshot = const Value.absent(),
            Value<int> quantity = const Value.absent(),
            Value<int> quantityScale = const Value.absent(),
            Value<int> unitPriceCents = const Value.absent(),
            Value<int?> unitCostCents = const Value.absent(),
            Value<int> subtotalCents = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalSaleItemsCompanion(
            id: id,
            companyId: companyId,
            storeId: storeId,
            saleId: saleId,
            productId: productId,
            productNameSnapshot: productNameSnapshot,
            skuSnapshot: skuSnapshot,
            unitSnapshot: unitSnapshot,
            quantity: quantity,
            quantityScale: quantityScale,
            unitPriceCents: unitPriceCents,
            unitCostCents: unitCostCents,
            subtotalCents: subtotalCents,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String companyId,
            required String storeId,
            required String saleId,
            required String productId,
            required String productNameSnapshot,
            required String skuSnapshot,
            required String unitSnapshot,
            required int quantity,
            Value<int> quantityScale = const Value.absent(),
            required int unitPriceCents,
            Value<int?> unitCostCents = const Value.absent(),
            required int subtotalCents,
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalSaleItemsCompanion.insert(
            id: id,
            companyId: companyId,
            storeId: storeId,
            saleId: saleId,
            productId: productId,
            productNameSnapshot: productNameSnapshot,
            skuSnapshot: skuSnapshot,
            unitSnapshot: unitSnapshot,
            quantity: quantity,
            quantityScale: quantityScale,
            unitPriceCents: unitPriceCents,
            unitCostCents: unitCostCents,
            subtotalCents: subtotalCents,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$LocalSaleItemsTable, LocalSaleItem>(table),
                    BaseReferences<_$VendoDatabase, $LocalSaleItemsTable,
                        LocalSaleItem>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LocalSaleItemsTableProcessedTableManager = ProcessedTableManager<
    _$VendoDatabase,
    $LocalSaleItemsTable,
    LocalSaleItem,
    $$LocalSaleItemsTableFilterComposer,
    $$LocalSaleItemsTableOrderingComposer,
    $$LocalSaleItemsTableAnnotationComposer,
    $$LocalSaleItemsTableCreateCompanionBuilder,
    $$LocalSaleItemsTableUpdateCompanionBuilder,
    (
      LocalSaleItem,
      BaseReferences<_$VendoDatabase, $LocalSaleItemsTable, LocalSaleItem>
    ),
    LocalSaleItem,
    PrefetchHooks Function()>;
typedef $$SyncOutboxTableCreateCompanionBuilder = SyncOutboxCompanion Function({
  required String operationId,
  required String companyId,
  required String storeId,
  required String entityType,
  required String entityId,
  required String payloadJson,
  Value<int> retryCount,
  Value<String?> lastError,
  required DateTime createdAt,
  Value<DateTime?> syncedAt,
  Value<int> rowid,
});
typedef $$SyncOutboxTableUpdateCompanionBuilder = SyncOutboxCompanion Function({
  Value<String> operationId,
  Value<String> companyId,
  Value<String> storeId,
  Value<String> entityType,
  Value<String> entityId,
  Value<String> payloadJson,
  Value<int> retryCount,
  Value<String?> lastError,
  Value<DateTime> createdAt,
  Value<DateTime?> syncedAt,
  Value<int> rowid,
});

class $$SyncOutboxTableFilterComposer
    extends Composer<_$VendoDatabase, $SyncOutboxTable> {
  $$SyncOutboxTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get operationId => $composableBuilder(
      column: $table.operationId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get companyId => $composableBuilder(
      column: $table.companyId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get storeId => $composableBuilder(
      column: $table.storeId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get entityType => $composableBuilder(
      column: $table.entityType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get entityId => $composableBuilder(
      column: $table.entityId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get payloadJson => $composableBuilder(
      column: $table.payloadJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get retryCount => $composableBuilder(
      column: $table.retryCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lastError => $composableBuilder(
      column: $table.lastError, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
      column: $table.syncedAt, builder: (column) => ColumnFilters(column));
}

class $$SyncOutboxTableOrderingComposer
    extends Composer<_$VendoDatabase, $SyncOutboxTable> {
  $$SyncOutboxTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get operationId => $composableBuilder(
      column: $table.operationId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get companyId => $composableBuilder(
      column: $table.companyId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get storeId => $composableBuilder(
      column: $table.storeId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get entityType => $composableBuilder(
      column: $table.entityType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get entityId => $composableBuilder(
      column: $table.entityId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get payloadJson => $composableBuilder(
      column: $table.payloadJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get retryCount => $composableBuilder(
      column: $table.retryCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lastError => $composableBuilder(
      column: $table.lastError, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
      column: $table.syncedAt, builder: (column) => ColumnOrderings(column));
}

class $$SyncOutboxTableAnnotationComposer
    extends Composer<_$VendoDatabase, $SyncOutboxTable> {
  $$SyncOutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get operationId => $composableBuilder(
      column: $table.operationId, builder: (column) => column);

  GeneratedColumn<String> get companyId =>
      $composableBuilder(column: $table.companyId, builder: (column) => column);

  GeneratedColumn<String> get storeId =>
      $composableBuilder(column: $table.storeId, builder: (column) => column);

  GeneratedColumn<String> get entityType => $composableBuilder(
      column: $table.entityType, builder: (column) => column);

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
      column: $table.payloadJson, builder: (column) => column);

  GeneratedColumn<int> get retryCount => $composableBuilder(
      column: $table.retryCount, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);
}

class $$SyncOutboxTableTableManager extends RootTableManager<
    _$VendoDatabase,
    $SyncOutboxTable,
    SyncOutboxData,
    $$SyncOutboxTableFilterComposer,
    $$SyncOutboxTableOrderingComposer,
    $$SyncOutboxTableAnnotationComposer,
    $$SyncOutboxTableCreateCompanionBuilder,
    $$SyncOutboxTableUpdateCompanionBuilder,
    (
      SyncOutboxData,
      BaseReferences<_$VendoDatabase, $SyncOutboxTable, SyncOutboxData>
    ),
    SyncOutboxData,
    PrefetchHooks Function()> {
  $$SyncOutboxTableTableManager(_$VendoDatabase db, $SyncOutboxTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncOutboxTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncOutboxTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncOutboxTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> operationId = const Value.absent(),
            Value<String> companyId = const Value.absent(),
            Value<String> storeId = const Value.absent(),
            Value<String> entityType = const Value.absent(),
            Value<String> entityId = const Value.absent(),
            Value<String> payloadJson = const Value.absent(),
            Value<int> retryCount = const Value.absent(),
            Value<String?> lastError = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime?> syncedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SyncOutboxCompanion(
            operationId: operationId,
            companyId: companyId,
            storeId: storeId,
            entityType: entityType,
            entityId: entityId,
            payloadJson: payloadJson,
            retryCount: retryCount,
            lastError: lastError,
            createdAt: createdAt,
            syncedAt: syncedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String operationId,
            required String companyId,
            required String storeId,
            required String entityType,
            required String entityId,
            required String payloadJson,
            Value<int> retryCount = const Value.absent(),
            Value<String?> lastError = const Value.absent(),
            required DateTime createdAt,
            Value<DateTime?> syncedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SyncOutboxCompanion.insert(
            operationId: operationId,
            companyId: companyId,
            storeId: storeId,
            entityType: entityType,
            entityId: entityId,
            payloadJson: payloadJson,
            retryCount: retryCount,
            lastError: lastError,
            createdAt: createdAt,
            syncedAt: syncedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$SyncOutboxTable, SyncOutboxData>(table),
                    BaseReferences<_$VendoDatabase, $SyncOutboxTable,
                        SyncOutboxData>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$SyncOutboxTableProcessedTableManager = ProcessedTableManager<
    _$VendoDatabase,
    $SyncOutboxTable,
    SyncOutboxData,
    $$SyncOutboxTableFilterComposer,
    $$SyncOutboxTableOrderingComposer,
    $$SyncOutboxTableAnnotationComposer,
    $$SyncOutboxTableCreateCompanionBuilder,
    $$SyncOutboxTableUpdateCompanionBuilder,
    (
      SyncOutboxData,
      BaseReferences<_$VendoDatabase, $SyncOutboxTable, SyncOutboxData>
    ),
    SyncOutboxData,
    PrefetchHooks Function()>;
typedef $$SyncCheckpointsTableCreateCompanionBuilder = SyncCheckpointsCompanion
    Function({
  required String storeId,
  required String companyId,
  Value<DateTime?> lastPullAt,
  Value<DateTime?> lastSalesPullAt,
  Value<int> rowid,
});
typedef $$SyncCheckpointsTableUpdateCompanionBuilder = SyncCheckpointsCompanion
    Function({
  Value<String> storeId,
  Value<String> companyId,
  Value<DateTime?> lastPullAt,
  Value<DateTime?> lastSalesPullAt,
  Value<int> rowid,
});

class $$SyncCheckpointsTableFilterComposer
    extends Composer<_$VendoDatabase, $SyncCheckpointsTable> {
  $$SyncCheckpointsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get storeId => $composableBuilder(
      column: $table.storeId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get companyId => $composableBuilder(
      column: $table.companyId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastPullAt => $composableBuilder(
      column: $table.lastPullAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastSalesPullAt => $composableBuilder(
      column: $table.lastSalesPullAt,
      builder: (column) => ColumnFilters(column));
}

class $$SyncCheckpointsTableOrderingComposer
    extends Composer<_$VendoDatabase, $SyncCheckpointsTable> {
  $$SyncCheckpointsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get storeId => $composableBuilder(
      column: $table.storeId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get companyId => $composableBuilder(
      column: $table.companyId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastPullAt => $composableBuilder(
      column: $table.lastPullAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastSalesPullAt => $composableBuilder(
      column: $table.lastSalesPullAt,
      builder: (column) => ColumnOrderings(column));
}

class $$SyncCheckpointsTableAnnotationComposer
    extends Composer<_$VendoDatabase, $SyncCheckpointsTable> {
  $$SyncCheckpointsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get storeId =>
      $composableBuilder(column: $table.storeId, builder: (column) => column);

  GeneratedColumn<String> get companyId =>
      $composableBuilder(column: $table.companyId, builder: (column) => column);

  GeneratedColumn<DateTime> get lastPullAt => $composableBuilder(
      column: $table.lastPullAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastSalesPullAt => $composableBuilder(
      column: $table.lastSalesPullAt, builder: (column) => column);
}

class $$SyncCheckpointsTableTableManager extends RootTableManager<
    _$VendoDatabase,
    $SyncCheckpointsTable,
    SyncCheckpoint,
    $$SyncCheckpointsTableFilterComposer,
    $$SyncCheckpointsTableOrderingComposer,
    $$SyncCheckpointsTableAnnotationComposer,
    $$SyncCheckpointsTableCreateCompanionBuilder,
    $$SyncCheckpointsTableUpdateCompanionBuilder,
    (
      SyncCheckpoint,
      BaseReferences<_$VendoDatabase, $SyncCheckpointsTable, SyncCheckpoint>
    ),
    SyncCheckpoint,
    PrefetchHooks Function()> {
  $$SyncCheckpointsTableTableManager(
      _$VendoDatabase db, $SyncCheckpointsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncCheckpointsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncCheckpointsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncCheckpointsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> storeId = const Value.absent(),
            Value<String> companyId = const Value.absent(),
            Value<DateTime?> lastPullAt = const Value.absent(),
            Value<DateTime?> lastSalesPullAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SyncCheckpointsCompanion(
            storeId: storeId,
            companyId: companyId,
            lastPullAt: lastPullAt,
            lastSalesPullAt: lastSalesPullAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String storeId,
            required String companyId,
            Value<DateTime?> lastPullAt = const Value.absent(),
            Value<DateTime?> lastSalesPullAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SyncCheckpointsCompanion.insert(
            storeId: storeId,
            companyId: companyId,
            lastPullAt: lastPullAt,
            lastSalesPullAt: lastSalesPullAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$SyncCheckpointsTable, SyncCheckpoint>(table),
                    BaseReferences<_$VendoDatabase, $SyncCheckpointsTable,
                        SyncCheckpoint>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$SyncCheckpointsTableProcessedTableManager = ProcessedTableManager<
    _$VendoDatabase,
    $SyncCheckpointsTable,
    SyncCheckpoint,
    $$SyncCheckpointsTableFilterComposer,
    $$SyncCheckpointsTableOrderingComposer,
    $$SyncCheckpointsTableAnnotationComposer,
    $$SyncCheckpointsTableCreateCompanionBuilder,
    $$SyncCheckpointsTableUpdateCompanionBuilder,
    (
      SyncCheckpoint,
      BaseReferences<_$VendoDatabase, $SyncCheckpointsTable, SyncCheckpoint>
    ),
    SyncCheckpoint,
    PrefetchHooks Function()>;
typedef $$LocalQuickSaleSectionsTableCreateCompanionBuilder
    = LocalQuickSaleSectionsCompanion Function({
  required String id,
  required String companyId,
  required String storeId,
  required String name,
  Value<String?> iconEmoji,
  Value<int> sortOrder,
  required DateTime createdAt,
  Value<DateTime?> updatedAt,
  Value<DateTime?> deletedAt,
  Value<int> rowid,
});
typedef $$LocalQuickSaleSectionsTableUpdateCompanionBuilder
    = LocalQuickSaleSectionsCompanion Function({
  Value<String> id,
  Value<String> companyId,
  Value<String> storeId,
  Value<String> name,
  Value<String?> iconEmoji,
  Value<int> sortOrder,
  Value<DateTime> createdAt,
  Value<DateTime?> updatedAt,
  Value<DateTime?> deletedAt,
  Value<int> rowid,
});

class $$LocalQuickSaleSectionsTableFilterComposer
    extends Composer<_$VendoDatabase, $LocalQuickSaleSectionsTable> {
  $$LocalQuickSaleSectionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get companyId => $composableBuilder(
      column: $table.companyId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get storeId => $composableBuilder(
      column: $table.storeId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get iconEmoji => $composableBuilder(
      column: $table.iconEmoji, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sortOrder => $composableBuilder(
      column: $table.sortOrder, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));
}

class $$LocalQuickSaleSectionsTableOrderingComposer
    extends Composer<_$VendoDatabase, $LocalQuickSaleSectionsTable> {
  $$LocalQuickSaleSectionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get companyId => $composableBuilder(
      column: $table.companyId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get storeId => $composableBuilder(
      column: $table.storeId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get iconEmoji => $composableBuilder(
      column: $table.iconEmoji, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sortOrder => $composableBuilder(
      column: $table.sortOrder, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));
}

class $$LocalQuickSaleSectionsTableAnnotationComposer
    extends Composer<_$VendoDatabase, $LocalQuickSaleSectionsTable> {
  $$LocalQuickSaleSectionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get companyId =>
      $composableBuilder(column: $table.companyId, builder: (column) => column);

  GeneratedColumn<String> get storeId =>
      $composableBuilder(column: $table.storeId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get iconEmoji =>
      $composableBuilder(column: $table.iconEmoji, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$LocalQuickSaleSectionsTableTableManager extends RootTableManager<
    _$VendoDatabase,
    $LocalQuickSaleSectionsTable,
    LocalQuickSaleSection,
    $$LocalQuickSaleSectionsTableFilterComposer,
    $$LocalQuickSaleSectionsTableOrderingComposer,
    $$LocalQuickSaleSectionsTableAnnotationComposer,
    $$LocalQuickSaleSectionsTableCreateCompanionBuilder,
    $$LocalQuickSaleSectionsTableUpdateCompanionBuilder,
    (
      LocalQuickSaleSection,
      BaseReferences<_$VendoDatabase, $LocalQuickSaleSectionsTable,
          LocalQuickSaleSection>
    ),
    LocalQuickSaleSection,
    PrefetchHooks Function()> {
  $$LocalQuickSaleSectionsTableTableManager(
      _$VendoDatabase db, $LocalQuickSaleSectionsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalQuickSaleSectionsTableFilterComposer(
                  $db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalQuickSaleSectionsTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalQuickSaleSectionsTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> companyId = const Value.absent(),
            Value<String> storeId = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String?> iconEmoji = const Value.absent(),
            Value<int> sortOrder = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalQuickSaleSectionsCompanion(
            id: id,
            companyId: companyId,
            storeId: storeId,
            name: name,
            iconEmoji: iconEmoji,
            sortOrder: sortOrder,
            createdAt: createdAt,
            updatedAt: updatedAt,
            deletedAt: deletedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String companyId,
            required String storeId,
            required String name,
            Value<String?> iconEmoji = const Value.absent(),
            Value<int> sortOrder = const Value.absent(),
            required DateTime createdAt,
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalQuickSaleSectionsCompanion.insert(
            id: id,
            companyId: companyId,
            storeId: storeId,
            name: name,
            iconEmoji: iconEmoji,
            sortOrder: sortOrder,
            createdAt: createdAt,
            updatedAt: updatedAt,
            deletedAt: deletedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$LocalQuickSaleSectionsTable,
                        LocalQuickSaleSection>(table),
                    BaseReferences<
                        _$VendoDatabase,
                        $LocalQuickSaleSectionsTable,
                        LocalQuickSaleSection>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LocalQuickSaleSectionsTableProcessedTableManager
    = ProcessedTableManager<
        _$VendoDatabase,
        $LocalQuickSaleSectionsTable,
        LocalQuickSaleSection,
        $$LocalQuickSaleSectionsTableFilterComposer,
        $$LocalQuickSaleSectionsTableOrderingComposer,
        $$LocalQuickSaleSectionsTableAnnotationComposer,
        $$LocalQuickSaleSectionsTableCreateCompanionBuilder,
        $$LocalQuickSaleSectionsTableUpdateCompanionBuilder,
        (
          LocalQuickSaleSection,
          BaseReferences<_$VendoDatabase, $LocalQuickSaleSectionsTable,
              LocalQuickSaleSection>
        ),
        LocalQuickSaleSection,
        PrefetchHooks Function()>;
typedef $$LocalQuickSaleProductsTableCreateCompanionBuilder
    = LocalQuickSaleProductsCompanion Function({
  required String productId,
  required String companyId,
  required String storeId,
  Value<String?> sectionId,
  Value<bool> isQuickSale,
  Value<bool> isFavorite,
  Value<int> appliedCount,
  Value<DateTime?> lastAppliedAt,
  Value<DateTime?> favoritedAt,
  Value<DateTime?> updatedAt,
  Value<int> rowid,
});
typedef $$LocalQuickSaleProductsTableUpdateCompanionBuilder
    = LocalQuickSaleProductsCompanion Function({
  Value<String> productId,
  Value<String> companyId,
  Value<String> storeId,
  Value<String?> sectionId,
  Value<bool> isQuickSale,
  Value<bool> isFavorite,
  Value<int> appliedCount,
  Value<DateTime?> lastAppliedAt,
  Value<DateTime?> favoritedAt,
  Value<DateTime?> updatedAt,
  Value<int> rowid,
});

class $$LocalQuickSaleProductsTableFilterComposer
    extends Composer<_$VendoDatabase, $LocalQuickSaleProductsTable> {
  $$LocalQuickSaleProductsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get productId => $composableBuilder(
      column: $table.productId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get companyId => $composableBuilder(
      column: $table.companyId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get storeId => $composableBuilder(
      column: $table.storeId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sectionId => $composableBuilder(
      column: $table.sectionId, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isQuickSale => $composableBuilder(
      column: $table.isQuickSale, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isFavorite => $composableBuilder(
      column: $table.isFavorite, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get appliedCount => $composableBuilder(
      column: $table.appliedCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastAppliedAt => $composableBuilder(
      column: $table.lastAppliedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get favoritedAt => $composableBuilder(
      column: $table.favoritedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$LocalQuickSaleProductsTableOrderingComposer
    extends Composer<_$VendoDatabase, $LocalQuickSaleProductsTable> {
  $$LocalQuickSaleProductsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get productId => $composableBuilder(
      column: $table.productId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get companyId => $composableBuilder(
      column: $table.companyId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get storeId => $composableBuilder(
      column: $table.storeId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sectionId => $composableBuilder(
      column: $table.sectionId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isQuickSale => $composableBuilder(
      column: $table.isQuickSale, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isFavorite => $composableBuilder(
      column: $table.isFavorite, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get appliedCount => $composableBuilder(
      column: $table.appliedCount,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastAppliedAt => $composableBuilder(
      column: $table.lastAppliedAt,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get favoritedAt => $composableBuilder(
      column: $table.favoritedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$LocalQuickSaleProductsTableAnnotationComposer
    extends Composer<_$VendoDatabase, $LocalQuickSaleProductsTable> {
  $$LocalQuickSaleProductsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<String> get companyId =>
      $composableBuilder(column: $table.companyId, builder: (column) => column);

  GeneratedColumn<String> get storeId =>
      $composableBuilder(column: $table.storeId, builder: (column) => column);

  GeneratedColumn<String> get sectionId =>
      $composableBuilder(column: $table.sectionId, builder: (column) => column);

  GeneratedColumn<bool> get isQuickSale => $composableBuilder(
      column: $table.isQuickSale, builder: (column) => column);

  GeneratedColumn<bool> get isFavorite => $composableBuilder(
      column: $table.isFavorite, builder: (column) => column);

  GeneratedColumn<int> get appliedCount => $composableBuilder(
      column: $table.appliedCount, builder: (column) => column);

  GeneratedColumn<DateTime> get lastAppliedAt => $composableBuilder(
      column: $table.lastAppliedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get favoritedAt => $composableBuilder(
      column: $table.favoritedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LocalQuickSaleProductsTableTableManager extends RootTableManager<
    _$VendoDatabase,
    $LocalQuickSaleProductsTable,
    LocalQuickSaleProduct,
    $$LocalQuickSaleProductsTableFilterComposer,
    $$LocalQuickSaleProductsTableOrderingComposer,
    $$LocalQuickSaleProductsTableAnnotationComposer,
    $$LocalQuickSaleProductsTableCreateCompanionBuilder,
    $$LocalQuickSaleProductsTableUpdateCompanionBuilder,
    (
      LocalQuickSaleProduct,
      BaseReferences<_$VendoDatabase, $LocalQuickSaleProductsTable,
          LocalQuickSaleProduct>
    ),
    LocalQuickSaleProduct,
    PrefetchHooks Function()> {
  $$LocalQuickSaleProductsTableTableManager(
      _$VendoDatabase db, $LocalQuickSaleProductsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalQuickSaleProductsTableFilterComposer(
                  $db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalQuickSaleProductsTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalQuickSaleProductsTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> productId = const Value.absent(),
            Value<String> companyId = const Value.absent(),
            Value<String> storeId = const Value.absent(),
            Value<String?> sectionId = const Value.absent(),
            Value<bool> isQuickSale = const Value.absent(),
            Value<bool> isFavorite = const Value.absent(),
            Value<int> appliedCount = const Value.absent(),
            Value<DateTime?> lastAppliedAt = const Value.absent(),
            Value<DateTime?> favoritedAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalQuickSaleProductsCompanion(
            productId: productId,
            companyId: companyId,
            storeId: storeId,
            sectionId: sectionId,
            isQuickSale: isQuickSale,
            isFavorite: isFavorite,
            appliedCount: appliedCount,
            lastAppliedAt: lastAppliedAt,
            favoritedAt: favoritedAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String productId,
            required String companyId,
            required String storeId,
            Value<String?> sectionId = const Value.absent(),
            Value<bool> isQuickSale = const Value.absent(),
            Value<bool> isFavorite = const Value.absent(),
            Value<int> appliedCount = const Value.absent(),
            Value<DateTime?> lastAppliedAt = const Value.absent(),
            Value<DateTime?> favoritedAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalQuickSaleProductsCompanion.insert(
            productId: productId,
            companyId: companyId,
            storeId: storeId,
            sectionId: sectionId,
            isQuickSale: isQuickSale,
            isFavorite: isFavorite,
            appliedCount: appliedCount,
            lastAppliedAt: lastAppliedAt,
            favoritedAt: favoritedAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$LocalQuickSaleProductsTable,
                        LocalQuickSaleProduct>(table),
                    BaseReferences<
                        _$VendoDatabase,
                        $LocalQuickSaleProductsTable,
                        LocalQuickSaleProduct>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LocalQuickSaleProductsTableProcessedTableManager
    = ProcessedTableManager<
        _$VendoDatabase,
        $LocalQuickSaleProductsTable,
        LocalQuickSaleProduct,
        $$LocalQuickSaleProductsTableFilterComposer,
        $$LocalQuickSaleProductsTableOrderingComposer,
        $$LocalQuickSaleProductsTableAnnotationComposer,
        $$LocalQuickSaleProductsTableCreateCompanionBuilder,
        $$LocalQuickSaleProductsTableUpdateCompanionBuilder,
        (
          LocalQuickSaleProduct,
          BaseReferences<_$VendoDatabase, $LocalQuickSaleProductsTable,
              LocalQuickSaleProduct>
        ),
        LocalQuickSaleProduct,
        PrefetchHooks Function()>;
typedef $$LocalQuickSaleUserFavoritesTableCreateCompanionBuilder
    = LocalQuickSaleUserFavoritesCompanion Function({
  required String productId,
  required String userId,
  required String companyId,
  required String storeId,
  Value<bool> isFavorite,
  Value<int> appliedCount,
  Value<DateTime?> lastAppliedAt,
  Value<DateTime?> favoritedAt,
  Value<DateTime?> updatedAt,
  Value<int> rowid,
});
typedef $$LocalQuickSaleUserFavoritesTableUpdateCompanionBuilder
    = LocalQuickSaleUserFavoritesCompanion Function({
  Value<String> productId,
  Value<String> userId,
  Value<String> companyId,
  Value<String> storeId,
  Value<bool> isFavorite,
  Value<int> appliedCount,
  Value<DateTime?> lastAppliedAt,
  Value<DateTime?> favoritedAt,
  Value<DateTime?> updatedAt,
  Value<int> rowid,
});

class $$LocalQuickSaleUserFavoritesTableFilterComposer
    extends Composer<_$VendoDatabase, $LocalQuickSaleUserFavoritesTable> {
  $$LocalQuickSaleUserFavoritesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get productId => $composableBuilder(
      column: $table.productId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get userId => $composableBuilder(
      column: $table.userId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get companyId => $composableBuilder(
      column: $table.companyId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get storeId => $composableBuilder(
      column: $table.storeId, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isFavorite => $composableBuilder(
      column: $table.isFavorite, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get appliedCount => $composableBuilder(
      column: $table.appliedCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastAppliedAt => $composableBuilder(
      column: $table.lastAppliedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get favoritedAt => $composableBuilder(
      column: $table.favoritedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$LocalQuickSaleUserFavoritesTableOrderingComposer
    extends Composer<_$VendoDatabase, $LocalQuickSaleUserFavoritesTable> {
  $$LocalQuickSaleUserFavoritesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get productId => $composableBuilder(
      column: $table.productId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get userId => $composableBuilder(
      column: $table.userId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get companyId => $composableBuilder(
      column: $table.companyId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get storeId => $composableBuilder(
      column: $table.storeId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isFavorite => $composableBuilder(
      column: $table.isFavorite, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get appliedCount => $composableBuilder(
      column: $table.appliedCount,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastAppliedAt => $composableBuilder(
      column: $table.lastAppliedAt,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get favoritedAt => $composableBuilder(
      column: $table.favoritedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$LocalQuickSaleUserFavoritesTableAnnotationComposer
    extends Composer<_$VendoDatabase, $LocalQuickSaleUserFavoritesTable> {
  $$LocalQuickSaleUserFavoritesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get companyId =>
      $composableBuilder(column: $table.companyId, builder: (column) => column);

  GeneratedColumn<String> get storeId =>
      $composableBuilder(column: $table.storeId, builder: (column) => column);

  GeneratedColumn<bool> get isFavorite => $composableBuilder(
      column: $table.isFavorite, builder: (column) => column);

  GeneratedColumn<int> get appliedCount => $composableBuilder(
      column: $table.appliedCount, builder: (column) => column);

  GeneratedColumn<DateTime> get lastAppliedAt => $composableBuilder(
      column: $table.lastAppliedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get favoritedAt => $composableBuilder(
      column: $table.favoritedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LocalQuickSaleUserFavoritesTableTableManager extends RootTableManager<
    _$VendoDatabase,
    $LocalQuickSaleUserFavoritesTable,
    LocalQuickSaleUserFavorite,
    $$LocalQuickSaleUserFavoritesTableFilterComposer,
    $$LocalQuickSaleUserFavoritesTableOrderingComposer,
    $$LocalQuickSaleUserFavoritesTableAnnotationComposer,
    $$LocalQuickSaleUserFavoritesTableCreateCompanionBuilder,
    $$LocalQuickSaleUserFavoritesTableUpdateCompanionBuilder,
    (
      LocalQuickSaleUserFavorite,
      BaseReferences<_$VendoDatabase, $LocalQuickSaleUserFavoritesTable,
          LocalQuickSaleUserFavorite>
    ),
    LocalQuickSaleUserFavorite,
    PrefetchHooks Function()> {
  $$LocalQuickSaleUserFavoritesTableTableManager(
      _$VendoDatabase db, $LocalQuickSaleUserFavoritesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalQuickSaleUserFavoritesTableFilterComposer(
                  $db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalQuickSaleUserFavoritesTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalQuickSaleUserFavoritesTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> productId = const Value.absent(),
            Value<String> userId = const Value.absent(),
            Value<String> companyId = const Value.absent(),
            Value<String> storeId = const Value.absent(),
            Value<bool> isFavorite = const Value.absent(),
            Value<int> appliedCount = const Value.absent(),
            Value<DateTime?> lastAppliedAt = const Value.absent(),
            Value<DateTime?> favoritedAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalQuickSaleUserFavoritesCompanion(
            productId: productId,
            userId: userId,
            companyId: companyId,
            storeId: storeId,
            isFavorite: isFavorite,
            appliedCount: appliedCount,
            lastAppliedAt: lastAppliedAt,
            favoritedAt: favoritedAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String productId,
            required String userId,
            required String companyId,
            required String storeId,
            Value<bool> isFavorite = const Value.absent(),
            Value<int> appliedCount = const Value.absent(),
            Value<DateTime?> lastAppliedAt = const Value.absent(),
            Value<DateTime?> favoritedAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalQuickSaleUserFavoritesCompanion.insert(
            productId: productId,
            userId: userId,
            companyId: companyId,
            storeId: storeId,
            isFavorite: isFavorite,
            appliedCount: appliedCount,
            lastAppliedAt: lastAppliedAt,
            favoritedAt: favoritedAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$LocalQuickSaleUserFavoritesTable,
                        LocalQuickSaleUserFavorite>(table),
                    BaseReferences<
                        _$VendoDatabase,
                        $LocalQuickSaleUserFavoritesTable,
                        LocalQuickSaleUserFavorite>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LocalQuickSaleUserFavoritesTableProcessedTableManager
    = ProcessedTableManager<
        _$VendoDatabase,
        $LocalQuickSaleUserFavoritesTable,
        LocalQuickSaleUserFavorite,
        $$LocalQuickSaleUserFavoritesTableFilterComposer,
        $$LocalQuickSaleUserFavoritesTableOrderingComposer,
        $$LocalQuickSaleUserFavoritesTableAnnotationComposer,
        $$LocalQuickSaleUserFavoritesTableCreateCompanionBuilder,
        $$LocalQuickSaleUserFavoritesTableUpdateCompanionBuilder,
        (
          LocalQuickSaleUserFavorite,
          BaseReferences<_$VendoDatabase, $LocalQuickSaleUserFavoritesTable,
              LocalQuickSaleUserFavorite>
        ),
        LocalQuickSaleUserFavorite,
        PrefetchHooks Function()>;
typedef $$LocalAppSettingsTableCreateCompanionBuilder
    = LocalAppSettingsCompanion Function({
  required String key,
  required String value,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$LocalAppSettingsTableUpdateCompanionBuilder
    = LocalAppSettingsCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$LocalAppSettingsTableFilterComposer
    extends Composer<_$VendoDatabase, $LocalAppSettingsTable> {
  $$LocalAppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$LocalAppSettingsTableOrderingComposer
    extends Composer<_$VendoDatabase, $LocalAppSettingsTable> {
  $$LocalAppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$LocalAppSettingsTableAnnotationComposer
    extends Composer<_$VendoDatabase, $LocalAppSettingsTable> {
  $$LocalAppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LocalAppSettingsTableTableManager extends RootTableManager<
    _$VendoDatabase,
    $LocalAppSettingsTable,
    LocalAppSetting,
    $$LocalAppSettingsTableFilterComposer,
    $$LocalAppSettingsTableOrderingComposer,
    $$LocalAppSettingsTableAnnotationComposer,
    $$LocalAppSettingsTableCreateCompanionBuilder,
    $$LocalAppSettingsTableUpdateCompanionBuilder,
    (
      LocalAppSetting,
      BaseReferences<_$VendoDatabase, $LocalAppSettingsTable, LocalAppSetting>
    ),
    LocalAppSetting,
    PrefetchHooks Function()> {
  $$LocalAppSettingsTableTableManager(
      _$VendoDatabase db, $LocalAppSettingsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalAppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalAppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalAppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalAppSettingsCompanion(
            key: key,
            value: value,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String key,
            required String value,
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalAppSettingsCompanion.insert(
            key: key,
            value: value,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$LocalAppSettingsTable, LocalAppSetting>(table),
                    BaseReferences<_$VendoDatabase, $LocalAppSettingsTable,
                        LocalAppSetting>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LocalAppSettingsTableProcessedTableManager = ProcessedTableManager<
    _$VendoDatabase,
    $LocalAppSettingsTable,
    LocalAppSetting,
    $$LocalAppSettingsTableFilterComposer,
    $$LocalAppSettingsTableOrderingComposer,
    $$LocalAppSettingsTableAnnotationComposer,
    $$LocalAppSettingsTableCreateCompanionBuilder,
    $$LocalAppSettingsTableUpdateCompanionBuilder,
    (
      LocalAppSetting,
      BaseReferences<_$VendoDatabase, $LocalAppSettingsTable, LocalAppSetting>
    ),
    LocalAppSetting,
    PrefetchHooks Function()>;

class $VendoDatabaseManager {
  final _$VendoDatabase _db;
  $VendoDatabaseManager(this._db);
  $$LocalStoresTableTableManager get localStores =>
      $$LocalStoresTableTableManager(_db, _db.localStores);
  $$LocalCategoriesTableTableManager get localCategories =>
      $$LocalCategoriesTableTableManager(_db, _db.localCategories);
  $$LocalProductsTableTableManager get localProducts =>
      $$LocalProductsTableTableManager(_db, _db.localProducts);
  $$LocalStockMovementsTableTableManager get localStockMovements =>
      $$LocalStockMovementsTableTableManager(_db, _db.localStockMovements);
  $$LocalSalesTableTableManager get localSales =>
      $$LocalSalesTableTableManager(_db, _db.localSales);
  $$LocalSaleItemsTableTableManager get localSaleItems =>
      $$LocalSaleItemsTableTableManager(_db, _db.localSaleItems);
  $$SyncOutboxTableTableManager get syncOutbox =>
      $$SyncOutboxTableTableManager(_db, _db.syncOutbox);
  $$SyncCheckpointsTableTableManager get syncCheckpoints =>
      $$SyncCheckpointsTableTableManager(_db, _db.syncCheckpoints);
  $$LocalQuickSaleSectionsTableTableManager get localQuickSaleSections =>
      $$LocalQuickSaleSectionsTableTableManager(
          _db, _db.localQuickSaleSections);
  $$LocalQuickSaleProductsTableTableManager get localQuickSaleProducts =>
      $$LocalQuickSaleProductsTableTableManager(
          _db, _db.localQuickSaleProducts);
  $$LocalQuickSaleUserFavoritesTableTableManager
      get localQuickSaleUserFavorites =>
          $$LocalQuickSaleUserFavoritesTableTableManager(
              _db, _db.localQuickSaleUserFavorites);
  $$LocalAppSettingsTableTableManager get localAppSettings =>
      $$LocalAppSettingsTableTableManager(_db, _db.localAppSettings);
}
