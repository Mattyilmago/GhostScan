import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/theme/cyberpunk_theme.dart';
import '../../../services/permissions/permission_service.dart';

// ── Permission step definitions ───────────────────────────────────────────────

class _PermStep {
  final IconData icon;
  final String title;
  final String why;
  final String detail;
  final Color color;
  final Future<PermissionStatus> Function() request;

  const _PermStep({
    required this.icon,
    required this.title,
    required this.why,
    required this.detail,
    required this.color,
    required this.request,
  });
}

final _steps = [
  _PermStep(
    icon: Icons.location_on_outlined,
    title: 'Location Access',
    why:
        'Required to scan nearby WiFi networks and discover Bluetooth devices.',
    detail:
        'Android requires Location permission to read WiFi scan results and BLE advertisement packets. '
        'GhostScan never tracks your physical location.',
    color: CyberpunkColors.primary,
    request: PermissionService.requestLocation,
  ),
  _PermStep(
    icon: Icons.bluetooth_outlined,
    title: 'Bluetooth Access',
    why:
        'Required to discover and inspect nearby BLE/Bluetooth Classic devices.',
    detail:
        'GhostScan uses Bluetooth to scan for devices on your local area. '
        'No pairing is performed without your explicit action.',
    color: CyberpunkColors.secondary,
    request: PermissionService.requestBluetooth,
  ),
  _PermStep(
    icon: Icons.notifications_outlined,
    title: 'Notifications',
    why:
        'Required to alert you when a new device joins your network or a threat is detected.',
    detail:
        'You will only receive security-relevant alerts (new device, ARP spoofing, etc.). '
        'Notifications can be controlled in Android settings at any time.',
    color: CyberpunkColors.warning,
    request: PermissionService.requestNotifications,
  ),
];

// ── Screen ────────────────────────────────────────────────────────────────────

class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  int _currentStep = 0;
  bool _requesting = false;

  Future<void> _onGrant() async {
    setState(() => _requesting = true);
    await _steps[_currentStep].request();
    setState(() => _requesting = false);
    _advance();
  }

  void _onSkip() => _advance();

  void _advance() {
    if (_currentStep < _steps.length - 1) {
      setState(() => _currentStep++);
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    await PermissionService.markOnboardingComplete();
    if (mounted) context.go('/dashboard');
  }

  @override
  Widget build(BuildContext context) {
    final step = _steps[_currentStep];

    return Scaffold(
      backgroundColor: CyberpunkColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 32),

              // ── Logo ────────────────────────────────────────────────
              Text(
                'GHOST',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  color: CyberpunkColors.primary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 4,
                  fontSize: 32,
                ),
              ).animate().fadeIn(),
              Text(
                'SCAN',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  color: CyberpunkColors.textPrimary,
                  fontWeight: FontWeight.w300,
                  letterSpacing: 10,
                  fontSize: 16,
                ),
              ).animate().fadeIn(delay: 100.ms),

              const SizedBox(height: 12),
              Container(height: 1, color: CyberpunkColors.border),
              const SizedBox(height: 8),
              Text(
                'Before we begin, GhostScan needs a few permissions.',
                style: Theme.of(context).textTheme.bodySmall,
              ).animate().fadeIn(delay: 150.ms),

              // ── Step indicators ──────────────────────────────────────
              const SizedBox(height: 28),
              Row(
                children: List.generate(_steps.length, (i) {
                  final active = i == _currentStep;
                  final done = i < _currentStep;
                  return Expanded(
                    child: Container(
                      margin: EdgeInsets.only(
                        right: i < _steps.length - 1 ? 6 : 0,
                      ),
                      height: 3,
                      decoration: BoxDecoration(
                        color: done
                            ? CyberpunkColors.primary
                            : active
                            ? _steps[i].color
                            : CyberpunkColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  );
                }),
              ).animate().fadeIn(delay: 200.ms),

              // ── Step content ─────────────────────────────────────────
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0.04, 0),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: _StepContent(step: step, key: ValueKey(_currentStep)),
                ),
              ),

              // ── Buttons ──────────────────────────────────────────────
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ElevatedButton(
                    onPressed: _requesting ? null : _onGrant,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: step.color,
                      foregroundColor: CyberpunkColors.background,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _requesting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: CyberpunkColors.background,
                            ),
                          )
                        : Text(
                            'GRANT PERMISSION',
                            style: const TextStyle(
                              fontFamily: 'JetBrainsMono',
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.5,
                              fontSize: 13,
                            ),
                          ),
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: _requesting ? null : _onSkip,
                    child: Text(
                      _currentStep < _steps.length - 1
                          ? 'Skip for now'
                          : 'Skip & continue',
                      style: const TextStyle(
                        color: CyberpunkColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ).animate().fadeIn(delay: 300.ms),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Step content widget ───────────────────────────────────────────────────────

class _StepContent extends StatelessWidget {
  final _PermStep step;

  const _StepContent({required this.step, super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Icon
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: step.color.withAlpha(20),
            shape: BoxShape.circle,
            border: Border.all(color: step.color.withAlpha(80), width: 1.5),
          ),
          child: Icon(step.icon, color: step.color, size: 34),
        ).animate().scale(
          begin: const Offset(0.8, 0.8),
          curve: Curves.elasticOut,
          duration: 600.ms,
        ),

        const SizedBox(height: 28),

        // Title
        Text(
          step.title,
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(color: step.color),
        ).animate().fadeIn(delay: 80.ms),

        const SizedBox(height: 10),

        // Why summary
        Text(
          step.why,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.5),
        ).animate().fadeIn(delay: 120.ms),

        const SizedBox(height: 16),

        // Detail box
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: CyberpunkColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: CyberpunkColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline,
                size: 14,
                color: CyberpunkColors.textSecondary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  step.detail,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(height: 1.6),
                ),
              ),
            ],
          ),
        ).animate().fadeIn(delay: 160.ms),
      ],
    );
  }
}
