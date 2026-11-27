import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/util/native/taskbar_helper.dart';
import 'package:windows_taskbar/windows_taskbar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.alexmercerind/windows_taskbar');
  final calls = <MethodCall>[];
  var failNext = false;

  setUp(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (failNext) {
        failNext = false;
        throw PlatformException(code: 'failed');
      }
      return null;
    });
    await TaskbarHelper.clearProgressBar();
    calls.clear();
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  test('coalesces identical integer percentages even for files larger than 32 bits', () async {
    await TaskbarHelper.setProgressBar(1 << 32, 1 << 33);
    await TaskbarHelper.setProgressBar((1 << 32) + 1, 1 << 33);
    await TaskbarHelper.setProgressBar(51, 100);
    expect(calls, hasLength(2));
    expect(calls.first.arguments, {'completed': 50, 'total': 100});
    expect(calls.last.arguments, {'completed': 51, 'total': 100});
  });

  test('clearing progress and changing mode invalidate the percentage cache', () async {
    await TaskbarHelper.setProgressBar(50, 100);
    await TaskbarHelper.clearProgressBar();
    await TaskbarHelper.setProgressBar(50, 100);
    await TaskbarHelper.setProgressBarMode(TaskbarProgressMode.error);
    await TaskbarHelper.setProgressBar(50, 100);
    expect(calls, hasLength(5));
  });

  test('zero, negative and unbounded totals use indeterminate progress and invalidate the cache', () async {
    for (final total in [0, -1, double.maxFinite.toInt()]) {
      calls.clear();
      await TaskbarHelper.setProgressBar(50, 100);
      await TaskbarHelper.setProgressBar(0, total);
      await TaskbarHelper.setProgressBar(50, 100);
      expect(calls, hasLength(3));
      await TaskbarHelper.clearProgressBar();
    }
  });

  test('a failed native update can be retried at the same percentage', () async {
    failNext = true;
    await expectLater(TaskbarHelper.setProgressBar(50, 100), throwsA(isA<PlatformException>()));
    await TaskbarHelper.setProgressBar(50, 100);
    expect(calls, hasLength(2));
  });
}
