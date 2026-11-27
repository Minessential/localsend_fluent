import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/util/native/platform_check.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('org.localsend.localsend_app/platform');

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    cacheWaylandStatus(Platform.environment['XDG_SESSION_TYPE'] == 'wayland');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  for (final wayland in [false, true]) {
    test('caches the native display backend ($wayland) for Linux window operations', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'isWayland');
        return wayland;
      });

      cacheWaylandStatus(await isWaylandDisplay());
      expect(checkPlatformIsNotWaylandDesktop(), !wayland);
    });
  }

  test('cached Wayland status does not disable window operations on other desktops', () {
    cacheWaylandStatus(true);
    for (final platform in [TargetPlatform.windows, TargetPlatform.macOS]) {
      debugDefaultTargetPlatformOverride = platform;
      expect(checkPlatformIsNotWaylandDesktop(), isTrue);
    }
  });
}
