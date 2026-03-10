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

    /// Raw SSDP SERVER header string obtained via VPN discovery
    /// e.g. "Linux/3.8.13+, UPnP/1.0, Portable SDK for UPnP devices/1.6.18"
    String? ssdpInfo,

    /// NetBIOS machine name + workgroup from UDP 137 (Windows/Samba devices)
    /// e.g. "DESKTOP-ABC123 (WORKGROUP)"
    String? netbiosInfo,

    /// mDNS/DNS-SD service info from multicast 224.0.0.251:5353
    /// e.g. "John's iPhone [apple-mobdev2]" or "Chromecast [googlecast]"
    String? mdnsInfo,
  }) = _Device;
}
