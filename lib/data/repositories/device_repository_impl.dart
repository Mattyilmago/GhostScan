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

  // ── Writes ────────────────────────────────────────────────────────────────

  @override
  Future<int> upsert(Device device) async {
    final existing = await findByMac(device.mac);

    if (existing != null) {
      // Update mutable fields; preserve firstSeen and id.
      await (_db.update(
        _db.devices,
      )..where((t) => t.id.equals(existing.id))).write(
        DevicesCompanion(
          ip: Value(device.ip),
          hostname: Value(device.hostname),
          vendor: Value(device.vendor),
          deviceType: Value(device.deviceType.name),
          lastSeen: Value(device.lastSeen),
          isTrusted: Value(device.isTrusted),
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
  );
}

/// Riverpod provider: returns the abstract interface, not the concrete class.
/// Callers (use cases, ViewModels) depend on [IDeviceRepository], not the Impl.
final deviceRepositoryProvider = Provider<IDeviceRepository>(
  (ref) => DeviceRepositoryImpl(ref.watch(appDatabaseProvider)),
);
