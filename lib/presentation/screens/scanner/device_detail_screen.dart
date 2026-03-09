import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/cyberpunk_theme.dart';
import '../../../data/repositories/device_repository_impl.dart';
import '../../../domain/entities/device.dart';
import '../../../domain/entities/device_type.dart';

class DeviceDetailScreen extends ConsumerWidget {
  const DeviceDetailScreen({super.key, required this.device});

  final Device device;

  static final _fmt = DateFormat('dd MMM yyyy  HH:mm');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final typeColor = _typeColor(device.deviceType);
    final shortName = device.hostname?.split('.').first ?? device.ip;

    return Scaffold(
      backgroundColor: CyberpunkColors.background,
      appBar: AppBar(
        title: Text(shortName),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────────────────────────────
            _buildHeader(context, typeColor),
            const SizedBox(height: 16),

            // ── Device info ─────────────────────────────────────────────────
            _sectionLabel(context, 'DEVICE INFO'),
            const SizedBox(height: 8),
            _InfoCard(
              rows: [
                ('IP Address', device.ip, true),
                ('MAC Address', device.mac.isNotEmpty ? device.mac : '—', true),
                ('Hostname', device.hostname ?? '—', false),
                ('Vendor', device.vendor ?? '—', false),
                ('Type', device.deviceType.name.toUpperCase(), false),
              ],
            ),
            const SizedBox(height: 16),

            // ── Timestamps ──────────────────────────────────────────────────
            _sectionLabel(context, 'TIMESTAMPS'),
            const SizedBox(height: 8),
            _InfoCard(
              rows: [
                ('First Seen', _fmt.format(device.firstSeen), false),
                ('Last Seen', _fmt.format(device.lastSeen), false),
                ('Trusted', device.isTrusted ? 'YES' : 'NO', false),
              ],
            ),
            const SizedBox(height: 16),

            // ── Quick actions ───────────────────────────────────────────────
            _sectionLabel(context, 'QUICK ACTIONS'),
            const SizedBox(height: 8),
            _buildActions(context, ref),
            const SizedBox(height: 16),

            // ── Open ports ──────────────────────────────────────────────────
            _sectionLabel(context, 'OPEN PORTS'),
            const SizedBox(height: 8),
            _buildEmptyPorts(context),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, Color typeColor) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: CyberpunkColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: typeColor.withAlpha(80)),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: typeColor.withAlpha(25),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: typeColor.withAlpha(100)),
            ),
            child: Icon(
              _typeIcon(device.deviceType),
              color: typeColor,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  device.ip,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontFamily: 'JetBrainsMono',
                    color: CyberpunkColors.textPrimary,
                  ),
                ),
                if (device.hostname != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    device.hostname!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: CyberpunkColors.textSecondary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: typeColor.withAlpha(20),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: typeColor.withAlpha(80)),
            ),
            child: Text(
              device.deviceType.name.toUpperCase(),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: typeColor,
                letterSpacing: 1,
                fontFamily: 'JetBrainsMono',
                fontSize: 10,
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn().slideY(begin: -0.04);
  }

  Widget _buildActions(BuildContext context, WidgetRef ref) {
    final canTrust = device.id > 0;
    final trustLabel = device.isTrusted ? 'UNTRUST' : 'TRUST';
    final trustIcon = device.isTrusted
        ? Icons.shield_outlined
        : Icons.verified_user;
    final trustColor = device.isTrusted
        ? CyberpunkColors.danger
        : CyberpunkColors.primary;

    return Column(
      children: [
        Row(
          children: [
            _ActionButton(
              icon: Icons.lan_outlined,
              label: 'PORT SCAN',
              color: CyberpunkColors.secondary,
              enabled: false,
              phase: 'phase 3',
              onTap: () {},
            ),
            const SizedBox(width: 8),
            _ActionButton(
              icon: Icons.network_ping,
              label: 'PING',
              color: CyberpunkColors.warning,
              enabled: false,
              phase: 'phase 3',
              onTap: () {},
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _ActionButton(
              icon: Icons.power_settings_new,
              label: 'WAKE ON LAN',
              color: CyberpunkColors.secondary,
              enabled: false,
              phase: 'phase 3',
              onTap: () {},
            ),
            const SizedBox(width: 8),
            _ActionButton(
              icon: trustIcon,
              label: trustLabel,
              color: trustColor,
              enabled: canTrust,
              phase: null,
              onTap: () async {
                await ref
                    .read(deviceRepositoryProvider)
                    .setTrusted(device.id, trusted: !device.isTrusted);
                if (context.mounted) context.pop();
              },
            ),
          ],
        ),
      ],
    ).animate().fadeIn(delay: 100.ms);
  }

  Widget _buildEmptyPorts(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28),
      decoration: BoxDecoration(
        color: CyberpunkColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: CyberpunkColors.border),
      ),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.lan_outlined,
              color: CyberpunkColors.textSecondary.withAlpha(80),
              size: 32,
            ),
            const SizedBox(height: 10),
            Text(
              'No port scan performed yet',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: CyberpunkColors.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Use Port Scan to enumerate open ports',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 10,
                color: CyberpunkColors.textSecondary.withAlpha(160),
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: 200.ms);
  }

  Widget _sectionLabel(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.only(left: 2),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: CyberpunkColors.textSecondary,
        letterSpacing: 2,
        fontSize: 11,
      ),
    ),
  );

  static Color _typeColor(DeviceType type) => switch (type) {
    DeviceType.router => CyberpunkColors.primary,
    DeviceType.phone => CyberpunkColors.secondary,
    DeviceType.computer => CyberpunkColors.warning,
    DeviceType.printer => const Color(0xFF9C27B0),
    DeviceType.iot => CyberpunkColors.danger,
    DeviceType.smartTv => const Color(0xFF00BCD4),
    DeviceType.unknown => CyberpunkColors.textSecondary,
  };

  static IconData _typeIcon(DeviceType type) => switch (type) {
    DeviceType.router => Icons.router,
    DeviceType.phone => Icons.smartphone,
    DeviceType.computer => Icons.computer,
    DeviceType.printer => Icons.print,
    DeviceType.iot => Icons.memory,
    DeviceType.smartTv => Icons.tv,
    DeviceType.unknown => Icons.device_unknown,
  };
}

// ── Info card ─────────────────────────────────────────────────────────────────

class _InfoCard extends StatelessWidget {
  // Each record: (label, value, isMonospace)
  const _InfoCard({required this.rows});

  final List<(String, String, bool)> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: CyberpunkColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: CyberpunkColors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 1,
                color: CyberpunkColors.border,
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                children: [
                  SizedBox(
                    width: 100,
                    child: Text(
                      rows[i].$1,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: CyberpunkColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      rows[i].$2,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: CyberpunkColors.textPrimary,
                        fontFamily: rows[i].$3 ? 'JetBrainsMono' : null,
                        fontSize: 12,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(delay: 50.ms);
  }
}

// ── Action button ─────────────────────────────────────────────────────────────

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.enabled,
    required this.phase,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool enabled;
  final String? phase; // e.g. "phase 3" — shown as sub-label when disabled
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = enabled
        ? color
        : CyberpunkColors.textSecondary.withAlpha(70);

    return Expanded(
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: enabled
                ? effectiveColor.withAlpha(15)
                : CyberpunkColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: enabled
                  ? effectiveColor.withAlpha(80)
                  : CyberpunkColors.border,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: effectiveColor, size: 22),
              const SizedBox(height: 6),
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: effectiveColor,
                  fontSize: 9,
                  letterSpacing: 0.5,
                  fontFamily: 'JetBrainsMono',
                ),
              ),
              if (!enabled && phase != null) ...[
                const SizedBox(height: 2),
                Text(
                  phase!,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: CyberpunkColors.textSecondary.withAlpha(80),
                    fontSize: 8,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
