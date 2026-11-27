import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/model/state/settings_state.dart';
import 'package:localsend_app/pages/troubleshoot_page.dart';
import 'package:localsend_app/provider/settings_provider.dart';
import 'package:refena_flutter/refena_flutter.dart';

import '../mocks.mocks.dart';

class _Settings extends Fake implements SettingsState {
  @override
  int get port => 53317;
}

class _SettingsService extends SettingsService {
  _SettingsService() : super(MockPersistenceService());

  @override
  SettingsState init() => _Settings();
}

void main() {
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS, TargetPlatform.linux, TargetPlatform.macOS, TargetPlatform.windows]) {
    testWidgets('$platform only offers available troubleshooting actions', (tester) async {
      debugDefaultTargetPlatformOverride = platform;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await tester.pumpWidget(
        RefenaScope(
          overrides: [settingsProvider.overrideWithNotifier((_) => _SettingsService())],
          child: const FluentApp(home: TroubleshootPage()),
        ),
      );
      await tester.pumpAndSettle();
      final mobile = platform == TargetPlatform.android || platform == TargetPlatform.iOS;
      expect(find.text(t.troubleshootPage.firewall.symptom), mobile ? findsNothing : findsOneWidget);
      expect(find.text(t.troubleshootPage.fixButton), platform == TargetPlatform.windows ? findsOneWidget : findsNothing);
      expect(
        find.text(t.troubleshootPage.firewall.openFirewall),
        platform == TargetPlatform.windows || platform == TargetPlatform.macOS ? findsOneWidget : findsNothing,
      );
      expect(find.text(t.troubleshootPage.noConnection.symptom), findsOneWidget);
      expect(tester.takeException(), isNull);
      debugDefaultTargetPlatformOverride = null;
    });
  }
}
