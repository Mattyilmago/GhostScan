import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/device.dart';
import '../../domain/entities/device_type.dart';
import '../../domain/repositories/i_device_repository.dart';
import '../local/database/app_database.dart';
import '../local/database/database_provider.dart';

/// Concrete implementation of [IDeviceRepository] backed by the Drift SQLite DB.
///
/// The domain layer only knows the abstract [IDeviceRepository] interface —
/// it never imports this class directly. This is the Dependency Inversion
/// Principle in practice: if we later swap SQLite for a remote API, we only
/// rewrite this file; no domain or presentation code changes.
class DeviceRepositoryImpl implements IDeviceRepository {
  const DeviceRepositoryImpl(this._db);

  final AppDatabase _db;

  // ── Reads ─────────────────────────────────────────────────────────────────

  @override
  Stream<List<Device>> watchAll() {
    return (_db.select(_db.devices)
          ..orderBy([(t) => OrderingTerm.desc(t.lastSeen)]))
        .watch()
        .map((rows) => rows.map(_toEntity).toList());
  }

  @override
  Future<Device?> findByMac(String mac) async {
    final row = await (_db.select(
      _db.devices,
    )..where((t) => t.mac.equals(mac.toLowerCase()))).getSingleOrNull();
    return row == null ? null : _toEntity(row);
  }

  Future<Device?> _findByIp(String ip) async {
    final row = await (_db.select(
      _db.devices,
    )..where((t) => t.ip.equals(ip))).getSingleOrNull();
    return row == null ? null : _toEntity(row);
  }

  @override
  Future<Device?> findByIp(String ip) => _findByIp(ip);

  @override
  Future<Device?> findById(int id) async {
    final row = await (_db.select(
      _db.devices,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toEntity(row);
  }

  // ── Writes ────────────────────────────────────────────────────────────────

  /// Returns true for MACs that carry no real information: empty string or the
  /// legacy `ff:ff:ff:xx:xx:xx` placeholder that older code versions generated.
  static bool _isStubMac(String mac) =>
      mac.isEmpty || mac.toLowerCase().startsWith('ff:ff:ff:');

  @override
  Future<int> upsert(Device device) async {
    // Primary key: real MAC (if known) or IP (if MAC is still a stub/unknown).
    // IMPORTANT fallback: if a device was previously stored with mac='' (or
    // an old fake MAC) and we now have a real MAC, findByMac may return null
    // but the IP row already exists. The _findByIp fallback prevents a
    // duplicate insert.
    Device? existing = _isStubMac(device.mac)
        ? await _findByIp(device.ip)
        : await findByMac(device.mac);
    existing ??= await _findByIp(
      device.ip,
    ); // final fallback: avoids duplicates

    if (existing != null) {
      // Update mutable fields; preserve firstSeen and id.
      // Overwrite mac if the stored value is a stub (empty or old fake MAC)
      // and the incoming value is a real MAC.
      await (_db.update(
        _db.devices,
      )..where((t) => t.id.equals(existing!.id))).write(
        DevicesCompanion(
          ip: Value(device.ip),
          // Replace stub/fake MAC with a real one; never erase a known real MAC.
          mac: _isStubMac(existing.mac) && !_isStubMac(device.mac)
              ? Value(device.mac.toLowerCase())
              : const Value.absent(),
          hostname: Value(device.hostname),
          vendor: Value(device.vendor),
          deviceType: Value(device.deviceType.name),
          lastSeen: Value(device.lastSeen),
          isTrusted: Value(device.isTrusted),
          // Only overwrite ssdpInfo if we have new data.
          ssdpInfo: device.ssdpInfo != null
              ? Value(device.ssdpInfo)
              : const Value.absent(),
          netbiosInfo: device.netbiosInfo != null
              ? Value(device.netbiosInfo)
              : const Value.absent(),
          mdnsInfo: device.mdnsInfo != null
              ? Value(device.mdnsInfo)
              : const Value.absent(),
        ),
      );
      return existing.id;
    } else {
      return _db
          .into(_db.devices)
          .insert(
            DevicesCompanion.insert(
              ip: device.ip,
              mac: device.mac.toLowerCase(),
              hostname: Value(device.hostname),
              vendor: Value(device.vendor),
              deviceType: Value(device.deviceType.name),
              firstSeen: device.firstSeen,
              lastSeen: device.lastSeen,
              isTrusted: Value(device.isTrusted),
              ssdpInfo: Value(device.ssdpInfo),
              netbiosInfo: Value(device.netbiosInfo),
              mdnsInfo: Value(device.mdnsInfo),
            ),
          );
    }
  }

  @override
  Future<void> setTrusted(int id, {required bool trusted}) async {
    await (_db.update(_db.devices)..where((t) => t.id.equals(id))).write(
      DevicesCompanion(isTrusted: Value(trusted)),
    );
  }

  @override
  Future<void> updateLastSeen(int id, DateTime timestamp) async {
    await (_db.update(_db.devices)..where((t) => t.id.equals(id))).write(
      DevicesCompanion(lastSeen: Value(timestamp)),
    );
  }

  @override
  Stream<int> watchCount() {
    final col = _db.devices.id.count();
    return (_db.selectOnly(
      _db.devices,
    )..addColumns([col])).watchSingleOrNull().map((row) => row?.read(col) ?? 0);
  }

  @override
  Future<void> logScanResult(int deviceId, String scanType) async {
    await _db
        .into(_db.scanResults)
        .insert(
          ScanResultsCompanion.insert(
            deviceId: deviceId,
            timestamp: DateTime.now(),
            scanType: scanType,
          ),
        );
  }

  // ── Mapping ───────────────────────────────────────────────────────────────

  /// Converts a Drift-generated [DeviceRow] (DB row) into a domain [Device].
  /// This mapping is the only place that knows both types — keeping the layers decoupled.
  Device _toEntity(DeviceRow row) => Device(
    id: row.id,
    ip: row.ip,
    mac: row.mac,
    hostname: row.hostname,
    vendor: row.vendor,
    deviceType: DeviceType.fromString(row.deviceType),
    firstSeen: row.firstSeen,
    lastSeen: row.lastSeen,
    isTrusted: row.isTrusted,
    ssdpInfo: row.ssdpInfo,
    netbiosInfo: row.netbiosInfo,
    mdnsInfo: row.mdnsInfo,
  );
}

/// Riverpod provider: returns the abstract interface, not the concrete class.
/// Callers (use cases, ViewModels) depend on [IDeviceRepository], not the Impl.
final deviceRepositoryProvider = Provider<IDeviceRepository>(
  (ref) => DeviceRepositoryImpl(ref.watch(appDatabaseProvider)),
);
