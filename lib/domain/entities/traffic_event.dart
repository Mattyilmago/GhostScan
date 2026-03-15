import 'package:ghost_scan/services/vpn/vpn_bridge.dart';

/// A single DNS query/response captured by the Traffic Monitor (capture mode).
///
/// Created from a [VpnScanResult] with type [VpnResultType.dns].
class DnsEvent {
  DnsEvent({
    required this.domain,
    required this.queryType,
    required this.answers,
    required this.dnsServer,
    required this.queryHex,
    required this.answerHex,
    required this.latencyMs,
    required this.timestamp,
  });

  factory DnsEvent.fromVpnResult(VpnScanResult result) {
    assert(result.type == VpnResultType.dns);
    final d = result.data;
    return DnsEvent(
      domain: d['domain'] ?? '',
      queryType: d['qtype'] ?? '?',
      answers: (d['answers'] ?? '')
          .split(',')
          .where((s) => s.isNotEmpty)
          .toList(),
      dnsServer: d['server'] ?? '',
      queryHex: d['queryHex'] ?? '',
      answerHex: d['answerHex'] ?? '',
      latencyMs: int.tryParse(d['latencyMs'] ?? '-1') ?? -1,
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        int.tryParse(d['ts'] ?? '0') ?? 0,
      ),
    );
  }

  /// The domain name that was queried (e.g. `"api.example.com"`).
  final String domain;

  /// DNS record type: `"A"`, `"AAAA"`, `"CNAME"`, `"MX"`, `"PTR"`, etc.
  final String queryType;

  /// Resolved values from the response.
  /// - A records: IPv4 strings (`"93.184.216.34"`)
  /// - AAAA records: IPv6 strings (`"2606:2800:220:1:248:1893:25c8:1946"`)
  /// - CNAME records: prefixed with `"→"` (`"→target.example.com"`)
  final List<String> answers;

  /// IP address of the DNS server that answered the query.
  final String dnsServer;

  /// DNS query raw bytes in hex (truncated at native side).
  final String queryHex;

  /// DNS response raw bytes in hex (truncated at native side).
  final String answerHex;

  /// Round-trip latency in milliseconds. `-1` means the query timed out.
  final int latencyMs;

  final DateTime timestamp;

  /// `true` when the DNS query timed out or was not answered.
  bool get isError => latencyMs < 0;

  bool get isIPv6Query => queryType == 'AAAA';

  /// First A-record answer, or `null` if none.
  String? get primaryAddress =>
      answers.where((a) => !a.startsWith('→')).firstOrNull;
}

// ─────────────────────────────────────────────────────────────────────────────

/// A non-DNS network-flow event (TCP connection attempt, UDP packet, ICMP).
///
/// Created from a [VpnScanResult] with type [VpnResultType.flow].
///
/// **Note:** TCP flows are logged as *metadata only* — the connection itself
/// is not forwarded (connections to DNS-server IPs via TCP are not normal
/// usage; they do not affect real traffic).
class NetworkFlowEvent {
  NetworkFlowEvent({
    required this.protocol,
    required this.srcIp,
    this.srcPort,
    required this.dstIp,
    this.dstPort,
    this.tcpFlags,
    this.sessionState,
    this.direction,
    this.latencyMs,
    this.error,
    this.payloadHex,
    this.payloadLength,
    required this.length,
    required this.timestamp,
  });

  factory NetworkFlowEvent.fromVpnResult(VpnScanResult result) {
    assert(result.type == VpnResultType.flow);
    final d = result.data;
    return NetworkFlowEvent(
      protocol: d['proto'] ?? 'UNK',
      srcIp: d['srcIp'] ?? '',
      srcPort: int.tryParse(d['srcPort'] ?? ''),
      dstIp: d['dstIp'] ?? '',
      dstPort: int.tryParse(d['dstPort'] ?? ''),
      tcpFlags: d['flags'],
      sessionState: d['sessionState'],
      direction: d['direction'],
      latencyMs: int.tryParse(d['latencyMs'] ?? ''),
      error: d['error'],
      payloadHex: d['payloadHex'],
      payloadLength: int.tryParse(d['payloadLen'] ?? ''),
      length: int.tryParse(d['len'] ?? '0') ?? 0,
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        int.tryParse(d['ts'] ?? '0') ?? 0,
      ),
    );
  }

  /// `"TCP"`, `"UDP"`, or `"ICMP"`.
  final String protocol;

  final String srcIp;
  final int? srcPort;
  final String dstIp;
  final int? dstPort;

  /// TCP flags string, e.g. `"SYN"`, `"SYN ACK"`, `"FIN ACK"`.
  /// `null` for non-TCP events.
  final String? tcpFlags;

  /// TCP session-table state produced by native capture service.
  final String? sessionState;

  /// Packet direction hint when available (`in`/`out`).
  final String? direction;

  /// Optional latency value (mostly for UDP request/response pairs).
  final int? latencyMs;

  /// Optional forwarding/processing error marker.
  final String? error;

  /// Packet payload bytes in hex (when emitted by native side).
  final String? payloadHex;

  /// Payload size in bytes, if provided by native side.
  final int? payloadLength;

  /// IP packet length in bytes.
  final int length;

  final DateTime timestamp;

  bool get isTcp => protocol == 'TCP';
  bool get isUdp => protocol == 'UDP';
  bool get isIcmp => protocol == 'ICMP';

  int get effectivePayloadLength {
    if (payloadLength != null) return payloadLength!;
    final hex = payloadHex ?? '';
    return hex.length ~/ 2;
  }
}
