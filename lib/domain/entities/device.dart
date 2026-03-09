import 'package:freezed_annotation/freezed_annotation.dart';

import 'device_type.dart';

part 'device.freezed.dart';

/// A network device discovered during a LAN scan.
///
/// This is a pure-Dart immutable value object — it has no knowledge of
/// SQLite, Flutter, or any external package beyond the annotation helper.
/// The [id] is the database primary key; it is -1 for unsaved instances.
@freezed
class Device with _$Device {
  const factory Device({
    required int id,
    required String ip,
    required String mac,
    String? hostname,
    String? vendor,
    @Default(DeviceType.unknown) DeviceType deviceType,
    required DateTime firstSeen,
    required DateTime lastSeen,
    @Default(false) bool isTrusted,
  }) = _Device;
}
