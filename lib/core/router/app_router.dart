import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/device.dart';
import '../../presentation/screens/analyze/analyze_screen.dart';
import '../../presentation/screens/analyze/traffic_device_monitor_screen.dart';
import '../../presentation/screens/analyze/wifi_analyzer_screen.dart';
import '../../presentation/screens/dashboard/dashboard_screen.dart';
import '../../presentation/screens/main_scaffold.dart';
import '../../presentation/screens/onboarding/permission_screen.dart';
import '../../presentation/screens/port_scanner/port_scanner_screen.dart';
import '../../presentation/screens/scanner/device_detail_screen.dart';
import '../../presentation/screens/scanner/scanner_screen.dart';
import '../../presentation/screens/threats/threats_screen.dart';
import '../../presentation/screens/tools/ping_screen.dart';
import '../../presentation/screens/tools/tools_screen.dart';
import '../../presentation/screens/tools/traceroute_screen.dart';

/// Whether the onboarding flow has already been completed.
/// Overridden in main() before running the app.
final onboardingCompleteProvider = Provider<bool>((ref) => true);

final routerProvider = Provider<GoRouter>((ref) {
  final onboardingComplete = ref.watch(onboardingCompleteProvider);

  return GoRouter(
    initialLocation: onboardingComplete
        ? '/dashboard'
        : '/onboarding/permissions',
    routes: [
      // ── Onboarding ──────────────────────────────────────────────────────
      GoRoute(
        path: '/onboarding/permissions',
        builder: (context, state) => const PermissionScreen(),
      ),

      // ── Main shell with bottom navigation ───────────────────────────────
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainScaffold(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/dashboard',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/scan',
                builder: (context, state) => const ScannerScreen(),
                routes: [
                  GoRoute(
                    path: 'device',
                    builder: (context, state) {
                      final device = state.extra as Device;
                      return DeviceDetailScreen(device: device);
                    },
                    routes: [
                      GoRoute(
                        path: 'port-scanner',
                        builder: (context, state) {
                          final device = state.extra as Device;
                          return PortScannerScreen(device: device);
                        },
                      ),
                      GoRoute(
                        path: 'ping',
                        builder: (context, state) {
                          final ip = state.extra as String?;
                          return PingScreen(initialIp: ip);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/analyze',
                builder: (context, state) => const AnalyzeScreen(),
                routes: [
                  GoRoute(
                    path: 'traffic-device-monitor',
                    builder: (context, state) =>
                        const TrafficDeviceMonitorScreen(),
                  ),
                  GoRoute(
                    path: 'wifi',
                    builder: (context, state) => const WifiAnalyzerScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/threats',
                builder: (context, state) => const ThreatsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/tools',
                builder: (context, state) => const ToolsScreen(),
                routes: [
                  GoRoute(
                    path: 'ping',
                    builder: (context, state) {
                      final ip = state.extra as String?;
                      return PingScreen(initialIp: ip);
                    },
                  ),
                  GoRoute(
                    path: 'traceroute',
                    builder: (context, state) {
                      final ip = state.extra as String?;
                      return TracerouteScreen(initialIp: ip);
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
