import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/oui_repository.dart';
import '../../data/repositories/device_repository_impl.dart';
import '../../domain/usecases/scan/scan_lan_usecase.dart';
import '../viewmodels/scan_viewmodel.dart';

/// Provides the [ScanLanUseCase], wiring its dependencies from Riverpod.
final scanLanUseCaseProvider = Provider<ScanLanUseCase>((ref) {
  return ScanLanUseCase(
    ouiRepository: ref.watch(ouiRepositoryProvider),
    deviceRepository: ref.watch(deviceRepositoryProvider),
  );
});

/// The main scan state notifier — drives the scanner screen.
/// [StateNotifierProvider] creates one instance and keeps it alive as long
/// as any widget is watching it.
final scanNotifierProvider = StateNotifierProvider<ScanNotifier, ScanState>((
  ref,
) {
  return ScanNotifier(ref.watch(scanLanUseCaseProvider));
});
