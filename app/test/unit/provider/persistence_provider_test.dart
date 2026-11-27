import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/model/persistence/quick_save_mode.dart';
import 'package:localsend_app/provider/persistence_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    // Avoid selecting a desktop file-backed store; all preferences stay in memory.
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
  });
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  Future<PersistenceService> initialize(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues({
      'ls_locale': 'en',
      'ls_show_token': 'test-token',
      'ls_alias': 'Test device',
      'ls_security_context': '{}',
      'ls_color': 'localsend',
      ...values,
    });
    return PersistenceService.initialize(supportsDynamicColors: false);
  }

  for (final version in [null, 2, 3]) {
    for (final enabled in [false, true]) {
      test('repairs bool quick save $enabled in storage version $version before reading settings', () async {
        final service = await initialize({
          if (version != null) 'ls_version': version,
          'ls_quick_save': enabled,
        });

        expect(service.isFirstAppStart, isFalse);
        expect(service.getQuickSave(), enabled ? QuickSaveMode.on : QuickSaveMode.paired);
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('ls_quick_save'), enabled ? 'on' : 'paired');
        expect(prefs.getInt('ls_version'), 4);
      });
    }
  }

  for (final version in [null, 3]) {
    for (final mode in QuickSaveMode.values) {
      test('preserves string quick save ${mode.name} in storage version $version', () async {
        final service = await initialize({
          if (version != null) 'ls_version': version,
          'ls_quick_save': mode.name,
          'ls_https': false,
        });

        expect(service.isFirstAppStart, isFalse);
        expect(service.getQuickSave(), mode);
        expect(service.isHttps(), isFalse, reason: 'Unversioned current profiles must not rerun migration 3');
        expect((await SharedPreferences.getInstance()).getInt('ls_version'), 4);
      });
    }
  }

  test('absent quick save remains paired and absent checksums are opt-in', () async {
    final service = await initialize({'ls_version': 3});
    expect(service.getQuickSave(), QuickSaveMode.paired);
    expect(service.getCreateChecksums(), isFalse);
    expect(service.getAlwaysOnTop(), isFalse);
    await service.setAlwaysOnTop(true);
    expect(service.getAlwaysOnTop(), isTrue);
  });

  for (final enabled in [false, true]) {
    test('respects explicitly saved checksums $enabled', () async {
      final service = await initialize({'ls_version': 4, 'ls_create_checksums': enabled});
      expect(service.getCreateChecksums(), enabled);
    });
  }
}
