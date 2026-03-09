import 'package:freezed_annotation/freezed_annotation.dart';

part 'scan_result.freezed.dart';

/// A record that a particular scan type was run against a device at a point in time.
///
/// [scanType] is one of: `'lan'`, `'port'`, `'vuln'`.
@freezed
class ScanResult with _$ScanResult {
  const factory ScanResult({
    required int id,
    required int deviceId,
    required DateTime timestamp,
    required String scanType,
  }) = _ScanResult;
}
