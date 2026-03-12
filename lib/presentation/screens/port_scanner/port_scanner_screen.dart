import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/cyberpunk_theme.dart';
import '../../../data/repositories/port_repository_impl.dart';
import '../../../domain/entities/device.dart';
import '../../../domain/entities/port_result.dart';
import '../../../domain/entities/port_state.dart';
import '../../../domain/usecases/ports/port_scan_usecase.dart';
import '../../../domain/usecases/scan/os_fingerprint_usecase.dart';

// ── State ─────────────────────────────────────────────────────────────────────

class PortScanState {
  const PortScanState({
    this.isScanning = false,
    this.results = const [],
    this.scanned = 0,
    this.total = 0,
    this.error,
    this.osGuess,
  });

  final bool isScanning;
  final List<PortResult> results;
  final int scanned;
  final int total;
  final String? error;
  final String? osGuess;

  List<PortResult> get openPorts =>
      results.where((r) => r.state == PortState.open).toList();
  int get closedCount =>
      results.where((r) => r.state == PortState.closed).length;
  int get filteredCount =>
      results.where((r) => r.state == PortState.filtered).length;

  PortScanState copyWith({
    bool? isScanning,
    List<PortResult>? results,
    int? scanned,
    int? total,
    String? error,
    String? osGuess,
  }) => PortScanState(
    isScanning: isScanning ?? this.isScanning,
    results: results ?? this.results,
    scanned: scanned ?? this.scanned,
    total: total ?? this.total,
    error: error ?? this.error,
    osGuess: osGuess ?? this.osGuess,
  );
}

// ── Notifier ──────────────────────────────────────────────────────────────────

class PortScanNotifier extends StateNotifier<PortScanState> {
  PortScanNotifier(this._useCase) : super(const PortScanState());

  final PortScanUseCase _useCase;
  StreamSubscription<PortResult>? _sub;

  void start({
    required int deviceId,
    required String ip,
    required PortPreset preset,
    int? customFrom,
    int? customTo,
    String? vendor,
    String? hostname,
  }) {
    _sub?.cancel();
    final ports = _portsForPreset(preset, customFrom, customTo);

    state = PortScanState(isScanning: true, total: ports.length);

    final stream = _useCase.scan(deviceId: deviceId, ip: ip, ports: ports);

    _sub = stream.listen(
      (result) {
        final newResults = List<PortResult>.from([...state.results, result]);
        state = state.copyWith(results: newResults, scanned: state.scanned + 1);
      },
      onDone: () {
        // Run OS fingerprint on completed results
        final guess = const OsFingerprintUseCase().analyze(
          ports: state.results,
          vendor: vendor,
          hostname: hostname,
        );
        state = state.copyWith(
          isScanning: false,
          osGuess: guess.confidence > 0
              ? '${guess.os} (${guess.confidence}%)'
              : null,
        );
      },
      onError: (e) {
        state = state.copyWith(isScanning: false, error: e.toString());
      },
    );
  }

  void stop() {
    _useCase.cancel();
    _sub?.cancel();
    state = state.copyWith(isScanning: false);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  static List<int> _portsForPreset(PortPreset preset, int? from, int? to) {
    switch (preset) {
      case PortPreset.top100:
        return kTop100Ports;
      case PortPreset.top1000:
        return kTop1000Ports.toSet().toList()..sort();
      case PortPreset.custom:
        final start = (from ?? 1).clamp(1, 65535);
        final end = (to ?? 1024).clamp(1, 65535);
        return List.generate(end - start + 1, (i) => start + i);
    }
  }
}

// ── Provider ──────────────────────────────────────────────────────────────────

final portScanNotifierProvider =
    StateNotifierProvider.autoDispose<PortScanNotifier, PortScanState>((ref) {
      return PortScanNotifier(
        PortScanUseCase(repository: ref.read(portRepositoryProvider)),
      );
    });

// ── Screen ────────────────────────────────────────────────────────────────────

class PortScannerScreen extends ConsumerStatefulWidget {
  const PortScannerScreen({super.key, required this.device});

  final Device device;

  @override
  ConsumerState<PortScannerScreen> createState() => _PortScannerScreenState();
}

class _PortScannerScreenState extends ConsumerState<PortScannerScreen> {
  PortPreset _preset = PortPreset.top100;
  final _fromCtrl = TextEditingController(text: '1');
  final _toCtrl = TextEditingController(text: '1024');
  bool _showFiltered = false;

  @override
  void dispose() {
    _fromCtrl.dispose();
    _toCtrl.dispose();
    super.dispose();
  }

  void _startScan() {
    ref
        .read(portScanNotifierProvider.notifier)
        .start(
          deviceId: widget.device.id,
          ip: widget.device.ip,
          preset: _preset,
          customFrom: int.tryParse(_fromCtrl.text),
          customTo: int.tryParse(_toCtrl.text),
          vendor: widget.device.vendor,
          hostname: widget.device.hostname,
        );
  }

  void _stopScan() => ref.read(portScanNotifierProvider.notifier).stop();

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(portScanNotifierProvider);
    final progress = state.total == 0 ? 0.0 : state.scanned / state.total;

    return Scaffold(
      backgroundColor: CyberpunkColors.background,
      appBar: AppBar(
        title: Text('PORT SCAN · ${widget.device.ip}'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => context.pop(),
        ),
      ),
      body: Column(
        children: [
          // ── Config panel ───────────────────────────────────────────────
          _ConfigPanel(
            preset: _preset,
            fromCtrl: _fromCtrl,
            toCtrl: _toCtrl,
            isScanning: state.isScanning,
            onPresetChanged: (p) => setState(() => _preset = p),
            onStart: _startScan,
            onStop: _stopScan,
          ),

          // ── Progress bar ───────────────────────────────────────────────
          if (state.total > 0) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LinearProgressIndicator(
                    value: progress,
                    backgroundColor: CyberpunkColors.border,
                    valueColor: AlwaysStoppedAnimation(CyberpunkColors.primary),
                    minHeight: 3,
                    borderRadius: BorderRadius.circular(2),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${state.scanned} / ${state.total} ports',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: CyberpunkColors.textSecondary,
                          fontFamily: 'JetBrainsMono',
                          fontSize: 11,
                        ),
                      ),
                      Row(
                        children: [
                          _StatChip(
                            label: '${state.openPorts.length} open',
                            color: CyberpunkColors.primary,
                          ),
                          const SizedBox(width: 6),
                          _StatChip(
                            label: '${state.closedCount} closed',
                            color: CyberpunkColors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          _StatChip(
                            label: '${state.filteredCount} filtered',
                            color: CyberpunkColors.warning,
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],

          // ── OS guess ──────────────────────────────────────────────────
          if (state.osGuess != null && !state.isScanning) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: CyberpunkColors.secondary.withAlpha(18),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: CyberpunkColors.secondary.withAlpha(80),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.computer,
                      size: 16,
                      color: CyberpunkColors.secondary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'OS Guess: ${state.osGuess}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: CyberpunkColors.secondary,
                        fontFamily: 'JetBrainsMono',
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(),
            ),
            const SizedBox(height: 8),
          ],

          // ── Filter toggle ──────────────────────────────────────────────────────────────
          if (state.filteredCount > 0) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
              child: GestureDetector(
                onTap: () => setState(() => _showFiltered = !_showFiltered),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _showFiltered ? Icons.visibility : Icons.visibility_off,
                      size: 14,
                      color: CyberpunkColors.warning,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _showFiltered
                          ? 'Hide filtered'
                          : 'Show filtered (${state.filteredCount})',
                      style: const TextStyle(
                        fontSize: 11,
                        color: CyberpunkColors.warning,
                        fontFamily: 'JetBrainsMono',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
          ],

          // ── Results list ──────────────────────────────────────────────────────────────
          Expanded(
            child: state.results.isEmpty
                ? _EmptyState(isScanning: state.isScanning, error: state.error)
                : _PortResultList(
                    results: state.results,
                    showFiltered: _showFiltered,
                  ),
          ),
        ],
      ),
    );
  }
}

// ── Config panel widget ───────────────────────────────────────────────────────

class _ConfigPanel extends StatelessWidget {
  const _ConfigPanel({
    required this.preset,
    required this.fromCtrl,
    required this.toCtrl,
    required this.isScanning,
    required this.onPresetChanged,
    required this.onStart,
    required this.onStop,
  });

  final PortPreset preset;
  final TextEditingController fromCtrl;
  final TextEditingController toCtrl;
  final bool isScanning;
  final ValueChanged<PortPreset> onPresetChanged;
  final VoidCallback onStart;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CyberpunkColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CyberpunkColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Preset selector
          Wrap(
            spacing: 8,
            children: [
              for (final p in PortPreset.values)
                ChoiceChip(
                  label: Text(_presetLabel(p)),
                  selected: preset == p,
                  onSelected: isScanning ? null : (_) => onPresetChanged(p),
                  selectedColor: CyberpunkColors.primary.withAlpha(40),
                  labelStyle: TextStyle(
                    color: preset == p
                        ? CyberpunkColors.primary
                        : CyberpunkColors.textSecondary,
                    fontSize: 12,
                    fontFamily: 'JetBrainsMono',
                  ),
                  side: BorderSide(
                    color: preset == p
                        ? CyberpunkColors.primary.withAlpha(120)
                        : CyberpunkColors.border,
                  ),
                  backgroundColor: CyberpunkColors.background,
                ),
            ],
          ),

          // Custom range fields
          if (preset == PortPreset.custom) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _RangeField(controller: fromCtrl, label: 'From port'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _RangeField(controller: toCtrl, label: 'To port'),
                ),
              ],
            ),
          ],

          const SizedBox(height: 12),

          // Start / Stop button
          SizedBox(
            width: double.infinity,
            height: 42,
            child: ElevatedButton.icon(
              onPressed: isScanning ? onStop : onStart,
              icon: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Icon(
                  isScanning ? Icons.stop : Icons.play_arrow,
                  key: ValueKey(isScanning),
                  size: 18,
                ),
              ),
              label: Text(isScanning ? 'STOP SCAN' : 'START SCAN'),
              style: ElevatedButton.styleFrom(
                backgroundColor: isScanning
                    ? CyberpunkColors.danger
                    : CyberpunkColors.primary,
                foregroundColor: CyberpunkColors.background,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                textStyle: const TextStyle(
                  fontFamily: 'JetBrainsMono',
                  fontSize: 13,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn().slideY(begin: -0.04);
  }

  static String _presetLabel(PortPreset p) {
    switch (p) {
      case PortPreset.top100:
        return 'Top 100';
      case PortPreset.top1000:
        return 'Top 1000';
      case PortPreset.custom:
        return 'Custom';
    }
  }
}

class _RangeField extends StatelessWidget {
  const _RangeField({required this.controller, required this.label});

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      style: const TextStyle(
        fontFamily: 'JetBrainsMono',
        fontSize: 13,
        color: CyberpunkColors.textPrimary,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(
          color: CyberpunkColors.textSecondary,
          fontSize: 12,
        ),
        filled: true,
        fillColor: CyberpunkColors.background,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: CyberpunkColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: CyberpunkColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: CyberpunkColors.primary),
        ),
      ),
    );
  }
}

// ── Port results list ─────────────────────────────────────────────────────────

class _PortResultList extends StatelessWidget {
  const _PortResultList({required this.results, this.showFiltered = false});

  final List<PortResult> results;
  final bool showFiltered;

  @override
  Widget build(BuildContext context) {
    // Filter: by default hide filtered ports (they are usually just noise)
    final visible = showFiltered
        ? [...results]
        : results.where((r) => r.state != PortState.filtered).toList();

    // Sort: open → closed → filtered
    final sorted = visible
      ..sort((a, b) {
        if (a.state == b.state) return a.port.compareTo(b.port);
        if (a.state == PortState.open) return -1;
        if (b.state == PortState.open) return 1;
        if (a.state == PortState.closed) return -1;
        if (b.state == PortState.closed) return 1;
        return a.port.compareTo(b.port);
      });

    if (sorted.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.visibility_off,
              color: CyberpunkColors.warning,
              size: 32,
            ),
            const SizedBox(height: 12),
            Text(
              'All ports are filtered',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: CyberpunkColors.textSecondary,
                fontFamily: 'JetBrainsMono',
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Tap "Show filtered" above to see them',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: CyberpunkColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      itemCount: sorted.length,
      itemBuilder: (context, index) {
        final port = sorted[index];
        return _PortRow(port: port).animate().fadeIn(
          delay: Duration(milliseconds: (index * 10).clamp(0, 200)),
        );
      },
    );
  }
}

class _PortRow extends StatelessWidget {
  const _PortRow({required this.port});

  final PortResult port;

  @override
  Widget build(BuildContext context) {
    final stateColor = _stateColor(port.state);
    final stateLabel = port.state.name.toUpperCase();

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: CyberpunkColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: port.state == PortState.open
              ? stateColor.withAlpha(80)
              : CyberpunkColors.border,
        ),
      ),
      child: Row(
        children: [
          // Port number
          SizedBox(
            width: 54,
            child: Text(
              '${port.port}',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontFamily: 'JetBrainsMono',
                color: CyberpunkColors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          // State badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: stateColor.withAlpha(22),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: stateColor.withAlpha(80)),
            ),
            child: Text(
              stateLabel,
              style: const TextStyle(
                fontSize: 10,
                letterSpacing: 0.8,
                fontFamily: 'JetBrainsMono',
              ).copyWith(color: stateColor),
            ),
          ),
          const SizedBox(width: 10),

          // Service + banner
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  port.service ?? '—',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: CyberpunkColors.textPrimary,
                  ),
                ),
                if (port.banner != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    port.banner!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 10,
                      color: CyberpunkColors.textSecondary,
                      fontFamily: 'JetBrainsMono',
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Color _stateColor(PortState s) {
    switch (s) {
      case PortState.open:
        return CyberpunkColors.primary;
      case PortState.closed:
        return CyberpunkColors.textSecondary;
      case PortState.filtered:
        return CyberpunkColors.warning;
    }
  }
}

// ── Helper widgets ────────────────────────────────────────────────────────────

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(18),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withAlpha(80)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          color: color,
          fontFamily: 'JetBrainsMono',
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.isScanning, this.error});

  final bool isScanning;
  final String? error;

  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Error: $error',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: CyberpunkColors.danger),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    if (isScanning) {
      return const Center(
        child: CircularProgressIndicator(
          color: CyberpunkColors.primary,
          strokeWidth: 2,
        ),
      );
    }
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.lan_outlined,
            size: 40,
            color: CyberpunkColors.textSecondary.withAlpha(80),
          ),
          const SizedBox(height: 12),
          Text(
            'Select a preset and press START SCAN',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: CyberpunkColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
