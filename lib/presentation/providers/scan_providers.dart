import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/oui_repository.dart';
import '../../data/repositories/device_repository_impl.dart';
import '../../domain/usecases/scan/scan_lan_usecase.dart';
import '../../services/root/root_service.dart';
import '../viewmodels/scan_viewmodel.dart';

/// Builds a [ScanLanUseCase] with a specific [vpnReady] value.
/// This factory is used both by [scanNotifierProvider] (at startup, vpnReady=false)
/// and by [ScanNotifier.startScan] (at scan time, with the live vpnReady flag).
ScanLanUseCase _buildUseCase(Ref ref, {required bool vpnReady}) =>
    ScanLanUseCase(
      ouiRepository: ref.read(ouiRepositoryProvider),
      deviceRepository: ref.read(deviceRepositoryProvider),
      suPath: ref.read(suPathProvider).valueOrNull,
      vpnReady: vpnReady,
    );

/// Provides a factory function that builds a [ScanLanUseCase] with the given
/// [vpnReady] flag. [ScanNotifier] uses this at scan-start time to avoid a
/// circular dependency with [scanNotifierProvider].
final scanLanUseCaseFactoryProvider =
    Provider<ScanLanUseCase Function({required bool vpnReady})>((ref) {
      return ({required bool vpnReady}) =>
          _buildUseCase(ref, vpnReady: vpnReady);
    });

/// Provides a [ScanLanUseCase] that always reflects the current VPN permission.
/// This provider is safe to read externally; it does NOT watch [scanNotifierProvider]
/// to avoid a circular dependency — use [ScanNotifier.startScan] for live scans.
final scanLanUseCaseProvider = Provider<ScanLanUseCase>((ref) {
  return _buildUseCase(ref, vpnReady: false);
});

/// The main scan state notifier — drives the scanner screen.
/// keepAlive so VPN permission state survives tab switches.
final scanNotifierProvider = StateNotifierProvider<ScanNotifier, ScanState>((
  ref,
) {
  ref.keepAlive();
  return ScanNotifier(_buildUseCase(ref, vpnReady: false), ref);
});
