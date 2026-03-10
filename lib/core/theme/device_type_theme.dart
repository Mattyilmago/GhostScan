import 'package:flutter/material.dart';

import '../../domain/entities/device_type.dart';
import 'cyberpunk_theme.dart';

/// Shared color / icon / label mappings for [DeviceType].
///
/// Use this in both the scanner list and the device detail screen so the
/// appearance is always consistent.
abstract final class DeviceTypeTheme {
  // ── Colors ─────────────────────────────────────────────────────────────────
  static Color colorFor(DeviceType type) => switch (type) {
    DeviceType.router => CyberpunkColors.primary, // neon cyan-green
    DeviceType.phone => CyberpunkColors.secondary, // electric purple
    DeviceType.computer => CyberpunkColors.warning, // neon orange
    DeviceType.printer => const Color(0xFF9C27B0), // deep purple
    DeviceType.iot => CyberpunkColors.danger, // neon red
    DeviceType.smartTv => const Color(0xFF00BCD4), // cyan-teal
    DeviceType.unknown => CyberpunkColors.textSecondary,
  };

  // ── Icons ──────────────────────────────────────────────────────────────────
  static IconData iconFor(DeviceType type) => switch (type) {
    DeviceType.router => Icons.router,
    DeviceType.phone => Icons.smartphone,
    DeviceType.computer => Icons.computer,
    DeviceType.printer => Icons.print,
    DeviceType.iot => Icons.memory,
    DeviceType.smartTv => Icons.tv,
    DeviceType.unknown => Icons.device_unknown,
  };

  // ── Short labels ───────────────────────────────────────────────────────────
  static String labelFor(DeviceType type) => switch (type) {
    DeviceType.router => 'ROUTER',
    DeviceType.phone => 'PHONE',
    DeviceType.computer => 'PC',
    DeviceType.printer => 'PRINTER',
    DeviceType.iot => 'IOT',
    DeviceType.smartTv => 'TV',
    DeviceType.unknown => 'UNKNOWN',
  };
}
