import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/cyberpunk_theme.dart';
import '../../../data/parsers/packet_parser.dart';
import '../../../domain/entities/traffic_event.dart';
import '../../../services/vpn/vpn_bridge.dart';

enum TrafficFilter { all, dns, dnsErrors, tcp, tcpData, tcpCtrl, udp, icmp }

enum TrafficDirectionFilter { all, out, inb }

enum CaptureMode { fullPacket }

enum TrafficViewMode { raw, logical }

enum TrafficEventKind { dns, flow }

void _showVpnPreemptedSnack(
  BuildContext context, {
  required String stoppedLabel,
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        backgroundColor: CyberpunkColors.surfaceVariant,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: CyberpunkColors.warning),
        ),
        content: Row(
          children: [
            const Icon(
              Icons.vpn_lock,
              color: CyberpunkColors.warning,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Modalita $stoppedLabel disattivata automaticamente per avviare Traffic Monitor.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: CyberpunkColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
}

class LogicalSessionItem {
  const LogicalSessionItem({
    required this.kind,
    required this.protocol,
    required this.startTime,
    required this.endTime,
    required this.label,
    required this.subtitle,
    required this.eventCount,
    required this.bytesUp,
    required this.bytesDown,
    required this.packetCountUp,
    required this.packetCountDown,
    this.lastLatencyMs,
    this.lastState,
    this.domain,
  });

  final TrafficEventKind kind;
  final String protocol;
  final DateTime startTime;
  final DateTime endTime;
  final String label;
  final String subtitle;
  final int eventCount;
  final int bytesUp;
  final int bytesDown;
  final int packetCountUp;
  final int packetCountDown;
  final int? lastLatencyMs;
  final String? lastState;
  final String? domain;

  Map<String, Object?> toMap() => {
    'kind': kind.name,
    'protocol': protocol,
    'startTime': startTime.toIso8601String(),
    'endTime': endTime.toIso8601String(),
    'label': label,
    'subtitle': subtitle,
    'eventCount': eventCount,
    'bytesUp': bytesUp,
    'bytesDown': bytesDown,
    'packetCountUp': packetCountUp,
    'packetCountDown': packetCountDown,
    'lastLatencyMs': lastLatencyMs,
    'lastState': lastState,
    'domain': domain,
  };
}

class _LogicalSessionBuilder {
  _LogicalSessionBuilder({
    required this.kind,
    required this.protocol,
    required this.startTime,
    required this.label,
    required this.subtitle,
    this.domain,
  }) : endTime = startTime;

  final TrafficEventKind kind;
  final String protocol;
  final DateTime startTime;
  DateTime endTime;
  final String label;
  final String subtitle;
  final String? domain;
  int eventCount = 0;
  int bytesUp = 0;
  int bytesDown = 0;
  int packetCountUp = 0;
  int packetCountDown = 0;
  int? lastLatencyMs;
  String? lastState;

  LogicalSessionItem toItem() => LogicalSessionItem(
    kind: kind,
    protocol: protocol,
    startTime: startTime,
    endTime: endTime,
    label: label,
    subtitle: subtitle,
    eventCount: eventCount,
    bytesUp: bytesUp,
    bytesDown: bytesDown,
    packetCountUp: packetCountUp,
    packetCountDown: packetCountDown,
    lastLatencyMs: lastLatencyMs,
    lastState: lastState,
    domain: domain,
  );
}

const Duration _udpLogicalWindow = Duration(seconds: 3);
const Duration _tcpLogicalWindow = Duration(seconds: 12);
const Duration _dnsLogicalWindow = Duration(seconds: 10);

List<LogicalSessionItem> buildLogicalSessions(List<TrafficEventItem> events) {
  final ordered = [...events]
    ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
  final builders = <String, _LogicalSessionBuilder>{};
  final sessions = <LogicalSessionItem>[];

  String normalizedEndpoints(String left, String right) {
    final pair = [left, right]..sort();
    return '${pair[0]}|${pair[1]}';
  }

  void flushBuilder(String key) {
    final builder = builders.remove(key);
    if (builder != null) sessions.add(builder.toItem());
  }

  for (final event in ordered) {
    if (event.kind == TrafficEventKind.dns) {
      final dns = event.dns!;
      final key = 'dns|${dns.domain}|${dns.queryType}|${dns.dnsServer}';
      final current = builders[key];
      if (current != null &&
          event.timestamp.difference(current.endTime) > _dnsLogicalWindow) {
        flushBuilder(key);
      }

      final builder = builders.putIfAbsent(
        key,
        () => _LogicalSessionBuilder(
          kind: TrafficEventKind.dns,
          protocol: 'DNS',
          startTime: event.timestamp,
          label: dns.domain,
          subtitle: '${dns.queryType} via ${dns.dnsServer}',
          domain: dns.domain,
        ),
      );
      builder.endTime = event.timestamp;
      builder.eventCount += 1;
      builder.packetCountUp += 1;
      builder.lastLatencyMs = dns.latencyMs;
      if (dns.isError) builder.lastState = 'TIMEOUT';
      continue;
    }

    final flow = event.flow!;
    final left = '${flow.srcIp}:${flow.srcPort ?? '-'}';
    final right = '${flow.dstIp}:${flow.dstPort ?? '-'}';
    final baseKey = '${flow.protocol}|${normalizedEndpoints(left, right)}';
    final window = switch (flow.protocol) {
      'UDP' => _udpLogicalWindow,
      'TCP' => _tcpLogicalWindow,
      _ => const Duration(seconds: 6),
    };

    final current = builders[baseKey];
    if (current != null &&
        event.timestamp.difference(current.endTime) > window) {
      flushBuilder(baseKey);
    }

    final domain = event.resolvedDomain;
    final builder = builders.putIfAbsent(
      baseKey,
      () => _LogicalSessionBuilder(
        kind: TrafficEventKind.flow,
        protocol: flow.protocol,
        startTime: event.timestamp,
        label: domain != null && domain.isNotEmpty
            ? domain
            : '$left <-> $right',
        subtitle: '$left <-> $right',
        domain: domain,
      ),
    );

    builder.endTime = event.timestamp;
    builder.eventCount += 1;
    builder.lastLatencyMs = flow.latencyMs ?? builder.lastLatencyMs;
    builder.lastState = flow.sessionState ?? flow.error ?? builder.lastState;
    if (flow.direction == 'in') {
      builder.packetCountDown += 1;
      builder.bytesDown += flow.length;
    } else {
      builder.packetCountUp += 1;
      builder.bytesUp += flow.length;
    }
  }

  for (final key in builders.keys.toList(growable: false)) {
    flushBuilder(key);
  }

  sessions.sort((a, b) => b.endTime.compareTo(a.endTime));
  return sessions;
}

class TrafficEventItem {
  const TrafficEventItem._({
    required this.kind,
    required this.timestamp,
    this.dns,
    this.flow,
    this.resolvedSrcDomain,
    this.resolvedDstDomain,
  });

  factory TrafficEventItem.fromDns(DnsEvent event) => TrafficEventItem._(
    kind: TrafficEventKind.dns,
    timestamp: event.timestamp,
    dns: event,
  );

  factory TrafficEventItem.fromFlow(
    NetworkFlowEvent event, {
    String? resolvedSrcDomain,
    String? resolvedDstDomain,
  }) => TrafficEventItem._(
    kind: TrafficEventKind.flow,
    timestamp: event.timestamp,
    flow: event,
    resolvedSrcDomain: resolvedSrcDomain,
    resolvedDstDomain: resolvedDstDomain,
  );

  final TrafficEventKind kind;
  final DateTime timestamp;
  final DnsEvent? dns;
  final NetworkFlowEvent? flow;
  final String? resolvedSrcDomain;
  final String? resolvedDstDomain;

  String? get resolvedDomain => resolvedDstDomain ?? resolvedSrcDomain;
}

class TrafficDeviceMonitorState {
  const TrafficDeviceMonitorState({
    this.isStarting = false,
    this.isRunning = false,
    this.isPaused = false,
    this.error,
    this.filter = TrafficFilter.all,
    this.directionFilter = TrafficDirectionFilter.all,
    this.captureMode = CaptureMode.fullPacket,
    this.showRelayDebug = false,
    this.searchQuery = '',
    this.events = const [],
    this.diagQueueSize = 0,
    this.diagFlowDropped = 0,
    this.diagActiveRelays = 0,
    this.diagSessionId = 0,
    this.diagMode = 'idle',
    this.diagVpnRunning = false,
    this.diagTunActive = false,
    this.diagTcpRelayDataInEvents = 0,
    this.diagTcpRelayDataOutEvents = 0,
    this.diagTcpRelayDataInBytes = 0,
    this.diagTcpRelayDataOutBytes = 0,
    this.diagTcpRelayReadTimeouts = 0,
    this.diagTcpRelayReadEof = 0,
    this.diagTcpRelayReadErrors = 0,
  });

  final bool isStarting;
  final bool isRunning;
  final bool isPaused;
  final String? error;
  final TrafficFilter filter;
  final TrafficDirectionFilter directionFilter;
  final CaptureMode captureMode;
  final bool showRelayDebug;
  final String searchQuery;
  final List<TrafficEventItem> events;
  final int diagQueueSize;
  final int diagFlowDropped;
  final int diagActiveRelays;
  final int diagTcpRelayDataInEvents;
  final int diagTcpRelayDataOutEvents;
  final int diagTcpRelayDataInBytes;
  final int diagTcpRelayDataOutBytes;
  final int diagTcpRelayReadTimeouts;
  final int diagTcpRelayReadEof;
  final int diagTcpRelayReadErrors;
  final int diagSessionId;
  final String diagMode;
  final bool diagVpnRunning;
  final bool diagTunActive;

  TrafficDeviceMonitorState copyWith({
    bool? isStarting,
    bool? isRunning,
    bool? isPaused,
    String? error,
    bool clearError = false,
    TrafficFilter? filter,
    TrafficDirectionFilter? directionFilter,
    CaptureMode? captureMode,
    bool? showRelayDebug,
    String? searchQuery,
    List<TrafficEventItem>? events,
    int? diagQueueSize,
    int? diagFlowDropped,
    int? diagActiveRelays,
    int? diagTcpRelayDataInEvents,
    int? diagTcpRelayDataOutEvents,
    int? diagTcpRelayDataInBytes,
    int? diagTcpRelayDataOutBytes,
    int? diagTcpRelayReadTimeouts,
    int? diagTcpRelayReadEof,
    int? diagTcpRelayReadErrors,
    int? diagSessionId,
    String? diagMode,
    bool? diagVpnRunning,
    bool? diagTunActive,
  }) {
    return TrafficDeviceMonitorState(
      isStarting: isStarting ?? this.isStarting,
      isRunning: isRunning ?? this.isRunning,
      isPaused: isPaused ?? this.isPaused,
      error: clearError ? null : (error ?? this.error),
      filter: filter ?? this.filter,
      directionFilter: directionFilter ?? this.directionFilter,
      captureMode: captureMode ?? this.captureMode,
      showRelayDebug: showRelayDebug ?? this.showRelayDebug,
      searchQuery: searchQuery ?? this.searchQuery,
      events: events ?? this.events,
      diagQueueSize: diagQueueSize ?? this.diagQueueSize,
      diagFlowDropped: diagFlowDropped ?? this.diagFlowDropped,
      diagActiveRelays: diagActiveRelays ?? this.diagActiveRelays,
      diagTcpRelayDataInEvents:
          diagTcpRelayDataInEvents ?? this.diagTcpRelayDataInEvents,
      diagTcpRelayDataOutEvents:
          diagTcpRelayDataOutEvents ?? this.diagTcpRelayDataOutEvents,
      diagTcpRelayDataInBytes:
          diagTcpRelayDataInBytes ?? this.diagTcpRelayDataInBytes,
      diagTcpRelayDataOutBytes:
          diagTcpRelayDataOutBytes ?? this.diagTcpRelayDataOutBytes,
      diagTcpRelayReadTimeouts:
          diagTcpRelayReadTimeouts ?? this.diagTcpRelayReadTimeouts,
      diagTcpRelayReadEof: diagTcpRelayReadEof ?? this.diagTcpRelayReadEof,
      diagTcpRelayReadErrors:
          diagTcpRelayReadErrors ?? this.diagTcpRelayReadErrors,
      diagSessionId: diagSessionId ?? this.diagSessionId,
      diagMode: diagMode ?? this.diagMode,
      diagVpnRunning: diagVpnRunning ?? this.diagVpnRunning,
      diagTunActive: diagTunActive ?? this.diagTunActive,
    );
  }
}

class TrafficDeviceMonitorNotifier
    extends StateNotifier<TrafficDeviceMonitorState> {
  TrafficDeviceMonitorNotifier() : super(const TrafficDeviceMonitorState()) {
    VpnBridge.bindCaptureStop(_stopFromPreemption);
  }

  StreamSubscription<VpnScanResult>? _sub;
  final Map<String, String> _domainByIp = <String, String>{};
  final Set<String> _reverseDnsInFlight = <String>{};
  final Set<String> _reverseDnsMisses = <String>{};
  final Set<String> _deviceIps = <String>{'10.99.99.2', 'fd00:1:fd00:1::1'};
  // TCP flow events are upserted by 5-tuple key so each connection shows
  // as a single live entry instead of flooding the list with RELAY_METRICS.
  final Map<String, TrafficEventItem> _tcpFlowByKey = {};
  // DNS + UDP + ICMP events kept in chronological order.
  final List<TrafficEventItem> _otherEvents = [];
  Timer? _safetyStopTimer;
  Timer? _rebuildTimer;

  static const int _maxOtherEvents = 4000;
  static const Duration _maxCaptureSession = Duration(minutes: 5);
  static const Duration _rebuildDebounce = Duration(milliseconds: 120);

  void _armSafetyStopTimer() {
    _safetyStopTimer?.cancel();
    _safetyStopTimer = Timer(_maxCaptureSession, () {
      unawaited(_stopForSafetyTimeout());
    });
  }

  void _cancelSafetyStopTimer() {
    _safetyStopTimer?.cancel();
    _safetyStopTimer = null;
  }

  Future<void> _stopForSafetyTimeout() async {
    if (!state.isRunning && !state.isStarting) return;
    await stop();
    state = state.copyWith(
      error:
          'Traffic Monitor arrestato automaticamente dopo 5 minuti per ridurre lag e consumo.',
    );
  }

  Future<void> stopForBackground() async {
    if (!state.isRunning && !state.isStarting) return;
    await stop();
    state = state.copyWith(
      error:
          'Traffic Monitor arrestato automaticamente perche l\'app non era in primo piano.',
    );
  }

  Future<void> _stopFromPreemption() async {
    _cancelSafetyStopTimer();
    await _sub?.cancel();
    _sub = null;
    VpnBridge.releaseMode(VpnMode.capture);
    state = state.copyWith(
      isStarting: false,
      isRunning: false,
      isPaused: false,
    );
  }

  Future<VpnMode?> start() async {
    if (state.isRunning || state.isStarting) return null;

    final preemptedMode = await VpnBridge.preemptForStart(VpnMode.capture);
    VpnBridge.claimMode(VpnMode.capture);

    state = state.copyWith(isStarting: true, clearError: true);

    final hasPermission = await VpnBridge.hasPermission();
    if (!hasPermission) {
      final granted = await VpnBridge.requestPermission();
      if (!granted) {
        VpnBridge.releaseMode(VpnMode.capture);
        state = state.copyWith(
          isStarting: false,
          isRunning: false,
          error: 'VPN permission denied.',
        );
        return preemptedMode;
      }
    }

    await _sub?.cancel();
    _sub = VpnBridge.startCapture(mode: 'full').listen(
      _handleResult,
      onError: (Object e) {
        _cancelSafetyStopTimer();
        VpnBridge.releaseMode(VpnMode.capture);
        state = state.copyWith(
          isStarting: false,
          isRunning: false,
          error: 'Capture stream error: $e',
        );
      },
      onDone: () {
        _cancelSafetyStopTimer();
        VpnBridge.releaseMode(VpnMode.capture);
        state = state.copyWith(isStarting: false, isRunning: false);
      },
    );
    _armSafetyStopTimer();

    return preemptedMode;
  }

  Future<void> stop() async {
    _cancelSafetyStopTimer();
    await _sub?.cancel();
    _sub = null;
    VpnBridge.releaseMode(VpnMode.capture);
    await VpnBridge.stopCapture();
    state = state.copyWith(
      isStarting: false,
      isRunning: false,
      isPaused: false,
    );
  }

  void togglePause() {
    if (!state.isRunning) return;
    state = state.copyWith(isPaused: !state.isPaused);
  }

  // Expose DNS map for stats resolution.
  Map<String, String> get domainByIp => Map.unmodifiable(_domainByIp);
  Set<String> get deviceIps => Set.unmodifiable(_deviceIps);

  void clearEvents() {
    _rebuildTimer?.cancel();
    _domainByIp.clear();
    _reverseDnsInFlight.clear();
    _reverseDnsMisses.clear();
    _deviceIps
      ..clear()
      ..add('10.99.99.2')
      ..add('fd00:1:fd00:1::1');
    _tcpFlowByKey.clear();
    _otherEvents.clear();
    state = state.copyWith(events: const []);
  }

  void setFilter(TrafficFilter filter) {
    state = state.copyWith(filter: filter);
  }

  void setDirectionFilter(TrafficDirectionFilter filter) {
    state = state.copyWith(directionFilter: filter);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query.trim());
  }

  void setRelayDebugVisible(bool value) {
    state = state.copyWith(showRelayDebug: value);
  }

  List<TrafficEventItem> visibleEvents() {
    return _filteredWireEvents();
  }

  List<TrafficEventItem> relayDebugEvents() {
    final q = state.searchQuery.toLowerCase();

    bool searchMatch(TrafficEventItem e) {
      if (q.isEmpty) return true;
      if (e.kind == TrafficEventKind.dns) {
        final d = e.dns!;
        final joinedAnswers = d.answers.join(' ').toLowerCase();
        return d.domain.toLowerCase().contains(q) ||
            d.dnsServer.toLowerCase().contains(q) ||
            d.queryType.toLowerCase().contains(q) ||
            joinedAnswers.contains(q);
      }
      final f = e.flow!;
      return f.protocol.toLowerCase().contains(q) ||
          f.srcIp.toLowerCase().contains(q) ||
          f.dstIp.toLowerCase().contains(q) ||
          (f.srcPort?.toString().contains(q) ?? false) ||
          (f.dstPort?.toString().contains(q) ?? false) ||
          ((f.sessionState ?? '').toLowerCase().contains(q)) ||
          ((f.direction ?? '').toLowerCase().contains(q)) ||
          ((f.error ?? '').toLowerCase().contains(q)) ||
          (f.tcpFlags?.toLowerCase().contains(q) ?? false);
    }

    return state.events
        .where((e) => _isRelayEvent(e) && searchMatch(e))
        .toList();
  }

  List<TrafficEventItem> _filteredWireEvents() {
    final q = state.searchQuery.toLowerCase();

    bool filterMatch(TrafficEventItem e) {
      switch (state.filter) {
        case TrafficFilter.all:
          return true;
        case TrafficFilter.dns:
          return e.kind == TrafficEventKind.dns;
        case TrafficFilter.dnsErrors:
          return e.kind == TrafficEventKind.dns && (e.dns?.isError ?? false);
        case TrafficFilter.tcp:
          return e.kind == TrafficEventKind.flow && (e.flow?.protocol == 'TCP');
        case TrafficFilter.tcpData:
          return e.kind == TrafficEventKind.flow &&
              (e.flow?.protocol == 'TCP') &&
              ((e.flow?.effectivePayloadLength ?? 0) > 0);
        case TrafficFilter.tcpCtrl:
          return e.kind == TrafficEventKind.flow &&
              (e.flow?.protocol == 'TCP') &&
              ((e.flow?.effectivePayloadLength ?? 0) == 0);
        case TrafficFilter.udp:
          return e.kind == TrafficEventKind.flow && (e.flow?.protocol == 'UDP');
        case TrafficFilter.icmp:
          return e.kind == TrafficEventKind.flow &&
              (e.flow?.protocol == 'ICMP');
      }
    }

    bool directionMatch(TrafficEventItem e) {
      if (e.kind != TrafficEventKind.flow) {
        return state.directionFilter == TrafficDirectionFilter.all;
      }
      final dir = _effectiveDirection(e.flow!);
      switch (state.directionFilter) {
        case TrafficDirectionFilter.all:
          return true;
        case TrafficDirectionFilter.out:
          return dir == 'out';
        case TrafficDirectionFilter.inb:
          return dir == 'in';
      }
    }

    bool searchMatch(TrafficEventItem e) {
      if (q.isEmpty) return true;
      if (e.kind == TrafficEventKind.dns) {
        final d = e.dns!;
        final joinedAnswers = d.answers.join(' ').toLowerCase();
        return d.domain.toLowerCase().contains(q) ||
            d.dnsServer.toLowerCase().contains(q) ||
            d.queryType.toLowerCase().contains(q) ||
            joinedAnswers.contains(q);
      }
      final f = e.flow!;
      return f.protocol.toLowerCase().contains(q) ||
          f.srcIp.toLowerCase().contains(q) ||
          f.dstIp.toLowerCase().contains(q) ||
          (f.srcPort?.toString().contains(q) ?? false) ||
          (f.dstPort?.toString().contains(q) ?? false) ||
          ((f.sessionState ?? '').toLowerCase().contains(q)) ||
          ((f.direction ?? '').toLowerCase().contains(q)) ||
          ((f.error ?? '').toLowerCase().contains(q)) ||
          (f.tcpFlags?.toLowerCase().contains(q) ?? false);
    }

    return state.events
        .where(
          (e) =>
              !_isRelayEvent(e) &&
              filterMatch(e) &&
              directionMatch(e) &&
              searchMatch(e),
        )
        .toList();
  }

  Future<void> exportJson(List<TrafficEventItem> events) async {
    final payload = events.map((e) {
      if (e.kind == TrafficEventKind.dns) {
        final d = e.dns!;
        return {
          'kind': 'dns',
          'timestamp': d.timestamp.toIso8601String(),
          'domain': d.domain,
          'queryType': d.queryType,
          'answers': d.answers,
          'dnsServer': d.dnsServer,
          'queryHex': d.queryHex,
          'answerHex': d.answerHex,
          'latencyMs': d.latencyMs,
          'isError': d.isError,
        };
      }
      final f = e.flow!;
      return {
        'kind': 'flow',
        'timestamp': f.timestamp.toIso8601String(),
        'protocol': f.protocol,
        'srcIp': f.srcIp,
        'srcPort': f.srcPort,
        'dstIp': f.dstIp,
        'dstPort': f.dstPort,
        'resolvedDomain': e.resolvedDomain,
        'sessionState': f.sessionState,
        'direction': f.direction,
        'latencyMs': f.latencyMs,
        'error': f.error,
        'tcpFlags': f.tcpFlags,
        'payloadHex': f.payloadHex,
        'payloadLength': f.effectivePayloadLength,
        'len': f.length,
      };
    }).toList();

    final dir = await getTemporaryDirectory();
    final ts = DateTime.now().millisecondsSinceEpoch;
    final file = File('${dir.path}/ghostscan_traffic_$ts.json');
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(payload),
    );

    await Share.shareXFiles([
      XFile(file.path),
    ], text: 'GhostScan Traffic Device Monitor export');
  }

  Future<void> exportCsv(List<TrafficEventItem> events) async {
    final b = StringBuffer();
    b.writeln(
      'kind,timestamp,protocol_or_qtype,src,dst,detail,length,latency_ms,error',
    );

    String esc(String v) => '"${v.replaceAll('"', '""')}"';

    for (final e in events) {
      if (e.kind == TrafficEventKind.dns) {
        final d = e.dns!;
        b.writeln(
          [
            'dns',
            esc(d.timestamp.toIso8601String()),
            esc(d.queryType),
            esc(d.domain),
            esc(d.dnsServer),
            esc(d.answers.join('; ')),
            esc(
              [
                if (d.queryHex.isNotEmpty) 'qhex=${d.queryHex}',
                if (d.answerHex.isNotEmpty) 'ahex=${d.answerHex}',
              ].join(' | '),
            ),
            d.latencyMs,
            d.isError ? 1 : 0,
          ].join(','),
        );
      } else {
        final f = e.flow!;
        b.writeln(
          [
            'flow',
            esc(f.timestamp.toIso8601String()),
            esc(f.protocol),
            esc('${f.srcIp}:${f.srcPort ?? '-'}'),
            esc('${f.dstIp}:${f.dstPort ?? '-'}'),
            esc(
              [
                if ((e.resolvedDomain ?? '').isNotEmpty)
                  'domain=${e.resolvedDomain}',
                if ((f.tcpFlags ?? '').isNotEmpty) f.tcpFlags!,
                if ((f.sessionState ?? '').isNotEmpty)
                  'state=${f.sessionState}',
                if ((f.direction ?? '').isNotEmpty) 'dir=${f.direction}',
                if ((f.latencyMs?.toString() ?? '').isNotEmpty)
                  'lat=${f.latencyMs}ms',
                if ((f.error ?? '').isNotEmpty) 'err=${f.error}',
                if ((f.payloadHex ?? '').isNotEmpty) 'hex=${f.payloadHex}',
                'payloadLen=${f.effectivePayloadLength}',
              ].join(' | '),
            ),
            f.length,
            '',
            0,
          ].join(','),
        );
      }
    }

    final dir = await getTemporaryDirectory();
    final ts = DateTime.now().millisecondsSinceEpoch;
    final file = File('${dir.path}/ghostscan_traffic_$ts.csv');
    await file.writeAsString(b.toString());

    await Share.shareXFiles([
      XFile(file.path),
    ], text: 'GhostScan Traffic Device Monitor export');
  }

  void _handleResult(VpnScanResult result) {
    switch (result.type) {
      case VpnResultType.captureStarted:
        state = state.copyWith(
          isStarting: false,
          isRunning: true,
          clearError: true,
        );
      case VpnResultType.captureStopped:
        state = state.copyWith(isStarting: false, isRunning: false);
      case VpnResultType.captureError:
      case VpnResultType.error:
        state = state.copyWith(
          isStarting: false,
          isRunning: false,
          error: result.errorMessage ?? 'Capture failed',
        );
      case VpnResultType.dns:
        if (!state.isPaused) {
          final dns = DnsEvent.fromVpnResult(result);
          _rememberDnsMapping(dns);
          _appendOther(TrafficEventItem.fromDns(dns));
        }
      case VpnResultType.flow:
        if (!state.isPaused) {
          final flow = NetworkFlowEvent.fromVpnResult(result);

          _trackDeviceIps(flow);
          _maybeResolveReverseDns(flow.srcIp);
          _maybeResolveReverseDns(flow.dstIp);
          final item = TrafficEventItem.fromFlow(
            flow,
            resolvedSrcDomain: _domainByIp[flow.srcIp],
            resolvedDstDomain: _domainByIp[flow.dstIp],
          );
          if (flow.protocol.toUpperCase() == 'TCP') {
            // Keep latest TCP view by endpoint + class + direction, so
            // inbound DATA is not overwritten by later CTRL teardown events.
            final tcpClass = flow.effectivePayloadLength > 0 ? 'DATA' : 'CTRL';
            final dir = _effectiveDirection(flow);
            final key =
                '${flow.srcIp}:${flow.srcPort}->${flow.dstIp}:${flow.dstPort}|$tcpClass|$dir';
            final existing = _tcpFlowByKey[key];
            if (!(_isRelayEvent(item) &&
                existing != null &&
                !_isRelayEvent(existing) &&
                !state.showRelayDebug)) {
              _tcpFlowByKey[key] = item;
            }
            _scheduleRebuild();
          } else {
            _appendOther(item);
          }
        }
      case VpnResultType.diag:
        state = state.copyWith(
          diagQueueSize: int.tryParse(result.data['queueSize'] ?? '0') ?? 0,
          diagFlowDropped: int.tryParse(result.data['flowDropped'] ?? '0') ?? 0,
          diagActiveRelays:
              int.tryParse(result.data['activeRelays'] ?? '0') ?? 0,
          diagTcpRelayDataInEvents:
              int.tryParse(result.data['tcpRelayDataInEvents'] ?? '0') ?? 0,
          diagTcpRelayDataOutEvents:
              int.tryParse(result.data['tcpRelayDataOutEvents'] ?? '0') ?? 0,
          diagTcpRelayDataInBytes:
              int.tryParse(result.data['tcpRelayDataInBytes'] ?? '0') ?? 0,
          diagTcpRelayDataOutBytes:
              int.tryParse(result.data['tcpRelayDataOutBytes'] ?? '0') ?? 0,
          diagTcpRelayReadTimeouts:
              int.tryParse(result.data['tcpRelayReadTimeouts'] ?? '0') ?? 0,
          diagTcpRelayReadEof:
              int.tryParse(result.data['tcpRelayReadEof'] ?? '0') ?? 0,
          diagTcpRelayReadErrors:
              int.tryParse(result.data['tcpRelayReadErrors'] ?? '0') ?? 0,
          diagSessionId: int.tryParse(result.data['sessionId'] ?? '0') ?? 0,
          diagMode: result.data['mode'] ?? 'unknown',
          diagVpnRunning: (result.data['running'] ?? 'false') == 'true',
          diagTunActive: (result.data['tunActive'] ?? 'false') == 'true',
        );
      default:
        // Ignore discovery-only event types in this screen.
        break;
    }
  }

  void _appendOther(TrafficEventItem item) {
    _otherEvents.add(item);
    if (_otherEvents.length > _maxOtherEvents) {
      _otherEvents.removeRange(0, _otherEvents.length - _maxOtherEvents);
    }
    _scheduleRebuild();
  }

  void _scheduleRebuild({bool immediate = false}) {
    if (immediate) {
      _rebuildTimer?.cancel();
      _rebuildTimer = null;
      _rebuildEvents();
      return;
    }
    if (_rebuildTimer != null) return;
    _rebuildTimer = Timer(_rebuildDebounce, () {
      _rebuildTimer = null;
      _rebuildEvents();
    });
  }

  void _rebuildEvents() {
    TrafficEventItem enrichDomains(TrafficEventItem item) {
      final flow = item.flow;
      if (flow == null) return item;
      return TrafficEventItem.fromFlow(
        flow,
        resolvedSrcDomain: _domainByIp[flow.srcIp],
        resolvedDstDomain: _domainByIp[flow.dstIp],
      );
    }

    // Merge chronologically: DNS/UDP/ICMP list + one-entry-per-TCP-connection.
    final combined = [
      ..._otherEvents.map(enrichDomains),
      ..._tcpFlowByKey.values.map(enrichDomains),
    ]..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    state = state.copyWith(events: combined);
  }

  void _rememberDnsMapping(DnsEvent dns) {
    if (dns.domain.isEmpty || dns.answers.isEmpty) return;
    for (final answer in dns.answers) {
      if (answer.isEmpty || answer.startsWith('→')) continue;
      if (_isDeviceIp(answer)) continue;
      _domainByIp[answer] = dns.domain;
    }
    if (_domainByIp.length > 800) {
      final toRemove = _domainByIp.length - 800;
      final keys = _domainByIp.keys.take(toRemove).toList(growable: false);
      for (final key in keys) {
        _domainByIp.remove(key);
      }
    }
  }

  void _maybeResolveReverseDns(String ip) {
    if (ip.isEmpty || _domainByIp.containsKey(ip) || _isDeviceIp(ip)) return;
    if (_reverseDnsInFlight.contains(ip) || _reverseDnsMisses.contains(ip)) {
      return;
    }
    unawaited(_resolveReverseDns(ip));
  }

  Future<void> _resolveReverseDns(String ip) async {
    if (_isDeviceIp(ip)) return;
    final parsed = InternetAddress.tryParse(ip);
    if (parsed == null) return;

    _reverseDnsInFlight.add(ip);
    try {
      // PTR lookup fallback when no DNS A/AAAA mapping was observed in capture.
      final reversed = await parsed.reverse();
      final host = reversed.host.trim();
      if (host.isNotEmpty && host != ip && !_domainByIp.containsKey(ip)) {
        _domainByIp[ip] = host;
        _scheduleRebuild();
        return;
      }
      _reverseDnsMisses.add(ip);
    } catch (_) {
      _reverseDnsMisses.add(ip);
    } finally {
      _reverseDnsInFlight.remove(ip);
      if (_reverseDnsMisses.length > 2000) {
        final excess = _reverseDnsMisses.length - 2000;
        _reverseDnsMisses.removeAll(
          _reverseDnsMisses.take(excess).toList(growable: false),
        );
      }
    }
  }

  bool _isRelayEvent(TrafficEventItem item) {
    final flow = item.flow;
    if (flow == null) return false;
    final stateText = flow.sessionState ?? '';
    return stateText.startsWith('RELAY_') && stateText != 'RELAY_DATA';
  }

  String _effectiveDirection(NetworkFlowEvent flow) {
    final direct = (flow.direction ?? '').trim().toLowerCase();
    if (direct == 'in' || direct == 'out') return direct;
    // Keep unknown when native does not provide explicit direction.
    return 'na';
  }

  void _trackDeviceIps(NetworkFlowEvent flow) {
    String? candidate;
    if (flow.direction == 'out') {
      candidate = flow.srcIp;
    } else if (flow.direction == 'in') {
      candidate = flow.dstIp;
    }

    if (candidate == null || candidate.isEmpty) return;
    _deviceIps.add(candidate);
    // Never show reverse-resolved hostnames for local device addresses.
    _domainByIp.remove(candidate);
  }

  bool _isDeviceIp(String ip) =>
      _deviceIps.contains(ip) || ip == '10.99.99.2' || ip == 'fd00:1:fd00:1::1';

  @override
  void dispose() {
    _rebuildTimer?.cancel();
    VpnBridge.bindCaptureStop(null);
    _cancelSafetyStopTimer();
    VpnBridge.releaseMode(VpnMode.capture);
    unawaited(_sub?.cancel());
    unawaited(VpnBridge.stopCapture());
    super.dispose();
  }
}

final trafficDeviceMonitorProvider =
    StateNotifierProvider.autoDispose<
      TrafficDeviceMonitorNotifier,
      TrafficDeviceMonitorState
    >((_) => TrafficDeviceMonitorNotifier());

class TrafficDeviceMonitorScreen extends ConsumerStatefulWidget {
  const TrafficDeviceMonitorScreen({super.key});

  @override
  ConsumerState<TrafficDeviceMonitorScreen> createState() =>
      _TrafficDeviceMonitorScreenState();
}

class _TrafficDeviceMonitorScreenState
    extends ConsumerState<TrafficDeviceMonitorScreen>
    with WidgetsBindingObserver {
  final _searchCtrl = TextEditingController();
  TrafficViewMode _viewMode = TrafficViewMode.raw;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(
        ref.read(trafficDeviceMonitorProvider.notifier).stopForBackground(),
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trafficDeviceMonitorProvider);
    final notifier = ref.read(trafficDeviceMonitorProvider.notifier);
    final visibleEvents = notifier.visibleEvents();
    final relayEvents = state.showRelayDebug
        ? notifier.relayDebugEvents()
        : const <TrafficEventItem>[];
    final logicalSessions = _visibleLogicalSessions(visibleEvents, state);
    // Stats always reflect ALL events, independent of the active filter/search.
    final stats = _TrafficStats.from(
      state.events,
      notifier.domainByIp,
      notifier.deviceIps,
    );

    return Scaffold(
      backgroundColor: CyberpunkColors.background,
      appBar: AppBar(
        title: const Text('TRAFFIC DEVICE MONITOR'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => context.pop(),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _HeaderCard(
                  isRunning: state.isRunning,
                  isStarting: state.isStarting,
                  isPaused: state.isPaused,
                  showRelayDebug: state.showRelayDebug,
                  diagQueueSize: state.diagQueueSize,
                  diagFlowDropped: state.diagFlowDropped,
                  diagActiveRelays: state.diagActiveRelays,
                  diagTcpRelayDataInEvents: state.diagTcpRelayDataInEvents,
                  diagTcpRelayDataOutEvents: state.diagTcpRelayDataOutEvents,
                  diagTcpRelayDataInBytes: state.diagTcpRelayDataInBytes,
                  diagTcpRelayDataOutBytes: state.diagTcpRelayDataOutBytes,
                  diagTcpRelayReadTimeouts: state.diagTcpRelayReadTimeouts,
                  diagTcpRelayReadEof: state.diagTcpRelayReadEof,
                  diagTcpRelayReadErrors: state.diagTcpRelayReadErrors,
                  diagSessionId: state.diagSessionId,
                  diagMode: state.diagMode,
                  diagVpnRunning: state.diagVpnRunning,
                  diagTunActive: state.diagTunActive,
                  onStartStop: () {
                    if (state.isRunning) {
                      notifier.stop();
                    } else {
                      unawaited(() async {
                        final preempted = await notifier.start();
                        if (!context.mounted) return;
                        if (preempted == VpnMode.discovery) {
                          _showVpnPreemptedSnack(
                            context,
                            stoppedLabel: 'LAN Scan VPN',
                          );
                        }
                      }());
                    }
                  },
                  onPauseResume: notifier.togglePause,
                  onClear: notifier.clearEvents,
                  onRelayDebugChanged: notifier.setRelayDebugVisible,
                  onExportJson: () => notifier.exportJson(visibleEvents),
                  onExportCsv: () => notifier.exportCsv(visibleEvents),
                ).animate().fadeIn(),
                const SizedBox(height: 12),

                _StatsSection(stats: stats).animate().fadeIn(delay: 60.ms),
                const SizedBox(height: 12),

                SegmentedButton<TrafficViewMode>(
                  segments: const [
                    ButtonSegment<TrafficViewMode>(
                      value: TrafficViewMode.raw,
                      icon: Icon(Icons.list_alt, size: 16),
                      label: Text('Raw Events'),
                    ),
                    ButtonSegment<TrafficViewMode>(
                      value: TrafficViewMode.logical,
                      icon: Icon(Icons.merge_type, size: 16),
                      label: Text('Logical Sessions'),
                    ),
                  ],
                  selected: {_viewMode},
                  onSelectionChanged: (selection) {
                    if (selection.isNotEmpty) {
                      setState(() {
                        _viewMode = selection.first;
                      });
                    }
                  },
                ).animate().fadeIn(delay: 80.ms),
                const SizedBox(height: 12),

                TextField(
                  controller: _searchCtrl,
                  onChanged: notifier.setSearchQuery,
                  style: const TextStyle(
                    fontFamily: 'JetBrainsMono',
                    fontSize: 13,
                    color: CyberpunkColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search domain, IP, port, protocol...',
                    prefixIcon: const Icon(Icons.search, size: 18),
                    suffixIcon: _searchCtrl.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close, size: 16),
                            onPressed: () {
                              _searchCtrl.clear();
                              notifier.setSearchQuery('');
                              setState(() {});
                            },
                          ),
                  ),
                ).animate().fadeIn(delay: 100.ms),
                const SizedBox(height: 10),

                _FilterChips(
                  selected: state.filter,
                  onSelected: notifier.setFilter,
                ).animate().fadeIn(delay: 120.ms),

                const SizedBox(height: 8),

                _DirectionFilterChips(
                  selected: state.directionFilter,
                  onSelected: notifier.setDirectionFilter,
                ).animate().fadeIn(delay: 130.ms),

                const SizedBox(height: 14),

                if (state.error != null)
                  _ErrorCard(message: state.error!).animate().fadeIn(),

                if (_viewMode == TrafficViewMode.raw && visibleEvents.isEmpty)
                  _EmptyState(
                    isRunning: state.isRunning,
                    isPaused: state.isPaused,
                  ).animate().fadeIn(),

                if (_viewMode == TrafficViewMode.logical &&
                    logicalSessions.isEmpty)
                  _LogicalEmptyState(
                    isRunning: state.isRunning,
                    isPaused: state.isPaused,
                  ).animate().fadeIn(),

                if (_viewMode == TrafficViewMode.raw &&
                    state.showRelayDebug &&
                    relayEvents.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'RELAY DEBUG EVENTS',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      letterSpacing: 1.3,
                      color: CyberpunkColors.warning,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ...relayEvents.reversed.map(
                    (e) => _EventTile(
                      item: e,
                      domainByIp: notifier.domainByIp,
                      deviceIps: notifier.deviceIps,
                      onTap: () => _showEventDetails(context, e),
                    ).animate().fadeIn(duration: 140.ms),
                  ),
                  const SizedBox(height: 8),
                ],

                ...switch (_viewMode) {
                  TrafficViewMode.raw => visibleEvents.reversed.map(
                    (e) => _EventTile(
                      item: e,
                      domainByIp: notifier.domainByIp,
                      deviceIps: notifier.deviceIps,
                      onTap: () => _showEventDetails(context, e),
                    ).animate().fadeIn(duration: 160.ms),
                  ),
                  TrafficViewMode.logical => logicalSessions.map(
                    (session) => _LogicalSessionTile(
                      session: session,
                      onTap: () => _showLogicalSessionDetails(context, session),
                    ).animate().fadeIn(duration: 160.ms),
                  ),
                },
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showEventDetails(
    BuildContext context,
    TrafficEventItem event,
  ) async {
    final data = _eventToMap(event);
    final pretty = const JsonEncoder.withIndent('  ').convert(data);
    final packetHex = _eventHexPayload(event);
    final hexDump = packetHex.isNotEmpty
        ? PacketParser.formatHexDump(packetHex)
        : '';
    final ascii = packetHex.isNotEmpty
        ? PacketParser.hexToAscii(packetHex)
        : '';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: CyberpunkColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Text(
                    'Event Details',
                    style: Theme.of(ctx).textTheme.titleMedium,
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Copy JSON',
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: pretty));
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(content: Text('Details copied')),
                        );
                      }
                    },
                    icon: const Icon(Icons.copy_all, size: 18),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (packetHex.isNotEmpty) ...[
                Text(
                  'Packet Hex Dump',
                  style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                    color: CyberpunkColors.primary,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 6),
                _MonoPanel(text: hexDump),
                const SizedBox(height: 10),
                Text(
                  'ASCII View',
                  style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                    color: CyberpunkColors.secondary,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 6),
                _MonoPanel(text: ascii),
                const SizedBox(height: 10),
              ],
              if (event.kind == TrafficEventKind.flow &&
                  event.flow!.protocol == 'TCP' &&
                  event.flow!.effectivePayloadLength == 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    'TCP control packet (SYN/ACK/FIN/keepalive): no application payload, quindi HEX/ASCII puo essere vuoto.',
                    style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                      color: CyberpunkColors.warning,
                    ),
                  ),
                ),
              Text(
                'Structured Fields',
                style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                  color: CyberpunkColors.textSecondary,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 6),
              Flexible(
                child: SingleChildScrollView(
                  child: SelectableText(
                    pretty,
                    style: const TextStyle(
                      fontFamily: 'JetBrainsMono',
                      fontSize: 11,
                      color: CyberpunkColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<LogicalSessionItem> _visibleLogicalSessions(
    List<TrafficEventItem> filteredRawEvents,
    TrafficDeviceMonitorState state,
  ) {
    final q = state.searchQuery.toLowerCase();
    return buildLogicalSessions(filteredRawEvents)
        .where((session) {
          if (q.isEmpty) return true;
          return session.protocol.toLowerCase().contains(q) ||
              session.label.toLowerCase().contains(q) ||
              session.subtitle.toLowerCase().contains(q) ||
              (session.domain ?? '').toLowerCase().contains(q) ||
              (session.lastState ?? '').toLowerCase().contains(q);
        })
        .toList(growable: false);
  }

  Future<void> _showLogicalSessionDetails(
    BuildContext context,
    LogicalSessionItem session,
  ) async {
    final pretty = const JsonEncoder.withIndent('  ').convert(session.toMap());

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: CyberpunkColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Text(
                    'Logical Session',
                    style: Theme.of(ctx).textTheme.titleMedium,
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Copy JSON',
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: pretty));
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(content: Text('Details copied')),
                        );
                      }
                    },
                    icon: const Icon(Icons.copy_all, size: 18),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Flexible(
                child: SingleChildScrollView(
                  child: SelectableText(
                    pretty,
                    style: const TextStyle(
                      fontFamily: 'JetBrainsMono',
                      fontSize: 11,
                      color: CyberpunkColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Map<String, Object?> _eventToMap(TrafficEventItem event) {
    if (event.kind == TrafficEventKind.dns) {
      final d = event.dns!;
      return {
        'kind': 'dns',
        'timestamp': d.timestamp.toIso8601String(),
        'domain': d.domain,
        'queryType': d.queryType,
        'answers': d.answers,
        'dnsServer': d.dnsServer,
        'queryHex': d.queryHex,
        'answerHex': d.answerHex,
        'latencyMs': d.latencyMs,
        'isError': d.isError,
      };
    }

    final f = event.flow!;
    return {
      'kind': 'flow',
      'timestamp': f.timestamp.toIso8601String(),
      'protocol': f.protocol,
      'srcIp': f.srcIp,
      'srcPort': f.srcPort,
      'dstIp': f.dstIp,
      'dstPort': f.dstPort,
      'resolvedSrcDomain': event.resolvedSrcDomain,
      'resolvedDstDomain': event.resolvedDstDomain,
      'sessionState': f.sessionState,
      'direction': f.direction,
      'latencyMs': f.latencyMs,
      'error': f.error,
      'tcpFlags': f.tcpFlags,
      'payloadHex': f.payloadHex,
      'payloadLength': f.effectivePayloadLength,
      'len': f.length,
    };
  }

  String _eventHexPayload(TrafficEventItem event) {
    if (event.kind == TrafficEventKind.dns) {
      final d = event.dns!;
      if (d.answerHex.isNotEmpty) return d.answerHex;
      return d.queryHex;
    }
    return event.flow?.payloadHex ?? '';
  }
}

class _MonoPanel extends StatelessWidget {
  const _MonoPanel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxHeight: 180),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: CyberpunkColors.surfaceVariant,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: CyberpunkColors.border),
      ),
      child: SingleChildScrollView(
        child: SelectableText(
          text.isEmpty ? '-' : text,
          style: const TextStyle(
            fontFamily: 'JetBrainsMono',
            fontSize: 11,
            color: CyberpunkColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.isRunning,
    required this.isStarting,
    required this.isPaused,
    required this.showRelayDebug,
    required this.diagQueueSize,
    required this.diagFlowDropped,
    required this.diagActiveRelays,
    required this.diagTcpRelayDataInEvents,
    required this.diagTcpRelayDataOutEvents,
    required this.diagTcpRelayDataInBytes,
    required this.diagTcpRelayDataOutBytes,
    required this.diagTcpRelayReadTimeouts,
    required this.diagTcpRelayReadEof,
    required this.diagTcpRelayReadErrors,
    required this.diagSessionId,
    required this.diagMode,
    required this.diagVpnRunning,
    required this.diagTunActive,
    required this.onStartStop,
    required this.onPauseResume,
    required this.onClear,
    required this.onRelayDebugChanged,
    required this.onExportJson,
    required this.onExportCsv,
  });

  final bool isRunning;
  final bool isStarting;
  final bool isPaused;
  final bool showRelayDebug;
  final int diagQueueSize;
  final int diagFlowDropped;
  final int diagActiveRelays;
  final int diagTcpRelayDataInEvents;
  final int diagTcpRelayDataOutEvents;
  final int diagTcpRelayDataInBytes;
  final int diagTcpRelayDataOutBytes;
  final int diagTcpRelayReadTimeouts;
  final int diagTcpRelayReadEof;
  final int diagTcpRelayReadErrors;
  final int diagSessionId;
  final String diagMode;
  final bool diagVpnRunning;
  final bool diagTunActive;
  final VoidCallback onStartStop;
  final VoidCallback onPauseResume;
  final VoidCallback onClear;
  final ValueChanged<bool> onRelayDebugChanged;
  final Future<void> Function() onExportJson;
  final Future<void> Function() onExportCsv;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CyberpunkColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CyberpunkColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Monitor del traffico del telefono in tempo reale',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              'Full packet mode attivo: UDP forward (IPv4/IPv6), TCP/ICMP tracciati.',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: CyberpunkColors.surfaceVariant,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: CyberpunkColors.border),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                Text(
                  'diag.session=$diagSessionId',
                  style: const TextStyle(
                    fontFamily: 'JetBrainsMono',
                    fontSize: 11,
                    color: CyberpunkColors.textSecondary,
                  ),
                ),
                Text(
                  'diag.mode=$diagMode',
                  style: const TextStyle(
                    fontFamily: 'JetBrainsMono',
                    fontSize: 11,
                    color: CyberpunkColors.textSecondary,
                  ),
                ),
                Text(
                  'diag.vpn=${diagVpnRunning ? 'on' : 'off'}',
                  style: TextStyle(
                    fontFamily: 'JetBrainsMono',
                    fontSize: 11,
                    color: diagVpnRunning
                        ? CyberpunkColors.secondary
                        : CyberpunkColors.warning,
                  ),
                ),
                Text(
                  'diag.tun=${diagTunActive ? 'up' : 'down'}',
                  style: TextStyle(
                    fontFamily: 'JetBrainsMono',
                    fontSize: 11,
                    color: diagTunActive
                        ? CyberpunkColors.secondary
                        : CyberpunkColors.warning,
                  ),
                ),
                Text(
                  'diag.queue=$diagQueueSize',
                  style: const TextStyle(
                    fontFamily: 'JetBrainsMono',
                    fontSize: 11,
                    color: CyberpunkColors.textSecondary,
                  ),
                ),
                Text(
                  'diag.drop=$diagFlowDropped',
                  style: const TextStyle(
                    fontFamily: 'JetBrainsMono',
                    fontSize: 11,
                    color: CyberpunkColors.warning,
                  ),
                ),
                Text(
                  'diag.relays=$diagActiveRelays',
                  style: const TextStyle(
                    fontFamily: 'JetBrainsMono',
                    fontSize: 11,
                    color: CyberpunkColors.secondary,
                  ),
                ),
                Text(
                  'diag.tcpData in/out=$diagTcpRelayDataInEvents/$diagTcpRelayDataOutEvents',
                  style: const TextStyle(
                    fontFamily: 'JetBrainsMono',
                    fontSize: 11,
                    color: CyberpunkColors.dual,
                  ),
                ),
                Text(
                  'diag.tcpBytes in/out=$diagTcpRelayDataInBytes/$diagTcpRelayDataOutBytes',
                  style: const TextStyle(
                    fontFamily: 'JetBrainsMono',
                    fontSize: 11,
                    color: CyberpunkColors.dual,
                  ),
                ),
                Text(
                  'diag.tcpRead timeout/eof/err=$diagTcpRelayReadTimeouts/$diagTcpRelayReadEof/$diagTcpRelayReadErrors',
                  style: const TextStyle(
                    fontFamily: 'JetBrainsMono',
                    fontSize: 11,
                    color: CyberpunkColors.warning,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: CyberpunkColors.surfaceVariant,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: CyberpunkColors.border),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.bug_report_outlined,
                  size: 16,
                  color: CyberpunkColors.warning,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Mostra relay (debug)',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
                Switch.adaptive(
                  value: showRelayDebug,
                  onChanged: onRelayDebugChanged,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ElevatedButton.icon(
                onPressed: isStarting ? null : onStartStop,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isRunning
                      ? CyberpunkColors.danger
                      : CyberpunkColors.primary,
                  foregroundColor: CyberpunkColors.background,
                ),
                icon: Icon(isRunning ? Icons.stop : Icons.play_arrow, size: 16),
                label: Text(
                  isRunning ? 'Stop' : (isStarting ? 'Starting...' : 'Start'),
                ),
              ),
              OutlinedButton.icon(
                onPressed: isRunning ? onPauseResume : null,
                icon: Icon(
                  isPaused ? Icons.play_circle : Icons.pause_circle,
                  size: 16,
                ),
                label: Text(isPaused ? 'Resume' : 'Pause'),
              ),
              OutlinedButton.icon(
                onPressed: onClear,
                icon: const Icon(Icons.delete_sweep, size: 16),
                label: const Text('Clear RAM'),
              ),
              OutlinedButton.icon(
                onPressed: onExportJson,
                icon: const Icon(Icons.data_object, size: 16),
                label: const Text('Export JSON'),
              ),
              OutlinedButton.icon(
                onPressed: onExportCsv,
                icon: const Icon(Icons.table_view, size: 16),
                label: const Text('Export CSV'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatsSection extends StatelessWidget {
  const _StatsSection({required this.stats});

  final _TrafficStats stats;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            _StatCard(
              label: 'EVENTS',
              value: '${stats.totalEvents}',
              color: CyberpunkColors.primary,
            ),
            const SizedBox(width: 8),
            _StatCard(
              label: 'DNS/MIN',
              value: stats.dnsPerMinute.toStringAsFixed(1),
              color: CyberpunkColors.secondary,
            ),
            const SizedBox(width: 8),
            _StatCard(
              label: 'DNS TIMEOUT',
              value: '${stats.dnsTimeoutPercent.toStringAsFixed(0)}%',
              color: CyberpunkColors.warning,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _StatCard(
              label: 'DNS',
              value: '${stats.dnsCount}',
              color: CyberpunkColors.secondary,
            ),
            const SizedBox(width: 8),
            _StatCard(
              label: 'TCP DST',
              value: '${stats.tcpCount}\npkt ${stats.tcpPackets}',
              color: Colors.blueAccent,
            ),
            const SizedBox(width: 8),
            _StatCard(
              label: 'UDP DST/ICMP',
              value:
                  'dst ${stats.udpCount}/${stats.icmpCount}\npkt ${stats.udpPackets}/${stats.icmpPackets}',
              color: CyberpunkColors.dual,
            ),
          ],
        ),
        const SizedBox(height: 8),
        _TopListCard(title: 'Top Domains', entries: stats.topDomains),
        const SizedBox(height: 8),
        _TopListCard(title: 'Top Destinations', entries: stats.topDestinations),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: color.withAlpha(15),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withAlpha(60)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 9,
                color: color,
                letterSpacing: 1,
                fontFamily: 'JetBrainsMono',
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontFamily: 'JetBrainsMono',
                color: CyberpunkColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopListCard extends StatelessWidget {
  const _TopListCard({required this.title, required this.entries});

  final String title;
  final List<MapEntry<String, int>> entries;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: CyberpunkColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: CyberpunkColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(letterSpacing: 1.2),
          ),
          const SizedBox(height: 8),
          if (entries.isEmpty)
            Text('No data yet', style: Theme.of(context).textTheme.bodySmall)
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: entries
                  .map(
                    (e) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: CyberpunkColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: CyberpunkColors.border),
                      ),
                      child: Text(
                        '${e.key} (${e.value})',
                        style: const TextStyle(
                          fontFamily: 'JetBrainsMono',
                          color: CyberpunkColors.textPrimary,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
        ],
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.selected, required this.onSelected});

  final TrafficFilter selected;
  final ValueChanged<TrafficFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final labels = <TrafficFilter, String>{
      TrafficFilter.all: 'All',
      TrafficFilter.dns: 'DNS',
      TrafficFilter.dnsErrors: 'DNS Errors',
      TrafficFilter.tcp: 'TCP',
      TrafficFilter.tcpData: 'TCP-DATA',
      TrafficFilter.tcpCtrl: 'TCP-CTRL',
      TrafficFilter.udp: 'UDP',
      TrafficFilter.icmp: 'ICMP',
    };

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: labels.entries.map((e) {
        final active = selected == e.key;
        return ChoiceChip(
          selected: active,
          onSelected: (_) => onSelected(e.key),
          label: Text(
            e.value,
            style: TextStyle(
              fontFamily: 'JetBrainsMono',
              fontSize: 11,
              color: active
                  ? CyberpunkColors.background
                  : CyberpunkColors.textPrimary,
            ),
          ),
          selectedColor: CyberpunkColors.primary,
          backgroundColor: CyberpunkColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(
              color: active ? CyberpunkColors.primary : CyberpunkColors.border,
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _DirectionFilterChips extends StatelessWidget {
  const _DirectionFilterChips({
    required this.selected,
    required this.onSelected,
  });

  final TrafficDirectionFilter selected;
  final ValueChanged<TrafficDirectionFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final labels = <TrafficDirectionFilter, String>{
      TrafficDirectionFilter.all: 'DIR: ALL',
      TrafficDirectionFilter.out: 'DIR: OUT',
      TrafficDirectionFilter.inb: 'DIR: IN',
    };

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: labels.entries.map((e) {
        final active = selected == e.key;
        return ChoiceChip(
          selected: active,
          onSelected: (_) => onSelected(e.key),
          label: Text(
            e.value,
            style: TextStyle(
              fontFamily: 'JetBrainsMono',
              fontSize: 11,
              color: active
                  ? CyberpunkColors.background
                  : CyberpunkColors.textPrimary,
            ),
          ),
          selectedColor: CyberpunkColors.secondary,
          backgroundColor: CyberpunkColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(
              color: active
                  ? CyberpunkColors.secondary
                  : CyberpunkColors.border,
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: CyberpunkColors.danger.withAlpha(20),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: CyberpunkColors.danger.withAlpha(80)),
      ),
      child: Text(
        message,
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: CyberpunkColors.textPrimary),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.isRunning, required this.isPaused});

  final bool isRunning;
  final bool isPaused;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: CyberpunkColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CyberpunkColors.border),
      ),
      child: Text(
        isRunning
            ? (isPaused
                  ? 'Capture paused. Resume to continue.'
                  : 'Capture running... waiting for traffic.')
            : 'Press Start to begin monitoring.',
        style: Theme.of(context).textTheme.bodySmall,
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _LogicalEmptyState extends StatelessWidget {
  const _LogicalEmptyState({required this.isRunning, required this.isPaused});

  final bool isRunning;
  final bool isPaused;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: CyberpunkColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CyberpunkColors.border),
      ),
      child: Text(
        isRunning
            ? (isPaused
                  ? 'Capture paused. No logical sessions are updating.'
                  : 'Waiting for enough packets to build logical sessions.')
            : 'Press Start to build logical sessions.',
        style: Theme.of(context).textTheme.bodySmall,
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _EventTile extends StatelessWidget {
  const _EventTile({
    required this.item,
    required this.onTap,
    required this.domainByIp,
    required this.deviceIps,
  });

  final TrafficEventItem item;
  final VoidCallback onTap;
  final Map<String, String> domainByIp;
  final Set<String> deviceIps;

  @override
  Widget build(BuildContext context) {
    final time = DateFormat('HH:mm:ss.SSS').format(item.timestamp);

    if (item.kind == TrafficEventKind.dns) {
      final d = item.dns!;
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: CyberpunkColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: d.isError
                  ? CyberpunkColors.danger.withAlpha(90)
                  : CyberpunkColors.secondary.withAlpha(90),
            ),
          ),
          child: Row(
            children: [
              _Badge(
                label: d.isError ? 'DNS!' : 'DNS',
                color: d.isError
                    ? CyberpunkColors.danger
                    : CyberpunkColors.secondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.domain,
                      style: const TextStyle(
                        fontFamily: 'JetBrainsMono',
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: CyberpunkColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${d.queryType} -> ${d.answers.isEmpty ? '-' : d.answers.join(', ')}',
                      style: const TextStyle(
                        fontFamily: 'JetBrainsMono',
                        fontSize: 11,
                        color: CyberpunkColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'dns=${d.dnsServer}  latency=${d.latencyMs}ms  $time',
                      style: const TextStyle(
                        fontFamily: 'JetBrainsMono',
                        fontSize: 10,
                        color: CyberpunkColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final f = item.flow!;
    final tcpKind = _tcpKind(f);
    final effectiveDir = _effectiveDirection(f);
    final srcLabel = _endpointLabel(f.srcIp, item.resolvedSrcDomain);
    final dstLabel = _endpointLabel(f.dstIp, item.resolvedDstDomain);
    final color = switch (f.protocol) {
      'TCP' => Colors.blueAccent,
      'UDP' => CyberpunkColors.dual,
      'ICMP' => Colors.grey,
      _ => CyberpunkColors.textSecondary,
    };

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: CyberpunkColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withAlpha(110)),
        ),
        child: Row(
          children: [
            _Badge(
              label: f.protocol == 'TCP' ? 'TCP-$tcpKind' : f.protocol,
              color: f.protocol == 'TCP' && tcpKind == 'CTRL'
                  ? CyberpunkColors.warning
                  : color,
            ),
            if (effectiveDir == 'in' || effectiveDir == 'out') ...[
              const SizedBox(width: 6),
              _Badge(
                label: effectiveDir.toUpperCase(),
                color: effectiveDir == 'in'
                    ? CyberpunkColors.secondary
                    : CyberpunkColors.primary,
              ),
            ],
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$srcLabel -> $dstLabel',
                    style: const TextStyle(
                      fontFamily: 'JetBrainsMono',
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      color: CyberpunkColors.textPrimary,
                    ),
                  ),
                  if ((f.sessionState ?? '').isNotEmpty ||
                      (f.direction ?? '').isNotEmpty ||
                      (f.error ?? '').isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      [
                        if ((f.sessionState ?? '').isNotEmpty)
                          'state=${f.sessionState}',
                        if ((f.direction ?? '').isNotEmpty)
                          'dir=${f.direction}',
                        if ((f.error ?? '').isNotEmpty) 'err=${f.error}',
                        if (f.latencyMs != null) 'lat=${f.latencyMs}ms',
                      ].join('  '),
                      style: const TextStyle(
                        fontFamily: 'JetBrainsMono',
                        fontSize: 10,
                        color: CyberpunkColors.warning,
                      ),
                    ),
                  ],
                  const SizedBox(height: 3),
                  Text(
                    'len=${f.length}  payloadLen=${f.effectivePayloadLength}  ${f.tcpFlags ?? ''}  $time',
                    style: const TextStyle(
                      fontFamily: 'JetBrainsMono',
                      fontSize: 11,
                      color: CyberpunkColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _tcpKind(NetworkFlowEvent f) {
    if (f.protocol != 'TCP') return '';
    return f.effectivePayloadLength > 0 ? 'DATA' : 'CTRL';
  }

  String _effectiveDirection(NetworkFlowEvent flow) {
    final direct = (flow.direction ?? '').trim().toLowerCase();
    if (direct == 'in' || direct == 'out') return direct;
    // Keep unknown when native does not provide explicit direction.
    return '';
  }

  String _endpointLabel(String ip, String? resolvedHost) {
    if (deviceIps.contains(ip) ||
        ip == '10.99.99.2' ||
        ip == 'fd00:1:fd00:1::1') {
      return 'device';
    }
    final cached = domainByIp[ip];
    if ((resolvedHost ?? '').isNotEmpty) return resolvedHost!;
    if ((cached ?? '').isNotEmpty) return cached!;
    return ip;
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha(30),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: color.withAlpha(100)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'JetBrainsMono',
          fontSize: 10,
          color: color,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.7,
        ),
      ),
    );
  }
}

class _LogicalSessionTile extends StatelessWidget {
  const _LogicalSessionTile({required this.session, required this.onTap});

  final LogicalSessionItem session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = switch (session.protocol) {
      'DNS' => CyberpunkColors.secondary,
      'TCP' => Colors.blueAccent,
      'UDP' => CyberpunkColors.dual,
      'ICMP' || 'ICMPv6' => Colors.grey,
      _ => CyberpunkColors.textSecondary,
    };

    final timeLabel =
        '${DateFormat('HH:mm:ss').format(session.startTime)} - ${DateFormat('HH:mm:ss').format(session.endTime)}';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: CyberpunkColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withAlpha(110)),
        ),
        child: Row(
          children: [
            _Badge(label: session.protocol, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session.label,
                    style: const TextStyle(
                      fontFamily: 'JetBrainsMono',
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      color: CyberpunkColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    session.subtitle,
                    style: const TextStyle(
                      fontFamily: 'JetBrainsMono',
                      fontSize: 10,
                      color: CyberpunkColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'pkts ${session.packetCountUp}/${session.packetCountDown}  bytes ${session.bytesUp}/${session.bytesDown}  events=${session.eventCount}',
                    style: const TextStyle(
                      fontFamily: 'JetBrainsMono',
                      fontSize: 10,
                      color: CyberpunkColors.textSecondary,
                    ),
                  ),
                  if ((session.lastState ?? '').isNotEmpty ||
                      session.lastLatencyMs != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      [
                        if ((session.lastState ?? '').isNotEmpty)
                          'state=${session.lastState}',
                        if (session.lastLatencyMs != null)
                          'lat=${session.lastLatencyMs}ms',
                      ].join('  '),
                      style: const TextStyle(
                        fontFamily: 'JetBrainsMono',
                        fontSize: 10,
                        color: CyberpunkColors.warning,
                      ),
                    ),
                  ],
                  const SizedBox(height: 3),
                  Text(
                    timeLabel,
                    style: const TextStyle(
                      fontFamily: 'JetBrainsMono',
                      fontSize: 10,
                      color: CyberpunkColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrafficStats {
  const _TrafficStats({
    required this.totalEvents,
    required this.dnsPerMinute,
    required this.dnsTimeoutPercent,
    required this.dnsCount,
    required this.tcpCount,
    required this.tcpPackets,
    required this.udpCount,
    required this.udpPackets,
    required this.icmpCount,
    required this.icmpPackets,
    required this.topDomains,
    required this.topDestinations,
  });

  final int totalEvents;
  final double dnsPerMinute;
  final double dnsTimeoutPercent;
  final int dnsCount;
  final int tcpCount;
  final int tcpPackets;
  final int udpCount;
  final int udpPackets;
  final int icmpCount;
  final int icmpPackets;
  final List<MapEntry<String, int>> topDomains;
  final List<MapEntry<String, int>> topDestinations;

  factory _TrafficStats.from(
    List<TrafficEventItem> events, [
    Map<String, String> domainByIp = const {},
    Set<String> deviceIps = const {},
  ]) {
    final total = events.length;
    if (events.isEmpty) {
      return const _TrafficStats(
        totalEvents: 0,
        dnsPerMinute: 0,
        dnsTimeoutPercent: 0,
        dnsCount: 0,
        tcpCount: 0,
        tcpPackets: 0,
        udpCount: 0,
        udpPackets: 0,
        icmpCount: 0,
        icmpPackets: 0,
        topDomains: [],
        topDestinations: [],
      );
    }

    final dnsEvents = events
        .where((e) => e.kind == TrafficEventKind.dns)
        .map((e) => e.dns!)
        .toList();
    final flowEvents = events
        .where((e) => e.kind == TrafficEventKind.flow)
        .map((e) => e.flow!)
        .toList();

    final domainCounts = <String, int>{};
    for (final d in dnsEvents) {
      domainCounts[d.domain] = (domainCounts[d.domain] ?? 0) + 1;
    }

    bool isDeviceIp(String ip) =>
        deviceIps.contains(ip) ||
        ip == '10.99.99.2' ||
        ip == 'fd00:1:fd00:1::1';

    (String ip, int? port) remoteEndpoint(NetworkFlowEvent f) {
      final srcIsDevice = isDeviceIp(f.srcIp);
      final dstIsDevice = isDeviceIp(f.dstIp);
      if (srcIsDevice && !dstIsDevice) {
        return (f.dstIp, f.dstPort);
      }
      if (!srcIsDevice && dstIsDevice) {
        return (f.srcIp, f.srcPort);
      }
      // Fallback when both endpoints are non-device/unknown: keep legacy dst.
      return (f.dstIp, f.dstPort);
    }

    final dstCounts = <String, int>{};
    for (final f in flowEvents) {
      final remote = remoteEndpoint(f);
      final ip = remote.$1;
      final port = remote.$2 ?? '-';
      final domain = domainByIp[ip];
      final label = domain != null && domain.isNotEmpty
          ? '$domain:$port'
          : '$ip:$port';
      dstCounts[label] = (dstCounts[label] ?? 0) + 1;
    }

    final firstTs = events.first.timestamp;
    final lastTs = events.last.timestamp;
    final spanSeconds = (lastTs.difference(firstTs).inMilliseconds / 1000)
        .clamp(1, 999999);
    final dnsPerMin = dnsEvents.isEmpty
        ? 0.0
        : (dnsEvents.length / spanSeconds) * 60.0;

    final dnsTimeouts = dnsEvents.where((d) => d.isError).length;
    final timeoutPct = dnsEvents.isEmpty
        ? 0.0
        : (dnsTimeouts / dnsEvents.length) * 100.0;

    final tcpCount = flowEvents
        .where((f) => f.protocol.toUpperCase() == 'TCP')
        .map((f) {
          final remote = remoteEndpoint(f);
          return '${remote.$1}:${remote.$2 ?? '-'}';
        })
        .toSet()
        .length;
    final tcpPackets = flowEvents
        .where((f) => f.protocol.toUpperCase() == 'TCP')
        .length;
    final udpCount = flowEvents
        .where((f) => f.protocol.toUpperCase() == 'UDP')
        .map((f) {
          final remote = remoteEndpoint(f);
          return '${remote.$1}:${remote.$2 ?? '-'}';
        })
        .toSet()
        .length;
    final udpPackets = flowEvents
        .where((f) => f.protocol.toUpperCase() == 'UDP')
        .length;
    final icmpCount = flowEvents
        .where((f) => f.protocol.toUpperCase() == 'ICMP')
        .length;
    final icmpPackets = flowEvents
        .where((f) => f.protocol.toUpperCase() == 'ICMP')
        .length;

    List<MapEntry<String, int>> top(Map<String, int> map) {
      final list = map.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      return list.take(5).toList();
    }

    return _TrafficStats(
      totalEvents: total,
      dnsPerMinute: dnsPerMin,
      dnsTimeoutPercent: timeoutPct,
      dnsCount: dnsEvents.length,
      tcpCount: tcpCount,
      tcpPackets: tcpPackets,
      udpCount: udpCount,
      udpPackets: udpPackets,
      icmpCount: icmpCount,
      icmpPackets: icmpPackets,
      topDomains: top(domainCounts),
      topDestinations: top(dstCounts),
    );
  }
}
