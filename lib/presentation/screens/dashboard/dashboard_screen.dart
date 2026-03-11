import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/cyberpunk_theme.dart';
import '../../../services/root/root_service.dart';
import '../../providers/dashboard_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isRooted = ref.watch(isRootedProvider);
    final deviceCount = ref.watch(deviceCountProvider);
    final portCount = ref.watch(portCountProvider);
    final alertCount = ref.watch(alertCountProvider);

    return Scaffold(
      backgroundColor: CyberpunkColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── App bar ────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: SvgPicture.asset(
                        'assets/icon/ghost_icon.svg',
                        width: 44,
                        height: 44,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'GHOST',
                          style: Theme.of(context).textTheme.displaySmall
                              ?.copyWith(
                                color: CyberpunkColors.primary,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 4,
                                fontSize: 28,
                              ),
                        ),
                        Text(
                          'SCAN',
                          style: Theme.of(context).textTheme.displaySmall
                              ?.copyWith(
                                color: CyberpunkColors.textPrimary,
                                fontWeight: FontWeight.w300,
                                letterSpacing: 8,
                                fontSize: 14,
                              ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () {},
                      icon: const Icon(
                        Icons.notifications_outlined,
                        color: CyberpunkColors.textSecondary,
                      ),
                    ),
                    IconButton(
                      onPressed: () {},
                      icon: const Icon(
                        Icons.settings_outlined,
                        color: CyberpunkColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Root mode banner ───────────────────────────────────────
            const SliverToBoxAdapter(child: SizedBox.shrink()),

            // ── Stats row ──────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Row(
                  children: [
                    _StatCard(
                      label: 'DEVICES',
                      value: deviceCount.when(
                        data: (c) => '$c',
                        loading: () => '…',
                        error: (_, _) => '—',
                      ),
                      icon: Icons.devices,
                      color: CyberpunkColors.primary,
                    ),
                    const SizedBox(width: 10),
                    _StatCard(
                      label: 'PORTS',
                      value: portCount.when(
                        data: (c) => '$c',
                        loading: () => '…',
                        error: (_, _) => '—',
                      ),
                      icon: Icons.lan_outlined,
                      color: CyberpunkColors.secondary,
                    ),
                    const SizedBox(width: 10),
                    _StatCard(
                      label: 'THREATS',
                      value: alertCount.when(
                        data: (c) => '$c',
                        loading: () => '…',
                        error: (_, _) => '—',
                      ),
                      icon: Icons.warning_amber_rounded,
                      color: CyberpunkColors.danger,
                    ),
                    const SizedBox(width: 10),
                    _StatCard(
                      label: 'WIFI',
                      value: '—',
                      icon: Icons.wifi,
                      color: CyberpunkColors.warning,
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.1),
            ),

            // ── Network map placeholder ────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                child: _NetworkMapPlaceholder(),
              ).animate().fadeIn(delay: 200.ms),
            ),

            // ── Quick actions ──────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.radar, size: 18),
                    label: const Text('QUICK SCAN'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      textStyle: const TextStyle(
                        fontFamily: 'JetBrainsMono',
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                ),
              ).animate().fadeIn(delay: 300.ms),
            ),

            // ── Recent alerts header ───────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
                child: Row(
                  children: [
                    Text(
                      'RECENT ALERTS',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        letterSpacing: 2,
                        color: CyberpunkColors.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'VIEW ALL',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: CyberpunkColors.primary,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Empty alerts state ─────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  decoration: BoxDecoration(
                    color: CyberpunkColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: CyberpunkColors.border),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        color: CyberpunkColors.primary.withAlpha(120),
                        size: 40,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No alerts detected',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: CyberpunkColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Run a scan to monitor your network',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ).animate().fadeIn(delay: 400.ms),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Root banner ───────────────────────────────────────────────────────────────

class _RootBanner extends StatelessWidget {
  final bool isRooted;
  const _RootBanner({required this.isRooted});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isRooted
              ? CyberpunkColors.primary.withAlpha(20)
              : CyberpunkColors.warning.withAlpha(20),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isRooted
                ? CyberpunkColors.primary.withAlpha(80)
                : CyberpunkColors.warning.withAlpha(80),
          ),
        ),
        child: Row(
          children: [
            Icon(
              isRooted ? Icons.lock_open : Icons.lock_outline,
              size: 14,
              color: isRooted
                  ? CyberpunkColors.primary
                  : CyberpunkColors.warning,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isRooted
                    ? 'Root mode active — full features enabled'
                    : 'Standard mode — some features limited',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: isRooted
                      ? CyberpunkColors.primary
                      : CyberpunkColors.warning,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ],
        ),
      ).animate().fadeIn().slideX(begin: -0.05),
    );
  }
}

// ── Stat card ─────────────────────────────────────────────────────────────────

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: CyberpunkColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: CyberpunkColors.border),
        ),
        child: Column(
          children: [
            Icon(icon, color: color.withAlpha(200), size: 20),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontFamily: 'JetBrainsMono',
                color: color,
                fontSize: 20,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(letterSpacing: 1),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Network map placeholder ───────────────────────────────────────────────────

class _NetworkMapPlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 180,
      decoration: BoxDecoration(
        color: CyberpunkColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CyberpunkColors.border),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Grid lines
          CustomPaint(painter: _GridPainter(), child: const SizedBox.expand()),
          // Center node pulse
          _PulsingNode(),
          // Label
          Positioned(
            bottom: 14,
            child: Text(
              'NETWORK MAP  ·  Run a scan to discover devices',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: CyberpunkColors.textSecondary.withAlpha(160),
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PulsingNode extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: CyberpunkColors.primary.withAlpha(15),
                border: Border.all(
                  color: CyberpunkColors.primary.withAlpha(60),
                  width: 1,
                ),
              ),
            )
            .animate(onPlay: (c) => c.repeat())
            .scale(
              begin: const Offset(1, 1),
              end: const Offset(1.4, 1.4),
              duration: 1800.ms,
              curve: Curves.easeOut,
            )
            .fadeOut(begin: 0.5, duration: 1800.ms),
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: CyberpunkColors.primary.withAlpha(30),
            border: Border.all(color: CyberpunkColors.primary, width: 1.5),
          ),
          child: const Icon(
            Icons.router,
            color: CyberpunkColors.primary,
            size: 16,
          ),
        ),
      ],
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = CyberpunkColors.border.withAlpha(80)
      ..strokeWidth = 0.5;
    const step = 28.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter oldDelegate) => false;
}
