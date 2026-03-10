import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Quick check: true if a `su` binary exists on this device.
/// Does NOT verify that the user has actually granted root to this app.
final isRootedProvider = FutureProvider<bool>(
  (ref) async => await RootService.findSuPath() != null,
);

/// Resolves to the first `su` binary path found, or null if not rooted.
/// Used by [ScanLanUseCase] to decide whether to use root for ARP reads.
final suPathProvider = FutureProvider<String?>(
  (ref) => RootService.findSuPath(),
);

class RootService {
  static const _suPaths = [
    '/sbin/su',
    '/system/bin/su',
    '/system/xbin/su',
    '/data/local/xbin/su',
    '/data/local/bin/su',
    '/su/bin/su',
    '/magisk/.core/bin/su',
  ];

  /// Returns the first `su` binary path found, or null if not available.
  static Future<String?> findSuPath() async {
    for (final path in _suPaths) {
      if (await File(path).exists()) return path;
    }
    return null;
  }

  /// Runs [command] via `su -c` and returns stdout, or null on failure/timeout.
  static Future<String?> runAsRoot(String suPath, String command) async {
    try {
      final result = await Process.run(suPath, [
        '-c',
        command,
      ]).timeout(const Duration(seconds: 5));
      if (result.exitCode != 0) return null;
      return result.stdout as String;
    } catch (_) {
      return null;
    }
  }

  /// Reads the full ARP / neighbour table via root.
  ///
  /// On Android 10+ apps run in an isolated network namespace and cannot read
  /// the system ARP table unprivileged.  Running via `su` gives access to the
  /// real namespace where all WiFi ARP entries live.
  ///
  /// Merges `/proc/net/arp` and `ip neigh show`; neigh wins on conflicts.
  static Future<Map<String, String>> readArpTableAsRoot(String suPath) async {
    final proc = await _readProcNetArpAsRoot(suPath);
    final neigh = await _readIpNeighAsRoot(suPath);
    return {...proc, ...neigh};
  }

  static Future<Map<String, String>> _readIpNeighAsRoot(String suPath) async {
    final out = await runAsRoot(suPath, '/system/bin/ip neigh show');
    if (out == null || out.trim().isEmpty) return {};
    final map = <String, String>{};
    for (final line in out.trim().split('\n')) {
      if (line.contains('FAILED') || line.contains('INCOMPLETE')) continue;
      final cols = line.trim().split(RegExp(r'\s+'));
      final lladdrIdx = cols.indexOf('lladdr');
      if (lladdrIdx == -1 || lladdrIdx + 1 >= cols.length) continue;
      final ip = cols[0];
      final mac = cols[lladdrIdx + 1];
      if (_isValidMac(mac)) map[ip] = mac;
    }
    return map;
  }

  static Future<Map<String, String>> _readProcNetArpAsRoot(
    String suPath,
  ) async {
    final out = await runAsRoot(suPath, 'cat /proc/net/arp');
    if (out == null || out.trim().isEmpty) return {};
    final result = <String, String>{};
    final lines = out.trim().split('\n');
    for (var i = 1; i < lines.length; i++) {
      final cols = lines[i].trim().split(RegExp(r'\s+'));
      if (cols.length < 4) continue;
      final ip = cols[0];
      final mac = cols[3];
      if (_isValidMac(mac)) result[ip] = mac;
    }
    return result;
  }

  static bool _isValidMac(String mac) =>
      mac.contains(':') &&
      mac != '00:00:00:00:00:00' &&
      mac != 'ff:ff:ff:ff:ff:ff';
}
