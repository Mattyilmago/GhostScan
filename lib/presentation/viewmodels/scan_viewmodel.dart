import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/device.dart';
import '../../domain/usecases/scan/scan_lan_usecase.dart';

// ── State model ───────────────────────────────────────────────────────────────

enum ScanStatus { idle, scanning, done, error }

/// Immutable snapshot of the LAN scanner state.
///
/// The UI rebuilds only when this object changes — Riverpod does the diffing.
class ScanState {
  const ScanState({
    this.status = ScanStatus.idle,
    this.devices = const [],
    this.scanned = 0,
    this.total = 254,
    this.localIp,
    this.error,
  });

  final ScanStatus status;

  /// Devices discovered so far (grows live during scanning).
  final List<Device> devices;

  /// Number of IPs probed so far.
  final int scanned;

  /// Total IPs to probe (always 254 for a /24 subnet).
  final int total;

  /// The phone's own IP on the current WiFi network.
  final String? localIp;

  /// Non-null only when [status] is [ScanStatus.error].
  final String? error;

  double get progress => total == 0 ? 0 : scanned / total;
  bool get isScanning => status == ScanStatus.scanning;

  ScanState copyWith({
    ScanStatus? status,
    List<Device>? devices,
    int? scanned,
    int? total,
    String? localIp,
    String? error,
  }) => ScanState(
    status: status ?? this.status,
    devices: devices ?? this.devices,
    scanned: scanned ?? this.scanned,
    total: total ?? this.total,
    localIp: localIp ?? this.localIp,
    error: error ?? this.error,
  );
}

// ── ViewModel ─────────────────────────────────────────────────────────────────

/// Controls the LAN scan lifecycle and exposes [ScanState] to the UI.
///
/// Calling [startScan] subscribes to the [ScanLanUseCase] stream and updates
/// the state for each discovered device. The UI reacts automatically via
/// Riverpod's `ref.watch`.
class ScanNotifier extends StateNotifier<ScanState> {
  ScanNotifier(this._useCase) : super(const ScanState());

  final ScanLanUseCase _useCase;
  StreamSubscription<Device>? _sub;

  Future<void> startScan() async {
    if (state.isScanning) return;

    // Fetch local IP before starting so the UI can display it immediately.
    final localIp = await _useCase.getLocalIp();
    if (localIp == null) {
      state = state.copyWith(
        status: ScanStatus.error,
        error: 'Not connected to WiFi',
      );
      return;
    }

    state = ScanState(
      status: ScanStatus.scanning,
      localIp: localIp,
      total: 254,
    );

    await _sub?.cancel();
    _sub = _useCase.execute().listen(
      (device) {
        // Replace an existing entry with the same IP (silent pass may update
        // MAC for a previously MAC-less device) or append a new one.
        final list = [...state.devices];
        final idx = list.indexWhere((d) => d.ip == device.ip);
        if (idx >= 0) {
          list[idx] = device;
        } else {
          list.add(device);
        }
        // Keep the list sorted numerically by IP address for a tidy display.
        list.sort((a, b) => _ipToInt(a.ip).compareTo(_ipToInt(b.ip)));
        state = state.copyWith(devices: list, scanned: state.scanned + 1);
      },
      onDone: () {
        state = state.copyWith(status: ScanStatus.done);
      },
      onError: (Object e) {
        state = state.copyWith(status: ScanStatus.error, error: e.toString());
      },
    );
  }

  /// Converts a dotted-decimal IPv4 string to a 32-bit integer for numeric
  /// sorting (e.g. "192.168.1.10" → 0xC0A8010A).
  static int _ipToInt(String ip) {
    final p = ip.split('.');
    if (p.length != 4) return 0;
    return ((int.tryParse(p[0]) ?? 0) << 24) |
        ((int.tryParse(p[1]) ?? 0) << 16) |
        ((int.tryParse(p[2]) ?? 0) << 8) |
        (int.tryParse(p[3]) ?? 0);
  }

  void reset() {
    _sub?.cancel();
    state = const ScanState();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
