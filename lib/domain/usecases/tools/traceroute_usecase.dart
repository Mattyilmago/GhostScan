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

  String get displayIp => ip ?? '*';
  String get displayRtt =>
      rttMs != null ? '${rttMs!.toStringAsFixed(1)} ms' : '*';
}

/// Runs a traceroute to [target] by trying system binaries:
/// 1. `/system/bin/tracepath -n <target>` (available on most Android)
/// 2. `/system/bin/traceroute -n <target>` (available on some Android)
///
/// If neither binary exists, emits a single error hop and closes.
/// All output is parsed line-by-line and emitted as [TracerouteHop] objects.
class TracerouteUseCase {
  Process? _process;

  void cancel() {
    _process?.kill();
    _process = null;
  }

  Stream<TracerouteHop> trace(String target, {int maxHops = 20}) async* {
    final binaries = [
      '/system/bin/tracepath',
      '/system/bin/traceroute',
      '/bin/tracepath',
      '/usr/bin/tracepath',
      '/usr/bin/traceroute',
    ];

    String? cmd;
    for (final path in binaries) {
      if (File(path).existsSync()) {
        cmd = path;
        break;
      }
    }

    if (cmd == null) {
      yield TracerouteHop(
        hopNumber: 0,
        isTimeout: true,
        hostname: 'tracepath / traceroute not available on this device.',
      );
      return;
    }

    final isTracepath = cmd.contains('tracepath');
    final args = isTracepath
        ? ['-m', '$maxHops', '-n', target]
        : ['-m', '$maxHops', '-n', '-w', '2', target];

    try {
      _process = await Process.start(cmd, args);

      // Parse stdout line by line
      await for (final line
          in _process!.stdout
              .transform(utf8.decoder)
              .transform(const LineSplitter())) {
        final hop = isTracepath
            ? _parseTracepathLine(line)
            : _parseTracerouteLine(line);
        if (hop != null) yield hop;
      }
    } on ProcessException catch (e) {
      yield TracerouteHop(
        hopNumber: 0,
        isTimeout: true,
        hostname: 'Error: ${e.message}',
      );
    } catch (e) {
      yield TracerouteHop(hopNumber: 0, isTimeout: true, hostname: 'Error: $e');
    } finally {
      _process = null;
    }
  }

  // ── Parsers ───────────────────────────────────────────────────────────────

  /// Parses a `tracepath -n` output line.
  ///
  /// Examples:
  ///   ` 1:  192.168.1.1          2.341ms`
  ///   ` 2:  10.0.0.1            15.345ms`
  ///   ` 3:  no reply`
  ///   ` 4:  [LOCALHOST]`
  ///   `     Resume: pmtu 1500`
  static TracerouteHop? _parseTracepathLine(String line) {
    line = line.trim();
    if (line.isEmpty ||
        line.startsWith('Resume') ||
        line.startsWith('pmtu') ||
        line.startsWith('LOCALHOST')) {
      return null;
    }

    // Match hop number at start: "N:"
    final hopMatch = RegExp(r'^(\d+):').firstMatch(line);
    if (hopMatch == null) return null;

    final hopNum = int.parse(hopMatch.group(1)!);
    final rest = line.substring(hopMatch.end).trim();

    if (rest.isEmpty || rest.startsWith('no reply') || rest == '*') {
      return TracerouteHop(hopNumber: hopNum, isTimeout: true);
    }

    // Extract IP and RTT: "192.168.1.1   2.341ms"
    final ipMatch = RegExp(
      r'([\d.]+|[0-9a-fA-F:]+)\s+([\d.]+)\s*ms',
    ).firstMatch(rest);
    if (ipMatch != null) {
      return TracerouteHop(
        hopNumber: hopNum,
        ip: ipMatch.group(1),
        rttMs: double.tryParse(ipMatch.group(2) ?? ''),
      );
    }

    // IP without RTT
    final ipOnlyMatch = RegExp(r'([\d.]+)').firstMatch(rest);
    if (ipOnlyMatch != null) {
      return TracerouteHop(hopNumber: hopNum, ip: ipOnlyMatch.group(1));
    }

    return TracerouteHop(hopNumber: hopNum, isTimeout: true);
  }

  /// Parses a `traceroute -n` output line.
  ///
  /// Examples:
  ///   ` 1  192.168.1.1   1.234 ms  1.123 ms  1.456 ms`
  ///   ` 2  * * *`
  ///   ` 3  10.0.0.1  15.234 ms  * 14.987 ms`
  static TracerouteHop? _parseTracerouteLine(String line) {
    line = line.trim();
    if (line.isEmpty || line.startsWith('traceroute')) return null;

    // hop number at start: "N  ..."
    final hopMatch = RegExp(r'^(\d+)\s+').firstMatch(line);
    if (hopMatch == null) return null;

    final hopNum = int.parse(hopMatch.group(1)!);
    final rest = line.substring(hopMatch.end).trim();

    // All stars = timeout
    if (RegExp(r'^[\s*]+$').hasMatch(rest)) {
      return TracerouteHop(hopNumber: hopNum, isTimeout: true);
    }

    // Extract IP and first RTT
    final ipRttMatch = RegExp(r'([\d.]+)\s+([\d.]+)\s*ms').firstMatch(rest);
    if (ipRttMatch != null) {
      return TracerouteHop(
        hopNumber: hopNum,
        ip: ipRttMatch.group(1),
        rttMs: double.tryParse(ipRttMatch.group(2) ?? ''),
      );
    }

    final ipOnlyMatch = RegExp(r'([\d.]+)').firstMatch(rest);
    return TracerouteHop(
      hopNumber: hopNum,
      ip: ipOnlyMatch?.group(1),
      isTimeout: ipOnlyMatch == null,
    );
  }
}
