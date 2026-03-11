import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/cyberpunk_theme.dart';
import '../../../domain/usecases/tools/traceroute_usecase.dart';

// ── State ─────────────────────────────────────────────────────────────────────

class TracerouteState {
  const TracerouteState({
    this.isRunning = false,
    this.hops = const [],
    this.error,
    this.isComplete = false,
  });

  final bool isRunning;
  final List<TracerouteHop> hops;
  final String? error;
  final bool isComplete;

  TracerouteState copyWith({
    bool? isRunning,
    List<TracerouteHop>? hops,
    String? error,
    bool? isComplete,
  }) => TracerouteState(
    isRunning: isRunning ?? this.isRunning,
    hops: hops ?? this.hops,
    error: error ?? this.error,
    isComplete: isComplete ?? this.isComplete,
  );
}

// ── Notifier ──────────────────────────────────────────────────────────────────

class TracerouteNotifier extends StateNotifier<TracerouteState> {
  TracerouteNotifier() : super(const TracerouteState());

  final _useCase = TracerouteUseCase();
  StreamSubscription<TracerouteHop>? _sub;

  void run(String target) {
    _sub?.cancel();
    _useCase.cancel();
    state = const TracerouteState(isRunning: true);

    _sub = _useCase
        .trace(target.trim())
        .listen(
          (hop) {
            state = state.copyWith(hops: [...state.hops, hop]);
          },
          onDone: () {
            state = state.copyWith(isRunning: false, isComplete: true);
          },
          onError: (e) {
            state = state.copyWith(isRunning: false, error: e.toString());
          },
        );
  }

  void stop() {
    _useCase.cancel();
    _sub?.cancel();
    state = state.copyWith(isRunning: false);
  }

  @override
  void dispose() {
    _useCase.cancel();
    _sub?.cancel();
    super.dispose();
  }
}

final tracerouteNotifierProvider =
    StateNotifierProvider.autoDispose<TracerouteNotifier, TracerouteState>(
      (_) => TracerouteNotifier(),
    );

// ── Screen ────────────────────────────────────────────────────────────────────

class TracerouteScreen extends ConsumerStatefulWidget {
  const TracerouteScreen({super.key, this.initialIp});

  final String? initialIp;

  @override
  ConsumerState<TracerouteScreen> createState() => _TracerouteScreenState();
}

class _TracerouteScreenState extends ConsumerState<TracerouteScreen> {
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

  void _run() {
    if (_ipCtrl.text.trim().isEmpty) return;
    ref.read(tracerouteNotifierProvider.notifier).run(_ipCtrl.text.trim());
  }

  void _stop() => ref.read(tracerouteNotifierProvider.notifier).stop();

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(tracerouteNotifierProvider);

    return Scaffold(
      backgroundColor: CyberpunkColors.background,
      appBar: AppBar(
        title: const Text('TRACEROUTE'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => context.pop(),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // ── Input ──────────────────────────────────────────────────────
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
                      hintText: 'IP or hostname (e.g. 8.8.8.8)',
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
                    onSubmitted: (_) {
                      if (!state.isRunning) _run();
                    },
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 48,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: state.isRunning ? _stop : _run,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: state.isRunning
                          ? CyberpunkColors.danger
                          : CyberpunkColors.secondary,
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

            // ── Header row ─────────────────────────────────────────────────
            if (state.hops.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    _headerCell('#', 32),
                    _headerCell('IP ADDRESS', 130),
                    Expanded(child: _headerCell('RTT', 0)),
                  ],
                ),
              ),
              const SizedBox(height: 6),
            ],

            // ── Hops list ──────────────────────────────────────────────────
            Expanded(
              child: state.hops.isEmpty && !state.isRunning
                  ? _EmptyHint(error: state.error)
                  : ListView.builder(
                      itemCount: state.hops.length + (state.isRunning ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == state.hops.length) {
                          // Loading indicator at the bottom while running
                          return Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    color: CyberpunkColors.secondary,
                                    strokeWidth: 2,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'Probing next hop...',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: CyberpunkColors.textSecondary,
                                      ),
                                ),
                              ],
                            ),
                          );
                        }
                        final hop = state.hops[index];
                        return _HopRow(hop: hop)
                            .animate()
                            .fadeIn(duration: 200.ms)
                            .slideX(begin: -0.05);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _headerCell(String text, double width) {
    final inner = Text(
      text,
      style: const TextStyle(
        fontSize: 10,
        letterSpacing: 1.5,
        color: CyberpunkColors.textSecondary,
        fontFamily: 'JetBrainsMono',
      ),
    );
    return width > 0 ? SizedBox(width: width, child: inner) : inner;
  }
}

// ── Hop row ───────────────────────────────────────────────────────────────────

class _HopRow extends StatelessWidget {
  const _HopRow({required this.hop});

  final TracerouteHop hop;

  @override
  Widget build(BuildContext context) {
    final color = hop.isTimeout
        ? CyberpunkColors.textSecondary
        : CyberpunkColors.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 5),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: CyberpunkColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: hop.isTimeout ? CyberpunkColors.border : color.withAlpha(60),
        ),
      ),
      child: Row(
        children: [
          // Hop number
          SizedBox(
            width: 32,
            child: Text(
              '${hop.hopNumber}',
              style: TextStyle(
                fontFamily: 'JetBrainsMono',
                fontSize: 13,
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          // IP address + optional hostname
          SizedBox(
            width: 130,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hop.displayIp,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontFamily: 'JetBrainsMono',
                    color: hop.isTimeout
                        ? CyberpunkColors.textSecondary
                        : CyberpunkColors.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                if (hop.hostname != null && hop.ip != null)
                  Text(
                    hop.hostname!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontFamily: 'JetBrainsMono',
                      fontSize: 9,
                      color: CyberpunkColors.textSecondary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),

          // RTT + latency bar
          Expanded(
            child: Row(
              children: [
                Text(
                  hop.displayRtt,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontFamily: 'JetBrainsMono',
                    color: _rttColor(hop.rttMs),
                  ),
                ),
                const SizedBox(width: 8),
                if (hop.rttMs != null)
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: (hop.rttMs! / 200).clamp(0.02, 1.0),
                        backgroundColor: CyberpunkColors.border,
                        valueColor: AlwaysStoppedAnimation(
                          _rttColor(hop.rttMs),
                        ),
                        minHeight: 4,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Color _rttColor(double? rtt) {
    if (rtt == null) return CyberpunkColors.textSecondary;
    if (rtt < 100) return CyberpunkColors.primary;
    if (rtt < 200) return CyberpunkColors.warning;
    return CyberpunkColors.danger;
  }
}

// ── Empty hint ────────────────────────────────────────────────────────────────

class _EmptyHint extends StatelessWidget {
  const _EmptyHint({this.error});

  final String? error;

  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return Center(
        child: Text(
          'Error: $error',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: CyberpunkColors.danger),
          textAlign: TextAlign.center,
        ),
      );
    }
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.route_outlined,
            size: 40,
            color: CyberpunkColors.textSecondary.withAlpha(80),
          ),
          const SizedBox(height: 12),
          Text(
            'Enter a destination and press ▶ to trace',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: CyberpunkColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Requires tracepath or traceroute binary on the device',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 11,
              color: CyberpunkColors.textSecondary.withAlpha(160),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
