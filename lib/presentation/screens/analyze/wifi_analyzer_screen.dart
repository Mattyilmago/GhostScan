import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/cyberpunk_theme.dart';
import '../../../domain/usecases/wifi/wifi_scan_usecase.dart';

// ── Provider ──────────────────────────────────────────────────────────────────

final wifiScanProvider = FutureProvider.autoDispose<List<WifiNetwork>>((ref) {
  return WifiScanUseCase().scan();
});

// ── SSID group ────────────────────────────────────────────────────────────────

/// Aggregates all access points broadcasting the same SSID.
class WifiSsidGroup {
  WifiSsidGroup({required this.ssid, required this.accessPoints});

  final String ssid;
  final List<WifiNetwork> accessPoints;

  int get apCount => accessPoints.length;

  int get bestRssi =>
      accessPoints.map((a) => a.rssi).reduce((a, b) => a > b ? a : b);

  int get bestBars =>
      accessPoints.map((a) => a.bars).reduce((a, b) => a > b ? a : b);

  bool get has24GHz => accessPoints.any((a) => !a.is5GHz);
  bool get has5GHz => accessPoints.any((a) => a.is5GHz);

  /// Weakest security across all APs (Open < WEP < WPA < WPA2 < WPA3).
  String get worstSecurity {
    const order = ['Open', 'WEP', 'WPA', 'WPA2', 'WPA3'];
    for (final s in order) {
      if (accessPoints.any((a) => a.security == s)) return s;
    }
    return accessPoints.first.security;
  }

  /// True when APs for this SSID use different security types.
  bool get hasSecurityMismatch =>
      accessPoints.map((a) => a.security).toSet().length > 1;
}

Color _wifiSecColor(String sec) {
  switch (sec) {
    case 'WPA3':
    case 'WPA2':
      return CyberpunkColors.primary;
    case 'WPA':
      return CyberpunkColors.warning;
    default:
      return CyberpunkColors.danger; // WEP / Open
  }
}

Color _wifiRssiColor(int rssi) {
  if (rssi >= -65) return CyberpunkColors.primary;
  if (rssi >= -75) return CyberpunkColors.warning;
  return CyberpunkColors.danger;
}

// ── Screen ────────────────────────────────────────────────────────────────────

class WifiAnalyzerScreen extends ConsumerWidget {
  const WifiAnalyzerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wifiAsync = ref.watch(wifiScanProvider);

    return Scaffold(
      backgroundColor: CyberpunkColors.background,
      appBar: AppBar(
        title: const Text('WIFI ANALYZER'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Rescan',
            onPressed: () => ref.invalidate(wifiScanProvider),
          ),
        ],
      ),
      body: wifiAsync.when(
        loading: () => const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(
                color: CyberpunkColors.warning,
                strokeWidth: 2,
              ),
              SizedBox(height: 16),
              Text(
                'Scanning nearby networks...',
                style: TextStyle(
                  color: CyberpunkColors.textSecondary,
                  fontFamily: 'JetBrainsMono',
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        error: (e, _) {
          final isLocationOff = e is LocationServiceDisabledException;
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isLocationOff ? Icons.location_off : Icons.wifi_off,
                    size: 40,
                    color: CyberpunkColors.danger,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isLocationOff
                        ? 'Location services are disabled'
                        : e.toString(),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: CyberpunkColors.textPrimary,
                      fontFamily: 'JetBrainsMono',
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (isLocationOff) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Android requires Location to be ON to scan nearby WiFi networks. Enable it in device Settings → Location.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: CyberpunkColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () => const MethodChannel(
                        'com.ghostscan/settings',
                      ).invokeMethod('openLocationSettings'),
                      icon: const Icon(Icons.location_on, size: 16),
                      label: const Text('ENABLE LOCATION'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: CyberpunkColors.primary,
                        foregroundColor: CyberpunkColors.background,
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 16),
                  ],
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => ref.invalidate(wifiScanProvider),
                    child: const Text('RETRY'),
                  ),
                ],
              ),
            ),
          );
        },
        data: (networks) => _WifiList(networks: networks),
      ),
    );
  }
}

// ── Network list ──────────────────────────────────────────────────────────────

class _WifiList extends StatelessWidget {
  const _WifiList({required this.networks});

  final List<WifiNetwork> networks;

  @override
  Widget build(BuildContext context) {
    if (networks.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.wifi_off,
              size: 40,
              color: CyberpunkColors.textSecondary.withAlpha(80),
            ),
            const SizedBox(height: 12),
            Text(
              'No networks found',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: CyberpunkColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    // Channel congestion split by band
    final count24 = <int, int>{};
    final count5 = <int, int>{};
    for (final n in networks) {
      if (n.is5GHz) {
        count5[n.channel] = (count5[n.channel] ?? 0) + 1;
      } else {
        count24[n.channel] = (count24[n.channel] ?? 0) + 1;
      }
    }
    final best24 = _bestChannel24(count24);
    final best5 = _bestChannel5(count5);
    // Always include non-DFS UNII-1 & UNII-3 as baseline (like 2.4 GHz shows 1-13),
    // plus any occupied DFS channels detected by the scan.
    final channels5 = ({
      36, 40, 44, 48, // UNII-1
      149, 153, 157, 161, // UNII-3
      ...count5.keys, // any occupied DFS channels
    }).toList()..sort();

    // Group by SSID
    final grouped = <String, List<WifiNetwork>>{};
    for (final n in networks) {
      (grouped[n.ssid] ??= []).add(n);
    }
    final groups =
        grouped.entries
            .map((e) => WifiSsidGroup(ssid: e.key, accessPoints: e.value))
            .toList()
          ..sort((a, b) => b.bestRssi.compareTo(a.bestRssi));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Summary chips
        Row(
          children: [
            _SummaryChip(
              label: '${groups.length} networks',
              icon: Icons.wifi,
              color: CyberpunkColors.primary,
            ),
            const SizedBox(width: 8),
            _SummaryChip(
              label: '${networks.length} APs',
              icon: Icons.router_outlined,
              color: CyberpunkColors.dual,
            ),
            const SizedBox(width: 8),
            _SummaryChip(
              label: '${networks.where((n) => n.is5GHz).length} @ 5 GHz',
              icon: Icons.network_wifi,
              color: CyberpunkColors.secondary,
            ),
          ],
        ).animate().fadeIn(),

        const SizedBox(height: 16),

        // 2.4 GHz channel chart
        _ChannelChart(
          title: '2.4 GHz CHANNEL USAGE',
          channels: List.generate(13, (i) => i + 1),
          channelCount: count24,
          nonOverlapping: const {1, 6, 11},
          bestChannel: best24,
          footnote: 'Channels 1, 6, 11 are non-overlapping (bold)',
        ).animate().fadeIn(delay: 80.ms),

        // 5 GHz channel chart (only when 5 GHz APs are present)
        if (count5.isNotEmpty) ...[
          const SizedBox(height: 12),
          _ChannelChart(
            title: '5 GHz CHANNEL USAGE',
            channels: channels5,
            channelCount: count5,
            nonOverlapping: const {36, 40, 44, 48, 149, 153, 157, 161},
            bestChannel: best5,
            footnote:
                'Standard: 36 40 44 48 (UNII-1) · 149 153 157 161 (UNII-3) · Green = non-DFS · Orange = DFS (radar)',
          ).animate().fadeIn(delay: 120.ms),
        ],

        const SizedBox(height: 16),

        // Grouped SSID list
        ...groups.asMap().entries.map(
          (e) => _SsidCard(group: e.value)
              .animate()
              .fadeIn(delay: Duration(milliseconds: 40 + e.key * 30))
              .slideY(begin: 0.05),
        ),
      ],
    );
  }

  /// Picks the best non-overlapping 2.4 GHz channel (1, 6 or 11) using a
  /// weighted interference model: every AP on channel [c] contributes
  ///   weight = max(0, 1 − |c − candidate| / 5)
  /// to the candidate's score.  This means APs 1–4 channels away still add
  /// partial interference, so e.g. ch 3 hurts ch 1 more than ch 6.
  static int _bestChannel24(Map<int, int> counts) {
    const candidates = [1, 6, 11];
    double bestScore = double.infinity;
    int best = 1;

    for (final cand in candidates) {
      double score = 0;
      for (final entry in counts.entries) {
        final dist = (entry.key - cand).abs();
        if (dist < 5) {
          score += entry.value * (1.0 - dist / 5.0);
        }
      }
      if (score < bestScore) {
        bestScore = score;
        best = cand;
      }
    }
    return best;
  }

  /// Picks the best non-overlapping 5 GHz channel from the standard UNII-1
  /// and UNII-3 sets.  5 GHz channels at 20 MHz spacing don't overlap, so
  /// we first minimise direct AP count; among ties we prefer the channel
  /// *furthest* from its nearest occupied channel to maximise spectral margin.
  static int? _bestChannel5(Map<int, int> counts) {
    if (counts.isEmpty) return null;
    const preferred = [36, 40, 44, 48, 149, 153, 157, 161];
    final occupied = counts.keys.toSet();

    int? best;
    int minCount = 999;
    double maxDist = -1;

    for (final ch in preferred) {
      final c = counts[ch] ?? 0;
      final dist = _minDistToOccupied(ch, occupied);

      if (c < minCount || (c == minCount && dist > maxDist)) {
        minCount = c;
        maxDist = dist;
        best = ch;
      }
    }
    return best ?? counts.keys.first;
  }

  /// Returns the distance in channel numbers from [ch] to the nearest
  /// *other* occupied channel, or [double.infinity] when there is none.
  static double _minDistToOccupied(int ch, Set<int> occupied) {
    double min = double.infinity;
    for (final occ in occupied) {
      if (occ == ch) continue;
      final d = (occ - ch).abs().toDouble();
      if (d < min) min = d;
    }
    return min;
  }
}

// ── Channel congestion chart ──────────────────────────────────────────────────

class _ChannelChart extends StatelessWidget {
  const _ChannelChart({
    required this.title,
    required this.channels,
    required this.channelCount,
    required this.nonOverlapping,
    required this.bestChannel,
    required this.footnote,
  });

  final String title;
  final List<int> channels;
  final Map<int, int> channelCount;
  final Set<int> nonOverlapping;
  final int? bestChannel;
  final String footnote;

  @override
  Widget build(BuildContext context) {
    final maxCount = channelCount.values
        .fold(0, (a, b) => a > b ? a : b)
        .clamp(1, 999);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CyberpunkColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CyberpunkColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: CyberpunkColors.textSecondary,
                  letterSpacing: 1.5,
                ),
              ),
              const Spacer(),
              if (bestChannel != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: CyberpunkColors.primary.withAlpha(20),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: CyberpunkColors.primary.withAlpha(80),
                    ),
                  ),
                  child: Text(
                    'Best ch: $bestChannel',
                    style: const TextStyle(
                      fontSize: 10,
                      color: CyberpunkColors.primary,
                      fontFamily: 'JetBrainsMono',
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          // Bars + count labels (fixed height — no channel numbers here)
          SizedBox(
            height: 60,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: channels.map((ch) {
                final count = channelCount[ch] ?? 0;
                final heightFrac = count / maxCount;
                final isNonOverlapping = nonOverlapping.contains(ch);
                final barColor = count == 0
                    ? CyberpunkColors.border
                    : isNonOverlapping
                    ? CyberpunkColors.primary
                    : CyberpunkColors.warning;

                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (count > 0)
                        Text(
                          '$count',
                          style: TextStyle(
                            fontSize: 8,
                            color: barColor,
                            fontFamily: 'JetBrainsMono',
                          ),
                        ),
                      const SizedBox(height: 2),
                      Container(
                        height: (44 * heightFrac).clamp(2.0, 44.0),
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          color: barColor.withAlpha(count == 0 ? 40 : 200),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(3),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          // Channel number labels — separate row, never constrained
          const SizedBox(height: 4),
          Row(
            children: channels.map((ch) {
              final isNonOverlapping = nonOverlapping.contains(ch);
              final isOccupied = (channelCount[ch] ?? 0) > 0;
              return Expanded(
                child: Text(
                  '$ch',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 9,
                    color: isOccupied
                        ? CyberpunkColors.textPrimary
                        : CyberpunkColors.textSecondary,
                    fontFamily: 'JetBrainsMono',
                    fontWeight: isNonOverlapping
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 6),
          Text(
            footnote,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 10,
              color: CyberpunkColors.textSecondary.withAlpha(180),
            ),
          ),
        ],
      ),
    );
  }
}

// ── AP card ───────────────────────────────────────────────────────────────────

class _ApCard extends StatelessWidget {
  const _ApCard({required this.network});

  final WifiNetwork network;

  @override
  Widget build(BuildContext context) {
    final secColor = _securityColor(network.security);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CyberpunkColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: CyberpunkColors.border),
      ),
      child: Row(
        children: [
          // Signal bars icon
          _SignalBars(bars: network.bars, is5GHz: network.is5GHz),
          const SizedBox(width: 12),

          // SSID + details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  network.ssid,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: CyberpunkColors.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      network.bssid,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 10,
                        fontFamily: 'JetBrainsMono',
                        color: CyberpunkColors.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Ch ${network.channel} · ${network.frequencyGhz.toStringAsFixed(1)} GHz',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 10,
                        fontFamily: 'JetBrainsMono',
                        color: CyberpunkColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),

          // Right side: RSSI + security badge
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${network.rssi} dBm',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontFamily: 'JetBrainsMono',
                  fontSize: 11,
                  color: _rssiColor(network.rssi),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: secColor.withAlpha(22),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: secColor.withAlpha(80)),
                ),
                child: Text(
                  network.security,
                  style: TextStyle(
                    fontSize: 9,
                    color: secColor,
                    fontFamily: 'JetBrainsMono',
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static Color _securityColor(String sec) {
    switch (sec) {
      case 'WPA3':
        return CyberpunkColors.primary;
      case 'WPA2':
        return CyberpunkColors.primary;
      case 'WPA':
        return CyberpunkColors.warning;
      case 'WEP':
        return CyberpunkColors.danger;
      default:
        return CyberpunkColors.danger; // Open
    }
  }

  static Color _rssiColor(int rssi) {
    if (rssi >= -65) return CyberpunkColors.primary;
    if (rssi >= -75) return CyberpunkColors.warning;
    return CyberpunkColors.danger;
  }
}

// ── Signal bars widget ────────────────────────────────────────────────────────

class _SignalBars extends StatelessWidget {
  const _SignalBars({
    required this.bars,
    required this.is5GHz,
    this.isDualBand = false,
  });

  final int bars;
  final bool is5GHz;
  final bool isDualBand;

  @override
  Widget build(BuildContext context) {
    if (isDualBand) {
      return Column(
        children: [
          SizedBox(
            width: 28,
            height: 24,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (i) {
                return Container(
                  width: 5,
                  height: 5.0 + i * 4,
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: BoxDecoration(
                    color: i < bars
                        ? CyberpunkColors.dual
                        : CyberpunkColors.border,
                    borderRadius: BorderRadius.circular(1),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'DUAL',
            style: TextStyle(
              fontSize: 8,
              color: CyberpunkColors.dual,
              fontFamily: 'JetBrainsMono',
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      );
    }

    final color = is5GHz ? CyberpunkColors.secondary : CyberpunkColors.primary;
    final label = is5GHz ? '5G' : '2.4G';

    return Column(
      children: [
        SizedBox(
          width: 28,
          height: 24,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(4, (i) {
              final active = i < bars;
              return Container(
                width: 5,
                height: 5.0 + i * 4,
                margin: const EdgeInsets.symmetric(horizontal: 1),
                decoration: BoxDecoration(
                  color: active ? color : CyberpunkColors.border,
                  borderRadius: BorderRadius.circular(1),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 8,
            color: color,
            fontFamily: 'JetBrainsMono',
          ),
        ),
      ],
    );
  }
}

// ── Summary chip ──────────────────────────────────────────────────────────────

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({
    required this.label,
    required this.icon,
    required this.color,
  });

  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: color.withAlpha(15),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withAlpha(60)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: color,
                  fontFamily: 'JetBrainsMono',
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── SSID card (grouped) ───────────────────────────────────────────────────────

class _SsidCard extends StatelessWidget {
  const _SsidCard({required this.group});

  final WifiSsidGroup group;

  @override
  Widget build(BuildContext context) {
    final secColor = _wifiSecColor(group.worstSecurity);

    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => WifiNetworkDetailScreen(group: group),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: CyberpunkColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: group.hasSecurityMismatch
                ? CyberpunkColors.danger.withAlpha(100)
                : CyberpunkColors.border,
          ),
        ),
        child: Row(
          children: [
            _SignalBars(
              bars: group.bestBars,
              is5GHz: group.has5GHz && !group.has24GHz,
              isDualBand: group.has24GHz && group.has5GHz,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (group.hasSecurityMismatch)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: Icon(
                            Icons.warning_amber_rounded,
                            size: 14,
                            color: CyberpunkColors.danger,
                          ),
                        ),
                      Expanded(
                        child: Text(
                          group.ssid,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: CyberpunkColors.textPrimary,
                              ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        '${group.apCount} ${group.apCount == 1 ? 'AP' : 'APs'}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 10,
                          fontFamily: 'JetBrainsMono',
                          color: CyberpunkColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (group.has24GHz)
                        _BandBadge(
                          label: '2.4G',
                          color: CyberpunkColors.primary,
                        ),
                      if (group.has24GHz && group.has5GHz)
                        const SizedBox(width: 4),
                      if (group.has5GHz)
                        _BandBadge(
                          label: '5G',
                          color: CyberpunkColors.secondary,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${group.bestRssi} dBm',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontFamily: 'JetBrainsMono',
                    fontSize: 11,
                    color: _wifiRssiColor(group.bestRssi),
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: secColor.withAlpha(22),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: secColor.withAlpha(80)),
                  ),
                  child: Text(
                    group.worstSecurity,
                    style: TextStyle(
                      fontSize: 9,
                      color: secColor,
                      fontFamily: 'JetBrainsMono',
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right,
              size: 16,
              color: CyberpunkColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Band badge ────────────────────────────────────────────────────────────────

class _BandBadge extends StatelessWidget {
  const _BandBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withAlpha(80)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9,
          color: color,
          fontFamily: 'JetBrainsMono',
        ),
      ),
    );
  }
}

// ── WiFi Network Detail Screen ────────────────────────────────────────────────

class WifiNetworkDetailScreen extends StatelessWidget {
  const WifiNetworkDetailScreen({super.key, required this.group});

  final WifiSsidGroup group;

  @override
  Widget build(BuildContext context) {
    final secColor = _wifiSecColor(group.worstSecurity);
    final sortedAps = [...group.accessPoints]
      ..sort((a, b) => b.rssi.compareTo(a.rssi));

    return Scaffold(
      backgroundColor: CyberpunkColors.background,
      appBar: AppBar(
        title: Text(group.ssid, overflow: TextOverflow.ellipsis),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Summary chips
          Row(
            children: [
              _SummaryChip(
                label: '${group.apCount} ${group.apCount == 1 ? 'AP' : 'APs'}',
                icon: Icons.router_outlined,
                color: CyberpunkColors.primary,
              ),
              const SizedBox(width: 8),
              _SummaryChip(
                label: '${group.bestRssi} dBm',
                icon: Icons.signal_wifi_4_bar,
                color: _wifiRssiColor(group.bestRssi),
              ),
              const SizedBox(width: 8),
              _SummaryChip(
                label: group.worstSecurity,
                icon: Icons.lock_outline,
                color: secColor,
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Band badges
          Row(
            children: [
              if (group.has24GHz) ...[
                _BandBadge(label: '2.4 GHz', color: CyberpunkColors.primary),
                const SizedBox(width: 8),
              ],
              if (group.has5GHz)
                _BandBadge(label: '5 GHz', color: CyberpunkColors.secondary),
            ],
          ),

          const SizedBox(height: 16),

          // Evil twin / security mismatch warning
          if (group.hasSecurityMismatch) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: CyberpunkColors.danger.withAlpha(18),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: CyberpunkColors.danger.withAlpha(80)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 20,
                    color: CyberpunkColors.danger,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SECURITY MISMATCH — POSSIBLE EVIL TWIN',
                          style: TextStyle(
                            fontSize: 11,
                            fontFamily: 'JetBrainsMono',
                            color: CyberpunkColors.danger,
                            letterSpacing: 0.8,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Access points for this SSID are using different '
                          'security types. This may indicate a rogue AP '
                          '(Evil Twin attack). Verify the BSSID of your '
                          'legitimate router.',
                          style: TextStyle(
                            fontSize: 11,
                            color: CyberpunkColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // AP list header
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'ACCESS POINTS',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: CyberpunkColors.textSecondary,
                letterSpacing: 1.5,
              ),
            ),
          ),

          // Individual AP cards
          ...sortedAps.map((ap) => _ApCard(network: ap)),
        ],
      ),
    );
  }
}
