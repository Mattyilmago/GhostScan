import '../../entities/device_type.dart';

/// Pure function — classifies a network device based on available metadata.
///
/// No state, no dependencies, fully testable in isolation.
/// Called by [ScanLanUseCase] after a device is confirmed alive.
///
/// Priority order:
///   NetBIOS → vendor → SSDP → hostname → mDNS → ports → IP heuristic.
DeviceType classifyDevice({
  String? vendor,
  String? hostname,
  String? ip,
  bool isGateway = false,
  bool isLocalDevice = false,
  String? ssdpInfo,
  String? netbiosInfo,
  String? mdnsInfo,
  List<int> openPorts = const [],
}) {
  final v = vendor?.toLowerCase() ?? '';
  final h = hostname?.toLowerCase() ?? '';
  final s = ssdpInfo?.toLowerCase() ?? '';
  final n = netbiosInfo?.toLowerCase() ?? '';
  final m = mdnsInfo?.toLowerCase() ?? '';

  // ── Gateway: definitive — this device IS the network router ──────────────
  if (isGateway) return DeviceType.router;

  // ── Local device: definitively the phone/tablet running the app ──────────
  if (isLocalDevice) return DeviceType.phone;

  // ── NetBIOS: strongest signal — only Windows/Samba machines respond ───────
  // Format: "PCNAME (WORKGROUP)" or "PCNAME (WORKGROUP)\nWindows 10 Pro"
  if (n.isNotEmpty) return DeviceType.computer;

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
    'fritzbox',
    'avm gmbh',
    'technicolor',
    'arcadyan',
    'sagemcom',
    'asus', // ASUS routers (ASUSTeK caught below for PCs — check order)
    'tenda', // Tenda WiFi routers
    'arris', // Arris/Motorola cable modems
    'gl.inet', // GL.iNet travel routers
    'actiontec', // ActionTec gateways
    'sercomm', // Sercomm OEM routers
    'askey', // Askey OEM routers
    'compal broadband', // Compal ISP routers
    'kaon media', // Kaon cable gateways
    'zhone', // Zhone DSL
    'zte corporation', // ZTE routers (not phones — "zte" alone would hit phones)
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
    'google', // Pixel phones
    'vivo',
    'realme',
    'hmd global', // Nokia Android phones
    'bq',
  ])) {
    return DeviceType.phone;
  }
  if (_any(v, ['apple'])) {
    // Apple makes phones, tablets and computers.
    // Port 62078 = iOS sync over USB/TCP. Absent → assume Mac.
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
    'asustek', // ASUSTek PCs (laptop/desktop NICs)
    'asrock',
    'fujitsu',
    'toshiba',
  ])) {
    return DeviceType.computer;
  }
  if (_any(v, [
    'synology', // Synology NAS → most useful as "computer/server"
    'qnap',
    'western digital', // WD My Cloud NAS
    'buffalo', // Buffalo NAS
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
    'konica minolta',
    'oki data',
  ])) {
    return DeviceType.printer;
  }
  if (_any(v, [
    'raspberry pi',
    'espressif', // ESP32/ESP8266 (most IoT firmware)
    'arduino',
    'shenzhen icomm',
    'tuya',
    'wemo',
    'philips lighting',
    'signify', // Philips Hue (new brand name)
    'shelly',
    'itead', // Sonoff manufacturer
    'particle', // Particle IoT boards
    'seeed studio',
    'govee',
  ])) {
    return DeviceType.iot;
  }
  if (_any(v, [
    'lg innotek', // LG TVs (innotek = display division)
    'vizio',
    'hisense',
    'tcl',
    'roku',
    'amazon', // Fire TV sticks
    'sony corporation', // Sony TVs (Sony Mobile already caught above)
    'sony europe',
    'philips', // Philips TVs
    'sharp',
    'pioneer',
    'panasonic',
  ])) {
    return DeviceType.smartTv;
  }

  // ── SSDP / UPnP-based rules ───────────────────────────────────────────────
  // These fire only when vendor is unknown (no MAC) but VPN enrichment ran.
  if (s.isNotEmpty) {
    // Windows PC: "Microsoft-Windows/10.0 UPnP/1.0 Microsoft-HTTPAPI/2.0"
    if (_any(s, ['windows', 'microsoft-httpapi', 'xbox'])) {
      return DeviceType.computer;
    }
    // Router SW: MiniUPnPd (OpenWRT/ASUS/Netgear), DD-WRT, Tomato, AsuswRT,
    // plus common HTTP Server header strings exposed by embedded router firmware.
    if (_any(s, [
      'miniupnpd',
      'openwrt',
      'dd-wrt',
      'tomato/',
      'asuswrt',
      'wanipconnection',
      'wanpppconnection',
      'igd:1',
      'igd:2',
      // HTTP Server headers from embedded router / IoT firmware
      'rompager', // legacy DSL routers (Huawei, Zyxel, D-Link)
      'goahead', // GoAhead WebServer — most consumer routers / IoT hubs
      'uhttpd', // OpenWRT default HTTP server
      'mini_httpd', // mini_httpd — generic IoT
      'mini httpd',
      'uc-httpd', // Huawei home gateway
      'thttpd', // tinyHTTPd — IoT / embedded
      'mbedthis-appweb', // Appweb — Axis cameras, enterprise IoT
      'zhttp', // Zyxel proprietary
      'cisco-ios', // Cisco IOS HTTP server
      'linksys', // Linksys router admin
    ])) {
      return DeviceType.router;
    }
    // NAS: Synology DSM, QNAP
    if (_any(s, ['synology', 'diskstation', 'qnap'])) {
      return DeviceType.computer;
    }
    // Android phone: Dalvik/JVM HTTP server
    if (_any(s, ['android', 'dalvik'])) return DeviceType.phone;
    // Smart TV / media player
    if (_any(s, [
      'roku',
      'chromecast',
      'apple-tv',
      'appletv',
      'tvos',
      'bravia', // Sony Bravia TV
      'webos', // LG TV
      'tizen', // Samsung TV
      'dlna', // Generic DLNA (usually TV/media player)
    ])) {
      return DeviceType.smartTv;
    }
    // Printer
    if (_any(s, ['printer', 'print-server'])) return DeviceType.printer;
  }

  // ── Hostname-based rules ──────────────────────────────────────────────────
  if (_any(h, [
    'router',
    'gateway',
    'gw-',
    '-gw',
    'access-point',
    'ap-',
    'fritzbox',
    'speedport',
  ])) {
    return DeviceType.router;
  }
  if (_any(h, [
    'iphone', 'ipad', 'android', 'phone', 'pixel', 'galaxy',
    // OEM-registered DHCP hostnames (e.g. "CPH2251", "RMX3550", "OnePlus")
    'oppo', 'vivo', 'realme', 'rmx', 'cph', 'oneplus', 'poco',
  ])) {
    return DeviceType.phone;
  }
  if (_any(h, [
    'macbook',
    'imac',
    'macmini',
    'desktop',
    'laptop',
    'workstation',
    'desktop-', // Windows auto-generated: DESKTOP-XXXXXX
    'laptop-', // Windows auto-generated: LAPTOP-XXXXXX
    'pc-',
    '-pc',
    'nas-',
    '-nas',
  ])) {
    return DeviceType.computer;
  }
  if (_any(h, [
    'printer',
    'print',
    'mx',
    'pixma',
    'officejet',
    'deskjet',
    'laserjet',
  ])) {
    return DeviceType.printer;
  }
  if (_any(h, [
    'appletv',
    'chromecast',
    'firetv',
    'fire-tv',
    'roku',
    'playstation',
    'ps4',
    'ps5',
    'spzc-',
    'smarttv',
    'bravia',
    'webos',
  ])) {
    return DeviceType.smartTv;
  }

  // ── mDNS / Bonjour-based rules ────────────────────────────────────────────
  // Format from VPN bridge: "DeviceName [_service._tcp]"
  if (m.isNotEmpty) {
    if (_any(m, ['_ipp._tcp', '_pdl-datastream._tcp', 'printer'])) {
      return DeviceType.printer;
    }
    if (_any(m, [
      '_companion-link',
      'apple tv',
      'appletv',
      'tvos',
      '_googlecast',
      'chromecast',
      'roku',
      'playstation',
      'ps4',
      'ps5',
      'spzc-',
      '_spotify-connect',
    ])) {
      return DeviceType.smartTv;
    }
    if (_any(m, [
      'macbook',
      'imac',
      'mac mini',
      'mac pro',
      '_smb._tcp',
      '_afpovertcp._tcp',
    ])) {
      return DeviceType.computer;
    }
    if (_any(m, ['iphone', 'ipad', '_apple-mobdev', '_apple-pairable'])) {
      return DeviceType.phone;
    }
  }

  // ── Port signature rules ──────────────────────────────────────────────────
  // Port 8080 / 8443 is the standard admin port for consumer routers (TP-Link,
  // D-Link, Netgear, Xiaomi) and IoT hub devices — very unlikely on a phone/PC.
  if (openPorts.contains(8080) || openPorts.contains(8443)) {
    return DeviceType.router;
  }
  // SSH: NAS, Linux server, Raspberry Pi, any sysadmin box.
  if (openPorts.contains(22)) return DeviceType.computer;
  if (openPorts.contains(9100)) return DeviceType.printer; // JetDirect/RAW
  if (openPorts.contains(515)) return DeviceType.printer; // LPD/LPR
  if (openPorts.contains(631)) return DeviceType.printer; // IPP
  if (openPorts.contains(548)) return DeviceType.computer; // AFP (macOS)
  if (openPorts.contains(445) || openPorts.contains(139)) {
    return DeviceType.computer; // SMB (Windows/Samba)
  }
  if (openPorts.contains(8200) || openPorts.contains(32469)) {
    return DeviceType.smartTv; // Plex server (often on smart TVs / media boxes)
  }

  // ── IP heuristic (last resort before unknown) ────────────────────────────
  // The default gateway is almost always .1 or .254 in a /24 network.
  if (ip != null) {
    final lastOctet = ip.split('.').lastOrNull;
    if (lastOctet == '1' || lastOctet == '254') return DeviceType.router;
  }

  return DeviceType.unknown;
}

bool _any(String value, List<String> patterns) =>
    patterns.any((p) => value.contains(p));
