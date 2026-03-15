import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:logger/logger.dart';

/// Type of result emitted by [VpnBridge.startScan] and [VpnBridge.startCapture].
enum VpnResultType {
  /// ARP table entries from the Kotlin service context (IP -> MAC).
  arp,

  /// SSDP/UPnP M-SEARCH replies (IP -> SERVER header string).
  ssdp,

  /// NetBIOS Node Status replies (IP -> "PCNAME (WORKGROUP)").
  netbios,

  /// mDNS/DNS-SD replies (IP -> "DeviceName [service]").
  mdns,

  /// Discovery scan finished normally.
  done,

  /// A generic error occurred (legacy/discovery path).
  error,

  // Capture mode
  dns,
  flow,
  tcpSession,
  diag,
  captureStarted,
  captureStopped,
  captureError,
}

/// A single result item streamed by [VpnBridge].
class VpnScanResult {
  const VpnScanResult(this.type, this.data, {this.errorMessage});

  final VpnResultType type;
  final Map<String, String> data;
  final String? errorMessage;
}

enum VpnMode { discovery, capture }

class VpnBridge {
  VpnBridge._();

  static const _method = MethodChannel('com.ghostscan/vpn');
  static const _events = EventChannel('com.ghostscan/vpn_results');

  static final _log = Logger(printer: SimplePrinter(colors: false));

  static StreamController<VpnScanResult>? _controller;
  static StreamSubscription<dynamic>? _rawSub;
  static VpnMode? _activeMode;
  static int _activeSessionId = 0;
  static int _sessionCounter = 0;
  static Future<void> Function()? _onDiscoveryStopRequested;
  static Future<void> Function()? _onCaptureStopRequested;

  static VpnMode? get activeMode => _activeMode;

  static void claimMode(VpnMode mode) {
    _activeMode = mode;
  }

  static void releaseMode(VpnMode mode) {
    if (_activeMode == mode) _activeMode = null;
  }

  static void bindDiscoveryStop(Future<void> Function()? callback) {
    _onDiscoveryStopRequested = callback;
  }

  static void bindCaptureStop(Future<void> Function()? callback) {
    _onCaptureStopRequested = callback;
  }

  static Future<VpnMode?> preemptForStart(VpnMode nextMode) async {
    final current = _activeMode;
    if (current == null || current == nextMode) return null;

    if (current == VpnMode.discovery) {
      await _onDiscoveryStopRequested?.call();
      await stop();
    } else {
      await _onCaptureStopRequested?.call();
      await stopCapture();
    }
    return current;
  }

  // Permission
  static Future<bool> hasPermission() async {
    if (!Platform.isAndroid) return false;
    try {
      return await _method.invokeMethod<bool>('vpnHasPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requestPermission() async {
    if (!Platform.isAndroid) return false;
    try {
      return await _method.invokeMethod<bool>('prepareVpn') ?? false;
    } catch (_) {
      return false;
    }
  }

  // Discovery mode
  static Stream<VpnScanResult> startScan({
    required String subnet,
    List<String> aliveIps = const [],
  }) {
    if (!Platform.isAndroid) return const Stream.empty();

    final sessionId = ++_sessionCounter;
    _activeSessionId = sessionId;
    _activeMode = VpnMode.discovery;
    _teardown();
    final controller = StreamController<VpnScanResult>.broadcast(
      onCancel: _teardown,
    );
    _controller = controller;

    _rawSub = _events.receiveBroadcastStream().listen(
      (event) {
        if (sessionId != _activeSessionId) return;
        if (event is! Map) return;
        final result = _parse(event);
        _log.d('[VPN] ${result.type} -> ${result.data}');
        controller.add(result);
        if (result.type == VpnResultType.done ||
            result.type == VpnResultType.error) {
          _clearActiveSession(sessionId);
          controller.close();
        }
      },
      onError: (Object e) {
        if (sessionId != _activeSessionId) return;
        _log.w('[VPN] event stream error: $e');
        _clearActiveSession(sessionId);
        controller.close();
      },
    );

    _method
        .invokeMethod<void>('startVpnScan', {
          'subnet': subnet,
          'aliveIps': aliveIps,
        })
        .catchError((Object e) {
          if (sessionId != _activeSessionId) return;
          _log.w('[VPN] startVpnScan failed: $e');
          _clearActiveSession(sessionId);
          controller.close();
        });

    return controller.stream;
  }

  static Future<void> stop() async {
    if (!Platform.isAndroid) return;
    _activeMode = null;
    _activeSessionId = 0;
    try {
      await _method.invokeMethod<void>('stopVpnScan');
    } catch (_) {}
    _teardown();
  }

  // Capture mode
  static Stream<VpnScanResult> startCapture({String mode = 'full'}) {
    if (!Platform.isAndroid) return const Stream.empty();

    final sessionId = ++_sessionCounter;
    _activeSessionId = sessionId;
    _activeMode = VpnMode.capture;
    _teardown();
    final controller = StreamController<VpnScanResult>.broadcast(
      onCancel: _teardown,
    );
    _controller = controller;

    _rawSub = _events.receiveBroadcastStream().listen(
      (event) {
        if (sessionId != _activeSessionId) return;
        if (event is! Map) return;
        final result = _parse(event);
        _log.d('[VPN-CAP] ${result.type} -> ${result.data}');
        controller.add(result);
        if (result.type == VpnResultType.captureStopped ||
            result.type == VpnResultType.captureError ||
            result.type == VpnResultType.error) {
          _clearActiveSession(sessionId);
          controller.close();
        }
      },
      onError: (Object e) {
        if (sessionId != _activeSessionId) return;
        _log.w('[VPN-CAP] stream error: $e');
        _clearActiveSession(sessionId);
        controller.close();
      },
    );

    _method.invokeMethod<void>('startVpnCapture', {'mode': mode}).catchError((
      Object e,
    ) {
      if (sessionId != _activeSessionId) return;
      _log.w('[VPN-CAP] startVpnCapture failed: $e');
      _clearActiveSession(sessionId);
      controller.close();
    });

    return controller.stream;
  }

  static Future<void> stopCapture() async {
    if (!Platform.isAndroid) return;
    _activeMode = null;
    _activeSessionId = 0;
    try {
      await _method.invokeMethod<void>('stopVpnCapture');
    } catch (_) {}
    _teardown();
  }

  // Internals
  static void _teardown() {
    _rawSub?.cancel();
    _rawSub = null;
    _controller?.close();
    _controller = null;
  }

  static void _clearActiveSession(int sessionId) {
    if (_activeSessionId != sessionId) return;
    _activeMode = null;
    _activeSessionId = 0;
  }

  static VpnScanResult _parse(Map<dynamic, dynamic> event) {
    final type = switch (event['type'] as String?) {
      'arp' => VpnResultType.arp,
      'ssdp' => VpnResultType.ssdp,
      'netbios' => VpnResultType.netbios,
      'mdns' => VpnResultType.mdns,
      'done' => VpnResultType.done,
      'dns' => VpnResultType.dns,
      'flow' => VpnResultType.flow,
      'tcp_session' => VpnResultType.tcpSession,
      'diag' => VpnResultType.diag,
      'capture_started' => VpnResultType.captureStarted,
      'capture_stopped' => VpnResultType.captureStopped,
      'capture_error' => VpnResultType.captureError,
      _ => VpnResultType.error,
    };

    final raw = event['data'];
    final data = (raw is Map)
        ? raw.map((k, v) => MapEntry(k.toString(), v.toString()))
        : <String, String>{};

    final error =
        (type == VpnResultType.error || type == VpnResultType.captureError)
        ? (data['message'] ?? 'unknown error')
        : null;

    return VpnScanResult(type, data, errorMessage: error);
  }
}
