import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PermissionService {
  PermissionService._();

  static const _kOnboardingComplete = 'onboarding_complete';

  static Future<bool> isOnboardingComplete() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kOnboardingComplete) ?? false;
  }

  static Future<void> markOnboardingComplete() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kOnboardingComplete, true);
  }

  static Future<PermissionStatus> requestLocation() =>
      Permission.locationWhenInUse.request();

  static Future<PermissionStatus> requestBluetooth() =>
      Permission.bluetoothScan.request();

  static Future<PermissionStatus> requestNotifications() =>
      Permission.notification.request();
}
