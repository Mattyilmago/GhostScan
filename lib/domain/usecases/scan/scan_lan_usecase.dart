import 'dart:async';
import 'dart:io';

import 'package:network_info_plus/network_info_plus.dart';

import '../../entities/device.dart';
import '../../repositories/i_device_repository.dart';
import '../../../data/local/oui_repository.dart';
import 'classify_device_usecase.dart';

/// Discovers all devices on the current WiFi subnet and emits each one as
/// soon as it is found.
///
/// **Strategy (no root required):**
///
/// The only way to get MAC addresses without root on Android is through the
/// kernel's ARP / neighbour table.  To populate that table we must send at
/// least one packet to each IP — the kernel issues an ARP broadcast before
/// forwarding any outbound packet, and caches the reply automatically.
///
/// Phase 1 — ARP warm-up (fast, fire-and-forget)
///   Open a single TCP socket to port 80 on every IP simultaneously.
///   We do not wait for a reply; the goal is just to trigger 254 ARP requests
///   in parallel.  Max 254 sockets × 1 port = 254 FDs (well within limits).
///
/// Phase 2 — ARP settle
///   Wait for all ARP replies to arrive.  Most devices reply in < 200 ms;
///   sleeping phones / consoles can take up to 2 500 ms.
///
/// Phase 3 — Read neighbour table, emit ARP-discovered devices
///   `ip neigh show` (iproute2) is more complete than /proc/net/arp on
///   Android 10+ because it is not subject to the per-namespace read
///   restriction some OEMs impose on /proc.  We merge both sources.
///
/// Phase 4 — TCP full probe on remaining IPs
///   Ports probed in parallel per IP, timeout 350 ms each.
///   Concurrency = 20 IPs × 11 ports = 220 FDs max (safe on Android).
///   Worst-case time for 240 remaining IPs ≈ ceil(240/20) × 350 ms = 4.2 s.
///
/// Phase 5 — Silent pass (+8 s)
///   Re-warm MAC-less entries and pick up late IoT devices.
class ScanLanUseCase {
  ScanLanUseCase({
    required OuiRepository ouiRepository,
    required IDeviceRepository deviceRepository,
  }) : _oui = ouiRepository,
       _devices = deviceRepository;

  final OuiRepository _oui;
  final IDeviceRepository _devices;

  // Port used for the initial ARP warm-up (single port, all IPs in parallel).
  static const _warmPort = 80;

  // Ports tried sequentially during the TCP alive-check (Phase 4).
  // We stop at the first positive response, so ordering matters:
  // put high-probability ports first.
  static const _probePorts = [
    80,
    443,
    8080,
    22,
    21,
    23,
    135,
    445,
    3389,
    5357,
    8443,
  ];

  // Phase-4 concurrency: max simultaneous IPs being TCP-probed.
  // Each IP probes all ports in parallel → 20 IPs × 11 ports = 220 FDs max.
  static const _concurrency = 20;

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

    // Derive host IP range from real subnet mask.
    final maskStr = await info.getWifiSubmask();
    final ipInt = _ipToInt(localIp);
    final maskInt = (maskStr != null && maskStr.isNotEmpty)
        ? _ipToInt(maskStr)
        : 0xFFFFFF00;

    final networkInt = ipInt & maskInt;
    final broadcastInt = networkInt | (~maskInt & 0xFFFFFFFF);
    final hostCount = broadcastInt - networkInt - 1;

    // Safety cap: subnets wider than /22 (>1022 hosts) are too slow to probe.
    // Fall back to a /24 slice centred on the local IP.
    final Set<String> ipSet;
    if (hostCount > 1022 || hostCount <= 0) {
      final parts = localIp.split('.');
      final base = '${parts[0]}.${parts[1]}.${parts[2]}';
      ipSet = {for (var i = 1; i <= 254; i++) '$base.$i'};
    } else {
      ipSet = {for (var i = 1; i <= hostCount; i++) _intToIp(networkInt + i)};
    }

    // ── Phase 1: ARP warm-up ──────────────────────────────────────────────
    // Snapshot what the kernel already knows (router, ADB-PC, etc.).
    final preArp = await _readArpTable();

    // Fire ONE TCP connect to port 80 for every IP simultaneously.
    // Goal: trigger 254 ARP broadcasts in parallel with zero wait per IP.
    // 254 sockets × 1 port = 254 FDs — safely below Android's ~1024 limit.
    // We do not care about the TCP result here; ARP is the side-effect.
    await Future.wait(ipSet.map((ip) => _tryPort(ip, _warmPort, timeout: 150)));

    // ── Phase 2: ARP settle ───────────────────────────────────────────────
    // Most devices reply in < 300 ms; sleeping phones / consoles / IoT can
    // take up to 2 500 ms.  We wait generously so the first scan always
    // discovers every device (not just on warm-cache runs).
    await Future.delayed(const Duration(milliseconds: 2500));
    if (sink.isClosed) return;

    // ── Phase 3: Read neighbour table, emit ARP-discovered devices ────────
    final arp1 = await _readArpTable();
    final arp = {...preArp, ...arp1}; // arp1 is more recent — it wins

    final semaphore = _Semaphore(_concurrency);
    final emittedMacs = <String, String>{};
    final arpFound = arp.keys.where(ipSet.contains).toSet();

    await Future.wait(
      arpFound.map(
        (ip) =>
            semaphore.run(() => _buildAndEmit(ip, arp[ip]!, sink, emittedMacs)),
      ),
    );

    // ── Phase 4: TCP full-probe on ARP-silent IPs ─────────────────────────
    // Covers devices that block ARP but still serve TCP (rare on home LANs).
    // Ports are tried sequentially per IP (early exit) → max _concurrency
    // sockets open at once, avoiding FD exhaustion.
    final remaining = ipSet
        .where((ip) => !emittedMacs.containsKey(ip))
        .toList();
    final aliveIps = <String>{};
    await Future.wait(
      remaining.map(
        (ip) => semaphore.run(() async {
          if (await _isAlive(ip)) aliveIps.add(ip);
        }),
      ),
    );

    if (aliveIps.isNotEmpty) {
      await Future.delayed(const Duration(milliseconds: 800));
      if (sink.isClosed) return;
      final arp2 = await _readArpTable();
      final tcpFound = <String>{
        ...aliveIps,
        ...arp2.keys.where(ipSet.contains),
      }.where((ip) => !emittedMacs.containsKey(ip));
      await Future.wait(
        tcpFound.map(
          (ip) => semaphore.run(
            () => _buildAndEmit(ip, arp2[ip] ?? '', sink, emittedMacs),
          ),
        ),
      );
    }

    // ── Phase 5: Silent pass (+8 s) ───────────────────────────────────────
    // Re-warm MAC-less entries AND IPs never found at all.
    // Phones in Android Doze keep their WiFi radio off for several seconds at
    // a time (DTIM interval).  Phase 1 + Phase 4 probes may arrive exactly
    // during the radio-off window.  After 8+ s the phone has had many DTIM
    // wake cycles, so a second probe here is very likely to succeed.
    await Future.delayed(const Duration(seconds: 8));
    if (sink.isClosed) return;

    final macless = emittedMacs.entries
        .where((e) => e.value.isEmpty && ipSet.contains(e.key))
        .map((e) => e.key)
        .toList();
    // IPs that were never emitted at all (missed Phase 3 + Phase 4).
    final neverFound = ipSet
        .where((ip) => !emittedMacs.containsKey(ip))
        .toList();

    final toRewarm = [...macless, ...neverFound];
    if (toRewarm.isNotEmpty) {
      await Future.wait(toRewarm.map((ip) => _tryPort(ip, _warmPort)));
      await Future.delayed(const Duration(milliseconds: 1500));
      if (sink.isClosed) return;
    }

    final arp3 = await _readArpTable();

    for (final ip in macless) {
      final mac = arp3[ip] ?? '';
      if (mac.isEmpty) continue;
      await _buildAndEmit(ip, mac, sink, emittedMacs);
    }

    final newIps = arp3.keys
        .where((ip) => ipSet.contains(ip) && !emittedMacs.containsKey(ip))
        .toList();
    await Future.wait(
      newIps.map(
        (ip) => semaphore.run(
          () => _buildAndEmit(ip, arp3[ip] ?? '', sink, emittedMacs),
        ),
      ),
    );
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

  /// Builds a [Device] for [ip] using the provided [mac] (may be empty),
  /// persists it, and adds it to the stream.
  /// [emittedMacs] maps ip → mac for every IP already sent to the stream;
  /// used by the silent pass to detect MAC-less entries and avoid duplicates.
  Future<void> _buildAndEmit(
    String ip,
    String mac,
    StreamController<Device> sink,
    Map<String, String> emittedMacs,
  ) async {
    if (sink.isClosed) return;
    final vendor = mac.isNotEmpty ? await _oui.lookup(mac) : null;
    final hostname = await _resolveHostname(ip);
    final now = DateTime.now();

    final device = Device(
      id: -1,
      ip: ip,
      mac: mac,
      hostname: hostname,
      vendor: vendor,
      deviceType: classifyDevice(vendor: vendor, hostname: hostname),
      firstSeen: now,
      lastSeen: now,
    );

    final savedId = await _devices.upsert(device);
    await _devices.logScanResult(savedId, 'lan');
    if (sink.isClosed) return;

    // Reload from DB to get the actual persisted firstSeen (upsert preserves it
    // for existing devices, but the local device object above always has now).
    final saved =
        await _devices.findById(savedId) ?? device.copyWith(id: savedId);
    emittedMacs[ip] = mac; // record ip → mac (empty string if still unknown)
    sink.add(saved);
  }

  /// Returns `true` if [ip] has at least one open/refused TCP port.
  /// All ports are probed **in parallel** with a 350 ms timeout.
  /// 350 ms is enough for sleeping Android phones whose WiFi radio needs
  /// ~250 ms to wake and return a TCP RST; 200 ms was too short for them.
  /// 11 ports × 20 concurrent IPs = 220 FDs — safely within Android limits.
  Future<bool> _isAlive(String ip) async {
    final results = await Future.wait(
      _probePorts.map((port) => _tryPort(ip, port, timeout: 350)),
    );
    return results.any((r) => r);
  }

  /// Attempts a TCP connect to [ip]:[port].
  /// Returns `true` on success OR on ECONNREFUSED (host is alive, port closed).
  Future<bool> _tryPort(String ip, int port, {int timeout = 300}) async {
    try {
      final socket = await Socket.connect(
        ip,
        port,
        timeout: Duration(milliseconds: timeout),
      );
      await socket.close();
      return true;
    } on SocketException catch (e) {
      return e.osError?.errorCode == 111 ||
          e.message.toLowerCase().contains('connection refused');
    } catch (_) {
      return false;
    }
  }

  /// Returns the current ARP / neighbour table as an IP → MAC map.
  ///
  /// Two complementary sources are queried and merged:
  ///
  /// 1. `/proc/net/arp` — classic Linux pseudo-file, works on Android ≤ 9 and
  ///    on many Android 10+ devices.
  ///
  /// 2. `ip neigh show` — the iproute2 neighbour table command. On Android 10+
  ///    some OEMs restrict direct `/proc/net` reads for unprivileged apps, but
  ///    the system `ip` binary always has full visibility. It also surfaces
  ///    entries in STALE / DELAY / PROBE states that `/proc/net/arp` may hide.
  ///
  /// Results from both sources are merged; `ip neigh` wins on conflicts
  /// (it tends to be more up-to-date).
  static Future<Map<String, String>> _readArpTable() async {
    final proc = await _readProcNetArp();
    final neigh = await _readIpNeigh();
    // Merge: proc is the base, neigh overrides (more authoritative on Android 10+).
    return {...proc, ...neigh};
  }

  /// Parses `/proc/net/arp`.
  static Future<Map<String, String>> _readProcNetArp() async {
    try {
      final content = await File('/proc/net/arp').readAsString();
      final result = <String, String>{};
      final lines = content.trim().split('\n');
      for (var i = 1; i < lines.length; i++) {
        final cols = lines[i].trim().split(RegExp(r'\s+'));
        if (cols.length < 4) continue;
        final ip = cols[0];
        final mac = cols[3];
        if (_isValidMac(mac)) result[ip] = mac;
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  /// Runs `ip neigh show` and parses the output.
  /// Output format per line: "<ip> dev <iface> lladdr <mac> <STATE>"
  static Future<Map<String, String>> _readIpNeigh() async {
    try {
      final result = await Process.run('/system/bin/ip', [
        'neigh',
        'show',
      ]).timeout(const Duration(seconds: 3));
      if (result.exitCode != 0) return {};
      final out = result.stdout as String;
      final map = <String, String>{};
      for (final line in out.trim().split('\n')) {
        // Skip FAILED / INCOMPLETE entries — they have no valid MAC.
        if (line.contains('FAILED') || line.contains('INCOMPLETE')) continue;
        final cols = line.trim().split(RegExp(r'\s+'));
        // Find "lladdr" keyword; MAC is the token immediately after it.
        final lladdrIdx = cols.indexOf('lladdr');
        if (lladdrIdx == -1 || lladdrIdx + 1 >= cols.length) continue;
        final ip = cols[0];
        final mac = cols[lladdrIdx + 1];
        if (_isValidMac(mac)) map[ip] = mac;
      }
      return map;
    } catch (_) {
      return {};
    }
  }

  static bool _isValidMac(String mac) =>
      mac.contains(':') &&
      mac != '00:00:00:00:00:00' &&
      mac != 'ff:ff:ff:ff:ff:ff';

  /// Attempts a reverse DNS lookup.
  /// Returns only the first label of the FQDN (e.g. "realme-12-5G" from
  /// "realme-12-5G.homenet.telecomitalia.it") for a cleaner display.
  /// Returns `null` on failure, timeout, or when DNS returns the raw IP.
  static Future<String?> _resolveHostname(String ip) async {
    try {
      final addr = await InternetAddress(
        ip,
        type: InternetAddressType.IPv4,
      ).reverse().timeout(const Duration(milliseconds: 500));
      if (addr.host == ip) return null; // no PTR record
      // Strip domain suffix — keep only the short hostname label.
      return addr.host.split('.').first;
    } catch (_) {
      return null;
    }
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
