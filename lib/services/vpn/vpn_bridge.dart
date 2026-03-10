import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:logger/logger.dart';

/// Type of result emitted by [VpnBridge.startScan].
enum VpnResultType {
  /// ARP table entries from the Kotlin service context (IP → MAC).
  /// Only populated on OEM builds with looser SELinux policies.
  arp,

  /// SSDP/UPnP M-SEARCH replies (IP → SERVER header string).
  /// Reliably populated for routers, Windows PCs and UPnP smart devices.
  ssdp,

  /// NetBIOS Node Status replies (IP → "PCNAME (WORKGROUP)").
  /// Populated for Windows PCs and Samba-enabled Linux/NAS devices.
  netbios,

  /// mDNS/DNS-SD replies (IP → "DeviceName [service]").
  /// Populated for iPhones, Android TV, Chromecast, Mac, smart speakers.
  mdns,

  /// Scan finished normally.
  done,

  /// An error occurred (see [VpnScanResult.errorMessage]).
  error,
}

/// A single result item streamed by [VpnBridge.startScan].
class VpnScanResult {
  const VpnScanResult(this.type, this.data, {this.errorMessage});

  final VpnResultType type;

  /// IP → value map:
  ///   - [VpnResultType.arp]  → IP : MAC address
  ///   - [VpnResultType.ssdp] → IP : SERVER string (e.g. "MiniUPnPd/2.1")
  final Map<String, String> data;

  final String? errorMessage;
}

/// Dart bridge to [GhostVpnService].
///
/// Usage:
/// ```dart
/// final granted = await VpnBridge.requestPermission();
/// if (!granted) return;
///
/// final sub = VpnBridge.startScan(subnet: '192.168.1.0').listen((result) {
///   switch (result.type) {
///     case VpnResultType.ssdp: print(result.data); break;
///     case VpnResultType.done: print('finished'); break;
///     default: break;
///   }
/// });
/// // Cancel sub when no longer needed.
/// ```
class VpnBridge {
  VpnBridge._();

  static const _method = MethodChannel('com.ghostscan/vpn');
  static const _events = EventChannel('com.ghostscan/vpn_results');

  static final _log = Logger(printer: SimplePrinter(colors: false));

  static StreamController<VpnScanResult>? _controller;
  static StreamSubscription<dynamic>? _rawSub;

  // ─────────────────────────────────────────────── permission ─────────────

  /// Returns `true` if the VPN permission has already been granted and no
  /// system dialog needs to be shown.
  static Future<bool> hasPermission() async {
    if (!Platform.isAndroid) return false;
    try {
      return await _method.invokeMethod<bool>('vpnHasPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Shows the Android "Connection request" system dialog.
  /// Returns `true` when the user taps **OK**, `false` if denied or cancelled.
  static Future<bool> requestPermission() async {
    if (!Platform.isAndroid) return false;
    try {
      return await _method.invokeMethod<bool>('prepareVpn') ?? false;
    } catch (_) {
      return false;
    }
  }

  // ─────────────────────────────────────────────── scan ───────────────────

  /// Starts [GhostVpnService] and returns a broadcast stream of scan results.
  ///
  /// The stream closes automatically when the service finishes (after ~5 s)
  /// or when [stop] is called.
  ///
  /// [subnet] — the /24 network base address, e.g. "192.168.1.0".
  /// [aliveIps] — optional list to constrain SSDP filtering.
  static Stream<VpnScanResult> startScan({
    required String subnet,
    List<String> aliveIps = const [],
  }) {
    if (!Platform.isAndroid) return const Stream.empty();

    _teardown();

    final controller = StreamController<VpnScanResult>.broadcast(
      onCancel: _teardown,
    );
    _controller = controller;

    _rawSub = _events.receiveBroadcastStream().listen(
      (event) {
        if (event is! Map) return;
        final result = _parse(event);
        _log.d('[VPN] ${result.type} → ${result.data}');
        controller.add(result);
        if (result.type == VpnResultType.done ||
            result.type == VpnResultType.error) {
          controller.close();
        }
      },
      onError: (Object e) {
        _log.w('[VPN] event stream error: $e');
        controller.close();
      },
    );

    _method
        .invokeMethod<void>('startVpnScan', {
          'subnet': subnet,
          'aliveIps': aliveIps,
        })
        .catchError((Object e) {
          _log.w('[VPN] startVpnScan failed: $e');
          controller.close();
        });

    return controller.stream;
  }

  /// Stops the VPN service and frees resources.
  static Future<void> stop() async {
    if (!Platform.isAndroid) return;
    try {
      await _method.invokeMethod<void>('stopVpnScan');
    } catch (_) {}
    _teardown();
  }

  // ─────────────────────────────────────────────── internals ──────────────

  static void _teardown() {
    _rawSub?.cancel();
    _rawSub = null;
    _controller?.close();
    _controller = null;
  }

  static VpnScanResult _parse(Map<dynamic, dynamic> event) {
    final type = switch (event['type'] as String?) {
      'arp' => VpnResultType.arp,
      'ssdp' => VpnResultType.ssdp,
      'netbios' => VpnResultType.netbios,
      'mdns' => VpnResultType.mdns,
      'done' => VpnResultType.done,
      _ => VpnResultType.error,
    };

    final raw = event['data'];
    final data = (raw is Map)
        ? raw.map((k, v) => MapEntry(k.toString(), v.toString()))
        : <String, String>{};

    final error = (type == VpnResultType.error)
        ? (data['message'] ?? 'unknown error')
        : null;

    return VpnScanResult(type, data, errorMessage: error);
  }
}
