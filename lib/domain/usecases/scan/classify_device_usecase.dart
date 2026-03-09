import '../../entities/device_type.dart';

/// Pure function — classifies a network device based on available metadata.
///
/// No state, no dependencies, fully testable in isolation.
/// Called by [ScanLanUseCase] after a device is confirmed alive.
///
/// Priority order: vendor name → hostname keywords → open port signatures.
DeviceType classifyDevice({
  String? vendor,
  String? hostname,
  List<int> openPorts = const [],
}) {
  final v = vendor?.toLowerCase() ?? '';
  final h = hostname?.toLowerCase() ?? '';

  // ── Vendor-based rules ────────────────────────────────────────────────────
  if (_any(v, [
    'cisco',
    'ubiquiti',
    'mikrotik',
    'netgear',
    'tp-link',
    'tplink',
    'linksys',
    'draytek',
    'd-link',
    'dlink',
    'zyxel',
    'synology',
    'fritzbox',
    'avm gmbh',
    'technicolor',
    'arcadyan',
    'sagemcom',
  ])) {
    return DeviceType.router;
  }
  if (_any(v, [
    'samsung',
    'xiaomi',
    'huawei',
    'oppo',
    'oneplus',
    'motorola',
    'lg electronics',
    'nothing technology',
    'fairphone',
    'sony mobile',
  ])) {
    return DeviceType.phone;
  }
  if (_any(v, ['apple'])) {
    // Apple makes both phones and computers — use port 62078 (iOS sync) to distinguish.
    return openPorts.contains(62078) ? DeviceType.phone : DeviceType.computer;
  }
  if (_any(v, [
    'intel',
    'realtek',
    'dell',
    'hewlett-packard',
    'lenovo',
    'acer',
    'gigabyte',
    'micro-star',
    'asustek',
    'asrock',
  ])) {
    return DeviceType.computer;
  }
  if (_any(v, [
    'canon',
    'epson',
    'brother',
    'xerox',
    'lexmark',
    'hp inc',
    'hewlett packard',
    'ricoh',
    'kyocera',
  ])) {
    return DeviceType.printer;
  }
  if (_any(v, [
    'raspberry pi',
    'espressif',
    'arduino',
    'shenzhen icomm',
    'tuya',
    'belkin',
    'wemo',
    'philips lighting',
    'signify',
  ])) {
    return DeviceType.iot;
  }
  if (_any(v, [
    'samsung electronics',
    'lg innotek',
    'vizio',
    'hisense',
    'tcl',
    'roku',
    'amazon',
  ])) {
    return DeviceType.smartTv;
  }

  // ── Hostname-based rules ──────────────────────────────────────────────────
  if (_any(h, ['router', 'gateway', 'gw-', '-gw', 'access-point', 'ap-'])) {
    return DeviceType.router;
  }
  if (_any(h, ['iphone', 'ipad', 'android', 'phone', 'pixel', 'galaxy'])) {
    return DeviceType.phone;
  }
  if (_any(h, [
    'macbook',
    'imac',
    'macmini',
    'desktop',
    'laptop',
    'workstation',
  ])) {
    return DeviceType.computer;
  }
  if (_any(h, ['printer', 'print', 'mx', 'pixma', 'officejet', 'deskjet'])) {
    return DeviceType.printer;
  }
  if (_any(h, [
    'appletv',
    'chromecast',
    'firetv',
    'fire-tv',
    'roku',
    'smarttv',
  ])) {
    return DeviceType.smartTv;
  }

  // ── Port signature rules ──────────────────────────────────────────────────
  if (openPorts.contains(9100)) {
    return DeviceType.printer; // JetDirect / RAW printing
  }
  if (openPorts.contains(515)) {
    return DeviceType.printer; // LPD/LPR
  }
  if (openPorts.contains(548)) {
    return DeviceType.computer; // AFP (macOS file sharing)
  }
  if (openPorts.contains(445) || openPorts.contains(139)) {
    return DeviceType.computer; // SMB (Windows/Samba)
  }

  return DeviceType.unknown;
}

bool _any(String value, List<String> patterns) =>
    patterns.any((p) => value.contains(p));
