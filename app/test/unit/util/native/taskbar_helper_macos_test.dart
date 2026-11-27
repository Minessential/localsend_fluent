import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/util/native/taskbar_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Dock progress is scaled and coalesced to integer percentages', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    const channel = MethodChannel('main-delegate-channel');
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
    });

    await TaskbarHelper.setProgressBar(501, 1000);
    await TaskbarHelper.setProgressBar(509, 1000);
    expect(calls, hasLength(1));
    expect(calls.single.method, 'updateDockProgress');
    expect(calls.single.arguments, 0.5);

    await TaskbarHelper.clearProgressBar();
    await TaskbarHelper.setProgressBar(501, 1000);
    expect(calls.map((call) => call.arguments), [0.5, 1.0, 0.5]);
  });
}
