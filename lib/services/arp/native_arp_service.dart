import 'dart:io';
import 'package:flutter/services.dart';

/// Queries the kernel ARP cache via the native ioctl(SIOCGARP) bridge.
///
/// On Android 10+ SELinux blocks direct reads of /proc/net/arp for unprivileged
/// apps, but socket-level ioctl is typically permitted.  This service calls a
/// JNI function in arp_helper.cpp that opens a UDP socket and issues
/// SIOCGARP for each IP — no root required.
class NativeArpService {
  static const _channel = MethodChannel('com.ghostscan/arp');

  /// Returns an IP → MAC map for [ips] that are currently in the kernel's ARP
  /// cache.  Returns an empty map on any error, permission denial, or when not
  /// running on Android.
  static Future<Map<String, String>> queryMacs(Iterable<String> ips) async {
    if (!Platform.isAndroid) return {};
    final ipList = ips.toList();
    if (ipList.isEmpty) return {};
    try {
      final result = await _channel.invokeMapMethod<String, String>(
        'queryArp',
        ipList,
      );
      return result ?? {};
    } catch (_) {
      return {};
    }
  }
}
