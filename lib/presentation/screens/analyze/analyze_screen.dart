import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/cyberpunk_theme.dart';

class AnalyzeScreen extends StatelessWidget {
  const AnalyzeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CyberpunkColors.background,
      appBar: AppBar(title: const Text('ANALYZE')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'CAPTURE & INSPECT',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              letterSpacing: 2,
              color: CyberpunkColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          ..._tools.map(
            (t) => _ToolCard(
              tool: t,
            ).animate().fadeIn(delay: (50 * _tools.indexOf(t)).ms),
          ),
        ],
      ),
    );
  }

  static final _tools = [
    _ToolInfo(
      icon: Icons.network_check,
      title: 'Traffic Device Monitor',
      subtitle: 'Monitor del traffico del telefono in tempo reale',
      color: CyberpunkColors.primary,
      badge: 'Ready',
      route: '/analyze/traffic-device-monitor',
    ),
    _ToolInfo(
      icon: Icons.http,
      title: 'HTTP Inspector',
      subtitle: 'Intercept HTTP/HTTPS requests · View headers & body',
      color: CyberpunkColors.secondary,
      badge: 'Phase 4',
    ),
    _ToolInfo(
      icon: Icons.wifi_find,
      title: 'WiFi Analyzer',
      subtitle: 'Nearby SSIDs · Channel congestion · Signal history',
      color: CyberpunkColors.warning,
      badge: 'Ready',
      route: '/analyze/wifi',
    ),
    _ToolInfo(
      icon: Icons.cell_tower,
      title: 'Evil Twin Detector',
      subtitle: 'Rogue AP detection · Same SSID different BSSID',
      color: CyberpunkColors.danger,
      badge: 'Phase 5',
    ),
  ];
}

class _ToolInfo {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final String badge;
  final String? route;

  const _ToolInfo({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.badge,
    this.route,
  });
}

class _ToolCard extends StatelessWidget {
  final _ToolInfo tool;
  const _ToolCard({required this.tool});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: CyberpunkColors.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: tool.route != null ? () => context.push(tool.route!) : null,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: CyberpunkColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: tool.color.withAlpha(25),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: tool.color.withAlpha(80)),
                  ),
                  child: Icon(tool.icon, color: tool.color, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tool.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        tool.subtitle,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: tool.color.withAlpha(20),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: tool.color.withAlpha(60)),
                  ),
                  child: Text(
                    tool.badge,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: tool.color,
                      fontSize: 9,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
