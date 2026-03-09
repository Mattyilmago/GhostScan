// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'port_result.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$PortResult {
  int get id => throw _privateConstructorUsedError;
  int get deviceId => throw _privateConstructorUsedError;
  int get port => throw _privateConstructorUsedError;
  String get protocol => throw _privateConstructorUsedError;
  PortState get state => throw _privateConstructorUsedError;
  String? get service => throw _privateConstructorUsedError;
  String? get banner => throw _privateConstructorUsedError;

  /// Create a copy of PortResult
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $PortResultCopyWith<PortResult> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $PortResultCopyWith<$Res> {
  factory $PortResultCopyWith(
    PortResult value,
    $Res Function(PortResult) then,
  ) = _$PortResultCopyWithImpl<$Res, PortResult>;
  @useResult
  $Res call({
    int id,
    int deviceId,
    int port,
    String protocol,
    PortState state,
    String? service,
    String? banner,
  });
}

/// @nodoc
class _$PortResultCopyWithImpl<$Res, $Val extends PortResult>
    implements $PortResultCopyWith<$Res> {
  _$PortResultCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of PortResult
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? deviceId = null,
    Object? port = null,
    Object? protocol = null,
    Object? state = null,
    Object? service = freezed,
    Object? banner = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as int,
            deviceId: null == deviceId
                ? _value.deviceId
                : deviceId // ignore: cast_nullable_to_non_nullable
                      as int,
            port: null == port
                ? _value.port
                : port // ignore: cast_nullable_to_non_nullable
                      as int,
            protocol: null == protocol
                ? _value.protocol
                : protocol // ignore: cast_nullable_to_non_nullable
                      as String,
            state: null == state
                ? _value.state
                : state // ignore: cast_nullable_to_non_nullable
                      as PortState,
            service: freezed == service
                ? _value.service
                : service // ignore: cast_nullable_to_non_nullable
                      as String?,
            banner: freezed == banner
                ? _value.banner
                : banner // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$PortResultImplCopyWith<$Res>
    implements $PortResultCopyWith<$Res> {
  factory _$$PortResultImplCopyWith(
    _$PortResultImpl value,
    $Res Function(_$PortResultImpl) then,
  ) = __$$PortResultImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    int id,
    int deviceId,
    int port,
    String protocol,
    PortState state,
    String? service,
    String? banner,
  });
}

/// @nodoc
class __$$PortResultImplCopyWithImpl<$Res>
    extends _$PortResultCopyWithImpl<$Res, _$PortResultImpl>
    implements _$$PortResultImplCopyWith<$Res> {
  __$$PortResultImplCopyWithImpl(
    _$PortResultImpl _value,
    $Res Function(_$PortResultImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of PortResult
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? deviceId = null,
    Object? port = null,
    Object? protocol = null,
    Object? state = null,
    Object? service = freezed,
    Object? banner = freezed,
  }) {
    return _then(
      _$PortResultImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as int,
        deviceId: null == deviceId
            ? _value.deviceId
            : deviceId // ignore: cast_nullable_to_non_nullable
                  as int,
        port: null == port
            ? _value.port
            : port // ignore: cast_nullable_to_non_nullable
                  as int,
        protocol: null == protocol
            ? _value.protocol
            : protocol // ignore: cast_nullable_to_non_nullable
                  as String,
        state: null == state
            ? _value.state
            : state // ignore: cast_nullable_to_non_nullable
                  as PortState,
        service: freezed == service
            ? _value.service
            : service // ignore: cast_nullable_to_non_nullable
                  as String?,
        banner: freezed == banner
            ? _value.banner
            : banner // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc

class _$PortResultImpl implements _PortResult {
  const _$PortResultImpl({
    required this.id,
    required this.deviceId,
    required this.port,
    this.protocol = 'tcp',
    required this.state,
    this.service,
    this.banner,
  });

  @override
  final int id;
  @override
  final int deviceId;
  @override
  final int port;
  @override
  @JsonKey()
  final String protocol;
  @override
  final PortState state;
  @override
  final String? service;
  @override
  final String? banner;

  @override
  String toString() {
    return 'PortResult(id: $id, deviceId: $deviceId, port: $port, protocol: $protocol, state: $state, service: $service, banner: $banner)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$PortResultImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.deviceId, deviceId) ||
                other.deviceId == deviceId) &&
            (identical(other.port, port) || other.port == port) &&
            (identical(other.protocol, protocol) ||
                other.protocol == protocol) &&
            (identical(other.state, state) || other.state == state) &&
            (identical(other.service, service) || other.service == service) &&
            (identical(other.banner, banner) || other.banner == banner));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    deviceId,
    port,
    protocol,
    state,
    service,
    banner,
  );

  /// Create a copy of PortResult
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$PortResultImplCopyWith<_$PortResultImpl> get copyWith =>
      __$$PortResultImplCopyWithImpl<_$PortResultImpl>(this, _$identity);
}

abstract class _PortResult implements PortResult {
  const factory _PortResult({
    required final int id,
    required final int deviceId,
    required final int port,
    final String protocol,
    required final PortState state,
    final String? service,
    final String? banner,
  }) = _$PortResultImpl;

  @override
  int get id;
  @override
  int get deviceId;
  @override
  int get port;
  @override
  String get protocol;
  @override
  PortState get state;
  @override
  String? get service;
  @override
  String? get banner;

  /// Create a copy of PortResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$PortResultImplCopyWith<_$PortResultImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
