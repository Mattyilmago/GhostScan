import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

// ── Tables ──────────────────────────────────────────────────────────────────
// @DataClassName renames the Drift-generated row type to avoid conflicts
// with the identically-named domain entities (Device, ScanResult, Alert).

@DataClassName('DeviceRow')
class Devices extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get ip => text()();
  TextColumn get mac => text()();
  TextColumn get hostname => text().nullable()();
  TextColumn get vendor => text().nullable()();
  TextColumn get deviceType => text().withDefault(const Constant('unknown'))();
  DateTimeColumn get firstSeen => dateTime()();
  DateTimeColumn get lastSeen => dateTime()();
  BoolColumn get isTrusted => boolean().withDefault(const Constant(false))();

  /// Raw SSDP SERVER header (from VPN discovery). Added in schemaVersion 2.
  TextColumn get ssdpInfo => text().nullable()();

  /// NetBIOS device info (from VPN discovery). Added in schemaVersion 3.
  TextColumn get netbiosInfo => text().nullable()();

  /// mDNS device info (from VPN discovery). Added in schemaVersion 3.
  TextColumn get mdnsInfo => text().nullable()();
}

@DataClassName('ScanResultRow')
class ScanResults extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get deviceId => integer().references(Devices, #id)();
  DateTimeColumn get timestamp => dateTime()();
  TextColumn get scanType => text()(); // 'lan' | 'port' | 'vuln'
}

@DataClassName('PortRow')
class Ports extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get deviceId => integer().references(Devices, #id)();
  IntColumn get port => integer()();
  TextColumn get protocol => text().withDefault(const Constant('tcp'))();
  TextColumn get state => text()(); // 'open' | 'closed' | 'filtered'
  TextColumn get service => text().nullable()();
  TextColumn get banner => text().nullable()();
}

@DataClassName('PacketRow')
class Packets extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get timestamp => dateTime()();
  TextColumn get protocol => text()();
  TextColumn get srcIp => text()();
  TextColumn get dstIp => text()();
  IntColumn get srcPort => integer().nullable()();
  IntColumn get dstPort => integer().nullable()();
  TextColumn get payloadHex => text().nullable()();
  IntColumn get length => integer()();
}

@DataClassName('AlertRow')
class Alerts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get type => text()(); // 'new_device' | 'arp_spoof' | 'vuln'
  TextColumn get message => text()();
  IntColumn get deviceId => integer().nullable().references(Devices, #id)();
  DateTimeColumn get timestamp => dateTime()();
  BoolColumn get isRead => boolean().withDefault(const Constant(false))();
}

// ── Database ─────────────────────────────────────────────────────────────────

@DriftDatabase(tables: [Devices, ScanResults, Ports, Packets, Alerts])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.addColumn(devices, devices.ssdpInfo);
      if (from < 3) {
        await m.addColumn(devices, devices.netbiosInfo);
        await m.addColumn(devices, devices.mdnsInfo);
      }
    },
  );

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'ghostscan');
  }
}
