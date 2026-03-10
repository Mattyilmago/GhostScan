import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/cyberpunk_theme.dart';
import 'services/permissions/permission_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Check if the permission onboarding has been completed before.
  // The result is injected into the router provider so it can set
  // the correct initial route without an async gap.
  // A 3-second timeout guards against SharedPreferences hanging on cold start.
  bool onboardingComplete = false;
  try {
    onboardingComplete = await PermissionService.isOnboardingComplete().timeout(
      const Duration(seconds: 3),
    );
  } catch (_) {
    // On failure/timeout default to showing onboarding.
  }

  runApp(
    ProviderScope(
      overrides: [
        onboardingCompleteProvider.overrideWithValue(onboardingComplete),
      ],
      child: const GhostScanApp(),
    ),
  );
}

class GhostScanApp extends ConsumerWidget {
  const GhostScanApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'GhostScan',
      debugShowCheckedModeBanner: false,
      theme: CyberpunkTheme.data,
      routerConfig: router,
    );
  }
}
