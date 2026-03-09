import '../entities/alert.dart';

/// Read/write contract for [Alert] persistence.
abstract interface class IAlertRepository {
  /// Reactive stream of all unread alerts, newest first.
  Stream<List<Alert>> watchUnread();

  /// Reactive stream of the complete alert history, newest first.
  Stream<List<Alert>> watchAll();

  /// Persists a new alert and returns its generated id.
  Future<int> insert(Alert alert);

  /// Marks a single alert as read.
  Future<void> markRead(int id);

  /// Convenience method: marks every alert as read in one transaction.
  Future<void> markAllRead();
}
