import '../../entities/port_result.dart';
import '../../entities/port_state.dart';

/// Passive OS guess derived from TTL + open ports + vendor/banner strings.
class OsGuess {
  const OsGuess({
    required this.os,
    required this.confidence,
    required this.evidence,
  });

  /// Human-readable OS label, e.g. "Linux / Android", "Windows", "iOS".
  final String os;

  /// 0–100 confidence score.
  final int confidence;

  /// Short list of clues that contributed to this guess.
  final List<String> evidence;

  @override
  String toString() => '$os ($confidence%)';
}

/// Derives a passive OS guess from network-observable signals.
///
/// No extra packets are sent — all inputs come from data already collected
/// during the LAN scan (ping TTL) and port scan (open ports + banners).
class OsFingerprintUseCase {
  const OsFingerprintUseCase();

  /// Returns a best-effort [OsGuess] from the available signals.
  ///
  /// [ttl]      – TTL value from a ping reply (nullable if no ping was run).
  /// [ports]    – Port scan results for this device.
  /// [vendor]   – MAC OUI vendor string (nullable).
  /// [hostname] – Hostname string (nullable).
  OsGuess analyze({
    int? ttl,
    List<PortResult> ports = const [],
    String? vendor,
    String? hostname,
  }) {
    final evidence = <String>[];
    final scores = <String, int>{};

    // ── 1. TTL analysis ──────────────────────────────────────────────────────
    if (ttl != null) {
      if (ttl >= 55 && ttl <= 70) {
        _vote(scores, 'Linux / Android / iOS', 35);
        evidence.add('TTL≈64 ($ttl)');
      } else if (ttl >= 113 && ttl <= 130) {
        _vote(scores, 'Windows', 40);
        evidence.add('TTL≈128 ($ttl)');
      } else if (ttl >= 240) {
        _vote(scores, 'Network Device', 40);
        evidence.add('TTL≈255 ($ttl)');
      } else if (ttl >= 30 && ttl <= 54) {
        // Depleted 64 TTL — many hops, likely Linux
        _vote(scores, 'Linux / Android / iOS', 20);
        evidence.add('TTL<64 ($ttl)');
      } else if (ttl >= 71 && ttl <= 112) {
        _vote(scores, 'Linux / Android / iOS', 15);
        evidence.add('TTL in 71–112 range ($ttl)');
      }
    }

    // ── 2. Open port fingerprinting ──────────────────────────────────────────
    final openPorts = ports
        .where((p) => p.state == PortState.open)
        .map((p) => p.port)
        .toSet();

    if (openPorts.contains(445) || openPorts.contains(3389)) {
      _vote(scores, 'Windows', 40);
      if (openPorts.contains(445)) evidence.add('Port 445 (SMB)');
      if (openPorts.contains(3389)) evidence.add('Port 3389 (RDP)');
    }
    if (openPorts.contains(548)) {
      _vote(scores, 'macOS', 35);
      evidence.add('Port 548 (AFP)');
    }
    if (openPorts.contains(62078)) {
      _vote(scores, 'iOS (iPhone)', 60);
      evidence.add('Port 62078 (iPhone sync)');
    }
    if (openPorts.contains(5555) && !openPorts.contains(445)) {
      // ADB port — Android device/emulator
      _vote(scores, 'Android', 50);
      evidence.add('Port 5555 (ADB)');
    }
    if (openPorts.contains(631)) {
      _vote(scores, 'Printer / Linux', 20);
      evidence.add('Port 631 (IPP)');
    }
    if (openPorts.contains(9100)) {
      _vote(scores, 'Printer', 50);
      evidence.add('Port 9100 (JetDirect)');
    }
    if (openPorts.contains(8080) || openPorts.contains(80)) {
      // Routers and IoT often expose web admin on 80/8080
      _vote(scores, 'Router / IoT', 10);
    }
    // Chromecast / Google Cast
    final castPorts = {8008, 8009, 8443}.intersection(openPorts);
    if (castPorts.length >= 2) {
      _vote(scores, 'Chromecast / Google Cast', 70);
      evidence.add('Ports: Cast protocol (${castPorts.join(",")})');
    } else if (openPorts.contains(8008) || openPorts.contains(8009)) {
      _vote(scores, 'Chromecast / Google Cast', 40);
      evidence.add(
        'Port ${openPorts.contains(8008) ? 8008 : 8009} (Cast HTTP)',
      );
    }
    if (openPorts.contains(22) &&
        !openPorts.contains(445) &&
        !openPorts.contains(548)) {
      _vote(scores, 'Linux', 15);
      evidence.add('Port 22 (SSH)');
    }

    // ── 3. Banner analysis ───────────────────────────────────────────────────
    for (final port in ports) {
      final b = port.banner?.toLowerCase();
      if (b == null) continue;

      if (b.contains('windows') ||
          b.contains('microsoft') ||
          b.contains('iis')) {
        _vote(scores, 'Windows', 30);
        evidence.add('Banner: Windows/IIS');
      }
      if (b.contains('ubuntu') ||
          b.contains('debian') ||
          b.contains('centos') ||
          b.contains('fedora') ||
          b.contains('raspbian')) {
        _vote(scores, 'Linux', 30);
        evidence.add('Banner: Linux distro');
      }
      if (b.contains('openssh')) {
        _vote(scores, 'Linux / macOS', 15);
        evidence.add('Banner: OpenSSH');
      }
      if (b.contains('android')) {
        _vote(scores, 'Android', 40);
        evidence.add('Banner: Android');
      }
      if (b.contains('darwin') || b.contains('macos') || b.contains('apple')) {
        _vote(scores, 'macOS', 35);
        evidence.add('Banner: Darwin/macOS');
      }
      if (b.contains('mikrotik') ||
          b.contains('dd-wrt') ||
          b.contains('openwrt')) {
        _vote(scores, 'Router', 50);
        evidence.add('Banner: Router firmware');
      }
    }

    // ── 4. Vendor hints ──────────────────────────────────────────────────────
    final v = vendor?.toLowerCase() ?? '';
    if (v.contains('apple')) {
      _vote(scores, 'macOS / iOS', 20);
      evidence.add('Vendor: Apple');
    }
    if (v.contains('microsoft')) {
      _vote(scores, 'Windows', 20);
      evidence.add('Vendor: Microsoft');
    }
    if (v.contains('raspberry') || v.contains('raspberrypi')) {
      _vote(scores, 'Linux (Raspberry Pi)', 40);
      evidence.add('Vendor: Raspberry Pi');
    }
    if (v.contains('cisco') ||
        v.contains('juniper') ||
        v.contains('ubiquiti') ||
        v.contains('mikrotik') ||
        v.contains('tp-link') ||
        v.contains('netgear') ||
        v.contains('asus') ||
        v.contains('d-link')) {
      _vote(scores, 'Network Device', 40);
      evidence.add('Vendor: $vendor');
    }
    if (v.contains('google')) {
      _vote(scores, 'Chromecast / Google Cast', 35);
      evidence.add('Vendor: Google');
    }

    // ── 5. Hostname hints ────────────────────────────────────────────────────
    final h = hostname?.toLowerCase() ?? '';
    if (h.contains('chromecast') ||
        h.contains('googlecast') ||
        h.contains('google-cast')) {
      _vote(scores, 'Chromecast / Google Cast', 60);
      evidence.add('Hostname: Chromecast');
    }
    if (h.contains('android') ||
        h.contains('-phone') ||
        h.contains('-mobile')) {
      _vote(scores, 'Android', 30);
      evidence.add('Hostname: Android device');
    }
    if (h.contains('iphone') || h.contains('ipad')) {
      _vote(scores, 'iOS', 40);
      evidence.add('Hostname: Apple mobile');
    }
    if (h.contains('windows') ||
        h.contains('desktop') ||
        h.contains('laptop') ||
        h.contains('-pc')) {
      _vote(scores, 'Windows', 25);
      evidence.add('Hostname: Windows device');
    }

    // ── Pick winner ──────────────────────────────────────────────────────────
    if (scores.isEmpty) {
      return const OsGuess(
        os: 'Unknown',
        confidence: 0,
        evidence: ['No signals available'],
      );
    }

    final sorted = scores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final best = sorted.first;
    final normalizedConfidence = best.value.clamp(0, 95);

    return OsGuess(
      os: best.key,
      confidence: normalizedConfidence,
      evidence: evidence.toSet().take(4).toList(),
    );
  }

  static void _vote(Map<String, int> scores, String os, int points) {
    scores[os] = (scores[os] ?? 0) + points;
  }
}
