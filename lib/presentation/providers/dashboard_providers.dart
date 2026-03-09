import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/database/database_provider.dart';
import '../../data/repositories/device_repository_impl.dart';

/// Reactive count of all known devices — updates automatically after every scan.
final deviceCountProvider = StreamProvider<int>(
  (ref) => ref.watch(deviceRepositoryProvider).watchCount(),
);

/// Reactive count of open ports stored in the DB (populated by Phase 3 port scanner).
final portCountProvider = StreamProvider<int>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final col = db.ports.id.count();
  return (db.selectOnly(
    db.ports,
  )..addColumns([col])).watchSingleOrNull().map((row) => row?.read(col) ?? 0);
});

/// Reactive count of unread alerts.
final alertCountProvider = StreamProvider<int>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final col = db.alerts.id.count();
  return (db.selectOnly(db.alerts)
        ..addColumns([col])
        ..where(db.alerts.isRead.equals(false)))
      .watchSingleOrNull()
      .map((row) => row?.read(col) ?? 0);
});
