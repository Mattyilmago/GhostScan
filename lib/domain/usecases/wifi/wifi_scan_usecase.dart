import 'package:wifi_scan/wifi_scan.dart';

/// Thrown when the device's Location Services are OFF system-wide.
/// Android 9+ requires Location to be enabled to return WiFi scan results.
class LocationServiceDisabledException implements Exception {
  const LocationServiceDisabledException();

  @override
  String toString() => 'Location services are disabled';
}

/// A single WiFi access point with computed channel and security info.
class WifiNetwork {
  const WifiNetwork({
    required this.ssid,
    required this.bssid,
    required this.rssi,
    required this.channel,
    required this.frequencyGhz,
    required this.security,
    required this.is5GHz,
  });

  final String ssid;
  final String bssid;
  final int rssi; // dBm, negative
  final int channel;
  final double frequencyGhz;
  final String security;
  final bool is5GHz;

  /// Signal quality 0–100.
  int get signalQuality {
    if (rssi >= -50) return 100;
    if (rssi <= -100) return 0;
    return ((rssi + 100) * 2).clamp(0, 100);
  }

  /// Visual bar count 1–4.
  int get bars {
    if (rssi >= -60) return 4;
    if (rssi >= -70) return 3;
    if (rssi >= -80) return 2;
    return 1;
  }
}

/// Scans available WiFi access points using the `wifi_scan` package.
class WifiScanUseCase {
  /// Returns a snapshot of nearby access points, sorted by signal strength.
  Future<List<WifiNetwork>> scan() async {
    // Check permission / capability
    final canStart = await WiFiScan.instance.canStartScan(
      askPermissions: false,
    );
    if (canStart == CanStartScan.noLocationServiceDisabled) {
      throw const LocationServiceDisabledException();
    }
    if (canStart == CanStartScan.yes) {
      await WiFiScan.instance.startScan();
      // Give the adapter time to collect results
      await Future<void>.delayed(const Duration(seconds: 2));
    }

    final canGet = await WiFiScan.instance.canGetScannedResults(
      askPermissions: false,
    );
    if (canGet == CanGetScannedResults.noLocationServiceDisabled) {
      throw const LocationServiceDisabledException();
    }
    if (canGet != CanGetScannedResults.yes) {
      throw Exception('Cannot read WiFi scan results: $canGet');
    }

    final results = await WiFiScan.instance.getScannedResults();
    return results.map(_fromAp).where((n) => n.ssid.isNotEmpty).toList()
      ..sort((a, b) => b.rssi.compareTo(a.rssi));
  }

  static WifiNetwork _fromAp(WiFiAccessPoint ap) {
    final freq = ap.frequency; // MHz
    final channel = _freqToChannel(freq);
    final is5GHz = freq >= 4900;

    return WifiNetwork(
      ssid: ap.ssid,
      bssid: ap.bssid,
      rssi: ap.level,
      channel: channel,
      frequencyGhz: freq / 1000.0,
      security: _parseSecurity(ap.capabilities),
      is5GHz: is5GHz,
    );
  }

  static int _freqToChannel(int freqMhz) {
    if (freqMhz == 2484) return 14;
    if (freqMhz >= 2412 && freqMhz <= 2472) {
      return ((freqMhz - 2412) ~/ 5) + 1;
    }
    // 5 GHz band
    if (freqMhz >= 5170 && freqMhz <= 5825) {
      return ((freqMhz - 5170) ~/ 5) + 34;
    }
    return 0;
  }

  static String _parseSecurity(String capabilities) {
    final c = capabilities.toUpperCase();
    if (c.contains('WPA3')) return 'WPA3';
    if (c.contains('WPA2')) return 'WPA2';
    if (c.contains('WPA')) return 'WPA';
    if (c.contains('WEP')) return 'WEP';
    return 'Open';
  }
}
