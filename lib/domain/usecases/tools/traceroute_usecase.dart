import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// A single hop discovered during a traceroute.
class TracerouteHop {
  const TracerouteHop({
    required this.hopNumber,
    this.ip,
    this.hostname,
    this.rttMs,
    this.isTimeout = false,
    this.isDestination = false,
  });

  final int hopNumber;
  final String? ip;
  final String? hostname;
  final double? rttMs;
  final bool isTimeout;
  final bool isDestination;

  String get displayIp => ip ?? (hostname ?? '*');
  String get displayRtt =>
      rttMs != null ? '${rttMs!.toStringAsFixed(1)} ms' : '*';
}

/// Implements traceroute on Android without root.
///
/// Strategy: for each TTL value (1…maxHops), run:
///   /system/bin/ping -c 1 -W 3 -t <TTL> <resolvedIP>
///
/// When the packet's TTL drops to 0 at a router, that router sends ICMP
/// Time Exceeded back — which ping prints as:
///   "From X.X.X.X: icmp_seq=1 Time to live exceeded"
/// giving us the intermediate hop IP without raw-socket / root privileges.
///
/// When the destination is reached, ping prints the normal echo reply:
///   "64 bytes from X.X.X.X: icmp_seq=1 ttl=N time=X ms"
class TracerouteUseCase {
  bool _cancelled = false;
  Process? _current;

  void cancel() {
    _cancelled = true;
    _current?.kill();
    _current = null;
  }

  Stream<TracerouteHop> trace(String target, {int maxHops = 30}) async* {
    _cancelled = false;

    // Resolve hostname → IPv4 once so the ping binary gets a bare IP.
    var resolvedIp = target;
    if (!RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(target)) {
      try {
        final addrs = await InternetAddress.lookup(
          target,
          type: InternetAddressType.IPv4,
        );
        if (addrs.isNotEmpty) resolvedIp = addrs.first.address;
      } catch (_) {
        // Keep original; ping will attempt resolution itself.
      }
    }

    int consecutiveTimeouts = 0;
    for (int ttl = 1; ttl <= maxHops && !_cancelled; ttl++) {
      final hop = await _probe(ttl, resolvedIp);
      yield hop;

      if (hop.isDestination) break;

      if (hop.isTimeout) {
        consecutiveTimeouts++;
        if (consecutiveTimeouts >= 5) break; // target unreachable
      } else {
        consecutiveTimeouts = 0;
      }
    }
  }

  Future<TracerouteHop> _probe(int ttl, String targetIp) async {
    final sw = Stopwatch()..start();
    try {
      _current = await Process.start('/system/bin/ping', [
        '-c',
        '1',
        '-W',
        '3',
        '-t',
        '$ttl',
        targetIp,
      ]);

      // Collect stdout + stderr (Android ping may use either).
      final buf = StringBuffer();
      await Future.wait([
        _current!.stdout.transform(utf8.decoder).forEach(buf.write),
        _current!.stderr.transform(utf8.decoder).forEach(buf.write),
      ]);
      await _current!.exitCode;
      sw.stop();

      if (_cancelled) return TracerouteHop(hopNumber: ttl, isTimeout: true);

      final out = buf.toString();

      // ── Intermediate hop: ICMP Time Exceeded ───────────────────────────
      // "From 10.0.0.1: icmp_seq=1 Time to live exceeded"
      final ttlMatch = RegExp(
        r'[Ff]rom ([\d.]+)[^:]*:.*[Tt]ime to live exceeded',
      ).firstMatch(out);
      if (ttlMatch != null) {
        return TracerouteHop(
          hopNumber: ttl,
          ip: ttlMatch.group(1),
          rttMs: sw.elapsedMilliseconds.toDouble(),
        );
      }

      // ── Destination reached: echo reply ────────────────────────────────
      // "64 bytes from 142.250.185.46: icmp_seq=1 ttl=118 time=14.1 ms"
      final replyMatch = RegExp(
        r'\d+ bytes from ([\d.]+).*time=([\d.]+)',
      ).firstMatch(out);
      if (replyMatch != null) {
        return TracerouteHop(
          hopNumber: ttl,
          ip: replyMatch.group(1),
          rttMs:
              double.tryParse(replyMatch.group(2) ?? '') ??
              sw.elapsedMilliseconds.toDouble(),
          isDestination: true,
        );
      }

      return TracerouteHop(hopNumber: ttl, isTimeout: true);
    } on ProcessException {
      sw.stop();
      return TracerouteHop(hopNumber: ttl, isTimeout: true);
    } catch (_) {
      sw.stop();
      return TracerouteHop(hopNumber: ttl, isTimeout: true);
    } finally {
      _current = null;
    }
  }
}
