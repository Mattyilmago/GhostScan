// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'network_packet.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$NetworkPacket {
  int get id => throw _privateConstructorUsedError;
  DateTime get timestamp => throw _privateConstructorUsedError;
  String get protocol => throw _privateConstructorUsedError;
  String get srcIp => throw _privateConstructorUsedError;
  String get dstIp => throw _privateConstructorUsedError;
  int? get srcPort => throw _privateConstructorUsedError;
  int? get dstPort => throw _privateConstructorUsedError;
  String? get payloadHex => throw _privateConstructorUsedError;
  int get length => throw _privateConstructorUsedError;

  /// Create a copy of NetworkPacket
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $NetworkPacketCopyWith<NetworkPacket> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $NetworkPacketCopyWith<$Res> {
  factory $NetworkPacketCopyWith(
    NetworkPacket value,
    $Res Function(NetworkPacket) then,
  ) = _$NetworkPacketCopyWithImpl<$Res, NetworkPacket>;
  @useResult
  $Res call({
    int id,
    DateTime timestamp,
    String protocol,
    String srcIp,
    String dstIp,
    int? srcPort,
    int? dstPort,
    String? payloadHex,
    int length,
  });
}

/// @nodoc
class _$NetworkPacketCopyWithImpl<$Res, $Val extends NetworkPacket>
    implements $NetworkPacketCopyWith<$Res> {
  _$NetworkPacketCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of NetworkPacket
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? timestamp = null,
    Object? protocol = null,
    Object? srcIp = null,
    Object? dstIp = null,
    Object? srcPort = freezed,
    Object? dstPort = freezed,
    Object? payloadHex = freezed,
    Object? length = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as int,
            timestamp: null == timestamp
                ? _value.timestamp
                : timestamp // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            protocol: null == protocol
                ? _value.protocol
                : protocol // ignore: cast_nullable_to_non_nullable
                      as String,
            srcIp: null == srcIp
                ? _value.srcIp
                : srcIp // ignore: cast_nullable_to_non_nullable
                      as String,
            dstIp: null == dstIp
                ? _value.dstIp
                : dstIp // ignore: cast_nullable_to_non_nullable
                      as String,
            srcPort: freezed == srcPort
                ? _value.srcPort
                : srcPort // ignore: cast_nullable_to_non_nullable
                      as int?,
            dstPort: freezed == dstPort
                ? _value.dstPort
                : dstPort // ignore: cast_nullable_to_non_nullable
                      as int?,
            payloadHex: freezed == payloadHex
                ? _value.payloadHex
                : payloadHex // ignore: cast_nullable_to_non_nullable
                      as String?,
            length: null == length
                ? _value.length
                : length // ignore: cast_nullable_to_non_nullable
                      as int,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$NetworkPacketImplCopyWith<$Res>
    implements $NetworkPacketCopyWith<$Res> {
  factory _$$NetworkPacketImplCopyWith(
    _$NetworkPacketImpl value,
    $Res Function(_$NetworkPacketImpl) then,
  ) = __$$NetworkPacketImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    int id,
    DateTime timestamp,
    String protocol,
    String srcIp,
    String dstIp,
    int? srcPort,
    int? dstPort,
    String? payloadHex,
    int length,
  });
}

/// @nodoc
class __$$NetworkPacketImplCopyWithImpl<$Res>
    extends _$NetworkPacketCopyWithImpl<$Res, _$NetworkPacketImpl>
    implements _$$NetworkPacketImplCopyWith<$Res> {
  __$$NetworkPacketImplCopyWithImpl(
    _$NetworkPacketImpl _value,
    $Res Function(_$NetworkPacketImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of NetworkPacket
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? timestamp = null,
    Object? protocol = null,
    Object? srcIp = null,
    Object? dstIp = null,
    Object? srcPort = freezed,
    Object? dstPort = freezed,
    Object? payloadHex = freezed,
    Object? length = null,
  }) {
    return _then(
      _$NetworkPacketImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as int,
        timestamp: null == timestamp
            ? _value.timestamp
            : timestamp // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        protocol: null == protocol
            ? _value.protocol
            : protocol // ignore: cast_nullable_to_non_nullable
                  as String,
        srcIp: null == srcIp
            ? _value.srcIp
            : srcIp // ignore: cast_nullable_to_non_nullable
                  as String,
        dstIp: null == dstIp
            ? _value.dstIp
            : dstIp // ignore: cast_nullable_to_non_nullable
                  as String,
        srcPort: freezed == srcPort
            ? _value.srcPort
            : srcPort // ignore: cast_nullable_to_non_nullable
                  as int?,
        dstPort: freezed == dstPort
            ? _value.dstPort
            : dstPort // ignore: cast_nullable_to_non_nullable
                  as int?,
        payloadHex: freezed == payloadHex
            ? _value.payloadHex
            : payloadHex // ignore: cast_nullable_to_non_nullable
                  as String?,
        length: null == length
            ? _value.length
            : length // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

class _$NetworkPacketImpl implements _NetworkPacket {
  const _$NetworkPacketImpl({
    required this.id,
    required this.timestamp,
    required this.protocol,
    required this.srcIp,
    required this.dstIp,
    this.srcPort,
    this.dstPort,
    this.payloadHex,
    required this.length,
  });

  @override
  final int id;
  @override
  final DateTime timestamp;
  @override
  final String protocol;
  @override
  final String srcIp;
  @override
  final String dstIp;
  @override
  final int? srcPort;
  @override
  final int? dstPort;
  @override
  final String? payloadHex;
  @override
  final int length;

  @override
  String toString() {
    return 'NetworkPacket(id: $id, timestamp: $timestamp, protocol: $protocol, srcIp: $srcIp, dstIp: $dstIp, srcPort: $srcPort, dstPort: $dstPort, payloadHex: $payloadHex, length: $length)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$NetworkPacketImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.timestamp, timestamp) ||
                other.timestamp == timestamp) &&
            (identical(other.protocol, protocol) ||
                other.protocol == protocol) &&
            (identical(other.srcIp, srcIp) || other.srcIp == srcIp) &&
            (identical(other.dstIp, dstIp) || other.dstIp == dstIp) &&
            (identical(other.srcPort, srcPort) || other.srcPort == srcPort) &&
            (identical(other.dstPort, dstPort) || other.dstPort == dstPort) &&
            (identical(other.payloadHex, payloadHex) ||
                other.payloadHex == payloadHex) &&
            (identical(other.length, length) || other.length == length));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    timestamp,
    protocol,
    srcIp,
    dstIp,
    srcPort,
    dstPort,
    payloadHex,
    length,
  );

  /// Create a copy of NetworkPacket
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$NetworkPacketImplCopyWith<_$NetworkPacketImpl> get copyWith =>
      __$$NetworkPacketImplCopyWithImpl<_$NetworkPacketImpl>(this, _$identity);
}

abstract class _NetworkPacket implements NetworkPacket {
  const factory _NetworkPacket({
    required final int id,
    required final DateTime timestamp,
    required final String protocol,
    required final String srcIp,
    required final String dstIp,
    final int? srcPort,
    final int? dstPort,
    final String? payloadHex,
    required final int length,
  }) = _$NetworkPacketImpl;

  @override
  int get id;
  @override
  DateTime get timestamp;
  @override
  String get protocol;
  @override
  String get srcIp;
  @override
  String get dstIp;
  @override
  int? get srcPort;
  @override
  int? get dstPort;
  @override
  String? get payloadHex;
  @override
  int get length;

  /// Create a copy of NetworkPacket
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$NetworkPacketImplCopyWith<_$NetworkPacketImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
