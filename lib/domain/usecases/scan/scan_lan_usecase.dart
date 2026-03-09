import 'dart:async';
import 'dart:io';

import 'package:network_info_plus/network_info_plus.dart';

import '../../entities/device.dart';
import '../../entities/device_type.dart';
import '../../repositories/i_device_repository.dart';
import '../../../data/local/oui_repository.dart';
import 'classify_device_usecase.dart';

/// Discovers all devices on the current WiFi subnet and emits each one as
/// soon as it is found — so the UI list populates live rather than waiting
/// for the full scan to finish.
///
/// **How it works (no root required):**
/// 1. Read the local IP from [NetworkInfo] to determine the /24 subnet.
/// 2. Read `/proc/net/arp` — a virtual Linux kernel file that exposes the
///    ARP cache. This gives IP→MAC mappings for devices the phone has
///    already communicated with. It does NOT require root.
/// 3. Probe every host IP (1–254) concurrently via TCP connect on common
///    ports. A "connection refused" response still proves the host is alive.
/// 4. For each alive host, look up the vendor from the OUI database.
/// 5. Classify the device type (router, phone, PC, etc.).
/// 6. Upsert the device into SQLite and emit it on the stream.
class ScanLanUseCase {
  ScanLanUseCase({
    required OuiRepository ouiRepository,
    required IDeviceRepository deviceRepository,
  }) : _oui = ouiRepository,
       _devices = deviceRepository;

  final OuiRepository _oui;
  final IDeviceRepository _devices;

  // Ports probed on each host. Using varied ports maximises discovery:
  // most devices will at least refuse one of these rather than silently drop.
  static const _probePorts = [80, 443, 22, 8080, 21, 23, 8443];

  // Maximum simultaneous socket connections. Higher = faster scan but risks
  // exhausting file descriptors on some Android versions.
  static const _concurrency = 50;

  /// Returns the local WiFi IP (e.g. "192.168.1.5"), or `null` if not on WiFi.
  Future<String?> getLocalIp() => NetworkInfo().getWifiIP();

  /// Runs the LAN scan and emits each [Device] as soon as it is confirmed alive.
  ///
  /// Yields nothing if the device is not connected to WiFi.
  Stream<Device> execute() {
    final controller = StreamController<Device>();
    _runScan(
      controller,
    ).then((_) => controller.close()).catchError(controller.addError);
    return controller.stream;
  }

  Future<void> _runScan(StreamController<Device> sink) async {
    final info = NetworkInfo();
    final localIp = await info.getWifiIP();
    if (localIp == null) return;

    // Read the actual subnet mask from the system (e.g. "255.255.255.0").
    // Falls back to /24 if unavailable.
    final maskStr = await info.getWifiSubmask();
    final ipInt = _ipToInt(localIp);
    final maskInt = (maskStr != null && maskStr.isNotEmpty)
        ? _ipToInt(maskStr)
        : 0xFFFFFF00;

    final networkInt = ipInt & maskInt;
    final broadcastInt = networkInt | (~maskInt & 0xFFFFFFFF);
    final hostCount = broadcastInt - networkInt - 1;

    // Safety cap: subnets wider than /22 (>1022 hosts) would take too long.
    // Fall back to a /24 slice around the local IP.
    final Iterable<String> ips;
    if (hostCount > 1022 || hostCount <= 0) {
      final parts = localIp.split('.');
      final base = '${parts[0]}.${parts[1]}.${parts[2]}';
      ips = List.generate(254, (i) => '$base.${i + 1}');
    } else {
      ips = List.generate(hostCount, (i) => _intToIp(networkInt + i + 1));
    }

    // Pre-load the ARP cache so MAC lookups are instant (no extra network I/O).
    final arpTable = await _readArpTable();

    // Probe all hosts with bounded concurrency.
    final semaphore = _Semaphore(_concurrency);
    final futures = ips.map(
      (ip) => semaphore.run(() => _probeHost(ip, arpTable, sink)),
    );

    await Future.wait(futures);
  }

  static int _ipToInt(String ip) {
    final p = ip.split('.');
    return (int.parse(p[0]) << 24) |
        (int.parse(p[1]) << 16) |
        (int.parse(p[2]) << 8) |
        int.parse(p[3]);
  }

  static String _intToIp(int n) =>
      '${(n >> 24) & 0xFF}.${(n >> 16) & 0xFF}.${(n >> 8) & 0xFF}.${n & 0xFF}';

  Future<void> _probeHost(
    String ip,
    Map<String, String> arpTable,
    StreamController<Device> sink,
  ) async {
    final alive = await _isAlive(ip);
    if (!alive) return;

    final mac = arpTable[ip] ?? '';
    final vendor = mac.isNotEmpty ? await _oui.lookup(mac) : null;
    final hostname = await _resolveHostname(ip);
    final now = DateTime.now();

    final device = Device(
      id: -1, // will be replaced by the DB after upsert
      ip: ip,
      mac: mac.isNotEmpty ? mac : _fakeMac(ip),
      hostname: hostname,
      vendor: vendor,
      deviceType: classifyDevice(vendor: vendor, hostname: hostname),
      firstSeen: now,
      lastSeen: now,
    );

    final savedId = await _devices.upsert(device);
    sink.add(device.copyWith(id: savedId));
  }

  /// Returns `true` if [ip] responds on any of the probe ports within 300 ms.
  /// Both "connected" and "connection refused" count as alive — a refused
  /// connection proves the host's IP stack is running.
  Future<bool> _isAlive(String ip) async {
    final results = await Future.wait(
      _probePorts.map((port) => _tryPort(ip, port)),
    );
    return results.any((r) => r);
  }

  Future<bool> _tryPort(String ip, int port) async {
    try {
      final socket = await Socket.connect(
        ip,
        port,
        timeout: const Duration(milliseconds: 300),
      );
      await socket.close();
      return true; // full TCP handshake → port is open
    } on SocketException catch (e) {
      // ECONNREFUSED (errno 111 on Linux/Android) means the IP stack answered
      // — the host is alive, just nothing listening on this port.
      return e.osError?.errorCode == 111 ||
          e.message.toLowerCase().contains('connection refused');
    } catch (_) {
      return false;
    }
  }

  /// Reads `/proc/net/arp` — a Linux pseudo-file that the kernel exposes
  /// with the current ARP table. Returns IP → MAC address map.
  /// Readable without root on all Android versions.
  static Future<Map<String, String>> _readArpTable() async {
    try {
      final content = await File('/proc/net/arp').readAsString();
      final result = <String, String>{};
      final lines = content.trim().split('\n');
      // Skip header line. Columns: IP, HW type, Flags, MAC, Mask, Device
      for (var i = 1; i < lines.length; i++) {
        final cols = lines[i].trim().split(RegExp(r'\s+'));
        if (cols.length < 4) continue;
        final ip = cols[0];
        final flags = cols[2]; // 0x2 = complete/valid entry
        final mac = cols[3];
        if (flags == '0x2' && mac != '00:00:00:00:00:00' && mac.contains(':')) {
          result[ip] = mac;
        }
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  /// Attempts a reverse DNS lookup. Returns `null` on failure or timeout.
  static Future<String?> _resolveHostname(String ip) async {
    try {
      final addr = await InternetAddress(
        ip,
        type: InternetAddressType.IPv4,
      ).reverse().timeout(const Duration(milliseconds: 500));
      // reverse() returns the same IP string if no PTR record exists
      return addr.host != ip ? addr.host : null;
    } catch (_) {
      return null;
    }
  }

  /// Generates a deterministic placeholder MAC when the ARP table has no entry
  /// (e.g. host was discovered via TCP but ARP hasn't been populated yet).
  static String _fakeMac(String ip) {
    final octets = ip.split('.');
    final last = (int.tryParse(octets.last) ?? 0)
        .toRadixString(16)
        .padLeft(2, '0');
    return 'ff:ff:ff:00:00:$last';
  }
}

/// Simple semaphore that limits the number of concurrent async operations.
class _Semaphore {
  _Semaphore(this._maxConcurrent);

  final int _maxConcurrent;
  int _running = 0;
  final _queue = <Completer<void>>[];

  Future<T> run<T>(Future<T> Function() task) async {
    if (_running >= _maxConcurrent) {
      final completer = Completer<void>();
      _queue.add(completer);
      await completer.future;
    }
    _running++;
    try {
      return await task();
    } finally {
      _running--;
      if (_queue.isNotEmpty) {
        _queue.removeAt(0).complete();
      }
    }
  }
}
