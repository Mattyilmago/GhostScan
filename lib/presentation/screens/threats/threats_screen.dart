import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/cyberpunk_theme.dart';

class ThreatsScreen extends StatelessWidget {
  const ThreatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CyberpunkColors.background,
      appBar: AppBar(title: const Text('THREATS')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // ── Threat summary ───────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: CyberpunkColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: CyberpunkColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _ThreatLevel(
                  label: 'CRITICAL',
                  count: 0,
                  color: CyberpunkColors.danger,
                ),
                _VerticalDivider(),
                _ThreatLevel(
                  label: 'HIGH',
                  count: 0,
                  color: CyberpunkColors.warning,
                ),
                _VerticalDivider(),
                _ThreatLevel(
                  label: 'MEDIUM',
                  count: 0,
                  color: const Color(0xFFFFD700),
                ),
                _VerticalDivider(),
                _ThreatLevel(
                  label: 'LOW',
                  count: 0,
                  color: CyberpunkColors.primary,
                ),
              ],
            ),
          ).animate().fadeIn(),
          const SizedBox(height: 24),
          Text(
            'SECURITY TOOLS',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              letterSpacing: 2,
              color: CyberpunkColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          ..._tools.map(
            (t) => _ToolCard(
              tool: t,
            ).animate().fadeIn(delay: (60 * _tools.indexOf(t)).ms),
          ),
        ],
      ),
    );
  }

  static final _tools = [
    _ToolInfo(
      icon: Icons.bug_report_outlined,
      title: 'Vulnerability Scanner',
      subtitle: 'CVE check · Risk scoring · Remediation tips',
      color: CyberpunkColors.danger,
      badge: 'Phase 5',
    ),
    _ToolInfo(
      icon: Icons.swap_horiz,
      title: 'ARP Monitor',
      subtitle: 'ARP spoofing detection · Gateway MAC validation',
      color: CyberpunkColors.warning,
      badge: 'Phase 5',
    ),
    _ToolInfo(
      icon: Icons.password,
      title: 'Password Auditor',
      subtitle: 'Default credentials check · No brute force',
      color: CyberpunkColors.secondary,
      badge: 'Phase 5',
    ),
    _ToolInfo(
      icon: Icons.public,
      title: 'IP Reputation',
      subtitle: 'AbuseIPDB · VirusTotal · Shodan lookup',
      color: CyberpunkColors.primary,
      badge: 'Phase 5',
    ),
  ];
}

class _ThreatLevel extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _ThreatLevel({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          count.toString(),
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontFamily: 'JetBrainsMono',
            color: color,
            fontSize: 24,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: color.withAlpha(180),
            letterSpacing: 1,
            fontSize: 9,
          ),
        ),
      ],
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 36, color: CyberpunkColors.border);
  }
}

class _ToolInfo {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final String badge;

  const _ToolInfo({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.badge,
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
          onTap: () {},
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
                Icon(
                  Icons.chevron_right,
                  color: CyberpunkColors.textSecondary,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
