import '../entities/device.dart';

/// Read/write contract for [Device] persistence.
///
/// The domain layer declares *what* operations exist.
/// The data layer ([DeviceRepositoryImpl]) decides *how* they are executed.
/// This inversion of dependency means the domain is never coupled to SQLite.
abstract interface class IDeviceRepository {
  /// Reactive stream of all known devices, ordered by [Device.lastSeen] desc.
  /// Emits a new list every time any device row changes in the database.
  Stream<List<Device>> watchAll();

  /// Returns the device matching [mac], or null if not yet seen.
  Future<Device?> findByMac(String mac);

  /// Returns the device with the given database [id], or null if not found.
  Future<Device?> findById(int id);

  /// Returns the device currently stored for [ip], or null if not seen.
  Future<Device?> findByIp(String ip);

  /// Inserts or updates a device record. Returns the row id.
  Future<int> upsert(Device device);

  /// Marks a device as trusted (suppresses new-device alerts for it).
  Future<void> setTrusted(int id, {required bool trusted});

  /// Updates only the [Device.lastSeen] timestamp without touching other fields.
  Future<void> updateLastSeen(int id, DateTime timestamp);

  /// Reactive count of all stored devices. Emits whenever a row is inserted or deleted.
  Stream<int> watchCount();

  /// Appends a scan-result log entry for [deviceId] (e.g. after a LAN scan upsert).
  Future<void> logScanResult(int deviceId, String scanType);
}
