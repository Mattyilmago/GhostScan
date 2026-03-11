import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/cyberpunk_theme.dart';

class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CyberpunkColors.background,
      appBar: AppBar(title: const Text('TOOLS')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'NETWORK DIAGNOSTICS',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              letterSpacing: 2,
              color: CyberpunkColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.4,
            children: _buildTools(context)
                .asMap()
                .entries
                .map(
                  (e) => _ToolTile(
                    tool: e.value,
                  ).animate().fadeIn(delay: (40 * e.key).ms).slideY(begin: 0.1),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  List<_ToolInfo> _buildTools(BuildContext context) => [
    _ToolInfo(
      icon: Icons.dns_outlined,
      title: 'DNS Lookup',
      subtitle: 'A, AAAA, MX, TXT',
      color: CyberpunkColors.primary,
    ),
    _ToolInfo(
      icon: Icons.info_outline,
      title: 'Whois',
      subtitle: 'Domain registration',
      color: CyberpunkColors.secondary,
    ),
    _ToolInfo(
      icon: Icons.lock_outline,
      title: 'SSL Checker',
      subtitle: 'Certificate validity',
      color: CyberpunkColors.warning,
    ),
    _ToolInfo(
      icon: Icons.network_ping,
      title: 'Ping',
      subtitle: 'RTT graph · Jitter',
      color: CyberpunkColors.primary,
      onTap: () => context.push('/tools/ping'),
    ),
    _ToolInfo(
      icon: Icons.route_outlined,
      title: 'Traceroute',
      subtitle: 'Hop visualization',
      color: CyberpunkColors.secondary,
      onTap: () => context.push('/tools/traceroute'),
    ),
    _ToolInfo(
      icon: Icons.power_settings_new,
      title: 'Wake-on-LAN',
      subtitle: 'Magic packet',
      color: CyberpunkColors.warning,
    ),
    _ToolInfo(
      icon: Icons.calculate_outlined,
      title: 'Subnet Calc',
      subtitle: 'CIDR helper',
      color: CyberpunkColors.danger,
    ),
    _ToolInfo(
      icon: Icons.map_outlined,
      title: 'IP Geolocation',
      subtitle: 'Map external IPs',
      color: CyberpunkColors.primary,
    ),
    _ToolInfo(
      icon: Icons.security_outlined,
      title: 'HTTP Headers',
      subtitle: 'Security grade',
      color: CyberpunkColors.secondary,
    ),
    _ToolInfo(
      icon: Icons.bluetooth_outlined,
      title: 'BLE Scanner',
      subtitle: 'Nearby devices',
      color: CyberpunkColors.warning,
    ),
    _ToolInfo(
      icon: Icons.share_outlined,
      title: 'mDNS Browser',
      subtitle: 'Bonjour services',
      color: CyberpunkColors.danger,
    ),
  ];
}

class _ToolInfo {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback? onTap;

  const _ToolInfo({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    this.onTap,
  });
}

class _ToolTile extends StatelessWidget {
  final _ToolInfo tool;
  const _ToolTile({required this.tool});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CyberpunkColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: tool.onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: CyberpunkColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: tool.color.withAlpha(25),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: tool.color.withAlpha(80)),
                ),
                child: Icon(tool.icon, color: tool.color, size: 18),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tool.title,
                    style: Theme.of(
                      context,
                    ).textTheme.titleSmall?.copyWith(fontSize: 13),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tool.subtitle,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(fontSize: 11),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
