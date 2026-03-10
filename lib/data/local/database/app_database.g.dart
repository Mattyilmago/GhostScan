// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $DevicesTable extends Devices with TableInfo<$DevicesTable, DeviceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DevicesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _ipMeta = const VerificationMeta('ip');
  @override
  late final GeneratedColumn<String> ip = GeneratedColumn<String>(
    'ip',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _macMeta = const VerificationMeta('mac');
  @override
  late final GeneratedColumn<String> mac = GeneratedColumn<String>(
    'mac',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hostnameMeta = const VerificationMeta(
    'hostname',
  );
  @override
  late final GeneratedColumn<String> hostname = GeneratedColumn<String>(
    'hostname',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _vendorMeta = const VerificationMeta('vendor');
  @override
  late final GeneratedColumn<String> vendor = GeneratedColumn<String>(
    'vendor',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deviceTypeMeta = const VerificationMeta(
    'deviceType',
  );
  @override
  late final GeneratedColumn<String> deviceType = GeneratedColumn<String>(
    'device_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('unknown'),
  );
  static const VerificationMeta _firstSeenMeta = const VerificationMeta(
    'firstSeen',
  );
  @override
  late final GeneratedColumn<DateTime> firstSeen = GeneratedColumn<DateTime>(
    'first_seen',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastSeenMeta = const VerificationMeta(
    'lastSeen',
  );
  @override
  late final GeneratedColumn<DateTime> lastSeen = GeneratedColumn<DateTime>(
    'last_seen',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isTrustedMeta = const VerificationMeta(
    'isTrusted',
  );
  @override
  late final GeneratedColumn<bool> isTrusted = GeneratedColumn<bool>(
    'is_trusted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_trusted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _ssdpInfoMeta = const VerificationMeta(
    'ssdpInfo',
  );
  @override
  late final GeneratedColumn<String> ssdpInfo = GeneratedColumn<String>(
    'ssdp_info',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _netbiosInfoMeta = const VerificationMeta(
    'netbiosInfo',
  );
  @override
  late final GeneratedColumn<String> netbiosInfo = GeneratedColumn<String>(
    'netbios_info',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mdnsInfoMeta = const VerificationMeta(
    'mdnsInfo',
  );
  @override
  late final GeneratedColumn<String> mdnsInfo = GeneratedColumn<String>(
    'mdns_info',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ip,
    mac,
    hostname,
    vendor,
    deviceType,
    firstSeen,
    lastSeen,
    isTrusted,
    ssdpInfo,
    netbiosInfo,
    mdnsInfo,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'devices';
  @override
  VerificationContext validateIntegrity(
    Insertable<DeviceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('ip')) {
      context.handle(_ipMeta, ip.isAcceptableOrUnknown(data['ip']!, _ipMeta));
    } else if (isInserting) {
      context.missing(_ipMeta);
    }
    if (data.containsKey('mac')) {
      context.handle(
        _macMeta,
        mac.isAcceptableOrUnknown(data['mac']!, _macMeta),
      );
    } else if (isInserting) {
      context.missing(_macMeta);
    }
    if (data.containsKey('hostname')) {
      context.handle(
        _hostnameMeta,
        hostname.isAcceptableOrUnknown(data['hostname']!, _hostnameMeta),
      );
    }
    if (data.containsKey('vendor')) {
      context.handle(
        _vendorMeta,
        vendor.isAcceptableOrUnknown(data['vendor']!, _vendorMeta),
      );
    }
    if (data.containsKey('device_type')) {
      context.handle(
        _deviceTypeMeta,
        deviceType.isAcceptableOrUnknown(data['device_type']!, _deviceTypeMeta),
      );
    }
    if (data.containsKey('first_seen')) {
      context.handle(
        _firstSeenMeta,
        firstSeen.isAcceptableOrUnknown(data['first_seen']!, _firstSeenMeta),
      );
    } else if (isInserting) {
      context.missing(_firstSeenMeta);
    }
    if (data.containsKey('last_seen')) {
      context.handle(
        _lastSeenMeta,
        lastSeen.isAcceptableOrUnknown(data['last_seen']!, _lastSeenMeta),
      );
    } else if (isInserting) {
      context.missing(_lastSeenMeta);
    }
    if (data.containsKey('is_trusted')) {
      context.handle(
        _isTrustedMeta,
        isTrusted.isAcceptableOrUnknown(data['is_trusted']!, _isTrustedMeta),
      );
    }
    if (data.containsKey('ssdp_info')) {
      context.handle(
        _ssdpInfoMeta,
        ssdpInfo.isAcceptableOrUnknown(data['ssdp_info']!, _ssdpInfoMeta),
      );
    }
    if (data.containsKey('netbios_info')) {
      context.handle(
        _netbiosInfoMeta,
        netbiosInfo.isAcceptableOrUnknown(
          data['netbios_info']!,
          _netbiosInfoMeta,
        ),
      );
    }
    if (data.containsKey('mdns_info')) {
      context.handle(
        _mdnsInfoMeta,
        mdnsInfo.isAcceptableOrUnknown(data['mdns_info']!, _mdnsInfoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DeviceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DeviceRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      ip: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ip'],
      )!,
      mac: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mac'],
      )!,
      hostname: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hostname'],
      ),
      vendor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}vendor'],
      ),
      deviceType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_type'],
      )!,
      firstSeen: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}first_seen'],
      )!,
      lastSeen: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_seen'],
      )!,
      isTrusted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_trusted'],
      )!,
      ssdpInfo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ssdp_info'],
      ),
      netbiosInfo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}netbios_info'],
      ),
      mdnsInfo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mdns_info'],
      ),
    );
  }

  @override
  $DevicesTable createAlias(String alias) {
    return $DevicesTable(attachedDatabase, alias);
  }
}

class DeviceRow extends DataClass implements Insertable<DeviceRow> {
  final int id;
  final String ip;
  final String mac;
  final String? hostname;
  final String? vendor;
  final String deviceType;
  final DateTime firstSeen;
  final DateTime lastSeen;
  final bool isTrusted;

  /// Raw SSDP SERVER header (from VPN discovery). Added in schemaVersion 2.
  final String? ssdpInfo;

  /// NetBIOS device info (from VPN discovery). Added in schemaVersion 3.
  final String? netbiosInfo;

  /// mDNS device info (from VPN discovery). Added in schemaVersion 3.
  final String? mdnsInfo;
  const DeviceRow({
    required this.id,
    required this.ip,
    required this.mac,
    this.hostname,
    this.vendor,
    required this.deviceType,
    required this.firstSeen,
    required this.lastSeen,
    required this.isTrusted,
    this.ssdpInfo,
    this.netbiosInfo,
    this.mdnsInfo,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['ip'] = Variable<String>(ip);
    map['mac'] = Variable<String>(mac);
    if (!nullToAbsent || hostname != null) {
      map['hostname'] = Variable<String>(hostname);
    }
    if (!nullToAbsent || vendor != null) {
      map['vendor'] = Variable<String>(vendor);
    }
    map['device_type'] = Variable<String>(deviceType);
    map['first_seen'] = Variable<DateTime>(firstSeen);
    map['last_seen'] = Variable<DateTime>(lastSeen);
    map['is_trusted'] = Variable<bool>(isTrusted);
    if (!nullToAbsent || ssdpInfo != null) {
      map['ssdp_info'] = Variable<String>(ssdpInfo);
    }
    if (!nullToAbsent || netbiosInfo != null) {
      map['netbios_info'] = Variable<String>(netbiosInfo);
    }
    if (!nullToAbsent || mdnsInfo != null) {
      map['mdns_info'] = Variable<String>(mdnsInfo);
    }
    return map;
  }

  DevicesCompanion toCompanion(bool nullToAbsent) {
    return DevicesCompanion(
      id: Value(id),
      ip: Value(ip),
      mac: Value(mac),
      hostname: hostname == null && nullToAbsent
          ? const Value.absent()
          : Value(hostname),
      vendor: vendor == null && nullToAbsent
          ? const Value.absent()
          : Value(vendor),
      deviceType: Value(deviceType),
      firstSeen: Value(firstSeen),
      lastSeen: Value(lastSeen),
      isTrusted: Value(isTrusted),
      ssdpInfo: ssdpInfo == null && nullToAbsent
          ? const Value.absent()
          : Value(ssdpInfo),
      netbiosInfo: netbiosInfo == null && nullToAbsent
          ? const Value.absent()
          : Value(netbiosInfo),
      mdnsInfo: mdnsInfo == null && nullToAbsent
          ? const Value.absent()
          : Value(mdnsInfo),
    );
  }

  factory DeviceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DeviceRow(
      id: serializer.fromJson<int>(json['id']),
      ip: serializer.fromJson<String>(json['ip']),
      mac: serializer.fromJson<String>(json['mac']),
      hostname: serializer.fromJson<String?>(json['hostname']),
      vendor: serializer.fromJson<String?>(json['vendor']),
      deviceType: serializer.fromJson<String>(json['deviceType']),
      firstSeen: serializer.fromJson<DateTime>(json['firstSeen']),
      lastSeen: serializer.fromJson<DateTime>(json['lastSeen']),
      isTrusted: serializer.fromJson<bool>(json['isTrusted']),
      ssdpInfo: serializer.fromJson<String?>(json['ssdpInfo']),
      netbiosInfo: serializer.fromJson<String?>(json['netbiosInfo']),
      mdnsInfo: serializer.fromJson<String?>(json['mdnsInfo']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'ip': serializer.toJson<String>(ip),
      'mac': serializer.toJson<String>(mac),
      'hostname': serializer.toJson<String?>(hostname),
      'vendor': serializer.toJson<String?>(vendor),
      'deviceType': serializer.toJson<String>(deviceType),
      'firstSeen': serializer.toJson<DateTime>(firstSeen),
      'lastSeen': serializer.toJson<DateTime>(lastSeen),
      'isTrusted': serializer.toJson<bool>(isTrusted),
      'ssdpInfo': serializer.toJson<String?>(ssdpInfo),
      'netbiosInfo': serializer.toJson<String?>(netbiosInfo),
      'mdnsInfo': serializer.toJson<String?>(mdnsInfo),
    };
  }

  DeviceRow copyWith({
    int? id,
    String? ip,
    String? mac,
    Value<String?> hostname = const Value.absent(),
    Value<String?> vendor = const Value.absent(),
    String? deviceType,
    DateTime? firstSeen,
    DateTime? lastSeen,
    bool? isTrusted,
    Value<String?> ssdpInfo = const Value.absent(),
    Value<String?> netbiosInfo = const Value.absent(),
    Value<String?> mdnsInfo = const Value.absent(),
  }) => DeviceRow(
    id: id ?? this.id,
    ip: ip ?? this.ip,
    mac: mac ?? this.mac,
    hostname: hostname.present ? hostname.value : this.hostname,
    vendor: vendor.present ? vendor.value : this.vendor,
    deviceType: deviceType ?? this.deviceType,
    firstSeen: firstSeen ?? this.firstSeen,
    lastSeen: lastSeen ?? this.lastSeen,
    isTrusted: isTrusted ?? this.isTrusted,
    ssdpInfo: ssdpInfo.present ? ssdpInfo.value : this.ssdpInfo,
    netbiosInfo: netbiosInfo.present ? netbiosInfo.value : this.netbiosInfo,
    mdnsInfo: mdnsInfo.present ? mdnsInfo.value : this.mdnsInfo,
  );
  DeviceRow copyWithCompanion(DevicesCompanion data) {
    return DeviceRow(
      id: data.id.present ? data.id.value : this.id,
      ip: data.ip.present ? data.ip.value : this.ip,
      mac: data.mac.present ? data.mac.value : this.mac,
      hostname: data.hostname.present ? data.hostname.value : this.hostname,
      vendor: data.vendor.present ? data.vendor.value : this.vendor,
      deviceType: data.deviceType.present
          ? data.deviceType.value
          : this.deviceType,
      firstSeen: data.firstSeen.present ? data.firstSeen.value : this.firstSeen,
      lastSeen: data.lastSeen.present ? data.lastSeen.value : this.lastSeen,
      isTrusted: data.isTrusted.present ? data.isTrusted.value : this.isTrusted,
      ssdpInfo: data.ssdpInfo.present ? data.ssdpInfo.value : this.ssdpInfo,
      netbiosInfo: data.netbiosInfo.present
          ? data.netbiosInfo.value
          : this.netbiosInfo,
      mdnsInfo: data.mdnsInfo.present ? data.mdnsInfo.value : this.mdnsInfo,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DeviceRow(')
          ..write('id: $id, ')
          ..write('ip: $ip, ')
          ..write('mac: $mac, ')
          ..write('hostname: $hostname, ')
          ..write('vendor: $vendor, ')
          ..write('deviceType: $deviceType, ')
          ..write('firstSeen: $firstSeen, ')
          ..write('lastSeen: $lastSeen, ')
          ..write('isTrusted: $isTrusted, ')
          ..write('ssdpInfo: $ssdpInfo, ')
          ..write('netbiosInfo: $netbiosInfo, ')
          ..write('mdnsInfo: $mdnsInfo')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ip,
    mac,
    hostname,
    vendor,
    deviceType,
    firstSeen,
    lastSeen,
    isTrusted,
    ssdpInfo,
    netbiosInfo,
    mdnsInfo,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DeviceRow &&
          other.id == this.id &&
          other.ip == this.ip &&
          other.mac == this.mac &&
          other.hostname == this.hostname &&
          other.vendor == this.vendor &&
          other.deviceType == this.deviceType &&
          other.firstSeen == this.firstSeen &&
          other.lastSeen == this.lastSeen &&
          other.isTrusted == this.isTrusted &&
          other.ssdpInfo == this.ssdpInfo &&
          other.netbiosInfo == this.netbiosInfo &&
          other.mdnsInfo == this.mdnsInfo);
}

class DevicesCompanion extends UpdateCompanion<DeviceRow> {
  final Value<int> id;
  final Value<String> ip;
  final Value<String> mac;
  final Value<String?> hostname;
  final Value<String?> vendor;
  final Value<String> deviceType;
  final Value<DateTime> firstSeen;
  final Value<DateTime> lastSeen;
  final Value<bool> isTrusted;
  final Value<String?> ssdpInfo;
  final Value<String?> netbiosInfo;
  final Value<String?> mdnsInfo;
  const DevicesCompanion({
    this.id = const Value.absent(),
    this.ip = const Value.absent(),
    this.mac = const Value.absent(),
    this.hostname = const Value.absent(),
    this.vendor = const Value.absent(),
    this.deviceType = const Value.absent(),
    this.firstSeen = const Value.absent(),
    this.lastSeen = const Value.absent(),
    this.isTrusted = const Value.absent(),
    this.ssdpInfo = const Value.absent(),
    this.netbiosInfo = const Value.absent(),
    this.mdnsInfo = const Value.absent(),
  });
  DevicesCompanion.insert({
    this.id = const Value.absent(),
    required String ip,
    required String mac,
    this.hostname = const Value.absent(),
    this.vendor = const Value.absent(),
    this.deviceType = const Value.absent(),
    required DateTime firstSeen,
    required DateTime lastSeen,
    this.isTrusted = const Value.absent(),
    this.ssdpInfo = const Value.absent(),
    this.netbiosInfo = const Value.absent(),
    this.mdnsInfo = const Value.absent(),
  }) : ip = Value(ip),
       mac = Value(mac),
       firstSeen = Value(firstSeen),
       lastSeen = Value(lastSeen);
  static Insertable<DeviceRow> custom({
    Expression<int>? id,
    Expression<String>? ip,
    Expression<String>? mac,
    Expression<String>? hostname,
    Expression<String>? vendor,
    Expression<String>? deviceType,
    Expression<DateTime>? firstSeen,
    Expression<DateTime>? lastSeen,
    Expression<bool>? isTrusted,
    Expression<String>? ssdpInfo,
    Expression<String>? netbiosInfo,
    Expression<String>? mdnsInfo,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ip != null) 'ip': ip,
      if (mac != null) 'mac': mac,
      if (hostname != null) 'hostname': hostname,
      if (vendor != null) 'vendor': vendor,
      if (deviceType != null) 'device_type': deviceType,
      if (firstSeen != null) 'first_seen': firstSeen,
      if (lastSeen != null) 'last_seen': lastSeen,
      if (isTrusted != null) 'is_trusted': isTrusted,
      if (ssdpInfo != null) 'ssdp_info': ssdpInfo,
      if (netbiosInfo != null) 'netbios_info': netbiosInfo,
      if (mdnsInfo != null) 'mdns_info': mdnsInfo,
    });
  }

  DevicesCompanion copyWith({
    Value<int>? id,
    Value<String>? ip,
    Value<String>? mac,
    Value<String?>? hostname,
    Value<String?>? vendor,
    Value<String>? deviceType,
    Value<DateTime>? firstSeen,
    Value<DateTime>? lastSeen,
    Value<bool>? isTrusted,
    Value<String?>? ssdpInfo,
    Value<String?>? netbiosInfo,
    Value<String?>? mdnsInfo,
  }) {
    return DevicesCompanion(
      id: id ?? this.id,
      ip: ip ?? this.ip,
      mac: mac ?? this.mac,
      hostname: hostname ?? this.hostname,
      vendor: vendor ?? this.vendor,
      deviceType: deviceType ?? this.deviceType,
      firstSeen: firstSeen ?? this.firstSeen,
      lastSeen: lastSeen ?? this.lastSeen,
      isTrusted: isTrusted ?? this.isTrusted,
      ssdpInfo: ssdpInfo ?? this.ssdpInfo,
      netbiosInfo: netbiosInfo ?? this.netbiosInfo,
      mdnsInfo: mdnsInfo ?? this.mdnsInfo,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (ip.present) {
      map['ip'] = Variable<String>(ip.value);
    }
    if (mac.present) {
      map['mac'] = Variable<String>(mac.value);
    }
    if (hostname.present) {
      map['hostname'] = Variable<String>(hostname.value);
    }
    if (vendor.present) {
      map['vendor'] = Variable<String>(vendor.value);
    }
    if (deviceType.present) {
      map['device_type'] = Variable<String>(deviceType.value);
    }
    if (firstSeen.present) {
      map['first_seen'] = Variable<DateTime>(firstSeen.value);
    }
    if (lastSeen.present) {
      map['last_seen'] = Variable<DateTime>(lastSeen.value);
    }
    if (isTrusted.present) {
      map['is_trusted'] = Variable<bool>(isTrusted.value);
    }
    if (ssdpInfo.present) {
      map['ssdp_info'] = Variable<String>(ssdpInfo.value);
    }
    if (netbiosInfo.present) {
      map['netbios_info'] = Variable<String>(netbiosInfo.value);
    }
    if (mdnsInfo.present) {
      map['mdns_info'] = Variable<String>(mdnsInfo.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DevicesCompanion(')
          ..write('id: $id, ')
          ..write('ip: $ip, ')
          ..write('mac: $mac, ')
          ..write('hostname: $hostname, ')
          ..write('vendor: $vendor, ')
          ..write('deviceType: $deviceType, ')
          ..write('firstSeen: $firstSeen, ')
          ..write('lastSeen: $lastSeen, ')
          ..write('isTrusted: $isTrusted, ')
          ..write('ssdpInfo: $ssdpInfo, ')
          ..write('netbiosInfo: $netbiosInfo, ')
          ..write('mdnsInfo: $mdnsInfo')
          ..write(')'))
        .toString();
  }
}

class $ScanResultsTable extends ScanResults
    with TableInfo<$ScanResultsTable, ScanResultRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ScanResultsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<int> deviceId = GeneratedColumn<int>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES devices (id)',
    ),
  );
  static const VerificationMeta _timestampMeta = const VerificationMeta(
    'timestamp',
  );
  @override
  late final GeneratedColumn<DateTime> timestamp = GeneratedColumn<DateTime>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scanTypeMeta = const VerificationMeta(
    'scanType',
  );
  @override
  late final GeneratedColumn<String> scanType = GeneratedColumn<String>(
    'scan_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, deviceId, timestamp, scanType];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'scan_results';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScanResultRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('scan_type')) {
      context.handle(
        _scanTypeMeta,
        scanType.isAcceptableOrUnknown(data['scan_type']!, _scanTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_scanTypeMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ScanResultRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScanResultRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}device_id'],
      )!,
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}timestamp'],
      )!,
      scanType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scan_type'],
      )!,
    );
  }

  @override
  $ScanResultsTable createAlias(String alias) {
    return $ScanResultsTable(attachedDatabase, alias);
  }
}

class ScanResultRow extends DataClass implements Insertable<ScanResultRow> {
  final int id;
  final int deviceId;
  final DateTime timestamp;
  final String scanType;
  const ScanResultRow({
    required this.id,
    required this.deviceId,
    required this.timestamp,
    required this.scanType,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['device_id'] = Variable<int>(deviceId);
    map['timestamp'] = Variable<DateTime>(timestamp);
    map['scan_type'] = Variable<String>(scanType);
    return map;
  }

  ScanResultsCompanion toCompanion(bool nullToAbsent) {
    return ScanResultsCompanion(
      id: Value(id),
      deviceId: Value(deviceId),
      timestamp: Value(timestamp),
      scanType: Value(scanType),
    );
  }

  factory ScanResultRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScanResultRow(
      id: serializer.fromJson<int>(json['id']),
      deviceId: serializer.fromJson<int>(json['deviceId']),
      timestamp: serializer.fromJson<DateTime>(json['timestamp']),
      scanType: serializer.fromJson<String>(json['scanType']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'deviceId': serializer.toJson<int>(deviceId),
      'timestamp': serializer.toJson<DateTime>(timestamp),
      'scanType': serializer.toJson<String>(scanType),
    };
  }

  ScanResultRow copyWith({
    int? id,
    int? deviceId,
    DateTime? timestamp,
    String? scanType,
  }) => ScanResultRow(
    id: id ?? this.id,
    deviceId: deviceId ?? this.deviceId,
    timestamp: timestamp ?? this.timestamp,
    scanType: scanType ?? this.scanType,
  );
  ScanResultRow copyWithCompanion(ScanResultsCompanion data) {
    return ScanResultRow(
      id: data.id.present ? data.id.value : this.id,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      scanType: data.scanType.present ? data.scanType.value : this.scanType,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScanResultRow(')
          ..write('id: $id, ')
          ..write('deviceId: $deviceId, ')
          ..write('timestamp: $timestamp, ')
          ..write('scanType: $scanType')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, deviceId, timestamp, scanType);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScanResultRow &&
          other.id == this.id &&
          other.deviceId == this.deviceId &&
          other.timestamp == this.timestamp &&
          other.scanType == this.scanType);
}

class ScanResultsCompanion extends UpdateCompanion<ScanResultRow> {
  final Value<int> id;
  final Value<int> deviceId;
  final Value<DateTime> timestamp;
  final Value<String> scanType;
  const ScanResultsCompanion({
    this.id = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.timestamp = const Value.absent(),
    this.scanType = const Value.absent(),
  });
  ScanResultsCompanion.insert({
    this.id = const Value.absent(),
    required int deviceId,
    required DateTime timestamp,
    required String scanType,
  }) : deviceId = Value(deviceId),
       timestamp = Value(timestamp),
       scanType = Value(scanType);
  static Insertable<ScanResultRow> custom({
    Expression<int>? id,
    Expression<int>? deviceId,
    Expression<DateTime>? timestamp,
    Expression<String>? scanType,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deviceId != null) 'device_id': deviceId,
      if (timestamp != null) 'timestamp': timestamp,
      if (scanType != null) 'scan_type': scanType,
    });
  }

  ScanResultsCompanion copyWith({
    Value<int>? id,
    Value<int>? deviceId,
    Value<DateTime>? timestamp,
    Value<String>? scanType,
  }) {
    return ScanResultsCompanion(
      id: id ?? this.id,
      deviceId: deviceId ?? this.deviceId,
      timestamp: timestamp ?? this.timestamp,
      scanType: scanType ?? this.scanType,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<int>(deviceId.value);
    }
    if (timestamp.present) {
      map['timestamp'] = Variable<DateTime>(timestamp.value);
    }
    if (scanType.present) {
      map['scan_type'] = Variable<String>(scanType.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScanResultsCompanion(')
          ..write('id: $id, ')
          ..write('deviceId: $deviceId, ')
          ..write('timestamp: $timestamp, ')
          ..write('scanType: $scanType')
          ..write(')'))
        .toString();
  }
}

class $PortsTable extends Ports with TableInfo<$PortsTable, PortRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PortsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<int> deviceId = GeneratedColumn<int>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES devices (id)',
    ),
  );
  static const VerificationMeta _portMeta = const VerificationMeta('port');
  @override
  late final GeneratedColumn<int> port = GeneratedColumn<int>(
    'port',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _protocolMeta = const VerificationMeta(
    'protocol',
  );
  @override
  late final GeneratedColumn<String> protocol = GeneratedColumn<String>(
    'protocol',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('tcp'),
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serviceMeta = const VerificationMeta(
    'service',
  );
  @override
  late final GeneratedColumn<String> service = GeneratedColumn<String>(
    'service',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bannerMeta = const VerificationMeta('banner');
  @override
  late final GeneratedColumn<String> banner = GeneratedColumn<String>(
    'banner',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    deviceId,
    port,
    protocol,
    state,
    service,
    banner,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ports';
  @override
  VerificationContext validateIntegrity(
    Insertable<PortRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('port')) {
      context.handle(
        _portMeta,
        port.isAcceptableOrUnknown(data['port']!, _portMeta),
      );
    } else if (isInserting) {
      context.missing(_portMeta);
    }
    if (data.containsKey('protocol')) {
      context.handle(
        _protocolMeta,
        protocol.isAcceptableOrUnknown(data['protocol']!, _protocolMeta),
      );
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('service')) {
      context.handle(
        _serviceMeta,
        service.isAcceptableOrUnknown(data['service']!, _serviceMeta),
      );
    }
    if (data.containsKey('banner')) {
      context.handle(
        _bannerMeta,
        banner.isAcceptableOrUnknown(data['banner']!, _bannerMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PortRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PortRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}device_id'],
      )!,
      port: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}port'],
      )!,
      protocol: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}protocol'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      service: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}service'],
      ),
      banner: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}banner'],
      ),
    );
  }

  @override
  $PortsTable createAlias(String alias) {
    return $PortsTable(attachedDatabase, alias);
  }
}

class PortRow extends DataClass implements Insertable<PortRow> {
  final int id;
  final int deviceId;
  final int port;
  final String protocol;
  final String state;
  final String? service;
  final String? banner;
  const PortRow({
    required this.id,
    required this.deviceId,
    required this.port,
    required this.protocol,
    required this.state,
    this.service,
    this.banner,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['device_id'] = Variable<int>(deviceId);
    map['port'] = Variable<int>(port);
    map['protocol'] = Variable<String>(protocol);
    map['state'] = Variable<String>(state);
    if (!nullToAbsent || service != null) {
      map['service'] = Variable<String>(service);
    }
    if (!nullToAbsent || banner != null) {
      map['banner'] = Variable<String>(banner);
    }
    return map;
  }

  PortsCompanion toCompanion(bool nullToAbsent) {
    return PortsCompanion(
      id: Value(id),
      deviceId: Value(deviceId),
      port: Value(port),
      protocol: Value(protocol),
      state: Value(state),
      service: service == null && nullToAbsent
          ? const Value.absent()
          : Value(service),
      banner: banner == null && nullToAbsent
          ? const Value.absent()
          : Value(banner),
    );
  }

  factory PortRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PortRow(
      id: serializer.fromJson<int>(json['id']),
      deviceId: serializer.fromJson<int>(json['deviceId']),
      port: serializer.fromJson<int>(json['port']),
      protocol: serializer.fromJson<String>(json['protocol']),
      state: serializer.fromJson<String>(json['state']),
      service: serializer.fromJson<String?>(json['service']),
      banner: serializer.fromJson<String?>(json['banner']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'deviceId': serializer.toJson<int>(deviceId),
      'port': serializer.toJson<int>(port),
      'protocol': serializer.toJson<String>(protocol),
      'state': serializer.toJson<String>(state),
      'service': serializer.toJson<String?>(service),
      'banner': serializer.toJson<String?>(banner),
    };
  }

  PortRow copyWith({
    int? id,
    int? deviceId,
    int? port,
    String? protocol,
    String? state,
    Value<String?> service = const Value.absent(),
    Value<String?> banner = const Value.absent(),
  }) => PortRow(
    id: id ?? this.id,
    deviceId: deviceId ?? this.deviceId,
    port: port ?? this.port,
    protocol: protocol ?? this.protocol,
    state: state ?? this.state,
    service: service.present ? service.value : this.service,
    banner: banner.present ? banner.value : this.banner,
  );
  PortRow copyWithCompanion(PortsCompanion data) {
    return PortRow(
      id: data.id.present ? data.id.value : this.id,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      port: data.port.present ? data.port.value : this.port,
      protocol: data.protocol.present ? data.protocol.value : this.protocol,
      state: data.state.present ? data.state.value : this.state,
      service: data.service.present ? data.service.value : this.service,
      banner: data.banner.present ? data.banner.value : this.banner,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PortRow(')
          ..write('id: $id, ')
          ..write('deviceId: $deviceId, ')
          ..write('port: $port, ')
          ..write('protocol: $protocol, ')
          ..write('state: $state, ')
          ..write('service: $service, ')
          ..write('banner: $banner')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, deviceId, port, protocol, state, service, banner);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PortRow &&
          other.id == this.id &&
          other.deviceId == this.deviceId &&
          other.port == this.port &&
          other.protocol == this.protocol &&
          other.state == this.state &&
          other.service == this.service &&
          other.banner == this.banner);
}

class PortsCompanion extends UpdateCompanion<PortRow> {
  final Value<int> id;
  final Value<int> deviceId;
  final Value<int> port;
  final Value<String> protocol;
  final Value<String> state;
  final Value<String?> service;
  final Value<String?> banner;
  const PortsCompanion({
    this.id = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.port = const Value.absent(),
    this.protocol = const Value.absent(),
    this.state = const Value.absent(),
    this.service = const Value.absent(),
    this.banner = const Value.absent(),
  });
  PortsCompanion.insert({
    this.id = const Value.absent(),
    required int deviceId,
    required int port,
    this.protocol = const Value.absent(),
    required String state,
    this.service = const Value.absent(),
    this.banner = const Value.absent(),
  }) : deviceId = Value(deviceId),
       port = Value(port),
       state = Value(state);
  static Insertable<PortRow> custom({
    Expression<int>? id,
    Expression<int>? deviceId,
    Expression<int>? port,
    Expression<String>? protocol,
    Expression<String>? state,
    Expression<String>? service,
    Expression<String>? banner,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deviceId != null) 'device_id': deviceId,
      if (port != null) 'port': port,
      if (protocol != null) 'protocol': protocol,
      if (state != null) 'state': state,
      if (service != null) 'service': service,
      if (banner != null) 'banner': banner,
    });
  }

  PortsCompanion copyWith({
    Value<int>? id,
    Value<int>? deviceId,
    Value<int>? port,
    Value<String>? protocol,
    Value<String>? state,
    Value<String?>? service,
    Value<String?>? banner,
  }) {
    return PortsCompanion(
      id: id ?? this.id,
      deviceId: deviceId ?? this.deviceId,
      port: port ?? this.port,
      protocol: protocol ?? this.protocol,
      state: state ?? this.state,
      service: service ?? this.service,
      banner: banner ?? this.banner,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<int>(deviceId.value);
    }
    if (port.present) {
      map['port'] = Variable<int>(port.value);
    }
    if (protocol.present) {
      map['protocol'] = Variable<String>(protocol.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (service.present) {
      map['service'] = Variable<String>(service.value);
    }
    if (banner.present) {
      map['banner'] = Variable<String>(banner.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PortsCompanion(')
          ..write('id: $id, ')
          ..write('deviceId: $deviceId, ')
          ..write('port: $port, ')
          ..write('protocol: $protocol, ')
          ..write('state: $state, ')
          ..write('service: $service, ')
          ..write('banner: $banner')
          ..write(')'))
        .toString();
  }
}

class $PacketsTable extends Packets with TableInfo<$PacketsTable, PacketRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PacketsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _timestampMeta = const VerificationMeta(
    'timestamp',
  );
  @override
  late final GeneratedColumn<DateTime> timestamp = GeneratedColumn<DateTime>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _protocolMeta = const VerificationMeta(
    'protocol',
  );
  @override
  late final GeneratedColumn<String> protocol = GeneratedColumn<String>(
    'protocol',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _srcIpMeta = const VerificationMeta('srcIp');
  @override
  late final GeneratedColumn<String> srcIp = GeneratedColumn<String>(
    'src_ip',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dstIpMeta = const VerificationMeta('dstIp');
  @override
  late final GeneratedColumn<String> dstIp = GeneratedColumn<String>(
    'dst_ip',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _srcPortMeta = const VerificationMeta(
    'srcPort',
  );
  @override
  late final GeneratedColumn<int> srcPort = GeneratedColumn<int>(
    'src_port',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dstPortMeta = const VerificationMeta(
    'dstPort',
  );
  @override
  late final GeneratedColumn<int> dstPort = GeneratedColumn<int>(
    'dst_port',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _payloadHexMeta = const VerificationMeta(
    'payloadHex',
  );
  @override
  late final GeneratedColumn<String> payloadHex = GeneratedColumn<String>(
    'payload_hex',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lengthMeta = const VerificationMeta('length');
  @override
  late final GeneratedColumn<int> length = GeneratedColumn<int>(
    'length',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    timestamp,
    protocol,
    srcIp,
    dstIp,
    srcPort,
    dstPort,
    payloadHex,
    length,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'packets';
  @override
  VerificationContext validateIntegrity(
    Insertable<PacketRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('protocol')) {
      context.handle(
        _protocolMeta,
        protocol.isAcceptableOrUnknown(data['protocol']!, _protocolMeta),
      );
    } else if (isInserting) {
      context.missing(_protocolMeta);
    }
    if (data.containsKey('src_ip')) {
      context.handle(
        _srcIpMeta,
        srcIp.isAcceptableOrUnknown(data['src_ip']!, _srcIpMeta),
      );
    } else if (isInserting) {
      context.missing(_srcIpMeta);
    }
    if (data.containsKey('dst_ip')) {
      context.handle(
        _dstIpMeta,
        dstIp.isAcceptableOrUnknown(data['dst_ip']!, _dstIpMeta),
      );
    } else if (isInserting) {
      context.missing(_dstIpMeta);
    }
    if (data.containsKey('src_port')) {
      context.handle(
        _srcPortMeta,
        srcPort.isAcceptableOrUnknown(data['src_port']!, _srcPortMeta),
      );
    }
    if (data.containsKey('dst_port')) {
      context.handle(
        _dstPortMeta,
        dstPort.isAcceptableOrUnknown(data['dst_port']!, _dstPortMeta),
      );
    }
    if (data.containsKey('payload_hex')) {
      context.handle(
        _payloadHexMeta,
        payloadHex.isAcceptableOrUnknown(data['payload_hex']!, _payloadHexMeta),
      );
    }
    if (data.containsKey('length')) {
      context.handle(
        _lengthMeta,
        length.isAcceptableOrUnknown(data['length']!, _lengthMeta),
      );
    } else if (isInserting) {
      context.missing(_lengthMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PacketRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PacketRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}timestamp'],
      )!,
      protocol: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}protocol'],
      )!,
      srcIp: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}src_ip'],
      )!,
      dstIp: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dst_ip'],
      )!,
      srcPort: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}src_port'],
      ),
      dstPort: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}dst_port'],
      ),
      payloadHex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_hex'],
      ),
      length: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}length'],
      )!,
    );
  }

  @override
  $PacketsTable createAlias(String alias) {
    return $PacketsTable(attachedDatabase, alias);
  }
}

class PacketRow extends DataClass implements Insertable<PacketRow> {
  final int id;
  final DateTime timestamp;
  final String protocol;
  final String srcIp;
  final String dstIp;
  final int? srcPort;
  final int? dstPort;
  final String? payloadHex;
  final int length;
  const PacketRow({
    required this.id,
    required this.timestamp,
    required this.protocol,
    required this.srcIp,
    required this.dstIp,
    this.srcPort,
    this.dstPort,
    this.payloadHex,
    required this.length,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['timestamp'] = Variable<DateTime>(timestamp);
    map['protocol'] = Variable<String>(protocol);
    map['src_ip'] = Variable<String>(srcIp);
    map['dst_ip'] = Variable<String>(dstIp);
    if (!nullToAbsent || srcPort != null) {
      map['src_port'] = Variable<int>(srcPort);
    }
    if (!nullToAbsent || dstPort != null) {
      map['dst_port'] = Variable<int>(dstPort);
    }
    if (!nullToAbsent || payloadHex != null) {
      map['payload_hex'] = Variable<String>(payloadHex);
    }
    map['length'] = Variable<int>(length);
    return map;
  }

  PacketsCompanion toCompanion(bool nullToAbsent) {
    return PacketsCompanion(
      id: Value(id),
      timestamp: Value(timestamp),
      protocol: Value(protocol),
      srcIp: Value(srcIp),
      dstIp: Value(dstIp),
      srcPort: srcPort == null && nullToAbsent
          ? const Value.absent()
          : Value(srcPort),
      dstPort: dstPort == null && nullToAbsent
          ? const Value.absent()
          : Value(dstPort),
      payloadHex: payloadHex == null && nullToAbsent
          ? const Value.absent()
          : Value(payloadHex),
      length: Value(length),
    );
  }

  factory PacketRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PacketRow(
      id: serializer.fromJson<int>(json['id']),
      timestamp: serializer.fromJson<DateTime>(json['timestamp']),
      protocol: serializer.fromJson<String>(json['protocol']),
      srcIp: serializer.fromJson<String>(json['srcIp']),
      dstIp: serializer.fromJson<String>(json['dstIp']),
      srcPort: serializer.fromJson<int?>(json['srcPort']),
      dstPort: serializer.fromJson<int?>(json['dstPort']),
      payloadHex: serializer.fromJson<String?>(json['payloadHex']),
      length: serializer.fromJson<int>(json['length']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'timestamp': serializer.toJson<DateTime>(timestamp),
      'protocol': serializer.toJson<String>(protocol),
      'srcIp': serializer.toJson<String>(srcIp),
      'dstIp': serializer.toJson<String>(dstIp),
      'srcPort': serializer.toJson<int?>(srcPort),
      'dstPort': serializer.toJson<int?>(dstPort),
      'payloadHex': serializer.toJson<String?>(payloadHex),
      'length': serializer.toJson<int>(length),
    };
  }

  PacketRow copyWith({
    int? id,
    DateTime? timestamp,
    String? protocol,
    String? srcIp,
    String? dstIp,
    Value<int?> srcPort = const Value.absent(),
    Value<int?> dstPort = const Value.absent(),
    Value<String?> payloadHex = const Value.absent(),
    int? length,
  }) => PacketRow(
    id: id ?? this.id,
    timestamp: timestamp ?? this.timestamp,
    protocol: protocol ?? this.protocol,
    srcIp: srcIp ?? this.srcIp,
    dstIp: dstIp ?? this.dstIp,
    srcPort: srcPort.present ? srcPort.value : this.srcPort,
    dstPort: dstPort.present ? dstPort.value : this.dstPort,
    payloadHex: payloadHex.present ? payloadHex.value : this.payloadHex,
    length: length ?? this.length,
  );
  PacketRow copyWithCompanion(PacketsCompanion data) {
    return PacketRow(
      id: data.id.present ? data.id.value : this.id,
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      protocol: data.protocol.present ? data.protocol.value : this.protocol,
      srcIp: data.srcIp.present ? data.srcIp.value : this.srcIp,
      dstIp: data.dstIp.present ? data.dstIp.value : this.dstIp,
      srcPort: data.srcPort.present ? data.srcPort.value : this.srcPort,
      dstPort: data.dstPort.present ? data.dstPort.value : this.dstPort,
      payloadHex: data.payloadHex.present
          ? data.payloadHex.value
          : this.payloadHex,
      length: data.length.present ? data.length.value : this.length,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PacketRow(')
          ..write('id: $id, ')
          ..write('timestamp: $timestamp, ')
          ..write('protocol: $protocol, ')
          ..write('srcIp: $srcIp, ')
          ..write('dstIp: $dstIp, ')
          ..write('srcPort: $srcPort, ')
          ..write('dstPort: $dstPort, ')
          ..write('payloadHex: $payloadHex, ')
          ..write('length: $length')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    timestamp,
    protocol,
    srcIp,
    dstIp,
    srcPort,
    dstPort,
    payloadHex,
    length,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PacketRow &&
          other.id == this.id &&
          other.timestamp == this.timestamp &&
          other.protocol == this.protocol &&
          other.srcIp == this.srcIp &&
          other.dstIp == this.dstIp &&
          other.srcPort == this.srcPort &&
          other.dstPort == this.dstPort &&
          other.payloadHex == this.payloadHex &&
          other.length == this.length);
}

class PacketsCompanion extends UpdateCompanion<PacketRow> {
  final Value<int> id;
  final Value<DateTime> timestamp;
  final Value<String> protocol;
  final Value<String> srcIp;
  final Value<String> dstIp;
  final Value<int?> srcPort;
  final Value<int?> dstPort;
  final Value<String?> payloadHex;
  final Value<int> length;
  const PacketsCompanion({
    this.id = const Value.absent(),
    this.timestamp = const Value.absent(),
    this.protocol = const Value.absent(),
    this.srcIp = const Value.absent(),
    this.dstIp = const Value.absent(),
    this.srcPort = const Value.absent(),
    this.dstPort = const Value.absent(),
    this.payloadHex = const Value.absent(),
    this.length = const Value.absent(),
  });
  PacketsCompanion.insert({
    this.id = const Value.absent(),
    required DateTime timestamp,
    required String protocol,
    required String srcIp,
    required String dstIp,
    this.srcPort = const Value.absent(),
    this.dstPort = const Value.absent(),
    this.payloadHex = const Value.absent(),
    required int length,
  }) : timestamp = Value(timestamp),
       protocol = Value(protocol),
       srcIp = Value(srcIp),
       dstIp = Value(dstIp),
       length = Value(length);
  static Insertable<PacketRow> custom({
    Expression<int>? id,
    Expression<DateTime>? timestamp,
    Expression<String>? protocol,
    Expression<String>? srcIp,
    Expression<String>? dstIp,
    Expression<int>? srcPort,
    Expression<int>? dstPort,
    Expression<String>? payloadHex,
    Expression<int>? length,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (timestamp != null) 'timestamp': timestamp,
      if (protocol != null) 'protocol': protocol,
      if (srcIp != null) 'src_ip': srcIp,
      if (dstIp != null) 'dst_ip': dstIp,
      if (srcPort != null) 'src_port': srcPort,
      if (dstPort != null) 'dst_port': dstPort,
      if (payloadHex != null) 'payload_hex': payloadHex,
      if (length != null) 'length': length,
    });
  }

  PacketsCompanion copyWith({
    Value<int>? id,
    Value<DateTime>? timestamp,
    Value<String>? protocol,
    Value<String>? srcIp,
    Value<String>? dstIp,
    Value<int?>? srcPort,
    Value<int?>? dstPort,
    Value<String?>? payloadHex,
    Value<int>? length,
  }) {
    return PacketsCompanion(
      id: id ?? this.id,
      timestamp: timestamp ?? this.timestamp,
      protocol: protocol ?? this.protocol,
      srcIp: srcIp ?? this.srcIp,
      dstIp: dstIp ?? this.dstIp,
      srcPort: srcPort ?? this.srcPort,
      dstPort: dstPort ?? this.dstPort,
      payloadHex: payloadHex ?? this.payloadHex,
      length: length ?? this.length,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (timestamp.present) {
      map['timestamp'] = Variable<DateTime>(timestamp.value);
    }
    if (protocol.present) {
      map['protocol'] = Variable<String>(protocol.value);
    }
    if (srcIp.present) {
      map['src_ip'] = Variable<String>(srcIp.value);
    }
    if (dstIp.present) {
      map['dst_ip'] = Variable<String>(dstIp.value);
    }
    if (srcPort.present) {
      map['src_port'] = Variable<int>(srcPort.value);
    }
    if (dstPort.present) {
      map['dst_port'] = Variable<int>(dstPort.value);
    }
    if (payloadHex.present) {
      map['payload_hex'] = Variable<String>(payloadHex.value);
    }
    if (length.present) {
      map['length'] = Variable<int>(length.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PacketsCompanion(')
          ..write('id: $id, ')
          ..write('timestamp: $timestamp, ')
          ..write('protocol: $protocol, ')
          ..write('srcIp: $srcIp, ')
          ..write('dstIp: $dstIp, ')
          ..write('srcPort: $srcPort, ')
          ..write('dstPort: $dstPort, ')
          ..write('payloadHex: $payloadHex, ')
          ..write('length: $length')
          ..write(')'))
        .toString();
  }
}

class $AlertsTable extends Alerts with TableInfo<$AlertsTable, AlertRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AlertsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _messageMeta = const VerificationMeta(
    'message',
  );
  @override
  late final GeneratedColumn<String> message = GeneratedColumn<String>(
    'message',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<int> deviceId = GeneratedColumn<int>(
    'device_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES devices (id)',
    ),
  );
  static const VerificationMeta _timestampMeta = const VerificationMeta(
    'timestamp',
  );
  @override
  late final GeneratedColumn<DateTime> timestamp = GeneratedColumn<DateTime>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isReadMeta = const VerificationMeta('isRead');
  @override
  late final GeneratedColumn<bool> isRead = GeneratedColumn<bool>(
    'is_read',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_read" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    type,
    message,
    deviceId,
    timestamp,
    isRead,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'alerts';
  @override
  VerificationContext validateIntegrity(
    Insertable<AlertRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('message')) {
      context.handle(
        _messageMeta,
        message.isAcceptableOrUnknown(data['message']!, _messageMeta),
      );
    } else if (isInserting) {
      context.missing(_messageMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    }
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('is_read')) {
      context.handle(
        _isReadMeta,
        isRead.isAcceptableOrUnknown(data['is_read']!, _isReadMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AlertRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AlertRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      message: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}device_id'],
      ),
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}timestamp'],
      )!,
      isRead: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_read'],
      )!,
    );
  }

  @override
  $AlertsTable createAlias(String alias) {
    return $AlertsTable(attachedDatabase, alias);
  }
}

class AlertRow extends DataClass implements Insertable<AlertRow> {
  final int id;
  final String type;
  final String message;
  final int? deviceId;
  final DateTime timestamp;
  final bool isRead;
  const AlertRow({
    required this.id,
    required this.type,
    required this.message,
    this.deviceId,
    required this.timestamp,
    required this.isRead,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['type'] = Variable<String>(type);
    map['message'] = Variable<String>(message);
    if (!nullToAbsent || deviceId != null) {
      map['device_id'] = Variable<int>(deviceId);
    }
    map['timestamp'] = Variable<DateTime>(timestamp);
    map['is_read'] = Variable<bool>(isRead);
    return map;
  }

  AlertsCompanion toCompanion(bool nullToAbsent) {
    return AlertsCompanion(
      id: Value(id),
      type: Value(type),
      message: Value(message),
      deviceId: deviceId == null && nullToAbsent
          ? const Value.absent()
          : Value(deviceId),
      timestamp: Value(timestamp),
      isRead: Value(isRead),
    );
  }

  factory AlertRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AlertRow(
      id: serializer.fromJson<int>(json['id']),
      type: serializer.fromJson<String>(json['type']),
      message: serializer.fromJson<String>(json['message']),
      deviceId: serializer.fromJson<int?>(json['deviceId']),
      timestamp: serializer.fromJson<DateTime>(json['timestamp']),
      isRead: serializer.fromJson<bool>(json['isRead']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'type': serializer.toJson<String>(type),
      'message': serializer.toJson<String>(message),
      'deviceId': serializer.toJson<int?>(deviceId),
      'timestamp': serializer.toJson<DateTime>(timestamp),
      'isRead': serializer.toJson<bool>(isRead),
    };
  }

  AlertRow copyWith({
    int? id,
    String? type,
    String? message,
    Value<int?> deviceId = const Value.absent(),
    DateTime? timestamp,
    bool? isRead,
  }) => AlertRow(
    id: id ?? this.id,
    type: type ?? this.type,
    message: message ?? this.message,
    deviceId: deviceId.present ? deviceId.value : this.deviceId,
    timestamp: timestamp ?? this.timestamp,
    isRead: isRead ?? this.isRead,
  );
  AlertRow copyWithCompanion(AlertsCompanion data) {
    return AlertRow(
      id: data.id.present ? data.id.value : this.id,
      type: data.type.present ? data.type.value : this.type,
      message: data.message.present ? data.message.value : this.message,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      isRead: data.isRead.present ? data.isRead.value : this.isRead,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AlertRow(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('message: $message, ')
          ..write('deviceId: $deviceId, ')
          ..write('timestamp: $timestamp, ')
          ..write('isRead: $isRead')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, type, message, deviceId, timestamp, isRead);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AlertRow &&
          other.id == this.id &&
          other.type == this.type &&
          other.message == this.message &&
          other.deviceId == this.deviceId &&
          other.timestamp == this.timestamp &&
          other.isRead == this.isRead);
}

class AlertsCompanion extends UpdateCompanion<AlertRow> {
  final Value<int> id;
  final Value<String> type;
  final Value<String> message;
  final Value<int?> deviceId;
  final Value<DateTime> timestamp;
  final Value<bool> isRead;
  const AlertsCompanion({
    this.id = const Value.absent(),
    this.type = const Value.absent(),
    this.message = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.timestamp = const Value.absent(),
    this.isRead = const Value.absent(),
  });
  AlertsCompanion.insert({
    this.id = const Value.absent(),
    required String type,
    required String message,
    this.deviceId = const Value.absent(),
    required DateTime timestamp,
    this.isRead = const Value.absent(),
  }) : type = Value(type),
       message = Value(message),
       timestamp = Value(timestamp);
  static Insertable<AlertRow> custom({
    Expression<int>? id,
    Expression<String>? type,
    Expression<String>? message,
    Expression<int>? deviceId,
    Expression<DateTime>? timestamp,
    Expression<bool>? isRead,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (type != null) 'type': type,
      if (message != null) 'message': message,
      if (deviceId != null) 'device_id': deviceId,
      if (timestamp != null) 'timestamp': timestamp,
      if (isRead != null) 'is_read': isRead,
    });
  }

  AlertsCompanion copyWith({
    Value<int>? id,
    Value<String>? type,
    Value<String>? message,
    Value<int?>? deviceId,
    Value<DateTime>? timestamp,
    Value<bool>? isRead,
  }) {
    return AlertsCompanion(
      id: id ?? this.id,
      type: type ?? this.type,
      message: message ?? this.message,
      deviceId: deviceId ?? this.deviceId,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (message.present) {
      map['message'] = Variable<String>(message.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<int>(deviceId.value);
    }
    if (timestamp.present) {
      map['timestamp'] = Variable<DateTime>(timestamp.value);
    }
    if (isRead.present) {
      map['is_read'] = Variable<bool>(isRead.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AlertsCompanion(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('message: $message, ')
          ..write('deviceId: $deviceId, ')
          ..write('timestamp: $timestamp, ')
          ..write('isRead: $isRead')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $DevicesTable devices = $DevicesTable(this);
  late final $ScanResultsTable scanResults = $ScanResultsTable(this);
  late final $PortsTable ports = $PortsTable(this);
  late final $PacketsTable packets = $PacketsTable(this);
  late final $AlertsTable alerts = $AlertsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    devices,
    scanResults,
    ports,
    packets,
    alerts,
  ];
}

typedef $$DevicesTableCreateCompanionBuilder =
    DevicesCompanion Function({
      Value<int> id,
      required String ip,
      required String mac,
      Value<String?> hostname,
      Value<String?> vendor,
      Value<String> deviceType,
      required DateTime firstSeen,
      required DateTime lastSeen,
      Value<bool> isTrusted,
      Value<String?> ssdpInfo,
      Value<String?> netbiosInfo,
      Value<String?> mdnsInfo,
    });
typedef $$DevicesTableUpdateCompanionBuilder =
    DevicesCompanion Function({
      Value<int> id,
      Value<String> ip,
      Value<String> mac,
      Value<String?> hostname,
      Value<String?> vendor,
      Value<String> deviceType,
      Value<DateTime> firstSeen,
      Value<DateTime> lastSeen,
      Value<bool> isTrusted,
      Value<String?> ssdpInfo,
      Value<String?> netbiosInfo,
      Value<String?> mdnsInfo,
    });

final class $$DevicesTableReferences
    extends BaseReferences<_$AppDatabase, $DevicesTable, DeviceRow> {
  $$DevicesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ScanResultsTable, List<ScanResultRow>>
  _scanResultsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.scanResults,
    aliasName: $_aliasNameGenerator(db.devices.id, db.scanResults.deviceId),
  );

  $$ScanResultsTableProcessedTableManager get scanResultsRefs {
    final manager = $$ScanResultsTableTableManager(
      $_db,
      $_db.scanResults,
    ).filter((f) => f.deviceId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_scanResultsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PortsTable, List<PortRow>> _portsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.ports,
    aliasName: $_aliasNameGenerator(db.devices.id, db.ports.deviceId),
  );

  $$PortsTableProcessedTableManager get portsRefs {
    final manager = $$PortsTableTableManager(
      $_db,
      $_db.ports,
    ).filter((f) => f.deviceId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_portsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$AlertsTable, List<AlertRow>> _alertsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.alerts,
    aliasName: $_aliasNameGenerator(db.devices.id, db.alerts.deviceId),
  );

  $$AlertsTableProcessedTableManager get alertsRefs {
    final manager = $$AlertsTableTableManager(
      $_db,
      $_db.alerts,
    ).filter((f) => f.deviceId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_alertsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$DevicesTableFilterComposer
    extends Composer<_$AppDatabase, $DevicesTable> {
  $$DevicesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ip => $composableBuilder(
    column: $table.ip,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mac => $composableBuilder(
    column: $table.mac,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hostname => $composableBuilder(
    column: $table.hostname,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get vendor => $composableBuilder(
    column: $table.vendor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceType => $composableBuilder(
    column: $table.deviceType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get firstSeen => $composableBuilder(
    column: $table.firstSeen,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastSeen => $composableBuilder(
    column: $table.lastSeen,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isTrusted => $composableBuilder(
    column: $table.isTrusted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ssdpInfo => $composableBuilder(
    column: $table.ssdpInfo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get netbiosInfo => $composableBuilder(
    column: $table.netbiosInfo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mdnsInfo => $composableBuilder(
    column: $table.mdnsInfo,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> scanResultsRefs(
    Expression<bool> Function($$ScanResultsTableFilterComposer f) f,
  ) {
    final $$ScanResultsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.scanResults,
      getReferencedColumn: (t) => t.deviceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScanResultsTableFilterComposer(
            $db: $db,
            $table: $db.scanResults,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> portsRefs(
    Expression<bool> Function($$PortsTableFilterComposer f) f,
  ) {
    final $$PortsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.ports,
      getReferencedColumn: (t) => t.deviceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PortsTableFilterComposer(
            $db: $db,
            $table: $db.ports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> alertsRefs(
    Expression<bool> Function($$AlertsTableFilterComposer f) f,
  ) {
    final $$AlertsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.alerts,
      getReferencedColumn: (t) => t.deviceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AlertsTableFilterComposer(
            $db: $db,
            $table: $db.alerts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DevicesTableOrderingComposer
    extends Composer<_$AppDatabase, $DevicesTable> {
  $$DevicesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ip => $composableBuilder(
    column: $table.ip,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mac => $composableBuilder(
    column: $table.mac,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hostname => $composableBuilder(
    column: $table.hostname,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get vendor => $composableBuilder(
    column: $table.vendor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceType => $composableBuilder(
    column: $table.deviceType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get firstSeen => $composableBuilder(
    column: $table.firstSeen,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSeen => $composableBuilder(
    column: $table.lastSeen,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isTrusted => $composableBuilder(
    column: $table.isTrusted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ssdpInfo => $composableBuilder(
    column: $table.ssdpInfo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get netbiosInfo => $composableBuilder(
    column: $table.netbiosInfo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mdnsInfo => $composableBuilder(
    column: $table.mdnsInfo,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DevicesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DevicesTable> {
  $$DevicesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ip =>
      $composableBuilder(column: $table.ip, builder: (column) => column);

  GeneratedColumn<String> get mac =>
      $composableBuilder(column: $table.mac, builder: (column) => column);

  GeneratedColumn<String> get hostname =>
      $composableBuilder(column: $table.hostname, builder: (column) => column);

  GeneratedColumn<String> get vendor =>
      $composableBuilder(column: $table.vendor, builder: (column) => column);

  GeneratedColumn<String> get deviceType => $composableBuilder(
    column: $table.deviceType,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get firstSeen =>
      $composableBuilder(column: $table.firstSeen, builder: (column) => column);

  GeneratedColumn<DateTime> get lastSeen =>
      $composableBuilder(column: $table.lastSeen, builder: (column) => column);

  GeneratedColumn<bool> get isTrusted =>
      $composableBuilder(column: $table.isTrusted, builder: (column) => column);

  GeneratedColumn<String> get ssdpInfo =>
      $composableBuilder(column: $table.ssdpInfo, builder: (column) => column);

  GeneratedColumn<String> get netbiosInfo => $composableBuilder(
    column: $table.netbiosInfo,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mdnsInfo =>
      $composableBuilder(column: $table.mdnsInfo, builder: (column) => column);

  Expression<T> scanResultsRefs<T extends Object>(
    Expression<T> Function($$ScanResultsTableAnnotationComposer a) f,
  ) {
    final $$ScanResultsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.scanResults,
      getReferencedColumn: (t) => t.deviceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScanResultsTableAnnotationComposer(
            $db: $db,
            $table: $db.scanResults,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> portsRefs<T extends Object>(
    Expression<T> Function($$PortsTableAnnotationComposer a) f,
  ) {
    final $$PortsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.ports,
      getReferencedColumn: (t) => t.deviceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PortsTableAnnotationComposer(
            $db: $db,
            $table: $db.ports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> alertsRefs<T extends Object>(
    Expression<T> Function($$AlertsTableAnnotationComposer a) f,
  ) {
    final $$AlertsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.alerts,
      getReferencedColumn: (t) => t.deviceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AlertsTableAnnotationComposer(
            $db: $db,
            $table: $db.alerts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DevicesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DevicesTable,
          DeviceRow,
          $$DevicesTableFilterComposer,
          $$DevicesTableOrderingComposer,
          $$DevicesTableAnnotationComposer,
          $$DevicesTableCreateCompanionBuilder,
          $$DevicesTableUpdateCompanionBuilder,
          (DeviceRow, $$DevicesTableReferences),
          DeviceRow,
          PrefetchHooks Function({
            bool scanResultsRefs,
            bool portsRefs,
            bool alertsRefs,
          })
        > {
  $$DevicesTableTableManager(_$AppDatabase db, $DevicesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DevicesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DevicesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DevicesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> ip = const Value.absent(),
                Value<String> mac = const Value.absent(),
                Value<String?> hostname = const Value.absent(),
                Value<String?> vendor = const Value.absent(),
                Value<String> deviceType = const Value.absent(),
                Value<DateTime> firstSeen = const Value.absent(),
                Value<DateTime> lastSeen = const Value.absent(),
                Value<bool> isTrusted = const Value.absent(),
                Value<String?> ssdpInfo = const Value.absent(),
                Value<String?> netbiosInfo = const Value.absent(),
                Value<String?> mdnsInfo = const Value.absent(),
              }) => DevicesCompanion(
                id: id,
                ip: ip,
                mac: mac,
                hostname: hostname,
                vendor: vendor,
                deviceType: deviceType,
                firstSeen: firstSeen,
                lastSeen: lastSeen,
                isTrusted: isTrusted,
                ssdpInfo: ssdpInfo,
                netbiosInfo: netbiosInfo,
                mdnsInfo: mdnsInfo,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String ip,
                required String mac,
                Value<String?> hostname = const Value.absent(),
                Value<String?> vendor = const Value.absent(),
                Value<String> deviceType = const Value.absent(),
                required DateTime firstSeen,
                required DateTime lastSeen,
                Value<bool> isTrusted = const Value.absent(),
                Value<String?> ssdpInfo = const Value.absent(),
                Value<String?> netbiosInfo = const Value.absent(),
                Value<String?> mdnsInfo = const Value.absent(),
              }) => DevicesCompanion.insert(
                id: id,
                ip: ip,
                mac: mac,
                hostname: hostname,
                vendor: vendor,
                deviceType: deviceType,
                firstSeen: firstSeen,
                lastSeen: lastSeen,
                isTrusted: isTrusted,
                ssdpInfo: ssdpInfo,
                netbiosInfo: netbiosInfo,
                mdnsInfo: mdnsInfo,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$DevicesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                scanResultsRefs = false,
                portsRefs = false,
                alertsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (scanResultsRefs) db.scanResults,
                    if (portsRefs) db.ports,
                    if (alertsRefs) db.alerts,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (scanResultsRefs)
                        await $_getPrefetchedData<
                          DeviceRow,
                          $DevicesTable,
                          ScanResultRow
                        >(
                          currentTable: table,
                          referencedTable: $$DevicesTableReferences
                              ._scanResultsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DevicesTableReferences(
                                db,
                                table,
                                p0,
                              ).scanResultsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.deviceId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (portsRefs)
                        await $_getPrefetchedData<
                          DeviceRow,
                          $DevicesTable,
                          PortRow
                        >(
                          currentTable: table,
                          referencedTable: $$DevicesTableReferences
                              ._portsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DevicesTableReferences(db, table, p0).portsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.deviceId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (alertsRefs)
                        await $_getPrefetchedData<
                          DeviceRow,
                          $DevicesTable,
                          AlertRow
                        >(
                          currentTable: table,
                          referencedTable: $$DevicesTableReferences
                              ._alertsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DevicesTableReferences(
                                db,
                                table,
                                p0,
                              ).alertsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.deviceId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$DevicesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DevicesTable,
      DeviceRow,
      $$DevicesTableFilterComposer,
      $$DevicesTableOrderingComposer,
      $$DevicesTableAnnotationComposer,
      $$DevicesTableCreateCompanionBuilder,
      $$DevicesTableUpdateCompanionBuilder,
      (DeviceRow, $$DevicesTableReferences),
      DeviceRow,
      PrefetchHooks Function({
        bool scanResultsRefs,
        bool portsRefs,
        bool alertsRefs,
      })
    >;
typedef $$ScanResultsTableCreateCompanionBuilder =
    ScanResultsCompanion Function({
      Value<int> id,
      required int deviceId,
      required DateTime timestamp,
      required String scanType,
    });
typedef $$ScanResultsTableUpdateCompanionBuilder =
    ScanResultsCompanion Function({
      Value<int> id,
      Value<int> deviceId,
      Value<DateTime> timestamp,
      Value<String> scanType,
    });

final class $$ScanResultsTableReferences
    extends BaseReferences<_$AppDatabase, $ScanResultsTable, ScanResultRow> {
  $$ScanResultsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DevicesTable _deviceIdTable(_$AppDatabase db) =>
      db.devices.createAlias(
        $_aliasNameGenerator(db.scanResults.deviceId, db.devices.id),
      );

  $$DevicesTableProcessedTableManager get deviceId {
    final $_column = $_itemColumn<int>('device_id')!;

    final manager = $$DevicesTableTableManager(
      $_db,
      $_db.devices,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_deviceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ScanResultsTableFilterComposer
    extends Composer<_$AppDatabase, $ScanResultsTable> {
  $$ScanResultsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scanType => $composableBuilder(
    column: $table.scanType,
    builder: (column) => ColumnFilters(column),
  );

  $$DevicesTableFilterComposer get deviceId {
    final $$DevicesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.deviceId,
      referencedTable: $db.devices,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DevicesTableFilterComposer(
            $db: $db,
            $table: $db.devices,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ScanResultsTableOrderingComposer
    extends Composer<_$AppDatabase, $ScanResultsTable> {
  $$ScanResultsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scanType => $composableBuilder(
    column: $table.scanType,
    builder: (column) => ColumnOrderings(column),
  );

  $$DevicesTableOrderingComposer get deviceId {
    final $$DevicesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.deviceId,
      referencedTable: $db.devices,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DevicesTableOrderingComposer(
            $db: $db,
            $table: $db.devices,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ScanResultsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ScanResultsTable> {
  $$ScanResultsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<String> get scanType =>
      $composableBuilder(column: $table.scanType, builder: (column) => column);

  $$DevicesTableAnnotationComposer get deviceId {
    final $$DevicesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.deviceId,
      referencedTable: $db.devices,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DevicesTableAnnotationComposer(
            $db: $db,
            $table: $db.devices,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ScanResultsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ScanResultsTable,
          ScanResultRow,
          $$ScanResultsTableFilterComposer,
          $$ScanResultsTableOrderingComposer,
          $$ScanResultsTableAnnotationComposer,
          $$ScanResultsTableCreateCompanionBuilder,
          $$ScanResultsTableUpdateCompanionBuilder,
          (ScanResultRow, $$ScanResultsTableReferences),
          ScanResultRow,
          PrefetchHooks Function({bool deviceId})
        > {
  $$ScanResultsTableTableManager(_$AppDatabase db, $ScanResultsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ScanResultsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ScanResultsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ScanResultsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> deviceId = const Value.absent(),
                Value<DateTime> timestamp = const Value.absent(),
                Value<String> scanType = const Value.absent(),
              }) => ScanResultsCompanion(
                id: id,
                deviceId: deviceId,
                timestamp: timestamp,
                scanType: scanType,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int deviceId,
                required DateTime timestamp,
                required String scanType,
              }) => ScanResultsCompanion.insert(
                id: id,
                deviceId: deviceId,
                timestamp: timestamp,
                scanType: scanType,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ScanResultsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({deviceId = false}) {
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
                    if (deviceId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.deviceId,
                                referencedTable: $$ScanResultsTableReferences
                                    ._deviceIdTable(db),
                                referencedColumn: $$ScanResultsTableReferences
                                    ._deviceIdTable(db)
                                    .id,
                              )
                              as T;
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

typedef $$ScanResultsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ScanResultsTable,
      ScanResultRow,
      $$ScanResultsTableFilterComposer,
      $$ScanResultsTableOrderingComposer,
      $$ScanResultsTableAnnotationComposer,
      $$ScanResultsTableCreateCompanionBuilder,
      $$ScanResultsTableUpdateCompanionBuilder,
      (ScanResultRow, $$ScanResultsTableReferences),
      ScanResultRow,
      PrefetchHooks Function({bool deviceId})
    >;
typedef $$PortsTableCreateCompanionBuilder =
    PortsCompanion Function({
      Value<int> id,
      required int deviceId,
      required int port,
      Value<String> protocol,
      required String state,
      Value<String?> service,
      Value<String?> banner,
    });
typedef $$PortsTableUpdateCompanionBuilder =
    PortsCompanion Function({
      Value<int> id,
      Value<int> deviceId,
      Value<int> port,
      Value<String> protocol,
      Value<String> state,
      Value<String?> service,
      Value<String?> banner,
    });

final class $$PortsTableReferences
    extends BaseReferences<_$AppDatabase, $PortsTable, PortRow> {
  $$PortsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DevicesTable _deviceIdTable(_$AppDatabase db) => db.devices
      .createAlias($_aliasNameGenerator(db.ports.deviceId, db.devices.id));

  $$DevicesTableProcessedTableManager get deviceId {
    final $_column = $_itemColumn<int>('device_id')!;

    final manager = $$DevicesTableTableManager(
      $_db,
      $_db.devices,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_deviceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PortsTableFilterComposer extends Composer<_$AppDatabase, $PortsTable> {
  $$PortsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get port => $composableBuilder(
    column: $table.port,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get protocol => $composableBuilder(
    column: $table.protocol,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get service => $composableBuilder(
    column: $table.service,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get banner => $composableBuilder(
    column: $table.banner,
    builder: (column) => ColumnFilters(column),
  );

  $$DevicesTableFilterComposer get deviceId {
    final $$DevicesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.deviceId,
      referencedTable: $db.devices,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DevicesTableFilterComposer(
            $db: $db,
            $table: $db.devices,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PortsTableOrderingComposer
    extends Composer<_$AppDatabase, $PortsTable> {
  $$PortsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get port => $composableBuilder(
    column: $table.port,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get protocol => $composableBuilder(
    column: $table.protocol,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get service => $composableBuilder(
    column: $table.service,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get banner => $composableBuilder(
    column: $table.banner,
    builder: (column) => ColumnOrderings(column),
  );

  $$DevicesTableOrderingComposer get deviceId {
    final $$DevicesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.deviceId,
      referencedTable: $db.devices,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DevicesTableOrderingComposer(
            $db: $db,
            $table: $db.devices,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PortsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PortsTable> {
  $$PortsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get port =>
      $composableBuilder(column: $table.port, builder: (column) => column);

  GeneratedColumn<String> get protocol =>
      $composableBuilder(column: $table.protocol, builder: (column) => column);

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<String> get service =>
      $composableBuilder(column: $table.service, builder: (column) => column);

  GeneratedColumn<String> get banner =>
      $composableBuilder(column: $table.banner, builder: (column) => column);

  $$DevicesTableAnnotationComposer get deviceId {
    final $$DevicesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.deviceId,
      referencedTable: $db.devices,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DevicesTableAnnotationComposer(
            $db: $db,
            $table: $db.devices,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PortsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PortsTable,
          PortRow,
          $$PortsTableFilterComposer,
          $$PortsTableOrderingComposer,
          $$PortsTableAnnotationComposer,
          $$PortsTableCreateCompanionBuilder,
          $$PortsTableUpdateCompanionBuilder,
          (PortRow, $$PortsTableReferences),
          PortRow,
          PrefetchHooks Function({bool deviceId})
        > {
  $$PortsTableTableManager(_$AppDatabase db, $PortsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PortsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PortsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PortsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> deviceId = const Value.absent(),
                Value<int> port = const Value.absent(),
                Value<String> protocol = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<String?> service = const Value.absent(),
                Value<String?> banner = const Value.absent(),
              }) => PortsCompanion(
                id: id,
                deviceId: deviceId,
                port: port,
                protocol: protocol,
                state: state,
                service: service,
                banner: banner,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int deviceId,
                required int port,
                Value<String> protocol = const Value.absent(),
                required String state,
                Value<String?> service = const Value.absent(),
                Value<String?> banner = const Value.absent(),
              }) => PortsCompanion.insert(
                id: id,
                deviceId: deviceId,
                port: port,
                protocol: protocol,
                state: state,
                service: service,
                banner: banner,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable(table), $$PortsTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback: ({deviceId = false}) {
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
                    if (deviceId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.deviceId,
                                referencedTable: $$PortsTableReferences
                                    ._deviceIdTable(db),
                                referencedColumn: $$PortsTableReferences
                                    ._deviceIdTable(db)
                                    .id,
                              )
                              as T;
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

typedef $$PortsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PortsTable,
      PortRow,
      $$PortsTableFilterComposer,
      $$PortsTableOrderingComposer,
      $$PortsTableAnnotationComposer,
      $$PortsTableCreateCompanionBuilder,
      $$PortsTableUpdateCompanionBuilder,
      (PortRow, $$PortsTableReferences),
      PortRow,
      PrefetchHooks Function({bool deviceId})
    >;
typedef $$PacketsTableCreateCompanionBuilder =
    PacketsCompanion Function({
      Value<int> id,
      required DateTime timestamp,
      required String protocol,
      required String srcIp,
      required String dstIp,
      Value<int?> srcPort,
      Value<int?> dstPort,
      Value<String?> payloadHex,
      required int length,
    });
typedef $$PacketsTableUpdateCompanionBuilder =
    PacketsCompanion Function({
      Value<int> id,
      Value<DateTime> timestamp,
      Value<String> protocol,
      Value<String> srcIp,
      Value<String> dstIp,
      Value<int?> srcPort,
      Value<int?> dstPort,
      Value<String?> payloadHex,
      Value<int> length,
    });

class $$PacketsTableFilterComposer
    extends Composer<_$AppDatabase, $PacketsTable> {
  $$PacketsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get protocol => $composableBuilder(
    column: $table.protocol,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get srcIp => $composableBuilder(
    column: $table.srcIp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dstIp => $composableBuilder(
    column: $table.dstIp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get srcPort => $composableBuilder(
    column: $table.srcPort,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dstPort => $composableBuilder(
    column: $table.dstPort,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadHex => $composableBuilder(
    column: $table.payloadHex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get length => $composableBuilder(
    column: $table.length,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PacketsTableOrderingComposer
    extends Composer<_$AppDatabase, $PacketsTable> {
  $$PacketsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get protocol => $composableBuilder(
    column: $table.protocol,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get srcIp => $composableBuilder(
    column: $table.srcIp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dstIp => $composableBuilder(
    column: $table.dstIp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get srcPort => $composableBuilder(
    column: $table.srcPort,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dstPort => $composableBuilder(
    column: $table.dstPort,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadHex => $composableBuilder(
    column: $table.payloadHex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get length => $composableBuilder(
    column: $table.length,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PacketsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PacketsTable> {
  $$PacketsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<String> get protocol =>
      $composableBuilder(column: $table.protocol, builder: (column) => column);

  GeneratedColumn<String> get srcIp =>
      $composableBuilder(column: $table.srcIp, builder: (column) => column);

  GeneratedColumn<String> get dstIp =>
      $composableBuilder(column: $table.dstIp, builder: (column) => column);

  GeneratedColumn<int> get srcPort =>
      $composableBuilder(column: $table.srcPort, builder: (column) => column);

  GeneratedColumn<int> get dstPort =>
      $composableBuilder(column: $table.dstPort, builder: (column) => column);

  GeneratedColumn<String> get payloadHex => $composableBuilder(
    column: $table.payloadHex,
    builder: (column) => column,
  );

  GeneratedColumn<int> get length =>
      $composableBuilder(column: $table.length, builder: (column) => column);
}

class $$PacketsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PacketsTable,
          PacketRow,
          $$PacketsTableFilterComposer,
          $$PacketsTableOrderingComposer,
          $$PacketsTableAnnotationComposer,
          $$PacketsTableCreateCompanionBuilder,
          $$PacketsTableUpdateCompanionBuilder,
          (PacketRow, BaseReferences<_$AppDatabase, $PacketsTable, PacketRow>),
          PacketRow,
          PrefetchHooks Function()
        > {
  $$PacketsTableTableManager(_$AppDatabase db, $PacketsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PacketsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PacketsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PacketsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> timestamp = const Value.absent(),
                Value<String> protocol = const Value.absent(),
                Value<String> srcIp = const Value.absent(),
                Value<String> dstIp = const Value.absent(),
                Value<int?> srcPort = const Value.absent(),
                Value<int?> dstPort = const Value.absent(),
                Value<String?> payloadHex = const Value.absent(),
                Value<int> length = const Value.absent(),
              }) => PacketsCompanion(
                id: id,
                timestamp: timestamp,
                protocol: protocol,
                srcIp: srcIp,
                dstIp: dstIp,
                srcPort: srcPort,
                dstPort: dstPort,
                payloadHex: payloadHex,
                length: length,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required DateTime timestamp,
                required String protocol,
                required String srcIp,
                required String dstIp,
                Value<int?> srcPort = const Value.absent(),
                Value<int?> dstPort = const Value.absent(),
                Value<String?> payloadHex = const Value.absent(),
                required int length,
              }) => PacketsCompanion.insert(
                id: id,
                timestamp: timestamp,
                protocol: protocol,
                srcIp: srcIp,
                dstIp: dstIp,
                srcPort: srcPort,
                dstPort: dstPort,
                payloadHex: payloadHex,
                length: length,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PacketsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PacketsTable,
      PacketRow,
      $$PacketsTableFilterComposer,
      $$PacketsTableOrderingComposer,
      $$PacketsTableAnnotationComposer,
      $$PacketsTableCreateCompanionBuilder,
      $$PacketsTableUpdateCompanionBuilder,
      (PacketRow, BaseReferences<_$AppDatabase, $PacketsTable, PacketRow>),
      PacketRow,
      PrefetchHooks Function()
    >;
typedef $$AlertsTableCreateCompanionBuilder =
    AlertsCompanion Function({
      Value<int> id,
      required String type,
      required String message,
      Value<int?> deviceId,
      required DateTime timestamp,
      Value<bool> isRead,
    });
typedef $$AlertsTableUpdateCompanionBuilder =
    AlertsCompanion Function({
      Value<int> id,
      Value<String> type,
      Value<String> message,
      Value<int?> deviceId,
      Value<DateTime> timestamp,
      Value<bool> isRead,
    });

final class $$AlertsTableReferences
    extends BaseReferences<_$AppDatabase, $AlertsTable, AlertRow> {
  $$AlertsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DevicesTable _deviceIdTable(_$AppDatabase db) => db.devices
      .createAlias($_aliasNameGenerator(db.alerts.deviceId, db.devices.id));

  $$DevicesTableProcessedTableManager? get deviceId {
    final $_column = $_itemColumn<int>('device_id');
    if ($_column == null) return null;
    final manager = $$DevicesTableTableManager(
      $_db,
      $_db.devices,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_deviceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$AlertsTableFilterComposer
    extends Composer<_$AppDatabase, $AlertsTable> {
  $$AlertsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isRead => $composableBuilder(
    column: $table.isRead,
    builder: (column) => ColumnFilters(column),
  );

  $$DevicesTableFilterComposer get deviceId {
    final $$DevicesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.deviceId,
      referencedTable: $db.devices,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DevicesTableFilterComposer(
            $db: $db,
            $table: $db.devices,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AlertsTableOrderingComposer
    extends Composer<_$AppDatabase, $AlertsTable> {
  $$AlertsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isRead => $composableBuilder(
    column: $table.isRead,
    builder: (column) => ColumnOrderings(column),
  );

  $$DevicesTableOrderingComposer get deviceId {
    final $$DevicesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.deviceId,
      referencedTable: $db.devices,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DevicesTableOrderingComposer(
            $db: $db,
            $table: $db.devices,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AlertsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AlertsTable> {
  $$AlertsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get message =>
      $composableBuilder(column: $table.message, builder: (column) => column);

  GeneratedColumn<DateTime> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<bool> get isRead =>
      $composableBuilder(column: $table.isRead, builder: (column) => column);

  $$DevicesTableAnnotationComposer get deviceId {
    final $$DevicesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.deviceId,
      referencedTable: $db.devices,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DevicesTableAnnotationComposer(
            $db: $db,
            $table: $db.devices,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AlertsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AlertsTable,
          AlertRow,
          $$AlertsTableFilterComposer,
          $$AlertsTableOrderingComposer,
          $$AlertsTableAnnotationComposer,
          $$AlertsTableCreateCompanionBuilder,
          $$AlertsTableUpdateCompanionBuilder,
          (AlertRow, $$AlertsTableReferences),
          AlertRow,
          PrefetchHooks Function({bool deviceId})
        > {
  $$AlertsTableTableManager(_$AppDatabase db, $AlertsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AlertsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AlertsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AlertsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> message = const Value.absent(),
                Value<int?> deviceId = const Value.absent(),
                Value<DateTime> timestamp = const Value.absent(),
                Value<bool> isRead = const Value.absent(),
              }) => AlertsCompanion(
                id: id,
                type: type,
                message: message,
                deviceId: deviceId,
                timestamp: timestamp,
                isRead: isRead,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String type,
                required String message,
                Value<int?> deviceId = const Value.absent(),
                required DateTime timestamp,
                Value<bool> isRead = const Value.absent(),
              }) => AlertsCompanion.insert(
                id: id,
                type: type,
                message: message,
                deviceId: deviceId,
                timestamp: timestamp,
                isRead: isRead,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable(table), $$AlertsTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback: ({deviceId = false}) {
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
                    if (deviceId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.deviceId,
                                referencedTable: $$AlertsTableReferences
                                    ._deviceIdTable(db),
                                referencedColumn: $$AlertsTableReferences
                                    ._deviceIdTable(db)
                                    .id,
                              )
                              as T;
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

typedef $$AlertsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AlertsTable,
      AlertRow,
      $$AlertsTableFilterComposer,
      $$AlertsTableOrderingComposer,
      $$AlertsTableAnnotationComposer,
      $$AlertsTableCreateCompanionBuilder,
      $$AlertsTableUpdateCompanionBuilder,
      (AlertRow, $$AlertsTableReferences),
      AlertRow,
      PrefetchHooks Function({bool deviceId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$DevicesTableTableManager get devices =>
      $$DevicesTableTableManager(_db, _db.devices);
  $$ScanResultsTableTableManager get scanResults =>
      $$ScanResultsTableTableManager(_db, _db.scanResults);
  $$PortsTableTableManager get ports =>
      $$PortsTableTableManager(_db, _db.ports);
  $$PacketsTableTableManager get packets =>
      $$PacketsTableTableManager(_db, _db.packets);
  $$AlertsTableTableManager get alerts =>
      $$AlertsTableTableManager(_db, _db.alerts);
}
