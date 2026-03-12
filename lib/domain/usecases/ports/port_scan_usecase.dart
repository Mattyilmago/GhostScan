import 'dart:async';
import 'dart:io';

import '../../entities/port_result.dart';
import '../../entities/port_state.dart';
import '../../repositories/i_port_repository.dart';

// ── Port presets ─────────────────────────────────────────────────────────────

enum PortPreset { top100, top1000, custom }

/// Nmap-style top-100 ports by scan frequency.
const kTop100Ports = <int>[
  80,
  23,
  443,
  21,
  22,
  25,
  3389,
  110,
  445,
  139,
  143,
  53,
  135,
  3306,
  8080,
  1723,
  111,
  995,
  993,
  5900,
  587,
  8888,
  199,
  1720,
  465,
  548,
  113,
  81,
  10000,
  514,
  5060,
  179,
  2000,
  8443,
  8000,
  554,
  26,
  1433,
  2001,
  515,
  8008,
  49154,
  5666,
  5000,
  631,
  8081,
  2049,
  88,
  5800,
  106,
  2121,
  6000,
  513,
  990,
  5357,
  427,
  543,
  544,
  144,
  389,
  8009,
  3128,
  444,
  9999,
  5009,
  5190,
  3000,
  5432,
  1900,
  13,
  9,
  5051,
  119,
  37,
  1080,
  1025,
  6001,
  6646,
  1028,
  873,
  1755,
  2717,
  4899,
  9100,
  7,
  5631,
  646,
  49152,
  49153,
  49155,
  49156,
  49157,
  1026,
  1027,
  1029,
  515,
  1110,
  32768,
];

/// Well-known + registered ports (1–1024) plus common high ports.
const kTop1000Ports = <int>[
  ...kTop100Ports,
  // Additional common ports
  20, 69, 79, 98, 109, 115, 118, 123, 137, 138, 158, 161, 162, 163, 170, 177,
  194, 220, 280, 443, 500, 512, 520, 523, 540, 546, 547, 563, 565, 593, 601,
  636, 666, 706, 749, 750, 782, 829, 843, 873, 901, 902, 903, 993, 995, 1001,
  1008, 1024, 1030, 1031, 1032, 1033, 1034, 1035, 1036, 1037, 1038, 1039,
  1040, 1050, 1058, 1059, 1067, 1068, 1099, 1100, 1102, 1104, 1105, 1106,
  1107, 1108, 1110, 1111, 1112, 1113, 1114, 1117, 1119, 1121, 1122, 1123,
  1124, 1126, 1130, 1131, 1132, 1137, 1138, 1141, 1145, 1147, 1149, 1151,
  1152, 1154, 1163, 1164, 1165, 1166, 1169, 1174, 1175, 1183, 1185, 1186,
  1187, 1192, 1198, 1199, 1201, 1213, 1216, 1217, 1218, 1233, 1234, 1236,
  1244, 1247, 1248, 1259, 1271, 1272, 1277, 1287, 1296, 1300, 1301, 1309,
  1310, 1311, 1322, 1328, 1334, 1352, 1417, 1434, 1443, 1455, 1461, 1494,
  1500, 1501, 1503, 1521, 1524, 1533, 1556, 1580, 1583, 1594, 1600, 1641,
  1658, 1666, 1687, 1688, 1700, 1717, 1718, 1719, 1741, 1745, 1761, 1782,
  1801, 1862, 1863, 1864, 1875, 1914, 1935, 1947, 1971, 1972, 1974, 1984,
  1998, 1999, 2002, 2003, 2004, 2005, 2006, 2007, 2008, 2009, 2010, 2013,
  2020, 2021, 2022, 2030, 2033, 2034, 2035, 2038, 2040, 2041, 2042, 2043,
  2045, 2046, 2047, 2048, 2065, 2068, 2099, 2100, 2103, 2105, 2106, 2107,
  2111, 2119, 2120, 2126, 2135, 2144, 2160, 2161, 2170, 2179, 2190, 2191,
  2196, 2200, 2222, 2251, 2260, 2288, 2301, 2323, 2366, 2381, 2382, 2383,
  2393, 2394, 2399, 2401, 2492, 2500, 2522, 2525, 2557, 2601, 2602, 2604,
  2605, 2607, 2638, 2701, 2702, 2710, 2717, 2725, 2800, 2809, 2811, 2869,
  2875, 2909, 2910, 2920, 2967, 2968, 2998, 3001, 3003, 3005, 3006, 3007,
  3011, 3013, 3017, 3030, 3031, 3052, 3071, 3077, 3128, 3168, 3211, 3221,
  3260, 3261, 3268, 3269, 3283, 3300, 3301, 3310, 3322, 3323, 3324, 3325,
  3333, 3351, 3367, 3369, 3370, 3371, 3372, 3389, 3390, 3404, 3476, 3493,
  3517, 3527, 3546, 3551, 3580, 3659, 3689, 3690, 3703, 3737, 3766, 3784,
  3800, 3801, 3809, 3814, 3826, 3827, 3828, 3851, 3869, 3871, 3878, 3880,
  3889, 3905, 3914, 3918, 3920, 3945, 3971, 3986, 3995, 3998, 4000, 4001,
  4002, 4003, 4004, 4005, 4006, 4045, 4111, 4125, 4126, 4129, 4224, 4242,
  4279, 4321, 4343, 4443, 4444, 4445, 4446, 4449, 4550, 4567, 4662, 4848,
  4899, 4900, 4998, 5030, 5033, 5054, 5080, 5087, 5100, 5101, 5102, 5120,
  5145, 5150, 5151, 5152, 5200, 5214, 5221, 5222, 5225, 5226, 5269, 5280,
  5298, 5357, 5405, 5414, 5431, 5440, 5500, 5510, 5544, 5550, 5555, 5560,
  5566, 5631, 5633, 5666, 5678, 5679, 5718, 5730, 5800, 5801, 5802, 5810,
  5811, 5815, 5822, 5825, 5850, 5859, 5862, 5877, 5900, 5901, 5902, 5903,
  5904, 5906, 5907, 5910, 5911, 5915, 5922, 5925, 5950, 5952, 5959, 5960,
  5961, 5962, 5987, 5988, 5989, 5998, 5999, 6000, 6001, 6002, 6003, 6004,
  6005, 6006, 6007, 6009, 6025, 6059, 6100, 6101, 6106, 6112, 6123, 6129,
  6156, 6346, 6347, 6389, 6502, 6510, 6543, 6547, 6565, 6566, 6567, 6580,
  6646, 6666, 6667, 6668, 6669, 6689, 6692, 6699, 6779, 6788, 6789, 6792,
  6839, 6881, 6901, 6969, 7000, 7001, 7002, 7004, 7007, 7019, 7025, 7070,
  7100, 7103, 7106, 7200, 7201, 7402, 7435, 7443, 7496, 7512, 7625, 7627,
  7676, 7741, 7777, 7778, 7800, 7911, 7920, 7921, 7937, 7938, 7999, 8000,
  8001, 8002, 8007, 8008, 8009, 8010, 8011, 8021, 8022, 8031, 8042, 8045,
  8080, 8081, 8082, 8083, 8084, 8085, 8086, 8087, 8088, 8089, 8090, 8093,
  8099, 8100, 8180, 8181, 8192, 8193, 8194, 8200, 8222, 8254, 8290, 8291,
  8292, 8300, 8333, 8383, 8400, 8402, 8443, 8500, 8600, 8649, 8651, 8652,
  8654, 8701, 8800, 8873, 8888, 8899, 8994, 9000, 9001, 9002, 9003, 9009,
  9010, 9011, 9040, 9050, 9071, 9080, 9081, 9090, 9091, 9099, 9100, 9101,
  9102, 9103, 9110, 9111, 9200, 9207, 9220, 9290, 9415, 9418, 9485, 9500,
  9502, 9503, 9535, 9575, 9593, 9594, 9595, 9618, 9666, 9876, 9877, 9878,
  9898, 9900, 9917, 9929, 9943, 9944, 9968, 9998, 9999, 10000, 10001, 10002,
  10003, 10004, 10009, 10010, 10012, 10024, 10025, 10082, 10180, 10215, 10243,
  10566, 10616, 10617, 10621, 10626, 10628, 10629, 10778, 11110, 11111, 11967,
  12000, 12174, 12265, 12345, 13456, 13722, 13782, 13783, 14000, 14238, 14441,
  14442, 15000, 15002, 15003, 15004, 15660, 15742, 16000, 16001, 16012, 16016,
  16018, 16080, 16113, 16992, 16993, 17877, 17988, 18040, 18101, 18988, 19101,
  19283, 19315, 19350, 19780, 19801, 19842, 20000, 20005, 20031, 20221, 20222,
  20828, 21571, 22939, 23502, 24444, 24800, 25734, 25735, 26214, 27000, 27017,
  27352, 27353, 27355, 27356, 27715, 28201, 30000, 30718, 30951, 31038, 31337,
  32768, 32769, 32770, 32771, 32772, 32773, 32774, 32775, 32776, 32777, 32778,
  32779, 32780, 32790, 32843, 32868, 32983, 33354, 33899, 34571, 34572, 34573,
  35500, 38292, 40193, 40911, 41511, 42510, 44176, 44442, 44443, 44501, 45100,
  48080, 49152, 49153, 49154, 49155, 49156, 49157, 49158, 49159, 49160, 50000,
  50001, 50002, 50003, 50006, 50300, 50389, 50500, 50636, 50800, 51103, 51493,
  52673, 52822, 52848, 52869, 54045, 54328, 55055, 55056, 55555, 55600, 56737,
  56738, 57294, 57797, 58080, 60020, 60443, 61532, 61900, 62078, 63331, 64623,
  64680, 65000, 65129, 65389,
];

// ── Service name mapping ──────────────────────────────────────────────────────

const _kServiceNames = <int, String>{
  7: 'Echo',
  9: 'Discard',
  13: 'Daytime',
  20: 'FTP-Data',
  21: 'FTP',
  22: 'SSH',
  23: 'Telnet',
  25: 'SMTP',
  37: 'Time',
  43: 'Whois',
  53: 'DNS',
  67: 'DHCP',
  68: 'DHCP',
  69: 'TFTP',
  79: 'Finger',
  80: 'HTTP',
  88: 'Kerberos',
  110: 'POP3',
  111: 'RPC',
  113: 'Ident',
  119: 'NNTP',
  123: 'NTP',
  135: 'MSRPC',
  137: 'NetBIOS-NS',
  138: 'NetBIOS-DGM',
  139: 'NetBIOS-SSN',
  143: 'IMAP',
  161: 'SNMP',
  162: 'SNMP-Trap',
  179: 'BGP',
  194: 'IRC',
  389: 'LDAP',
  443: 'HTTPS',
  445: 'SMB',
  465: 'SMTPS',
  514: 'Syslog',
  515: 'LPD',
  540: 'UUCP',
  543: 'Klogin',
  548: 'AFP',
  554: 'RTSP',
  563: 'NNTPS',
  587: 'Submission',
  631: 'IPP',
  636: 'LDAPS',
  873: 'rsync',
  990: 'FTPS',
  993: 'IMAPS',
  995: 'POP3S',
  1080: 'SOCKS',
  1194: 'OpenVPN',
  1433: 'MSSQL',
  1521: 'Oracle',
  1723: 'PPTP',
  1883: 'MQTT',
  2049: 'NFS',
  2082: 'cPanel',
  2083: 'cPanel-SSL',
  2181: 'Zookeeper',
  2375: 'Docker',
  2376: 'Docker-SSL',
  3000: 'Node/Grafana',
  3306: 'MySQL',
  3389: 'RDP',
  3690: 'SVN',
  4444: 'Metasploit',
  4848: 'GlassFish',
  5000: 'UPnP/Flask',
  5432: 'PostgreSQL',
  5601: 'Kibana',
  5672: 'AMQP',
  5900: 'VNC',
  6379: 'Redis',
  6666: 'IRC',
  7000: 'Cassandra',
  8000: 'HTTP-Alt',
  8008: 'HTTP-Alt',
  8080: 'HTTP-Proxy',
  8081: 'HTTP-Alt',
  8083: 'MQTT-SSL',
  8086: 'InfluxDB',
  8088: 'HTTP-Alt',
  8443: 'HTTPS-Alt',
  8888: 'Jupyter/HTTP',
  9000: 'SonarQube/PHP-FPM',
  9090: 'Prometheus',
  9092: 'Kafka',
  9100: 'Printer-JetDirect',
  9200: 'Elasticsearch',
  10000: 'Webmin',
  11211: 'Memcached',
  15672: 'RabbitMQ-Mgmt',
  27017: 'MongoDB',
  27018: 'MongoDB',
  62078: 'iPhone-Sync',
};

// ── Semaphore for bounded concurrency ────────────────────────────────────────

class _Semaphore {
  _Semaphore(int count) : _count = count;

  int _count;
  final _waiting = <Completer<void>>[];

  Future<void> acquire() async {
    if (_count > 0) {
      _count--;
      return;
    }
    final c = Completer<void>();
    _waiting.add(c);
    await c.future;
  }

  void release() {
    if (_waiting.isNotEmpty) {
      _waiting.removeAt(0).complete();
    } else {
      _count++;
    }
  }
}

// ── Use case ──────────────────────────────────────────────────────────────────

class PortScanUseCase {
  PortScanUseCase({required IPortRepository repository, this.concurrency = 50})
    : _repository = repository;

  final IPortRepository _repository;
  final int concurrency;

  bool _cancelled = false;

  void cancel() => _cancelled = true;

  /// Scans [ports] on [ip] and emits each [PortResult] as it's discovered.
  /// Only open ports are persisted to the database.
  Stream<PortResult> scan({
    required int deviceId,
    required String ip,
    required List<int> ports,
    Duration timeout = const Duration(milliseconds: 1200),
  }) {
    _cancelled = false;
    final controller = StreamController<PortResult>();

    // Clear old port records for this device
    _repository
        .deleteByDevice(deviceId)
        .then((_) {
          final semaphore = _Semaphore(concurrency);
          var completed = 0;
          final total = ports.length;

          for (final port in ports) {
            // Launch each probe; immediately bounded by the semaphore
            () async {
              await semaphore.acquire();
              if (_cancelled) {
                semaphore.release();
                completed++;
                if (completed == total) controller.close();
                return;
              }
              try {
                final result = await _probePort(deviceId, ip, port, timeout);
                if (!controller.isClosed) {
                  controller.add(result);
                  if (result.state == PortState.open) {
                    unawaited(_repository.upsert(result));
                  }
                }
              } catch (_) {
                // ignore individual probe failures
              } finally {
                semaphore.release();
                completed++;
                if (completed == total && !controller.isClosed) {
                  controller.close();
                }
              }
            }();
          }
        })
        .catchError((e) {
          controller.addError(e);
          controller.close();
        });

    return controller.stream;
  }

  Future<PortResult> _probePort(
    int deviceId,
    String ip,
    int port,
    Duration timeout,
  ) async {
    Socket? socket;
    try {
      socket = await Socket.connect(ip, port, timeout: timeout);
      // Port is open — try banner grabbing
      final banner = await _grabBanner(socket, port);
      return PortResult(
        id: 0,
        deviceId: deviceId,
        port: port,
        state: PortState.open,
        service: _kServiceNames[port],
        banner: banner,
      );
    } on SocketException catch (e) {
      // Refused = closed, timeout = filtered
      final isClosed =
          e.osError?.errorCode == 111 || // ECONNREFUSED (Linux)
          e.osError?.errorCode == 61 || // ECONNREFUSED (macOS)
          (e.message.toLowerCase().contains('refused'));
      socket?.destroy();
      return PortResult(
        id: 0,
        deviceId: deviceId,
        port: port,
        state: isClosed ? PortState.closed : PortState.filtered,
        service: _kServiceNames[port],
      );
    } catch (_) {
      socket?.destroy();
      return PortResult(
        id: 0,
        deviceId: deviceId,
        port: port,
        state: PortState.filtered,
        service: _kServiceNames[port],
      );
    }
  }

  /// Reads the first 256 bytes from an already-connected socket.
  /// Sends a port-appropriate probe to trigger a banner from the service.
  Future<String?> _grabBanner(Socket socket, int targetPort) async {
    final completer = Completer<String?>();
    final buffer = <int>[];

    late StreamSubscription<List<int>> sub;
    sub = socket.listen(
      (data) {
        buffer.addAll(data);
        if (buffer.length >= 256 && !completer.isCompleted) {
          completer.complete(_cleanBanner(buffer));
          sub.cancel();
        }
      },
      onDone: () {
        if (!completer.isCompleted) {
          completer.complete(buffer.isEmpty ? null : _cleanBanner(buffer));
        }
      },
      onError: (_) {
        if (!completer.isCompleted) completer.complete(null);
      },
      cancelOnError: true,
    );

    // Send a port-appropriate probe to elicit a banner response.
    try {
      final probe = _probeForPort(targetPort);
      if (probe != null) socket.write(probe);
    } catch (_) {}

    final banner = await completer.future.timeout(
      const Duration(milliseconds: 350),
      onTimeout: () {
        sub.cancel();
        return buffer.isEmpty ? null : _cleanBanner(buffer);
      },
    );

    socket.destroy();
    return banner;
  }

  static String? _probeForPort(int port) {
    // HTTP servers require a valid request to respond with a banner/headers.
    const httpPorts = {
      80,
      8080,
      8000,
      8008,
      8081,
      8082,
      8083,
      8088,
      8090,
      8180,
      8888,
    };
    if (httpPorts.contains(port))
      return 'HEAD / HTTP/1.0\r\nHost: localhost\r\n\r\n';

    // Self-announcing services: SSH, FTP, SMTP, POP3, IMAP, Telnet, etc.
    // They send the banner immediately upon connection — no probe needed.
    const selfAnnouncing = {21, 22, 23, 25, 110, 143, 465, 587, 993, 995, 514};
    if (selfAnnouncing.contains(port)) return null;

    // Generic fallback for all other ports.
    return '\r\n';
  }

  static String? _cleanBanner(List<int> bytes) {
    final raw = String.fromCharCodes(bytes.take(256));
    // Strip non-printable control characters except newline/tab
    final cleaned = raw
        .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]'), '')
        .split('\n')
        .first
        .trim();
    return cleaned.isEmpty ? null : cleaned;
  }
}

void unawaited(Future<void> future) {
  future.ignore();
}
