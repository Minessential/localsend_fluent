import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_isolates/util/android_channel.dart';
import 'package:logging/logging.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('org.localsend.localsend_app/localsend');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<LogRecord> logs;
  late StreamSubscription<LogRecord> subscription;

  setUp(() {
    logs = [];
    subscription = Logger('AndroidSaf').onRecord.listen(logs.add);
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(channel, null);
    await subscription.cancel();
  });

  test('SAF creation sends only the parent and original filename and returns the owned descriptor', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'createFile');
      expect(call.arguments, {'parentUri': 'content://provider/tree/root', 'fileName': 'test.conf'});
      return {'uri': 'content://provider/document/test.conf', 'fd': 42};
    });

    final file = await createFileAndroid(parentUri: 'content://provider/tree/root', fileName: 'test.conf');

    expect(file.uri, 'content://provider/document/test.conf');
    expect(file.fileDescriptor, 42);
  });

  test('scan forwards the filesystem path and completes without warnings on success', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'scanFile');
      expect(call.arguments, {'path': '/storage/emulated/0/Download/test.conf'});
      return true;
    });

    await scanFileAndroid(path: '/storage/emulated/0/Download/test.conf');

    expect(logs, isEmpty);
  });

  test('scan logs a missing URI without failing the save', () async {
    messenger.setMockMethodCallHandler(channel, (_) async => false);

    await scanFileAndroid(path: '/storage/emulated/0/Download/test.conf');

    expect(logs.single.level, Level.WARNING);
    expect(logs.single.message, contains('returned no URI'));
  });

  test('scan logs channel errors without failing the save', () async {
    messenger.setMockMethodCallHandler(channel, (_) async => throw PlatformException(code: 'SCAN_FAILED'));

    await scanFileAndroid(path: '/storage/emulated/0/Download/test.conf');

    expect(logs.single.level, Level.WARNING);
    expect(logs.single.message, contains('media scan failed'));
    expect(logs.single.error, isA<PlatformException>());
  });

  testWidgets('scan times out after 30 seconds without failing the save', (tester) async {
    final scanResult = Completer<bool>();
    messenger.setMockMethodCallHandler(channel, (_) => scanResult.future);
    var completed = false;
    final scan = scanFileAndroid(path: '/storage/emulated/0/Download/test.conf').then((_) => completed = true);

    await tester.pump();
    await tester.pump(const Duration(seconds: 29));
    expect(completed, isFalse);
    await tester.pump(const Duration(seconds: 1));
    await scan;

    expect(completed, isTrue);
    expect(logs.single.message, contains('timed out after 30 seconds'));
    scanResult.complete(true);
    await tester.pump();
  });
}
