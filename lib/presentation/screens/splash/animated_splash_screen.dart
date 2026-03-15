import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../services/permissions/permission_service.dart';

class AnimatedSplashScreen extends StatefulWidget {
  final void Function(bool onboardingComplete) onComplete;

  const AnimatedSplashScreen({super.key, required this.onComplete});

  @override
  State<AnimatedSplashScreen> createState() => _AnimatedSplashScreenState();
}

class _AnimatedSplashScreenState extends State<AnimatedSplashScreen> {
  bool? _onboardingComplete;

  static const _glowColor = Color(0xFF00FF88);
  static const _ghostSize = 64.0;

  @override
  void initState() {
    super.initState();
    _doInit();
  }

  Future<void> _doInit() async {
    _onboardingComplete = await PermissionService.isOnboardingComplete();
    if (mounted) {
      widget.onComplete(_onboardingComplete!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sz = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Ghost icon centered
          Positioned(
            left: sz.width / 2 - _ghostSize / 2,
            top: sz.height * 0.38 - _ghostSize / 2,
            child: Container(
              width: _ghostSize,
              height: _ghostSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _glowColor.withValues(alpha: 0.5),
                    blurRadius: 24,
                    spreadRadius: 6,
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: SvgPicture.asset(
                'assets/icon/GhostScan_Icon.svg',
                fit: BoxFit.contain,
              ),
            ),
          ),
          // App name + subtitle
          Positioned(
            top: sz.height * 0.56,
            left: 0,
            right: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'GhostScan',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _glowColor,
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 4,
                    shadows: [
                      Shadow(
                        color: _glowColor.withValues(alpha: 0.7),
                        blurRadius: 20,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'NETWORK ANALYZER',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _glowColor.withValues(alpha: 0.5),
                    fontSize: 11,
                    letterSpacing: 5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
