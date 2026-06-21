import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:retur/utils/routine_permissions.dart';

void main() {
  const denied = PermissionStatus.denied;
  RoutinePermissionState state(PermissionStatus whenInUse,
          [PermissionStatus always = denied]) =>
      RoutinePermissionState(whenInUse, always);

  test('foreground granted when whenInUse is granted', () {
    final s = state(PermissionStatus.granted);
    expect(s.foregroundGranted, isTrue);
    expect(s.foregroundBlocked, isFalse);
    expect(s.alwaysGranted, isFalse);
  });

  test('always granted implies foreground granted', () {
    final s = state(denied, PermissionStatus.granted);
    expect(s.foregroundGranted, isTrue);
    expect(s.alwaysGranted, isTrue);
  });

  test('plain denied is not blocked (still askable)', () {
    final s = state(denied);
    expect(s.foregroundGranted, isFalse);
    expect(s.foregroundBlocked, isFalse);
  });

  test('permanently denied foreground is blocked', () {
    final s = state(PermissionStatus.permanentlyDenied);
    expect(s.foregroundGranted, isFalse);
    expect(s.foregroundBlocked, isTrue);
  });

  test('restricted foreground is blocked', () {
    final s = state(PermissionStatus.restricted);
    expect(s.foregroundBlocked, isTrue);
  });

  test('granted foreground is never blocked, even if always is denied', () {
    final s = state(PermissionStatus.granted, PermissionStatus.permanentlyDenied);
    expect(s.foregroundBlocked, isFalse);
  });
}
