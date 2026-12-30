import 'dart:io' show Platform;

import 'package:flutter/services.dart';

class WidgetPin {
  static const _channel =
      MethodChannel('io.github.ludvigcarlsen.retur/widgets');

  static Future<bool> isSupported() async {
    if (!Platform.isAndroid) return false;
    return await _channel.invokeMethod<bool>('canPinWidget') ?? false;
  }

  static Future<void> request(String which) =>
      _channel.invokeMethod('pinWidget', {'widget': which});

  static Future<void> refresh() async {
    if (!Platform.isAndroid) return;
    await _channel.invokeMethod('refresh');
  }
}
