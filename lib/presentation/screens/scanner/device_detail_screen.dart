import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/cyberpunk_theme.dart';
import '../../../core/theme/device_type_theme.dart';
import '../../../data/repositories/device_repository_impl.dart';
import '../../../domain/entities/device.dart';

class DeviceDetailScreen extends ConsumerWidget {
  const DeviceDetailScreen({super.key, required this.device});

  final Device device;

  static final _fmt = DateFormat('dd MMM yyyy  HH:mm');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final typeColor = DeviceTypeTheme.colorFor(device.deviceType);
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

            // ── VPN discovery enrichment ──────────────────────────────────────
            if (device.ssdpInfo != null ||
                device.netbiosInfo != null ||
                device.mdnsInfo != null) ...[
              _sectionLabel(context, 'VPN DISCOVERY'),
              const SizedBox(height: 8),
              _VpnDiscoveryCard(device: device),
              const SizedBox(height: 16),
            ],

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
              DeviceTypeTheme.iconFor(device.deviceType),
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
              enabled: true,
              phase: null,
              onTap: () =>
                  context.push('/scan/device/port-scanner', extra: device),
            ),
            const SizedBox(width: 8),
            _ActionButton(
              icon: Icons.network_ping,
              label: 'PING',
              color: CyberpunkColors.warning,
              enabled: true,
              phase: null,
              onTap: () => context.push('/scan/device/ping', extra: device.ip),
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
              phase: 'phase 6',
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
}

// ── VPN discovery card (SSDP + NetBIOS + mDNS) ───────────────────────────────

class _VpnDiscoveryCard extends StatelessWidget {
  const _VpnDiscoveryCard({required this.device});

  final Device device;

  static String _humanizeServiceLabel(String raw) {
    final value = raw.trim().toLowerCase();
    if (value == 'udp/5353' || value == '5353' || value == 'mdns') {
      return 'Bonjour / mDNS';
    }
    if (value == 'udp/1900' || value == '1900' || value == 'ssdp') {
      return 'SSDP / UPnP';
    }
    return raw;
  }

  /// Splits the raw SSDP SERVER string into a (os, product, upnpVersion) record.
  static ({String? os, String? product, String? upnpVersion}) _parseSsdp(
    String raw,
  ) {
    final tokens = raw.split(RegExp(r'[,\s]+'));
    String? os;
    String? upnpVersion;
    String? product;
    for (final token in tokens) {
      if (token.isEmpty) continue;
      if (token.startsWith('UPnP/')) {
        upnpVersion = token;
      } else if (os == null &&
          (token.startsWith('Linux') ||
              token.startsWith('Windows') ||
              token.startsWith('Darwin') ||
              token.startsWith('FreeBSD'))) {
        os = token;
      } else if (product == null && token.contains('/')) {
        product = token;
      }
    }
    product ??= tokens.lastWhere((t) => t.contains('/'), orElse: () => '');
    if (product == os || product == upnpVersion) product = null;
    return (
      os: os,
      product: product?.isNotEmpty == true ? product : null,
      upnpVersion: upnpVersion,
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = CyberpunkColors.primary;
    final ssdp = device.ssdpInfo;
    final netbios = device.netbiosInfo;
    final mdns = device.mdnsInfo;

    // Build protocol badge label
    final protocols = [
      if (ssdp != null) 'SSDP',
      if (netbios != null) 'NetBIOS',
      if (mdns != null) 'mDNS',
    ].join(' + ');

    return Container(
      decoration: BoxDecoration(
        color: CyberpunkColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withAlpha(80)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Badge row ──────────────────────────────────────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: accent.withAlpha(18),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(9),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.vpn_lock, size: 14, color: accent),
                const SizedBox(width: 6),
                Text(
                  'VIA VPN · $protocols',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: accent,
                    letterSpacing: 1.5,
                    fontSize: 10,
                    fontFamily: 'JetBrainsMono',
                  ),
                ),
              ],
            ),
          ),

          // ── SSDP section ───────────────────────────────────────────────
          if (ssdp != null) ...[
            _subLabel(context, 'SSDP / UPnP'),
            Builder(
              builder: (_) {
                final p = _parseSsdp(ssdp);
                return Column(
                  children: [
                    if (p.os != null)
                      _row(context, Icons.computer, 'OS / Kernel', p.os!),
                    if (p.product != null)
                      _row(context, Icons.router, 'Software', p.product!),
                    if (p.upnpVersion != null)
                      _row(
                        context,
                        Icons.settings_ethernet,
                        'UPnP',
                        p.upnpVersion!,
                      ),
                    _rawText(context, ssdp),
                  ],
                );
              },
            ),
          ],

          // ── NetBIOS section ────────────────────────────────────────────
          if (netbios != null) ...[
            _subLabel(context, 'NetBIOS'),
            Builder(
              builder: (_) {
                // Format: "PCNAME (WORKGROUP)" or "PCNAME (WORKGROUP)\nWindows 10 Pro"
                final parts = netbios.split('\n');
                final info = parts[0];
                final os = parts.length > 1 ? parts[1] : null;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _row(
                      context,
                      Icons.desktop_windows,
                      'Name',
                      info.split(' ').first,
                    ),
                    if (info.contains('('))
                      _row(
                        context,
                        Icons.group_work_outlined,
                        'Workgroup',
                        info
                            .replaceAll('(', '')
                            .replaceAll(')', '')
                            .split(' ')
                            .skip(1)
                            .join(' '),
                      ),
                    if (os != null) _row(context, Icons.laptop, 'OS', os),
                    _rawText(context, info),
                  ],
                );
              },
            ),
          ],

          // ── mDNS section ───────────────────────────────────────────────
          if (mdns != null) ...[
            _subLabel(context, 'mDNS / Bonjour'),
            Builder(
              builder: (_) {
                final deviceLabel = mdns.split(' [').first;
                final normalized = deviceLabel.toLowerCase() == 'mdns responder'
                    ? 'Bonjour / mDNS responder'
                    : deviceLabel;
                return _row(context, Icons.devices_other, 'Device', normalized);
              },
            ),
            if (mdns.contains('['))
              _row(
                context,
                Icons.miscellaneous_services,
                'Service',
                _humanizeServiceLabel(
                  mdns
                      .replaceAll('[', '')
                      .replaceAll(']', '')
                      .split(' ')
                      .skip(1)
                      .join(' '),
                ),
              ),
            _rawText(context, mdns),
          ],

          const SizedBox(height: 4),
        ],
      ),
    ).animate().fadeIn(delay: 30.ms);
  }

  Widget _subLabel(BuildContext context, String label) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 10, 14, 2),
    child: Text(
      label,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: CyberpunkColors.primary.withAlpha(180),
        fontSize: 10,
        letterSpacing: 1.2,
        fontFamily: 'JetBrainsMono',
      ),
    ),
  );

  Widget _row(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    child: Row(
      children: [
        Icon(icon, size: 15, color: CyberpunkColors.primary.withAlpha(180)),
        const SizedBox(width: 10),
        SizedBox(
          width: 76,
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: CyberpunkColors.textSecondary,
              fontSize: 11,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: CyberpunkColors.textPrimary,
              fontFamily: 'JetBrainsMono',
              fontSize: 12,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ),
  );

  Widget _rawText(BuildContext context, String raw) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
    child: Text(
      raw,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
        color: CyberpunkColors.textSecondary.withAlpha(140),
        fontFamily: 'JetBrainsMono',
        fontSize: 10,
      ),
    ),
  );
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
