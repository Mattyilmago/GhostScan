import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/device.dart';
import '../../domain/usecases/scan/scan_lan_usecase.dart';
import '../../services/vpn/vpn_bridge.dart';
import '../providers/scan_providers.dart' show scanLanUseCaseFactoryProvider;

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
    this.vpnReady = false,
    this.vpnPermissionPending = false,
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

  /// Whether the user has granted VPN permission for SSDP enrichment.
  final bool vpnReady;

  /// True while the VPN permission dialog is visible or being processed.
  final bool vpnPermissionPending;

  double get progress => total == 0 ? 0 : scanned / total;
  bool get isScanning => status == ScanStatus.scanning;

  ScanState copyWith({
    ScanStatus? status,
    List<Device>? devices,
    int? scanned,
    int? total,
    String? localIp,
    String? error,
    bool? vpnReady,
    bool? vpnPermissionPending,
  }) => ScanState(
    status: status ?? this.status,
    devices: devices ?? this.devices,
    scanned: scanned ?? this.scanned,
    total: total ?? this.total,
    localIp: localIp ?? this.localIp,
    error: error ?? this.error,
    vpnReady: vpnReady ?? this.vpnReady,
    vpnPermissionPending: vpnPermissionPending ?? this.vpnPermissionPending,
  );
}

// ── ViewModel ─────────────────────────────────────────────────────────────────

/// Controls the LAN scan lifecycle and exposes [ScanState] to the UI.
///
/// Calling [startScan] subscribes to the [ScanLanUseCase] stream and updates
/// the state for each discovered device. The UI reacts automatically via
/// Riverpod's `ref.watch`.
class ScanNotifier extends StateNotifier<ScanState> {
  ScanNotifier(ScanLanUseCase _, this._ref) : super(const ScanState()) {
    VpnBridge.bindDiscoveryStop(_stopFromPreemption);
    _initVpnPermission();
  }

  final Ref _ref;
  StreamSubscription<Device>? _sub;

  Future<void> _stopFromPreemption() async {
    _sub?.cancel();
    VpnBridge.releaseMode(VpnMode.discovery);
    state = ScanState(vpnReady: state.vpnReady);
  }

  // ─── VPN permission ────────────────────────────────────────────────────────

  /// Checks at boot whether VPN permission was already granted (no dialog).
  Future<void> _initVpnPermission() async {
    final already = await VpnBridge.hasPermission();
    if (already) state = state.copyWith(vpnReady: true);
  }

  /// Shows the Android "Connection request" system dialog and updates state.
  /// Called by the UI banner when the user taps "Allow VPN".
  Future<void> requestVpnPermission() async {
    if (state.vpnPermissionPending || state.vpnReady) return;
    state = state.copyWith(vpnPermissionPending: true);
    final granted = await VpnBridge.requestPermission();
    state = state.copyWith(vpnReady: granted, vpnPermissionPending: false);
  }

  // ─── Scan ──────────────────────────────────────────────────────────────────

  Future<VpnMode?> startScan() async {
    if (state.isScanning) return null;

    final preemptedMode = await VpnBridge.preemptForStart(VpnMode.discovery);
    VpnBridge.claimMode(VpnMode.discovery);

    // Build the use case with the live vpnReady flag directly — avoids a
    // circular provider dependency.
    final useCase = _ref.read(scanLanUseCaseFactoryProvider)(
      vpnReady: state.vpnReady,
    );

    final localIp = await useCase.getLocalIp();
    if (localIp == null) {
      VpnBridge.releaseMode(VpnMode.discovery);
      state = state.copyWith(
        status: ScanStatus.error,
        error: 'Not connected to WiFi',
      );
      return preemptedMode;
    }

    state = ScanState(
      status: ScanStatus.scanning,
      localIp: localIp,
      total: 254,
      vpnReady: state.vpnReady,
    );

    await _sub?.cancel();
    _sub = useCase.execute().listen(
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
        VpnBridge.releaseMode(VpnMode.discovery);
        state = state.copyWith(status: ScanStatus.done);
      },
      onError: (Object e) {
        VpnBridge.releaseMode(VpnMode.discovery);
        state = state.copyWith(status: ScanStatus.error, error: e.toString());
      },
    );

    return preemptedMode;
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
    VpnBridge.releaseMode(VpnMode.discovery);
    VpnBridge.stop();
    state = ScanState(vpnReady: state.vpnReady);
  }

  @override
  void dispose() {
    VpnBridge.bindDiscoveryStop(null);
    _sub?.cancel();
    VpnBridge.releaseMode(VpnMode.discovery);
    super.dispose();
  }
}
