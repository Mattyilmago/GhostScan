import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/port_result.dart';
import '../../domain/entities/port_state.dart';
import '../../domain/repositories/i_port_repository.dart';
import '../local/database/app_database.dart';
import '../local/database/database_provider.dart';

/// Concrete [IPortRepository] backed by the Drift SQLite database.
class PortRepositoryImpl implements IPortRepository {
  const PortRepositoryImpl(this._db);

  final AppDatabase _db;

  @override
  Stream<List<PortResult>> watchByDevice(int deviceId) =>
      (_db.select(_db.ports)
            ..where((t) => t.deviceId.equals(deviceId))
            ..orderBy([(t) => OrderingTerm.asc(t.port)]))
          .watch()
          .map((rows) => rows.map(_toEntity).toList());

  @override
  Future<void> upsert(PortResult port) async {
    final existing =
        await (_db.select(_db.ports)..where(
              (t) =>
                  t.deviceId.equals(port.deviceId) &
                  t.port.equals(port.port) &
                  t.protocol.equals(port.protocol),
            ))
            .getSingleOrNull();

    if (existing != null) {
      await (_db.update(
        _db.ports,
      )..where((t) => t.id.equals(existing.id))).write(
        PortsCompanion(
          state: Value(port.state.name),
          service: Value(port.service),
          banner: Value(port.banner),
        ),
      );
    } else {
      await _db
          .into(_db.ports)
          .insert(
            PortsCompanion(
              deviceId: Value(port.deviceId),
              port: Value(port.port),
              protocol: Value(port.protocol),
              state: Value(port.state.name),
              service: Value(port.service),
              banner: Value(port.banner),
            ),
          );
    }
  }

  @override
  Future<void> deleteByDevice(int deviceId) =>
      (_db.delete(_db.ports)..where((t) => t.deviceId.equals(deviceId))).go();

  static PortResult _toEntity(PortRow row) => PortResult(
    id: row.id,
    deviceId: row.deviceId,
    port: row.port,
    protocol: row.protocol,
    state: PortState.values.firstWhere(
      (s) => s.name == row.state,
      orElse: () => PortState.filtered,
    ),
    service: row.service,
    banner: row.banner,
  );
}

final portRepositoryProvider = Provider<IPortRepository>(
  (ref) => PortRepositoryImpl(ref.watch(appDatabaseProvider)),
);
