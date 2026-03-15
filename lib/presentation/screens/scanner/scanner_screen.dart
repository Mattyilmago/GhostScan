import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:network_info_plus/network_info_plus.dart';

import '../../../core/theme/cyberpunk_theme.dart';
import '../../../core/theme/device_type_theme.dart';
import '../../../domain/entities/device.dart';
import '../../../services/vpn/vpn_bridge.dart';
import '../../providers/scan_providers.dart';
import '../../viewmodels/scan_viewmodel.dart';

void _showVpnPreemptedSnack(
  BuildContext context, {
  required String stoppedLabel,
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        backgroundColor: CyberpunkColors.surfaceVariant,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: CyberpunkColors.warning),
        ),
        content: Row(
          children: [
            const Icon(
              Icons.vpn_lock,
              color: CyberpunkColors.warning,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Modalita $stoppedLabel disattivata automaticamente per avviare LAN Scan.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: CyberpunkColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
}

// Simple one-off provider to show the SSID in the info bar.
final _ssidProvider = FutureProvider<String?>(
  (ref) => NetworkInfo().getWifiName(),
);

// Reads the WiFi subnet mask and returns the CIDR prefix length (e.g. 24).
final _subnetPrefixProvider = FutureProvider<int?>((ref) async {
  String? mask;
  try {
    mask = await NetworkInfo().getWifiSubmask();
  } on PlatformException {
    // During VPN teardown/start races the plugin can transiently fail.
    return null;
  }
  if (mask == null || mask.isEmpty) return null;
  final maskInt = mask
      .split('.')
      .fold<int>(0, (acc, p) => (acc << 8) | int.parse(p));
  var prefix = 0;
  for (var i = 31; i >= 0; i--) {
    if ((maskInt >> i) & 1 == 1) {
      prefix++;
    } else {
      break;
    }
  }
  return prefix;
});

// ─── Screen ────────────────────────────────────────────────────────────────────

class ScannerScreen extends ConsumerWidget {
  const ScannerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scan = ref.watch(scanNotifierProvider);
    final ssid = ref.watch(_ssidProvider);
    final subnetPrefix = ref.watch(_subnetPrefixProvider);

    return Scaffold(
      backgroundColor: CyberpunkColors.background,
      appBar: AppBar(
        title: const Text('SCAN'),
        actions: [
          if (scan.isScanning)
            IconButton(
              tooltip: 'Stop scan',
              onPressed: () => ref.read(scanNotifierProvider.notifier).reset(),
              icon: const Icon(
                Icons.stop_circle_outlined,
                color: CyberpunkColors.danger,
              ),
            )
          else
            IconButton(
              onPressed: () {},
              icon: const Icon(
                Icons.filter_list,
                color: CyberpunkColors.textSecondary,
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: _NetworkInfoBar(
              ssid: ssid.valueOrNull,
              localIp: scan.localIp,
              subnetPrefix: subnetPrefix.valueOrNull,
              deviceCount: scan.devices.length,
            ),
          ),
          // VPN permission banner — shown once until the user grants or
          // explicitly dismisses it.  Granting enables SSDP enrichment during
          // the next scan (device names for routers, PCs, smart TVs).
          if (!scan.vpnReady && !scan.isScanning)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: _VpnBanner(
                pending: scan.vpnPermissionPending,
                onAllow: () => ref
                    .read(scanNotifierProvider.notifier)
                    .requestVpnPermission(),
              ),
            ).animate().fadeIn(delay: 200.ms),
          // Hide the radar once the scan is complete so the device list gets
          // the full available height. AnimatedSize collapses smoothly.
          AnimatedSize(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOut,
            child:
                (scan.status == ScanStatus.done ||
                    scan.status == ScanStatus.error)
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: _RadarWidget(active: scan.isScanning),
                  ),
          ),
          // When the radar is hidden, add a small top gap so the button
          // doesn't sit flush against the network info bar above.
          AnimatedSize(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOut,
            child:
                (scan.status == ScanStatus.done ||
                    scan.status == ScanStatus.error)
                ? const SizedBox(height: 20)
                : const SizedBox.shrink(),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _ScanButton(
              scan: scan,
              onStart: () {
                unawaited(() async {
                  final preempted = await ref
                      .read(scanNotifierProvider.notifier)
                      .startScan();
                  if (!context.mounted) return;
                  if (preempted == VpnMode.capture) {
                    _showVpnPreemptedSnack(
                      context,
                      stoppedLabel: 'Traffic Monitor VPN',
                    );
                  }
                }());
              },
              onReset: () => ref.read(scanNotifierProvider.notifier).reset(),
            ),
          ).animate().fadeIn(delay: 100.ms),
          // Small bottom gap below the button when radar is hidden, so the
          // button doesn't sit flush against the device list.
          AnimatedSize(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOut,
            child:
                (scan.status == ScanStatus.done ||
                    scan.status == ScanStatus.error)
                ? const SizedBox(height: 16)
                : const SizedBox.shrink(),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            child: scan.isScanning
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                    child: Column(
                      children: [
                        LinearProgressIndicator(
                          color: CyberpunkColors.primary,
                          backgroundColor: CyberpunkColors.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${scan.devices.length} device${scan.devices.length == 1 ? "" : "s"} found  ·  probing subnet…',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: CyberpunkColors.textSecondary),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          if (scan.status == ScanStatus.error && scan.error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: CyberpunkColors.danger.withAlpha(20),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: CyberpunkColors.danger.withAlpha(80),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: CyberpunkColors.danger,
                      size: 14,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        scan.error!,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: CyberpunkColors.danger,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          Expanded(child: _DeviceList(scan: scan)),
        ],
      ),
    );
  }
}

// ─── Network info bar ──────────────────────────────────────────────────────────

class _NetworkInfoBar extends StatelessWidget {
  const _NetworkInfoBar({
    required this.ssid,
    required this.localIp,
    required this.deviceCount,
    this.subnetPrefix,
  });

  final String? ssid;
  final String? localIp;
  final int? subnetPrefix;
  final int deviceCount;

  @override
  Widget build(BuildContext context) {
    final ipLabel = localIp != null
        ? (subnetPrefix != null ? '$localIp/$subnetPrefix' : localIp!)
        : '—.—.—.—';
    final label = [
      if (ssid != null && ssid!.isNotEmpty) ssid!.replaceAll('"', ''),
      ipLabel,
    ].join('  ·  ');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: CyberpunkColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: CyberpunkColors.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.wifi,
            size: 14,
            color: CyberpunkColors.textSecondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (deviceCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: CyberpunkColors.primary.withAlpha(30),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: CyberpunkColors.primary.withAlpha(80),
                ),
              ),
              child: Text(
                '$deviceCount hosts',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: CyberpunkColors.primary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─── Scan button ───────────────────────────────────────────────────────────────

class _ScanButton extends StatelessWidget {
  const _ScanButton({
    required this.scan,
    required this.onStart,
    required this.onReset,
  });

  final ScanState scan;
  final VoidCallback onStart;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final isDone = scan.status == ScanStatus.done;
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: scan.isScanning
            ? null
            : isDone
            ? onReset
            : onStart,
        icon: Icon(isDone ? Icons.refresh : Icons.radar, size: 18),
        label: Text(
          scan.isScanning
              ? 'SCANNING…'
              : isDone
              ? 'SCAN AGAIN'
              : 'START LAN SCAN',
        ),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          textStyle: const TextStyle(
            fontFamily: 'JetBrainsMono',
            fontWeight: FontWeight.w700,
            letterSpacing: 2,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

// ─── Device list ───────────────────────────────────────────────────────────────

class _DeviceList extends StatelessWidget {
  const _DeviceList({required this.scan});

  final ScanState scan;

  @override
  Widget build(BuildContext context) {
    if (scan.devices.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.devices_other_outlined,
              size: 48,
              color: CyberpunkColors.textSecondary.withAlpha(100),
            ),
            const SizedBox(height: 16),
            Text(
              'No devices found yet',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: CyberpunkColors.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Press START LAN SCAN to discover\ndevices on your network',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ).animate().fadeIn(delay: 200.ms),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: scan.devices.length,
      itemBuilder: (context, index) {
        final device = scan.devices[index];
        return _DeviceCard(device: device)
            .animate()
            .fadeIn(delay: Duration(milliseconds: index * 60))
            .slideX(begin: 0.05);
      },
    );
  }
}

// ─── Device card ───────────────────────────────────────────────────────────────

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({required this.device});

  final Device device;

  @override
  Widget build(BuildContext context) {
    final typeColor = DeviceTypeTheme.colorFor(device.deviceType);
    return GestureDetector(
      onTap: () => context.push('/scan/device', extra: device),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: CyberpunkColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: typeColor.withAlpha(50)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: typeColor.withAlpha(25),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: typeColor.withAlpha(80)),
              ),
              child: Icon(
                DeviceTypeTheme.iconFor(device.deviceType),
                color: typeColor,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    device.ip,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: CyberpunkColors.textPrimary,
                      fontFamily: 'JetBrainsMono',
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    device.hostname ?? '—',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: CyberpunkColors.textSecondary,
                      fontSize: 11,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    device.mac.isNotEmpty ? device.mac : '—',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: CyberpunkColors.textSecondary.withAlpha(160),
                      fontFamily: 'JetBrainsMono',
                      fontSize: 10,
                    ),
                  ),
                  if (device.vendor != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      device.vendor!,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: CyberpunkColors.textSecondary.withAlpha(120),
                        fontSize: 10,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: typeColor.withAlpha(20),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: typeColor.withAlpha(80)),
              ),
              child: Text(
                DeviceTypeTheme.labelFor(device.deviceType),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: typeColor,
                  fontSize: 9,
                  letterSpacing: 1,
                  fontFamily: 'JetBrainsMono',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Radar widget ───────────────────────────────────────────────────────────────

class _RadarWidget extends StatelessWidget {
  const _RadarWidget({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        for (final size in [180.0, 130.0, 80.0])
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: CyberpunkColors.primary.withAlpha(30),
                width: 1,
              ),
            ),
          ),
        Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: CyberpunkColors.primary.withAlpha(active ? 90 : 50),
                  width: active ? 2 : 1.5,
                ),
              ),
            )
            .animate(onPlay: (c) => c.repeat())
            .scale(
              begin: const Offset(0.4, 0.4),
              end: const Offset(1.0, 1.0),
              duration: active
                  ? const Duration(milliseconds: 1600)
                  : const Duration(milliseconds: 2800),
              curve: Curves.easeOut,
            )
            .fadeOut(
              begin: 0.6,
              duration: active
                  ? const Duration(milliseconds: 1600)
                  : const Duration(milliseconds: 2800),
            ),
        _GhostWidget(active: active),
        SizedBox(
          width: 180,
          height: 180,
          child: CustomPaint(painter: _CrosshairPainter()),
        ),
      ],
    );
  }
}

class _CrosshairPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = CyberpunkColors.primary.withAlpha(40)
      ..strokeWidth = 0.8;
    canvas.drawLine(
      Offset(size.width / 2, 0),
      Offset(size.width / 2, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      paint,
    );
  }

  @override
  bool shouldRepaint(_CrosshairPainter oldDelegate) => false;
}

// ─── Animated ghost widget ────────────────────────────────────────────────────

class _GhostWidget extends StatefulWidget {
  const _GhostWidget({required this.active});

  final bool active;

  @override
  State<_GhostWidget> createState() => _GhostWidgetState();
}

class _GhostWidgetState extends State<_GhostWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _legCtrl;

  @override
  void initState() {
    super.initState();
    _legCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    if (widget.active) _legCtrl.repeat();
  }

  @override
  void didUpdateWidget(_GhostWidget old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) {
      _legCtrl.repeat();
    } else if (!widget.active && old.active) {
      _legCtrl.stop();
      _legCtrl.value = 0;
    }
  }

  @override
  void dispose() {
    _legCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      width: widget.active ? 52.0 : 38.0,
      height: widget.active ? 52.0 : 38.0,
      decoration: widget.active
          ? BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: CyberpunkColors.primary.withAlpha(120),
                  blurRadius: 18,
                  spreadRadius: 3,
                ),
              ],
            )
          : null,
      child: AnimatedBuilder(
        animation: _legCtrl,
        builder: (_, __) => CustomPaint(
          painter: _GhostPainter(
            legAnim: _legCtrl.value,
            active: widget.active,
          ),
        ),
      ),
    );
  }
}

class _GhostPainter extends CustomPainter {
  const _GhostPainter({required this.legAnim, required this.active});

  final double legAnim;
  final bool active;

  // SVG viewBox: minX=240, minY=185, width=544, height=650
  static const double _vX = 240, _vY = 185, _vW = 544, _vH = 650;

  @override
  void paint(Canvas canvas, Size size) {
    // Uniform scale so the ghost never stretches (viewBox is 544×650, not square).
    final scale = math.min(size.width / _vW, size.height / _vH);
    final offsetX = (size.width - _vW * scale) / 2;
    final offsetY = (size.height - _vH * scale) / 2;
    canvas.save();
    canvas.translate(offsetX - _vX * scale, offsetY - _vY * scale);
    canvas.scale(scale, scale);
    _drawBody(canvas);
    _drawEyes(canvas);
    _drawMouth(canvas);
    canvas.restore();
  }

  void _drawBody(Canvas canvas) {
    // ── Tuneable variables ────────────────────────────────────────────────────
    // amp       : how many SVG units each leg tip travels up/down.
    //             At 52 px rendered size (scale ≈ 0.08):  40 ≈ 3.2 px travel.
    //             Raise it for a more dramatic wiggle, lower for a subtler one.
    const double amp = 20.0;
    //
    // speed (AnimationController.duration in _GhostWidgetState):
    //             Currently 1200 ms per full cycle. Change it there.
    //
    // phaseStep  : how many radians separate adjacent legs.
    //             2π/8 = one full wave spread across all 8 legs (smooth wave).
    //             π/4 same thing written differently.
    //             Larger value = tighter / more chaotic wave.
    const double phaseStep = 2 * math.pi / 8; // = π/4
    // ─────────────────────────────────────────────────────────────────────────

    final t = active ? legAnim * 2 * math.pi : 0.0;

    // Each leg i is offset by i*phaseStep → smooth sinusoidal wave left→right.
    double wave(int i) => active ? amp * math.sin(t + i * phaseStep) : 0.0;

    const tipXs = [375.0, 422.0, 468.0, 512.0, 556.0, 602.0, 649.0, 694.0];
    const tipYs = [760.0, 760.0, 760.0, 808.0, 760.0, 760.0, 760.0, 760.0];
    const ctrlXs = [352.0, 398.0, 445.0, 491.0, 533.0, 579.0, 625.0, 672.0];
    const ctrlYs = [712.0, 808.0, 712.0, 808.0, 808.0, 712.0, 808.0, 712.0];

    final path = Path()
      ..moveTo(512, 210)
      ..cubicTo(372, 210, 265, 318, 265, 462)
      ..lineTo(265, 755)
      // Left outer bump: (292,787) is the leftmost tip — animate it with leg-0.
      ..quadraticBezierTo(265, 787 + wave(0) * 0.7, 292, 787 + wave(0) * 0.8)
      // Transition into leg-0: ctrl and endpoint both follow leg-0.
      ..quadraticBezierTo(319, 787 + wave(0) * 0.4, 330, 760 + wave(0) * 0.5)
      ..quadraticBezierTo(
        ctrlXs[0],
        ctrlYs[0] + wave(0),
        tipXs[0],
        tipYs[0] + wave(0),
      )
      ..quadraticBezierTo(
        ctrlXs[1],
        ctrlYs[1] + wave(1),
        tipXs[1],
        tipYs[1] + wave(1),
      )
      ..quadraticBezierTo(
        ctrlXs[2],
        ctrlYs[2] + wave(2),
        tipXs[2],
        tipYs[2] + wave(2),
      )
      ..quadraticBezierTo(
        ctrlXs[3],
        ctrlYs[3] + wave(3),
        tipXs[3],
        tipYs[3] + wave(3),
      )
      ..quadraticBezierTo(
        ctrlXs[4],
        ctrlYs[4] + wave(4),
        tipXs[4],
        tipYs[4] + wave(4),
      )
      ..quadraticBezierTo(
        ctrlXs[5],
        ctrlYs[5] + wave(5),
        tipXs[5],
        tipYs[5] + wave(5),
      )
      ..quadraticBezierTo(
        ctrlXs[6],
        ctrlYs[6] + wave(6),
        tipXs[6],
        tipYs[6] + wave(6),
      )
      ..quadraticBezierTo(
        ctrlXs[7],
        ctrlYs[7] + wave(7),
        tipXs[7],
        tipYs[7] + wave(7),
      )
      // Transition after leg-7: ctrl follows leg-7, endpoint (732,787) animated.
      ..quadraticBezierTo(705, 787 + wave(7) * 0.4, 732, 787 + wave(7) * 0.6)
      // Right outer bump: ctrl follows leg-7 at 20 % so it tapers to the body.
      ..quadraticBezierTo(759, 787 + wave(7) * 0.2, 759, 755)
      ..lineTo(759, 462)
      ..cubicTo(759, 318, 652, 210, 512, 210)
      ..close();

    if (active) {
      // Outer glow pass
      canvas.drawPath(
        path,
        Paint()
          ..color = CyberpunkColors.primary.withAlpha(140)
          ..style = PaintingStyle.fill
          ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 10),
      );
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = CyberpunkColors.primary
        ..style = PaintingStyle.fill,
    );
  }

  void _drawEyes(Canvas canvas) {
    final white = Paint()..color = const Color(0xFFFFFFFF);
    final black = Paint()..color = const Color(0xFF000000);
    // Left eye
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(445, 468), width: 80, height: 100),
      white,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(458, 482), width: 32, height: 40),
      black,
    );
    // Right eye
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(579, 468), width: 80, height: 100),
      white,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(592, 482), width: 32, height: 40),
      black,
    );
  }

  void _drawMouth(Canvas canvas) {
    canvas.drawPath(
      Path()
        ..moveTo(462, 598)
        ..quadraticBezierTo(512, 635, 562, 598),
      Paint()
        ..color = const Color(0xFF000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_GhostPainter old) =>
      old.legAnim != legAnim || old.active != active;
}

// ─── VPN permission banner ──────────────────────────────────────────────────────
//
// Shown before the first scan when VPN permission has not been granted yet.
// Granting allows GhostVpnService to run SSDP discovery alongside Phase 5
// and fill in device names for UPnP-capable hosts (routers, PCs, smart TVs).

class _VpnBanner extends StatelessWidget {
  const _VpnBanner({required this.pending, required this.onAllow});

  final bool pending;
  final VoidCallback onAllow;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: CyberpunkColors.primary.withAlpha(12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: CyberpunkColors.primary.withAlpha(60)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.enhanced_encryption_outlined,
            size: 16,
            color: CyberpunkColors.primary.withAlpha(200),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Allow local VPN to enrich device names via SSDP',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: CyberpunkColors.textSecondary,
                fontSize: 11,
              ),
            ),
          ),
          const SizedBox(width: 8),
          pending
              ? SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.5,
                    color: CyberpunkColors.primary,
                  ),
                )
              : GestureDetector(
                  onTap: onAllow,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: CyberpunkColors.primary.withAlpha(30),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: CyberpunkColors.primary.withAlpha(100),
                      ),
                    ),
                    child: Text(
                      'ALLOW',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: CyberpunkColors.primary,
                        fontSize: 10,
                        fontFamily: 'JetBrainsMono',
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}
