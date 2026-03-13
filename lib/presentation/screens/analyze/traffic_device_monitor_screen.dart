import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/cyberpunk_theme.dart';
import '../../../domain/entities/traffic_event.dart';
import '../../../services/vpn/vpn_bridge.dart';

enum TrafficFilter { all, dns, dnsErrors, tcp, udp, icmp }

enum TrafficEventKind { dns, flow }

class TrafficEventItem {
  const TrafficEventItem._({
    required this.kind,
    required this.timestamp,
    this.dns,
    this.flow,
  });

  factory TrafficEventItem.fromDns(DnsEvent event) => TrafficEventItem._(
    kind: TrafficEventKind.dns,
    timestamp: event.timestamp,
    dns: event,
  );

  factory TrafficEventItem.fromFlow(NetworkFlowEvent event) =>
      TrafficEventItem._(
        kind: TrafficEventKind.flow,
        timestamp: event.timestamp,
        flow: event,
      );

  final TrafficEventKind kind;
  final DateTime timestamp;
  final DnsEvent? dns;
  final NetworkFlowEvent? flow;
}

class TrafficDeviceMonitorState {
  const TrafficDeviceMonitorState({
    this.isStarting = false,
    this.isRunning = false,
    this.isPaused = false,
    this.error,
    this.filter = TrafficFilter.all,
    this.searchQuery = '',
    this.events = const [],
  });

  final bool isStarting;
  final bool isRunning;
  final bool isPaused;
  final String? error;
  final TrafficFilter filter;
  final String searchQuery;
  final List<TrafficEventItem> events;

  TrafficDeviceMonitorState copyWith({
    bool? isStarting,
    bool? isRunning,
    bool? isPaused,
    String? error,
    bool clearError = false,
    TrafficFilter? filter,
    String? searchQuery,
    List<TrafficEventItem>? events,
  }) {
    return TrafficDeviceMonitorState(
      isStarting: isStarting ?? this.isStarting,
      isRunning: isRunning ?? this.isRunning,
      isPaused: isPaused ?? this.isPaused,
      error: clearError ? null : (error ?? this.error),
      filter: filter ?? this.filter,
      searchQuery: searchQuery ?? this.searchQuery,
      events: events ?? this.events,
    );
  }
}

class TrafficDeviceMonitorNotifier
    extends StateNotifier<TrafficDeviceMonitorState> {
  TrafficDeviceMonitorNotifier() : super(const TrafficDeviceMonitorState());

  StreamSubscription<VpnScanResult>? _sub;

  static const int _maxEvents = 2000;

  Future<void> start() async {
    if (state.isRunning || state.isStarting) return;

    state = state.copyWith(isStarting: true, clearError: true);

    final hasPermission = await VpnBridge.hasPermission();
    if (!hasPermission) {
      final granted = await VpnBridge.requestPermission();
      if (!granted) {
        state = state.copyWith(
          isStarting: false,
          isRunning: false,
          error: 'VPN permission denied.',
        );
        return;
      }
    }

    await _sub?.cancel();
    _sub = VpnBridge.startCapture().listen(
      _handleResult,
      onError: (Object e) {
        state = state.copyWith(
          isStarting: false,
          isRunning: false,
          error: 'Capture stream error: $e',
        );
      },
      onDone: () {
        state = state.copyWith(isStarting: false, isRunning: false);
      },
    );
  }

  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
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

  void clearEvents() {
    state = state.copyWith(events: const []);
  }

  void setFilter(TrafficFilter filter) {
    state = state.copyWith(filter: filter);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query.trim());
  }

  List<TrafficEventItem> visibleEvents() {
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
        case TrafficFilter.udp:
          return e.kind == TrafficEventKind.flow && (e.flow?.protocol == 'UDP');
        case TrafficFilter.icmp:
          return e.kind == TrafficEventKind.flow &&
              (e.flow?.protocol == 'ICMP');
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
          (f.tcpFlags?.toLowerCase().contains(q) ?? false);
    }

    return state.events.where((e) => filterMatch(e) && searchMatch(e)).toList();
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
        'tcpFlags': f.tcpFlags,
        'length': f.length,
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
            '',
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
            esc(f.tcpFlags ?? ''),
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
          _append(TrafficEventItem.fromDns(DnsEvent.fromVpnResult(result)));
        }
      case VpnResultType.flow:
        if (!state.isPaused) {
          _append(
            TrafficEventItem.fromFlow(NetworkFlowEvent.fromVpnResult(result)),
          );
        }
      default:
        // Ignore discovery-only event types in this screen.
        break;
    }
  }

  void _append(TrafficEventItem item) {
    final list = [...state.events, item];
    if (list.length > _maxEvents) {
      list.removeRange(0, list.length - _maxEvents);
    }
    state = state.copyWith(events: list);
  }

  @override
  void dispose() {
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
    extends ConsumerState<TrafficDeviceMonitorScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trafficDeviceMonitorProvider);
    final notifier = ref.read(trafficDeviceMonitorProvider.notifier);
    final visibleEvents = notifier.visibleEvents();
    final stats = _TrafficStats.from(visibleEvents);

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
                  onStartStop: () {
                    if (state.isRunning) {
                      notifier.stop();
                    } else {
                      notifier.start();
                    }
                  },
                  onPauseResume: notifier.togglePause,
                  onClear: notifier.clearEvents,
                  onExportJson: () => notifier.exportJson(visibleEvents),
                  onExportCsv: () => notifier.exportCsv(visibleEvents),
                ).animate().fadeIn(),
                const SizedBox(height: 12),

                _StatsSection(stats: stats).animate().fadeIn(delay: 60.ms),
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

                const SizedBox(height: 14),

                if (state.error != null)
                  _ErrorCard(message: state.error!).animate().fadeIn(),

                if (visibleEvents.isEmpty)
                  _EmptyState(
                    isRunning: state.isRunning,
                    isPaused: state.isPaused,
                  ).animate().fadeIn(),

                ...visibleEvents.reversed.map(
                  (e) => _EventTile(item: e).animate().fadeIn(duration: 160.ms),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.isRunning,
    required this.isStarting,
    required this.isPaused,
    required this.onStartStop,
    required this.onPauseResume,
    required this.onClear,
    required this.onExportJson,
    required this.onExportCsv,
  });

  final bool isRunning;
  final bool isStarting;
  final bool isPaused;
  final VoidCallback onStartStop;
  final VoidCallback onPauseResume;
  final VoidCallback onClear;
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

class _EventTile extends StatelessWidget {
  const _EventTile({required this.item});

  final TrafficEventItem item;

  @override
  Widget build(BuildContext context) {
    final time = DateFormat('HH:mm:ss.SSS').format(item.timestamp);

    if (item.kind == TrafficEventKind.dns) {
      final d = item.dns!;
      return Container(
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
      );
    }

    final f = item.flow!;
    final color = switch (f.protocol) {
      'TCP' => Colors.blueAccent,
      'UDP' => CyberpunkColors.dual,
      'ICMP' => Colors.grey,
      _ => CyberpunkColors.textSecondary,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: CyberpunkColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withAlpha(110)),
      ),
      child: Row(
        children: [
          _Badge(label: f.protocol, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${f.srcIp}:${f.srcPort ?? '-'} -> ${f.dstIp}:${f.dstPort ?? '-'}',
                  style: const TextStyle(
                    fontFamily: 'JetBrainsMono',
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: CyberpunkColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'len=${f.length}  ${f.tcpFlags ?? ''}  $time',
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
    );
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

class _TrafficStats {
  const _TrafficStats({
    required this.totalEvents,
    required this.dnsPerMinute,
    required this.dnsTimeoutPercent,
    required this.topDomains,
    required this.topDestinations,
  });

  final int totalEvents;
  final double dnsPerMinute;
  final double dnsTimeoutPercent;
  final List<MapEntry<String, int>> topDomains;
  final List<MapEntry<String, int>> topDestinations;

  factory _TrafficStats.from(List<TrafficEventItem> events) {
    final total = events.length;
    if (events.isEmpty) {
      return const _TrafficStats(
        totalEvents: 0,
        dnsPerMinute: 0,
        dnsTimeoutPercent: 0,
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

    final dstCounts = <String, int>{};
    for (final f in flowEvents) {
      final key = '${f.dstIp}:${f.dstPort ?? '-'}';
      dstCounts[key] = (dstCounts[key] ?? 0) + 1;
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

    List<MapEntry<String, int>> top(Map<String, int> map) {
      final list = map.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      return list.take(5).toList();
    }

    return _TrafficStats(
      totalEvents: total,
      dnsPerMinute: dnsPerMin,
      dnsTimeoutPercent: timeoutPct,
      topDomains: top(domainCounts),
      topDestinations: top(dstCounts),
    );
  }
}
