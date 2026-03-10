// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'device.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$Device {
  int get id => throw _privateConstructorUsedError;
  String get ip => throw _privateConstructorUsedError;
  String get mac => throw _privateConstructorUsedError;
  String? get hostname => throw _privateConstructorUsedError;
  String? get vendor => throw _privateConstructorUsedError;
  DeviceType get deviceType => throw _privateConstructorUsedError;
  DateTime get firstSeen => throw _privateConstructorUsedError;
  DateTime get lastSeen => throw _privateConstructorUsedError;
  bool get isTrusted => throw _privateConstructorUsedError;

  /// Raw SSDP SERVER header string obtained via VPN discovery
  /// e.g. "Linux/3.8.13+, UPnP/1.0, Portable SDK for UPnP devices/1.6.18"
  String? get ssdpInfo => throw _privateConstructorUsedError;

  /// NetBIOS machine name + workgroup from UDP 137 (Windows/Samba devices)
  /// e.g. "DESKTOP-ABC123 (WORKGROUP)"
  String? get netbiosInfo => throw _privateConstructorUsedError;

  /// mDNS/DNS-SD service info from multicast 224.0.0.251:5353
  /// e.g. "John's iPhone [apple-mobdev2]" or "Chromecast [googlecast]"
  String? get mdnsInfo => throw _privateConstructorUsedError;

  /// Create a copy of Device
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $DeviceCopyWith<Device> get copyWith => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $DeviceCopyWith<$Res> {
  factory $DeviceCopyWith(Device value, $Res Function(Device) then) =
      _$DeviceCopyWithImpl<$Res, Device>;
  @useResult
  $Res call({
    int id,
    String ip,
    String mac,
    String? hostname,
    String? vendor,
    DeviceType deviceType,
    DateTime firstSeen,
    DateTime lastSeen,
    bool isTrusted,
    String? ssdpInfo,
    String? netbiosInfo,
    String? mdnsInfo,
  });
}

/// @nodoc
class _$DeviceCopyWithImpl<$Res, $Val extends Device>
    implements $DeviceCopyWith<$Res> {
  _$DeviceCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Device
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? ip = null,
    Object? mac = null,
    Object? hostname = freezed,
    Object? vendor = freezed,
    Object? deviceType = null,
    Object? firstSeen = null,
    Object? lastSeen = null,
    Object? isTrusted = null,
    Object? ssdpInfo = freezed,
    Object? netbiosInfo = freezed,
    Object? mdnsInfo = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as int,
            ip: null == ip
                ? _value.ip
                : ip // ignore: cast_nullable_to_non_nullable
                      as String,
            mac: null == mac
                ? _value.mac
                : mac // ignore: cast_nullable_to_non_nullable
                      as String,
            hostname: freezed == hostname
                ? _value.hostname
                : hostname // ignore: cast_nullable_to_non_nullable
                      as String?,
            vendor: freezed == vendor
                ? _value.vendor
                : vendor // ignore: cast_nullable_to_non_nullable
                      as String?,
            deviceType: null == deviceType
                ? _value.deviceType
                : deviceType // ignore: cast_nullable_to_non_nullable
                      as DeviceType,
            firstSeen: null == firstSeen
                ? _value.firstSeen
                : firstSeen // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            lastSeen: null == lastSeen
                ? _value.lastSeen
                : lastSeen // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            isTrusted: null == isTrusted
                ? _value.isTrusted
                : isTrusted // ignore: cast_nullable_to_non_nullable
                      as bool,
            ssdpInfo: freezed == ssdpInfo
                ? _value.ssdpInfo
                : ssdpInfo // ignore: cast_nullable_to_non_nullable
                      as String?,
            netbiosInfo: freezed == netbiosInfo
                ? _value.netbiosInfo
                : netbiosInfo // ignore: cast_nullable_to_non_nullable
                      as String?,
            mdnsInfo: freezed == mdnsInfo
                ? _value.mdnsInfo
                : mdnsInfo // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$DeviceImplCopyWith<$Res> implements $DeviceCopyWith<$Res> {
  factory _$$DeviceImplCopyWith(
    _$DeviceImpl value,
    $Res Function(_$DeviceImpl) then,
  ) = __$$DeviceImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    int id,
    String ip,
    String mac,
    String? hostname,
    String? vendor,
    DeviceType deviceType,
    DateTime firstSeen,
    DateTime lastSeen,
    bool isTrusted,
    String? ssdpInfo,
    String? netbiosInfo,
    String? mdnsInfo,
  });
}

/// @nodoc
class __$$DeviceImplCopyWithImpl<$Res>
    extends _$DeviceCopyWithImpl<$Res, _$DeviceImpl>
    implements _$$DeviceImplCopyWith<$Res> {
  __$$DeviceImplCopyWithImpl(
    _$DeviceImpl _value,
    $Res Function(_$DeviceImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of Device
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? ip = null,
    Object? mac = null,
    Object? hostname = freezed,
    Object? vendor = freezed,
    Object? deviceType = null,
    Object? firstSeen = null,
    Object? lastSeen = null,
    Object? isTrusted = null,
    Object? ssdpInfo = freezed,
    Object? netbiosInfo = freezed,
    Object? mdnsInfo = freezed,
  }) {
    return _then(
      _$DeviceImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as int,
        ip: null == ip
            ? _value.ip
            : ip // ignore: cast_nullable_to_non_nullable
                  as String,
        mac: null == mac
            ? _value.mac
            : mac // ignore: cast_nullable_to_non_nullable
                  as String,
        hostname: freezed == hostname
            ? _value.hostname
            : hostname // ignore: cast_nullable_to_non_nullable
                  as String?,
        vendor: freezed == vendor
            ? _value.vendor
            : vendor // ignore: cast_nullable_to_non_nullable
                  as String?,
        deviceType: null == deviceType
            ? _value.deviceType
            : deviceType // ignore: cast_nullable_to_non_nullable
                  as DeviceType,
        firstSeen: null == firstSeen
            ? _value.firstSeen
            : firstSeen // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        lastSeen: null == lastSeen
            ? _value.lastSeen
            : lastSeen // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        isTrusted: null == isTrusted
            ? _value.isTrusted
            : isTrusted // ignore: cast_nullable_to_non_nullable
                  as bool,
        ssdpInfo: freezed == ssdpInfo
            ? _value.ssdpInfo
            : ssdpInfo // ignore: cast_nullable_to_non_nullable
                  as String?,
        netbiosInfo: freezed == netbiosInfo
            ? _value.netbiosInfo
            : netbiosInfo // ignore: cast_nullable_to_non_nullable
                  as String?,
        mdnsInfo: freezed == mdnsInfo
            ? _value.mdnsInfo
            : mdnsInfo // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc

class _$DeviceImpl implements _Device {
  const _$DeviceImpl({
    required this.id,
    required this.ip,
    required this.mac,
    this.hostname,
    this.vendor,
    this.deviceType = DeviceType.unknown,
    required this.firstSeen,
    required this.lastSeen,
    this.isTrusted = false,
    this.ssdpInfo,
    this.netbiosInfo,
    this.mdnsInfo,
  });

  @override
  final int id;
  @override
  final String ip;
  @override
  final String mac;
  @override
  final String? hostname;
  @override
  final String? vendor;
  @override
  @JsonKey()
  final DeviceType deviceType;
  @override
  final DateTime firstSeen;
  @override
  final DateTime lastSeen;
  @override
  @JsonKey()
  final bool isTrusted;

  /// Raw SSDP SERVER header string obtained via VPN discovery
  /// e.g. "Linux/3.8.13+, UPnP/1.0, Portable SDK for UPnP devices/1.6.18"
  @override
  final String? ssdpInfo;

  /// NetBIOS machine name + workgroup from UDP 137 (Windows/Samba devices)
  /// e.g. "DESKTOP-ABC123 (WORKGROUP)"
  @override
  final String? netbiosInfo;

  /// mDNS/DNS-SD service info from multicast 224.0.0.251:5353
  /// e.g. "John's iPhone [apple-mobdev2]" or "Chromecast [googlecast]"
  @override
  final String? mdnsInfo;

  @override
  String toString() {
    return 'Device(id: $id, ip: $ip, mac: $mac, hostname: $hostname, vendor: $vendor, deviceType: $deviceType, firstSeen: $firstSeen, lastSeen: $lastSeen, isTrusted: $isTrusted, ssdpInfo: $ssdpInfo, netbiosInfo: $netbiosInfo, mdnsInfo: $mdnsInfo)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$DeviceImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.ip, ip) || other.ip == ip) &&
            (identical(other.mac, mac) || other.mac == mac) &&
            (identical(other.hostname, hostname) ||
                other.hostname == hostname) &&
            (identical(other.vendor, vendor) || other.vendor == vendor) &&
            (identical(other.deviceType, deviceType) ||
                other.deviceType == deviceType) &&
            (identical(other.firstSeen, firstSeen) ||
                other.firstSeen == firstSeen) &&
            (identical(other.lastSeen, lastSeen) ||
                other.lastSeen == lastSeen) &&
            (identical(other.isTrusted, isTrusted) ||
                other.isTrusted == isTrusted) &&
            (identical(other.ssdpInfo, ssdpInfo) ||
                other.ssdpInfo == ssdpInfo) &&
            (identical(other.netbiosInfo, netbiosInfo) ||
                other.netbiosInfo == netbiosInfo) &&
            (identical(other.mdnsInfo, mdnsInfo) ||
                other.mdnsInfo == mdnsInfo));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    ip,
    mac,
    hostname,
    vendor,
    deviceType,
    firstSeen,
    lastSeen,
    isTrusted,
    ssdpInfo,
    netbiosInfo,
    mdnsInfo,
  );

  /// Create a copy of Device
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$DeviceImplCopyWith<_$DeviceImpl> get copyWith =>
      __$$DeviceImplCopyWithImpl<_$DeviceImpl>(this, _$identity);
}

abstract class _Device implements Device {
  const factory _Device({
    required final int id,
    required final String ip,
    required final String mac,
    final String? hostname,
    final String? vendor,
    final DeviceType deviceType,
    required final DateTime firstSeen,
    required final DateTime lastSeen,
    final bool isTrusted,
    final String? ssdpInfo,
    final String? netbiosInfo,
    final String? mdnsInfo,
  }) = _$DeviceImpl;

  @override
  int get id;
  @override
  String get ip;
  @override
  String get mac;
  @override
  String? get hostname;
  @override
  String? get vendor;
  @override
  DeviceType get deviceType;
  @override
  DateTime get firstSeen;
  @override
  DateTime get lastSeen;
  @override
  bool get isTrusted;

  /// Raw SSDP SERVER header string obtained via VPN discovery
  /// e.g. "Linux/3.8.13+, UPnP/1.0, Portable SDK for UPnP devices/1.6.18"
  @override
  String? get ssdpInfo;

  /// NetBIOS machine name + workgroup from UDP 137 (Windows/Samba devices)
  /// e.g. "DESKTOP-ABC123 (WORKGROUP)"
  @override
  String? get netbiosInfo;

  /// mDNS/DNS-SD service info from multicast 224.0.0.251:5353
  /// e.g. "John's iPhone [apple-mobdev2]" or "Chromecast [googlecast]"
  @override
  String? get mdnsInfo;

  /// Create a copy of Device
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$DeviceImplCopyWith<_$DeviceImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
