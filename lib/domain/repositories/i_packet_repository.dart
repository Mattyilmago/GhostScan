import '../entities/network_packet.dart';

/// Read/write contract for [NetworkPacket] persistence.
abstract interface class IPacketRepository {
  /// Reactive stream of the most recent [limit] packets, newest first.
  Stream<List<NetworkPacket>> watchRecent({int limit = 200});

  /// Persists a captured packet and returns its generated id.
  Future<int> insert(NetworkPacket packet);

  /// Wipes all stored packets (e.g. when the user starts a fresh capture).
  Future<void> clearAll();
}
