import 'package:permission_handler/permission_handler.dart';

class RoutinePermissionState {
  final PermissionStatus whenInUse;
  final PermissionStatus always;

  const RoutinePermissionState(this.whenInUse, this.always);

  static const initial =
      RoutinePermissionState(PermissionStatus.denied, PermissionStatus.denied);

  bool get foregroundGranted => whenInUse.isGranted || always.isGranted;

  bool get alwaysGranted => always.isGranted;

  bool get foregroundBlocked =>
      !foregroundGranted &&
      (whenInUse.isPermanentlyDenied || whenInUse.isRestricted);

  bool needsBackground(bool enabled) => enabled && !alwaysGranted;
}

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
