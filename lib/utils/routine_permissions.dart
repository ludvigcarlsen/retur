import 'package:permission_handler/permission_handler.dart';

/// A snapshot of the location permissions Routine cares about, with the derived
/// rules that drive the opt-in UI. Pure and const — unit-testable without the OS.
class RoutinePermissionState {
  final PermissionStatus whenInUse;
  final PermissionStatus always;

  const RoutinePermissionState(this.whenInUse, this.always);

  static const initial =
      RoutinePermissionState(PermissionStatus.denied, PermissionStatus.denied);

  /// Foreground location is held (granting "Always" implies it too).
  bool get foregroundGranted => whenInUse.isGranted || always.isGranted;

  bool get alwaysGranted => always.isGranted;

  /// Foreground can't be granted from inside the app anymore — only Settings
  /// can change it. The toggle should be disabled here, not a dead control.
  bool get foregroundBlocked =>
      !foregroundGranted &&
      (whenInUse.isPermanentlyDenied || whenInUse.isRestricted);
}

/// Thin wrapper over permission_handler for Routine's location requests, so the
/// UI deals in [RoutinePermissionState] rather than raw permission calls.
class RoutinePermissions {
  static Future<RoutinePermissionState> read() async => RoutinePermissionState(
        await Permission.locationWhenInUse.status,
        await Permission.locationAlways.status,
      );

  static Future<RoutinePermissionState> requestForeground() async {
    await Permission.locationWhenInUse.request();
    return read();
  }

  static Future<void> requestBackground() =>
      Permission.locationAlways.request();

  static Future<void> openSettings() => openAppSettings();
}
