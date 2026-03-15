import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:logger/logger.dart';
import 'package:network_info_plus/network_info_plus.dart';

import '../../entities/device.dart';
import '../../repositories/i_device_repository.dart';
import '../../../data/local/oui_repository.dart';
import '../../../services/arp/native_arp_service.dart';
import '../../../services/vpn/vpn_bridge.dart';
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
///   Reads `ip neigh show` in app namespace and /proc/net/arp when permitted
///   by OEM SELinux policy.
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
    bool vpnReady = false,
  }) : _oui = ouiRepository,
       _devices = deviceRepository,
       _vpnReady = vpnReady;

  final OuiRepository _oui;
  final IDeviceRepository _devices;

  /// Whether the user has granted VPN permission for this session.
  /// When true, [GhostVpnService] is started after Phase 4 to run SSDP
  /// discovery and attempt ARP reads from the VPN execution context.
  final bool _vpnReady;

  /// The WiFi gateway IP for the current scan session.
  /// Set once at the start of [_runScan] and used in [_buildAndEmit] to
  /// classify the gateway device as [DeviceType.router] with certainty.
  String? _gatewayIp;

  /// The local device's own WiFi IP.
  /// Used in [_buildAndEmit] to classify this phone/tablet as [DeviceType.phone]
  /// with certainty — no need to guess from vendor/hostname.
  String? _localIp;

  /// Vendor string derived from the WiFi BSSID (AP MAC address).
  /// The BSSID is the router's WiFi radio MAC — its OUI identifies the
  /// manufacturer even when ARP fails to return the LAN-side MAC.
  /// Applied to the gateway device entry if its own ARP-derived vendor is null.
  String? _gatewayBssidVendor;

  static final _log = Logger(printer: SimplePrinter(colors: false));

  // Cache result of the first /proc/net/arp access attempt.
  // null = not tried yet; true = accessible; false = denied by SELinux.
  // The kernel policy doesn't change at runtime, so once denied we stop
  // trying to avoid generating repeated AVC denied audit log entries.
  static bool? _procNetArpAccessible;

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

  // Lightweight UDP fingerprint ports, probed only on hosts already confirmed
  // alive via TCP/ARP. These hints improve device profiling without scanning
  // all hosts over UDP.
  static const _udpFingerprintPorts = [53, 1900, 5353];

  // Historical-IP probe order: keep discovering unseen hosts early by
  // interleaving unknown IPs into the known-IP stream.
  static const _knownBurstBeforeUnknown = 3;

  // Phase-4 concurrency: max simultaneous IPs being TCP-probed.
  // Each IP probes all ports in parallel → 20 IPs × 11 ports = 220 FDs max.
  static const _concurrency = 20;

  // GhostVpnService TUN subnet. During fast mode-switches NetworkInfo may
  // briefly report this IP before Android restores the WiFi interface state.
  static const _vpnTunPrefix = '10.99.99.';

  /// Returns the local WiFi IP (e.g. "192.168.1.5"), or `null` if not on WiFi.
  Future<String?> getLocalIp() => _getStableWifiIp(NetworkInfo());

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
    final localIp = await _getStableWifiIp(info);
    if (localIp == null) return;

    // Cache the gateway IP for the duration of this scan so _buildAndEmit
    // can classify the router with certainty regardless of its last octet.
    _gatewayIp = await _safeNetworkInfoCall(
      () => info.getWifiGatewayIP(),
      label: 'getWifiGatewayIP',
    );
    _localIp = localIp;
    _log.d('[LAN] gateway: $_gatewayIp  localIp: $_localIp');

    // Detect corporate / university networks.  These use public (non-RFC1918)
    // IP addressing and enforce per-client VLAN isolation, so virtually no
    // other device will respond to TCP or ARP probes.  We still continue
    // (the local device is always found) but log a prominent warning.
    if (!_isPrivateIp(localIp)) {
      _log.w(
        '[LAN] non-private IP detected ($localIp) — likely a corporate or '
        'university WiFi with client isolation; most devices will be '
        'unreachable.',
      );
    }

    // BSSID is the MAC of the AP's WiFi radio.  Its OUI identifies the router
    // vendor (TP-Link, ASUS, Netgear…) even when ARP doesn't return a LAN MAC.
    // Android randomizes MACs with the locally-administered bit set (bit 1 of
    // first byte), so we skip OUI lookup for those — it would return null.
    final bssid = await _safeNetworkInfoCall(
      () => info.getWifiBSSID(),
      label: 'getWifiBSSID',
    );
    if (bssid != null && bssid.isNotEmpty && !_isBssidRandomized(bssid)) {
      _gatewayBssidVendor = await _oui.lookup(bssid);
      _log.d('[LAN] BSSID: $bssid → vendor: $_gatewayBssidVendor');
    } else {
      _log.d('[LAN] BSSID: $bssid → randomized/LA, OUI skipped');
    }

    // Derive host IP range from real subnet mask.
    final maskStr = await _safeNetworkInfoCall(
      () => info.getWifiSubmask(),
      label: 'getWifiSubmask',
    );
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

    // On routed campus/enterprise networks the DHCP gateway may be on a
    // different /24 (backbone subnet) and therefore fall outside ipSet.
    // Add it explicitly so it gets scanned and shown with isGateway=true.
    if (_gatewayIp != null && !ipSet.contains(_gatewayIp)) {
      _log.d('[LAN] gateway $_gatewayIp is outside ipSet — adding explicitly');
      ipSet.add(_gatewayIp!);
    }

    final semaphore = _Semaphore(_concurrency);
    final emittedMacs = <String, String>{};

    // ── Phase 1: UDP warm-up ──────────────────────────────────────────────
    // Broadcast UDP datagrams to every IP to trigger ARP resolution in the
    // kernel neighbour table.  No read-back needed — the kernel does the ARP
    // work regardless of whether we can see the cache.
    try {
      final udpSock = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      final dummy = Uint8List(1);
      for (final ip in ipSet) {
        try {
          udpSock.send(dummy, InternetAddress(ip), 65533);
        } catch (_) {}
      }
      udpSock.close();
      _log.d('[LAN] UDP warm-up sent to ${ipSet.length} IPs');
    } catch (e) {
      _log.w('[LAN] UDP warm-up failed: $e — skipped');
    }

    // ── Phase 1b: ARP settle ──────────────────────────────────────────────
    // Phase 4 TCP probes start immediately after warm-up.
    // On a cold ARP cache the kernel still needs to resolve each MAC before
    // it can send the TCP SYN — 350 ms timeout expires before the ARP reply
    // arrives.  1 500 ms covers wired (< 5 ms), WiFi awake (< 100 ms),
    // WiFi power-save DTIM=3 (~300 ms), and DTIM=10 (~1 000 ms) devices.
    // On a warm cache this delay is harmless — the cache hit is instant.
    await Future.delayed(const Duration(milliseconds: 1500));

    // ── Phase 2+3: ARP snapshot (best-effort) ─────────────────────────────
    // On some OEM builds this returns useful entries; on strict builds it may
    // be empty due to namespace/policy limits.
    final preArp = await _readArpTable();
    if (preArp.isNotEmpty) {
      await Future.wait(
        preArp.entries
            .where(
              (e) => ipSet.contains(e.key) && !emittedMacs.containsKey(e.key),
            )
            .map(
              (e) => semaphore.run(
                () => _buildAndEmit(e.key, e.value, sink, emittedMacs),
              ),
            ),
      );
    }
    if (sink.isClosed) return;

    // ── Phase 4: TCP full-probe on ARP-silent IPs ─────────────────────────
    // Covers devices that block ARP but still serve TCP (rare on home LANs).
    // Ports are tried sequentially per IP (early exit) → max _concurrency
    // sockets open at once, avoiding FD exhaustion.
    final remaining = await _orderedIpsForProbe(
      ipSet.where((ip) => !emittedMacs.containsKey(ip)),
    );
    _log.d('[LAN] Phase4: probing ${remaining.length} remaining IPs via TCP');
    final aliveIps = <String>{};
    // portsMap: ip → truly-open ports (successful connect, not just ECONNREFUSED).
    // Used to classify devices that have no MAC address.
    final portsMap = <String, List<int>>{};
    await Future.wait(
      remaining.map(
        (ip) => semaphore.run(() async {
          final ports = await _scanPorts(ip);
          if (ports != null) {
            aliveIps.add(ip);
            portsMap[ip] = ports;
          }
        }),
      ),
    );
    _log.d('[LAN] Phase4: ${aliveIps.length} alive IPs found → $aliveIps');

    // Mini UDP fingerprint (selective): run only on confirmed-alive hosts.
    final udpHints = aliveIps.isNotEmpty
        ? await _scanUdpFingerprints(aliveIps)
        : <String, List<int>>{};
    if (udpHints.isNotEmpty) {
      _log.d('[LAN] UDP fingerprint: ${udpHints.length} hosts → $udpHints');
    }

    if (aliveIps.isNotEmpty) {
      // TCP probes have just populated the kernel ARP cache for many alive IPs.
      final nativeMacs = await NativeArpService.queryMacs(aliveIps);
      _log.d('[LAN] native ARP: ${nativeMacs.length} entries → $nativeMacs');
      final toEmit = aliveIps
          .where((ip) => !emittedMacs.containsKey(ip))
          .toList();
      await Future.wait(
        toEmit.map(
          (ip) => semaphore.run(
            () => _buildAndEmit(
              ip,
              nativeMacs[ip] ?? '',
              sink,
              emittedMacs,
              openPorts: [...?portsMap[ip], ...?(udpHints[ip])],
            ),
          ),
        ),
      );
    }

    // ── Phase VPN: SSDP enrichment via GhostVpnService ──────────────────
    // Started in parallel with Phase 5.
    // The VPN service broadcasts SSDP M-SEARCH on the LAN and collects
    // unicast replies that contain a SERVER string identifying the device
    // model/OS.  Routers, Windows PCs, smart TVs and any UPnP-capable device
    // will reply.  Results are applied as hostname overrides on already-emitted
    // devices that had no hostname from reverse DNS.
    //
    // HTTP banner grabbing runs concurrently for SSDP-silent devices: we
    // connect to port 80 on each alive IP and read the Server response header.
    // This catches NAS boxes, IoT devices, and smart TVs that don't speak SSDP
    // but do serve HTTP.  Results fill ssdpData for any IP SSDP misses.
    final ssdpData =
        <String, String>{}; // IP → SSDP SERVER string (or HTTP Server)
    final netbiosData = <String, String>{}; // IP → "PCNAME (WORKGROUP)"
    final mdnsData = <String, String>{}; // IP → "DeviceName [service]"

    if (_vpnReady) {
      final parts = localIp.split('.');
      final subnet = '${parts[0]}.${parts[1]}.${parts[2]}.0';
      final vpnSub = VpnBridge.startScan(
        subnet: subnet,
        aliveIps: {...aliveIps, ...emittedMacs.keys}.toList(),
      );
      vpnSub.listen(
        (r) {
          if (r.type == VpnResultType.ssdp) ssdpData.addAll(r.data);
          if (r.type == VpnResultType.netbios) netbiosData.addAll(r.data);
          if (r.type == VpnResultType.mdns) mdnsData.addAll(r.data);
        },
        onError: (Object e) {
          _log.w('[LAN] VPN discovery stream error: $e');
        },
        onDone: () {
          _log.d(
            '[LAN] VPN discovery stream done '
            '(ssdp=${ssdpData.length}, netbios=${netbiosData.length}, mdns=${mdnsData.length})',
          );
        },
      );
      _log.d('[LAN] VPN SSDP+NetBIOS+mDNS started.');
    }

    // HTTP banners run concurrently with the VPN settle wait.
    var httpBannerFuture = Future.value(<String, String>{});

    // ── Phase 5: Silent pass ───────────────────────────────────────────────
    // Second pass for devices that missed the first TCP probe.
    //
    // Some devices (IoT, phones in deep power-save, smart TVs) need up to
    // 1 500 ms to wake their WiFi radio and reply to an ARP request.
    // Phase 1b settle (700 ms) is enough for most, but not all.
    // This pass re-warms only the remaining IPs, waits another 900 ms, then:
    //   1. Reads ip neigh show → emits ARP-responsive devices immediately
    //      (even if they have all TCP ports firewalled — IoT devices).
    //   2. TCP-probes only cold IPs not already confirmed via ARP.
    //
    // On corporate/university networks (non-RFC-1918 IPs) per-client VLAN
    // isolation makes every cold IP unreachable — the re-probe would just
    // waste 6+ seconds timing out 253 connections.  Skip it entirely and
    // restore the fast-scan behaviour the app had on those networks before
    // the Phase 5 re-probe was introduced in v0.1.4.
    final coldIps = await _orderedIpsForProbe(
      remaining.where((ip) => !emittedMacs.containsKey(ip)),
    );
    // ranPhase5: true only when there are cold IPs AND we are on a private
    // (RFC-1918 / link-local) network where the re-probe is worthwhile.
    final ranPhase5 = coldIps.isNotEmpty && _isPrivateIp(localIp);
    if (ranPhase5) {
      _log.d('[LAN] Phase5: re-warming ${coldIps.length} cold IPs');
      try {
        final udpSock2 = await RawDatagramSocket.bind(
          InternetAddress.anyIPv4,
          0,
        );
        final dummy2 = Uint8List(1);
        for (final ip in coldIps) {
          try {
            udpSock2.send(dummy2, InternetAddress(ip), 65533);
          } catch (_) {}
        }
        udpSock2.close();
      } catch (_) {}
      // 2 000 ms covers DTIM=10 devices (1 000 ms sleep cycle) with a full
      // extra cycle of margin.  On a warm cache Phase 4 already emitted
      // everything so coldIps is empty and we never reach this line.
      await Future.delayed(const Duration(milliseconds: 2000));
      if (sink.isClosed) return;

      // Step 1: Read ip neigh show — devices that replied to our ARP request
      // within the settle window are already in the kernel neighbour table.
      // Emit them now with their MAC (no TCP needed for ARP-confirmed devices).
      final arpNow = await _readArpTable();
      final arpAliveIps = coldIps
          .where((ip) => arpNow.containsKey(ip) && !emittedMacs.containsKey(ip))
          .toSet();
      if (arpAliveIps.isNotEmpty) {
        _log.d(
          '[LAN] Phase5 ARP: ${arpAliveIps.length} ARP-alive → $arpAliveIps',
        );
        await Future.wait(
          arpAliveIps.map(
            (ip) => semaphore.run(
              () => _buildAndEmit(ip, arpNow[ip]!, sink, emittedMacs),
            ),
          ),
        );
      }

      // Step 2: TCP-probe only IPs not confirmed via ARP.
      // These may be behind proxy-ARP routers that suppress ARP replies
      // but still forward TCP, or devices that block ARP on some interfaces.
      final stillCold = coldIps
          .where((ip) => !emittedMacs.containsKey(ip))
          .toList();
      final aliveIps2 = <String>{};
      final portsMap2 = <String, List<int>>{};
      if (stillCold.isNotEmpty) {
        await Future.wait(
          stillCold.map(
            (ip) => semaphore.run(() async {
              final ports = await _scanPorts(ip);
              if (ports != null) {
                aliveIps2.add(ip);
                portsMap2[ip] = ports;
              }
            }),
          ),
        );
      }
      _log.d(
        '[LAN] Phase5: ${arpAliveIps.length + aliveIps2.length} '
        'additional IPs → ${arpAliveIps.union(aliveIps2)}',
      );
      if (aliveIps2.isNotEmpty) {
        final udpHints2 = await _scanUdpFingerprints(aliveIps2);
        final nativeMacs2 = await NativeArpService.queryMacs(aliveIps2);
        final toEmit2 = aliveIps2
            .where((ip) => !emittedMacs.containsKey(ip))
            .toList();
        await Future.wait(
          toEmit2.map(
            (ip) => semaphore.run(
              () => _buildAndEmit(
                ip,
                nativeMacs2[ip] ?? '',
                sink,
                emittedMacs,
                openPorts: [...?portsMap2[ip], ...?(udpHints2[ip])],
              ),
            ),
          ),
        );
      }
    } else if (coldIps.isNotEmpty) {
      // Non-private network: skip re-probe, just log and move on.
      _log.d(
        '[LAN] Phase5: skipping re-probe of ${coldIps.length} '
        'cold IPs (non-private network — VLAN isolation expected).',
      );
    }

    // Start HTTP banners for ALL discovered IPs (Phase 4 + Phase 5).
    // Runs concurrently with the VPN settle wait below — zero extra latency
    // when _vpnReady is true.  Adds ≤ 1 s when VPN is not active.
    httpBannerFuture = _grabHttpBanners(emittedMacs.keys);

    if (_vpnReady) {
      // VPN discovery runs concurrently — give it the remaining window.
      // If the second pass took < 3 s the remainder is respected; if it
      // took longer the VPN data is collected anyway (stream is live).
      final elapsed = ranPhase5 ? 900 : 0;
      final remaining3s = 3000 - elapsed;
      if (remaining3s > 0) {
        await Future.delayed(Duration(milliseconds: remaining3s));
      }
      if (sink.isClosed) return;
    }

    // ── Phase VPN post-settle: apply SSDP + NetBIOS + mDNS enrichment ──────
    // Merge all VPN discovery data into a single enrichment pass per IP.

    // Apply HTTP Server headers for any IP that SSDP/NetBIOS/mDNS missed.
    // The future is started before the VPN settle wait so it can complete
    // in parallel with passive discovery.
    final httpBanners = await httpBannerFuture;
    for (final entry in httpBanners.entries) {
      ssdpData.putIfAbsent(entry.key, () => entry.value);
    }
    if (httpBanners.isNotEmpty) {
      _log.d('[LAN] HTTP banners: ${httpBanners.length} → $httpBanners');
    }

    final allVpnIps = {...ssdpData.keys, ...netbiosData.keys, ...mdnsData.keys};
    if (allVpnIps.isNotEmpty) {
      _log.d(
        '[LAN] VPN enrichment: ssdp=${ssdpData.length} '
        'netbios=${netbiosData.length} mdns=${mdnsData.length}',
      );
      for (final ip in allVpnIps) {
        if (!ipSet.contains(ip)) continue;
        final existing = await _devices.findByIp(ip);

        // Hostname priority: NetBIOS > mDNS > SSDP.
        // Also refresh weak synthetic hostnames from reverse DNS / router DHCP.
        final currentName = existing?.hostname?.trim();
        final hasWeakName =
            currentName == null ||
            currentName.isEmpty ||
            RegExp(
              r'^(host\d+|android-[0-9a-f]+)$',
              caseSensitive: false,
            ).hasMatch(currentName);

        String? hostnameOverride;
        if (hasWeakName) {
          final nb = netbiosData[ip];
          final md = mdnsData[ip];
          final ss = ssdpData[ip];
          if (nb != null) {
            hostnameOverride = nb.split(' ').first;
          } else if (md != null) {
            hostnameOverride = md.split(' [').first;
          } else if (ss != null) {
            hostnameOverride = _ssdpLabel(ss);
          }
        }

        // If this IP was not emitted by ARP/TCP phases, still create a device
        // row from VPN enrichment. This unlocks mDNS/SSDP-only discoveries.
        final existingMac = emittedMacs[ip] ?? '';
        await _buildAndEmit(
          ip,
          existingMac,
          sink,
          emittedMacs,
          hostnameOverride: hostnameOverride,
          ssdpInfoOverride: ssdpData[ip],
          netbiosInfoOverride: netbiosData[ip],
          mdnsInfoOverride: mdnsData[ip],
        );
      }
    }
  }

  static bool _looksLikeVpnTunIp(String ip) => ip.startsWith(_vpnTunPrefix);

  static Future<String?> _getStableWifiIp(NetworkInfo info) async {
    const maxAttempts = 8;
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      final ip = await _safeNetworkInfoCall(
        () => info.getWifiIP(),
        label: 'getWifiIP',
      );
      if (ip == null || ip.isEmpty) {
        await Future.delayed(const Duration(milliseconds: 180));
        continue;
      }
      if (_looksLikeVpnTunIp(ip)) {
        await Future.delayed(const Duration(milliseconds: 220));
        continue;
      }
      return ip;
    }
    return null;
  }

  static Future<T?> _safeNetworkInfoCall<T>(
    Future<T?> Function() op, {
    required String label,
  }) async {
    try {
      return await op();
    } catch (e) {
      _log.w('[LAN] NetworkInfo.$label failed: $e');
      return null;
    }
  }

  /// Extracts a short human-readable label from an SSDP SERVER header.
  /// e.g. "Linux/5.4 UPnP/1.0 MiniUPnPd/2.1" → "MiniUPnPd/2.1"
  ///      "Windows/10 UPnP/1.0"               → "Windows/10"
  static String _ssdpLabel(String server) {
    // Try to find the last meaningful token (product/version).
    final parts = server.trim().split(' ');
    final interesting = parts.lastWhere(
      (p) => !p.startsWith('UPnP/') && p.contains('/'),
      orElse: () => parts.first,
    );
    // Return only the product name, drop the version if it's just numbers.
    return interesting.split('/').first;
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

  /// Returns true when [bssid] is locally-administered or randomized.
  ///
  /// The IEEE 802 standard defines bit 1 of the first byte as the
  /// locally-administered (LA) bit.  When set the OUI is not registered with
  /// the IEEE, so a vendor lookup is pointless.
  /// Android also returns `02:00:00:00:00:00` as a privacy placeholder — that
  /// has the LA bit set and is caught by the same check.
  /// Returns true when [ip] is in an RFC-1918 or link-local private range.
  ///
  /// Private ranges: 10/8, 172.16/12, 192.168/16, 169.254/16 (link-local).
  /// Public IPs indicate a corporate / university WiFi that enforces
  /// per-client VLAN isolation — scanning will find few or no other devices.
  static bool _isPrivateIp(String ip) {
    final parts = ip.split('.');
    if (parts.length != 4) return false;
    final a = int.tryParse(parts[0]) ?? 0;
    final b = int.tryParse(parts[1]) ?? 0;
    if (a == 10) return true;
    if (a == 172 && b >= 16 && b <= 31) return true;
    if (a == 192 && b == 168) return true;
    if (a == 169 && b == 254) return true;
    return false;
  }

  static bool _isBssidRandomized(String bssid) {
    final parts = bssid.split(':');
    if (parts.isEmpty) return true;
    final firstByte = int.tryParse(parts[0], radix: 16) ?? 0;
    return (firstByte & 0x02) != 0; // locally-administered bit
  }

  /// Builds a [Device] for [ip] using the provided [mac] (may be empty),
  /// persists it, and adds it to the stream.
  /// [emittedMacs] maps ip → mac for every IP already sent to the stream;
  /// used by the silent pass to detect MAC-less entries and avoid duplicates.
  Future<void> _buildAndEmit(
    String ip,
    String mac,
    StreamController<Device> sink,
    Map<String, String> emittedMacs, {
    List<int> openPorts = const [],
    String? hostnameOverride,
    String? ssdpInfoOverride,
    String? netbiosInfoOverride,
    String? mdnsInfoOverride,
  }) async {
    if (sink.isClosed) return;

    // mDNS TXT can carry identity fields like "mac=..." or "id=...".
    // If ARP gave no MAC, recover it from mDNS to unlock OUI vendor lookup.
    if (mac.isEmpty && mdnsInfoOverride != null) {
      final mdnsMac = _extractMacFromMdnsInfo(mdnsInfoOverride);
      if (mdnsMac != null) {
        mac = mdnsMac;
      }
    }

    final isGateway = ip == _gatewayIp;
    final isLocalDevice = ip == _localIp;
    var vendor = mac.isNotEmpty ? await _oui.lookup(mac) : null;
    // Fallback: use BSSID-derived vendor for the gateway when ARP has no MAC.
    if (isGateway && vendor == null && _gatewayBssidVendor != null) {
      vendor = _gatewayBssidVendor;
    }
    final hostname = hostnameOverride ?? await _resolveHostname(ip);
    final now = DateTime.now();

    final device = Device(
      id: -1,
      ip: ip,
      mac: mac,
      hostname: hostname,
      vendor: vendor,
      deviceType: classifyDevice(
        vendor: vendor,
        hostname: hostname,
        ip: ip,
        isGateway: isGateway,
        isLocalDevice: isLocalDevice,
        openPorts: openPorts,
        ssdpInfo: ssdpInfoOverride,
        netbiosInfo: netbiosInfoOverride,
        mdnsInfo: mdnsInfoOverride,
      ),
      firstSeen: now,
      lastSeen: now,
      ssdpInfo: ssdpInfoOverride,
      netbiosInfo: netbiosInfoOverride,
      mdnsInfo: mdnsInfoOverride,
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

  /// Probes all [_probePorts] on [ip] in parallel.
  ///
  /// Returns the list of ports that accepted a **full** TCP connection
  /// (i.e. truly open services), or `null` when the host is completely
  /// unreachable (no port returned any kind of response).
  ///
  /// A port that replies with ECONNREFUSED counts as alive evidence (the host
  /// is up) but is NOT included in the returned list — only successfully
  /// connected ports appear there, because those give meaningful classifier
  /// signal (port 22 = SSH, port 445 = SMB, port 8080 = admin panel, etc.).
  Future<List<int>?> _scanPorts(String ip) async {
    var anyAlive = false;
    final open = <int>[];
    final results = await Future.wait(
      _probePorts.map((port) async {
        try {
          final socket = await Socket.connect(
            ip,
            port,
            timeout: const Duration(milliseconds: 350),
          );
          socket.destroy(); // synchronous: releases OS fd immediately
          return (alive: true, port: port, connected: true);
        } on SocketException catch (e) {
          final refused =
              e.osError?.errorCode == 111 ||
              e.message.toLowerCase().contains('connection refused');
          return (alive: refused, port: port, connected: false);
        } catch (_) {
          return (alive: false, port: port, connected: false);
        }
      }),
    );
    for (final r in results) {
      if (r.alive) anyAlive = true;
      if (r.connected) open.add(r.port);
    }
    return anyAlive ? open : null;
  }

  /// Uses historical scan data to prioritize probe order while still
  /// discovering unseen devices early.
  ///
  /// Strategy:
  /// 1) Known IPs (recently seen) come first for fast first-results.
  /// 2) Unknown IPs are interleaved every [_knownBurstBeforeUnknown] items.
  /// This guarantees new devices are probed in the first scan pass, not only
  /// at the end.
  Future<List<String>> _orderedIpsForProbe(Iterable<String> ips) async {
    final candidates = ips.toSet().toList();
    if (candidates.isEmpty) return const [];

    try {
      final history = await _devices.watchAll().first.timeout(
        const Duration(milliseconds: 500),
      );
      if (history.isEmpty) return candidates;

      final candidateSet = candidates.toSet();
      final known = <String>[];
      final seen = <String>{};
      for (final d in history) {
        final ip = d.ip;
        if (candidateSet.contains(ip) && seen.add(ip)) {
          known.add(ip);
        }
      }

      final unknown = candidates.where((ip) => !seen.contains(ip)).toList();
      if (known.isEmpty || unknown.isEmpty) {
        return [...known, ...unknown];
      }

      final ordered = <String>[];
      var k = 0;
      var u = 0;
      while (k < known.length || u < unknown.length) {
        var burst = 0;
        while (burst < _knownBurstBeforeUnknown && k < known.length) {
          ordered.add(known[k++]);
          burst++;
        }
        if (u < unknown.length) {
          ordered.add(unknown[u++]);
        }
      }
      return ordered;
    } catch (_) {
      return candidates;
    }
  }

  /// Runs a minimal UDP fingerprint on already-alive hosts.
  Future<Map<String, List<int>>> _scanUdpFingerprints(
    Iterable<String> aliveIps,
  ) async {
    final ips = aliveIps.toSet().toList();
    if (ips.isEmpty) return const {};

    final sem = _Semaphore(20);
    final out = <String, List<int>>{};
    await Future.wait(
      ips.map(
        (ip) => sem.run(() async {
          final ports = await _udpFingerprint(ip);
          if (ports.isNotEmpty) out[ip] = ports;
        }),
      ),
    );
    return out;
  }

  Future<List<int>> _udpFingerprint(String ip) async {
    final hits = <int>[];
    final payloads = <int, List<int>>{
      53: const [
        0x12,
        0x34,
        0x01,
        0x00,
        0x00,
        0x01,
        0x00,
        0x00,
        0x00,
        0x00,
        0x00,
        0x00,
        0x05,
        0x6c,
        0x6f,
        0x63,
        0x61,
        0x6c,
        0x00,
        0x00,
        0x01,
        0x00,
        0x01,
      ],
      1900:
          'M-SEARCH * HTTP/1.1\r\n'
                  'HOST: 239.255.255.250:1900\r\n'
                  'MAN: "ssdp:discover"\r\n'
                  'MX: 1\r\n'
                  'ST: ssdp:all\r\n\r\n'
              .codeUnits,
      5353: const [
        0x00,
        0x00,
        0x00,
        0x00,
        0x00,
        0x01,
        0x00,
        0x00,
        0x00,
        0x00,
        0x00,
        0x00,
        0x09,
        0x5f,
        0x73,
        0x65,
        0x72,
        0x76,
        0x69,
        0x63,
        0x65,
        0x73,
        0x07,
        0x5f,
        0x64,
        0x6e,
        0x73,
        0x2d,
        0x73,
        0x64,
        0x04,
        0x5f,
        0x75,
        0x64,
        0x70,
        0x05,
        0x6c,
        0x6f,
        0x63,
        0x61,
        0x6c,
        0x00,
        0x00,
        0x0c,
        0x00,
        0x01,
      ],
    };

    for (final port in _udpFingerprintPorts) {
      final payload = payloads[port] ?? const [0x00];
      if (await _udpProbe(ip, port, payload)) {
        hits.add(port);
      }
    }
    return hits;
  }

  Future<bool> _udpProbe(String ip, int port, List<int> payload) async {
    RawDatagramSocket? sock;
    StreamSubscription<RawSocketEvent>? sub;
    try {
      sock = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      final completer = Completer<bool>();
      sub = sock.listen((event) {
        if (event == RawSocketEvent.read) {
          final dg = sock?.receive();
          if (dg != null &&
              dg.address.address == ip &&
              !completer.isCompleted) {
            completer.complete(true);
          }
        }
      });

      sock.send(Uint8List.fromList(payload), InternetAddress(ip), port);
      final gotReply = await completer.future.timeout(
        const Duration(milliseconds: 180),
        onTimeout: () => false,
      );
      return gotReply;
    } catch (_) {
      return false;
    } finally {
      await sub?.cancel();
      sock?.close();
    }
  }

  /// Returns `true` if [ip] has at least one open/refused TCP port.
  /// Delegates to [_scanPorts].
  Future<bool> _isAlive(String ip) async => await _scanPorts(ip) != null;

  /// Attempts a TCP connect to [ip]:[port].
  /// Returns `true` on success OR on ECONNREFUSED (host is alive, port closed).
  Future<bool> _tryPort(String ip, int port, {int timeout = 300}) async {
    try {
      final socket = await Socket.connect(
        ip,
        port,
        timeout: Duration(milliseconds: timeout),
      );
      socket.destroy(); // synchronous: releases OS fd immediately
      return true;
    } on SocketException catch (e) {
      return e.osError?.errorCode == 111 ||
          e.message.toLowerCase().contains('connection refused');
    } catch (_) {
      return false;
    }
  }

  /// Returns the current ARP / neighbour table as an IP → MAC map.
  /// Uses app-scope reads only (no privileged/root execution).
  Future<Map<String, String>> _readArpTable() async {
    return _readIpNeigh();
  }

  /// Runs `ip neigh show` and parses the output.
  /// Also attempts a direct read of /proc/net/arp as a plain file — on OEM
  /// builds (Oppo ColorOS, Xiaomi MIUI, Samsung OneUI) that relax the
  /// proc_net SELinux type restriction this gives real MACs for all cached
  /// hosts without needing root or SIOCGARP ioctl permission.
  /// Output format per line: "`<ip>` dev `<iface>` lladdr `<mac>` `<STATE>`"
  static Future<Map<String, String>> _readIpNeigh() async {
    final map = <String, String>{};

    // /proc/net/arp direct file read — no subprocess, no ioctl.
    // Blocked on strict AOSP/Pixel by SELinux (proc_net type) but often
    // accessible on OEM kernels with looser policies.
    // _procNetArpAccessible caches the result of the first attempt so that
    // denied builds never generate repeated AVC audit log entries.
    if (_procNetArpAccessible != false) {
      try {
        final lines = await File('/proc/net/arp').readAsLines();
        _procNetArpAccessible = true;
        for (var i = 1; i < lines.length; i++) {
          final cols = lines[i].trim().split(RegExp(r'\s+'));
          if (cols.length < 4) continue;
          final ip = cols[0];
          final mac = cols[3];
          if (_isValidMac(mac)) map[ip] = mac;
        }
      } catch (_) {
        _procNetArpAccessible = false; // denied — skip on every future scan
      }
    }

    // ip neigh show — app-namespace read, usually empty on Android 10+ due
    // to network namespace isolation, but harmless and may work on some builds.
    try {
      final result = await Process.run('/system/bin/ip', [
        'neigh',
        'show',
      ]).timeout(const Duration(seconds: 3));
      if (result.exitCode == 0) {
        final out = result.stdout as String;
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
      }
    } catch (_) {}

    return map;
  }

  static bool _isValidMac(String mac) =>
      mac.contains(':') &&
      mac != '00:00:00:00:00:00' &&
      mac != 'ff:ff:ff:ff:ff:ff';

  static String? _extractMacFromMdnsInfo(String info) {
    final match = RegExp(
      r'(?:^|[;\s])(?:mac|id)\s*=\s*([0-9a-fA-F:-]{12,17})',
      caseSensitive: false,
    ).firstMatch(info);
    if (match == null) return null;
    return _normalizeMacCandidate(match.group(1)!);
  }

  static String? _normalizeMacCandidate(String raw) {
    final hex = raw.replaceAll(RegExp(r'[^0-9a-fA-F]'), '').toLowerCase();
    if (hex.length != 12) return null;
    final mac = List.generate(
      6,
      (i) => hex.substring(i * 2, i * 2 + 2),
    ).join(':');
    return _isValidMac(mac) ? mac : null;
  }

  /// Probes HTTP admin ports (80, 8080, 8443) on each IP concurrently and
  /// returns the HTTP Server response header for any device that responds.
  /// Results fill ssdpData so the classifier can identify routers, NAS boxes,
  /// IoT devices, and smart TVs that do not speak SSDP or mDNS.
  static Future<Map<String, String>> _grabHttpBanners(
    Iterable<String> ips,
  ) async {
    final results = <String, String>{};
    final sem = _Semaphore(20);
    await Future.wait(
      ips.map(
        (ip) => sem.run(() async {
          // Try admin ports in priority order — first non-null Server header wins.
          for (final port in const [80, 8080, 8443]) {
            final banner = await _httpServerHeader(ip, port: port);
            if (banner != null) {
              results[ip] = banner;
              return;
            }
          }
        }),
      ),
    );
    return results;
  }

  /// Connects to [port] on [ip], sends a minimal HTTP/1.0 GET, and
  /// returns the value of the Server response header.
  /// Returns null if the port is closed, the server sends no banner, or the
  /// response arrives after the read timeout.
  static Future<String?> _httpServerHeader(String ip, {int port = 80}) async {
    Socket? socket;
    try {
      socket = await Socket.connect(
        ip,
        port,
        timeout: const Duration(milliseconds: 400),
      );
      socket.write('GET / HTTP/1.0\r\nHost: $ip\r\n\r\n');
      await socket.flush();
      final completer = Completer<String?>();
      final sub = socket
          .timeout(const Duration(milliseconds: 600))
          .listen(
            (bytes) {
              final text = String.fromCharCodes(bytes);
              final match = RegExp(
                r'^server:\s*(.+)$',
                multiLine: true,
                caseSensitive: false,
              ).firstMatch(text);
              if (!completer.isCompleted) {
                completer.complete(match?.group(1)?.trim());
              }
            },
            onDone: () {
              if (!completer.isCompleted) completer.complete(null);
            },
            onError: (_) {
              if (!completer.isCompleted) completer.complete(null);
            },
            cancelOnError: true,
          );
      final result = await completer.future;
      await sub.cancel();
      return result;
    } catch (_) {
      return null;
    } finally {
      // destroy() is synchronous and safe to call even if already closed.
      // Ensures the OS file descriptor is released in all code paths,
      // including write/flush exceptions and stream timeouts.
      socket?.destroy();
    }
  }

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
