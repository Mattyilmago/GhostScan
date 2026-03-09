import 'package:freezed_annotation/freezed_annotation.dart';

import 'port_state.dart';

part 'port_result.freezed.dart';

/// Result of probing a single TCP/UDP port on a [Device].
@freezed
class PortResult with _$PortResult {
  const factory PortResult({
    required int id,
    required int deviceId,
    required int port,
    @Default('tcp') String protocol,
    required PortState state,
    String? service,
    String? banner,
  }) = _PortResult;
}
