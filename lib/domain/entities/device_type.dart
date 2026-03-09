/// Classification of a discovered network device.
///
/// Used both in the [Device] entity and for icon/label rendering in the UI.
/// Add new variants here when the classifier logic (Phase 2) is extended.
enum DeviceType {
  router,
  phone,
  computer,
  printer,
  iot,
  smartTv,
  unknown;

  /// Deserialises the string stored in the SQLite `devices.deviceType` column.
  static DeviceType fromString(String value) {
    return DeviceType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => DeviceType.unknown,
    );
  }
}
