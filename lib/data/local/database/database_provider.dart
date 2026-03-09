import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';

/// Provides the single [AppDatabase] instance for the lifetime of the app.
/// Riverpod disposes (closes) the connection when the ProviderScope is destroyed.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});
