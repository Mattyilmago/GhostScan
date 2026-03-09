import 'package:freezed_annotation/freezed_annotation.dart';

part 'network_packet.freezed.dart';

/// A single captured network packet.
///
/// Named [NetworkPacket] (not [Packet]) to avoid colliding with any
/// lower-level Dart I/O concepts.
@freezed
class NetworkPacket with _$NetworkPacket {
  const factory NetworkPacket({
    required int id,
    required DateTime timestamp,
    required String protocol,
    required String srcIp,
    required String dstIp,
    int? srcPort,
    int? dstPort,
    String? payloadHex,
    required int length,
  }) = _NetworkPacket;
}
