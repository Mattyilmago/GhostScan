import 'dart:async';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/cyberpunk_theme.dart';
import '../../../domain/usecases/tools/ping_usecase.dart';

// ── State ─────────────────────────────────────────────────────────────────────

class PingScreenState {
  const PingScreenState({
    this.isRunning = false,
    this.spots = const [],
    this.stats,
    this.error,
  });

  final bool isRunning;
  final List<FlSpot> spots;
  final PingStats? stats;
  final String? error;

  PingScreenState copyWith({
    bool? isRunning,
    List<FlSpot>? spots,
    PingStats? stats,
    String? error,
  }) => PingScreenState(
    isRunning: isRunning ?? this.isRunning,
    spots: spots ?? this.spots,
    stats: stats ?? this.stats,
    error: error ?? this.error,
  );
}

// ── Notifier ──────────────────────────────────────────────────────────────────

class PingNotifier extends StateNotifier<PingScreenState> {
  PingNotifier() : super(const PingScreenState());

  PingUseCase? _useCase;
  StreamSubscription<PingStats>? _sub;
  int _xIndex = 0;
  static const int _maxPoints = 60;

  void start(String host) {
    _sub?.cancel();
    _useCase?.stop();
    _xIndex = 0;

    state = const PingScreenState(isRunning: true, spots: []);

    _useCase = PingUseCase(host.trim());
    _sub = _useCase!.start().listen(
      (stats) {
        final y = stats.currentMs ?? -1;
        final newSpot = FlSpot(_xIndex.toDouble(), y > 0 ? y : 0);
        _xIndex++;

        var spots = [...state.spots, newSpot];
        if (spots.length > _maxPoints) {
          spots = spots.sublist(spots.length - _maxPoints);
        }

        state = state.copyWith(isRunning: true, spots: spots, stats: stats);
      },
      onError: (e) {
        state = state.copyWith(isRunning: false, error: e.toString());
      },
    );
  }

  void stop() {
    _useCase?.stop();
    _sub?.cancel();
    state = state.copyWith(isRunning: false);
  }

  @override
  void dispose() {
    _useCase?.stop();
    _sub?.cancel();
    super.dispose();
  }
}

final pingNotifierProvider =
    StateNotifierProvider.autoDispose<PingNotifier, PingScreenState>(
      (_) => PingNotifier(),
    );

// ── Screen ────────────────────────────────────────────────────────────────────

class PingScreen extends ConsumerStatefulWidget {
  const PingScreen({super.key, this.initialIp});

  final String? initialIp;

  @override
  ConsumerState<PingScreen> createState() => _PingScreenState();
}

class _PingScreenState extends ConsumerState<PingScreen> {
  late final TextEditingController _ipCtrl;

  @override
  void initState() {
    super.initState();
    _ipCtrl = TextEditingController(text: widget.initialIp ?? '');
  }

  @override
  void dispose() {
    _ipCtrl.dispose();
    super.dispose();
  }

  void _toggle() {
    final state = ref.read(pingNotifierProvider);
    if (state.isRunning) {
      ref.read(pingNotifierProvider.notifier).stop();
    } else {
      if (_ipCtrl.text.trim().isEmpty) return;
      ref.read(pingNotifierProvider.notifier).start(_ipCtrl.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(pingNotifierProvider);

    return Scaffold(
      backgroundColor: CyberpunkColors.background,
      appBar: AppBar(
        title: const Text('PING'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => context.pop(),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Input row ─────────────────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ipCtrl,
                    readOnly: state.isRunning,
                    style: const TextStyle(
                      fontFamily: 'JetBrainsMono',
                      fontSize: 14,
                      color: CyberpunkColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'IP or hostname...',
                      hintStyle: const TextStyle(
                        color: CyberpunkColors.textSecondary,
                        fontSize: 13,
                      ),
                      filled: true,
                      fillColor: CyberpunkColors.surface,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(
                          color: CyberpunkColors.border,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(
                          color: CyberpunkColors.border,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(
                          color: CyberpunkColors.primary,
                        ),
                      ),
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'[0-9a-zA-Z.\-:]'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 48,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _toggle,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: state.isRunning
                          ? CyberpunkColors.danger
                          : CyberpunkColors.primary,
                      foregroundColor: CyberpunkColors.background,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Icon(
                      state.isRunning ? Icons.stop : Icons.play_arrow,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ).animate().fadeIn(),

            const SizedBox(height: 16),

            // ── Stats cards ───────────────────────────────────────────────
            if (state.stats != null) ...[
              _StatsRow(stats: state.stats!).animate().fadeIn(),
              const SizedBox(height: 16),
            ],

            // ── Chart ─────────────────────────────────────────────────────
            Expanded(
              child: Container(
                padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
                decoration: BoxDecoration(
                  color: CyberpunkColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: CyberpunkColors.border),
                ),
                child: state.spots.isEmpty
                    ? Center(
                        child: Text(
                          state.error != null
                              ? 'Error: ${state.error}'
                              : 'Enter a host and press ▶ to start',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: CyberpunkColors.textSecondary),
                          textAlign: TextAlign.center,
                        ),
                      )
                    : _PingChart(spots: state.spots, stats: state.stats),
              ).animate().fadeIn(delay: 100.ms),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Stats row ─────────────────────────────────────────────────────────────────

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.stats});

  final PingStats stats;

  @override
  Widget build(BuildContext context) {
    final current = stats.currentMs != null
        ? '${stats.currentMs!.toStringAsFixed(1)} ms'
        : 'Timeout';

    return Row(
      children: [
        _StatCard(
          label: 'CURRENT',
          value: current,
          color: CyberpunkColors.primary,
        ),
        const SizedBox(width: 8),
        _StatCard(
          label: 'AVG',
          value: '${stats.avgMs.toStringAsFixed(1)} ms',
          color: CyberpunkColors.secondary,
        ),
        const SizedBox(width: 8),
        _StatCard(
          label: 'MIN / MAX',
          value:
              '${stats.minMs.toStringAsFixed(0)} / ${stats.maxMs.toStringAsFixed(0)} ms',
          color: CyberpunkColors.warning,
        ),
        const SizedBox(width: 8),
        _StatCard(
          label: 'LOSS',
          value: '${stats.lossPercent.toStringAsFixed(0)}%',
          color: stats.lossPercent > 0
              ? CyberpunkColors.danger
              : CyberpunkColors.primary,
        ),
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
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
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontFamily: 'JetBrainsMono',
                color: CyberpunkColors.textPrimary,
                fontSize: 11,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Chart ─────────────────────────────────────────────────────────────────────

class _PingChart extends StatelessWidget {
  const _PingChart({required this.spots, this.stats});

  final List<FlSpot> spots;
  final PingStats? stats;

  @override
  Widget build(BuildContext context) {
    final maxY = spots.isEmpty
        ? 100.0
        : spots.map((s) => s.y).reduce((a, b) => a > b ? a : b) * 1.3;
    final avgY = stats?.avgMs ?? 0;

    return LineChart(
      LineChartData(
        minY: 0,
        maxY: maxY < 10 ? 10 : maxY,
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.3,
            color: CyberpunkColors.primary,
            barWidth: 2,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: CyberpunkColors.primary.withAlpha(20),
            ),
          ),
        ],
        extraLinesData: avgY > 0
            ? ExtraLinesData(
                horizontalLines: [
                  HorizontalLine(
                    y: avgY,
                    color: CyberpunkColors.secondary.withAlpha(150),
                    strokeWidth: 1,
                    dashArray: [4, 4],
                    label: HorizontalLineLabel(
                      show: true,
                      labelResolver: (_) => 'avg',
                      style: const TextStyle(
                        fontSize: 9,
                        color: CyberpunkColors.secondary,
                        fontFamily: 'JetBrainsMono',
                      ),
                    ),
                  ),
                ],
              )
            : null,
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 44,
              getTitlesWidget: (value, _) => Text(
                '${value.toInt()} ms',
                style: const TextStyle(
                  fontSize: 9,
                  color: CyberpunkColors.textSecondary,
                  fontFamily: 'JetBrainsMono',
                ),
              ),
            ),
          ),
          bottomTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: CyberpunkColors.border, strokeWidth: 0.5),
        ),
        borderData: FlBorderData(show: false),
      ),
      duration: const Duration(milliseconds: 150),
    );
  }
}
