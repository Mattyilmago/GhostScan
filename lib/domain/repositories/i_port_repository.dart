import '../entities/port_result.dart';

/// Read/write contract for [PortResult] persistence.
abstract interface class IPortRepository {
  /// Reactive stream of all port results for a given device.
  Stream<List<PortResult>> watchByDevice(int deviceId);

  /// Inserts or updates a single port result.
  Future<void> upsert(PortResult port);

  /// Removes all port records for a device before a fresh scan.
  Future<void> deleteByDevice(int deviceId);
}
