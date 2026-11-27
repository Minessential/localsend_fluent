import 'package:fluent_ui/fluent_ui.dart' hide FluentIcons;
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/pages/debug/discovery_debug_page.dart';
import 'package:localsend_app/pages/debug/http_logs_page.dart';
import 'package:localsend_app/provider/logging/discovery_logs_provider.dart';
import 'package:localsend_app/provider/logging/http_logs_provider.dart';
import 'package:refena_flutter/refena_flutter.dart';

void main() {
  for (final discovery in [true, false]) {
    testWidgets('${discovery ? 'Discovery' : 'HTTP'} log copy handles empty, success and clipboard failure', (tester) async {
      String? copied;
      var fail = false;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          if (fail) throw PlatformException(code: 'clipboard', message: 'Clipboard unavailable');
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      final container = RefenaContainer();
      addTearDown(container.disposeContainer);
      await tester.pumpWidget(
        RefenaScope.withContainer(
          container: container,
          child: FluentApp(home: discovery ? const DiscoveryDebugPage() : const HttpLogsPage()),
        ),
      );
      await tester.pumpAndSettle();
      final copy = find.widgetWithIcon(IconButton, FluentIcons.copy_20_regular);
      expect(tester.widget<IconButton>(copy).onPressed, isNull);
      if (discovery) {
        container.notifier(discoveryLoggerProvider).addLog('First entry');
        container.notifier(discoveryLoggerProvider).addLog('Second entry');
      } else {
        container.notifier(httpLogsProvider).addLog('First entry');
        container.notifier(httpLogsProvider).addLog('Second entry');
      }
      await tester.pumpAndSettle();
      await tester.tap(copy);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(copied, matches(r'^\[\d\d:\d\d:\d\d\] First entry\n\[\d\d:\d\d:\d\d\] Second entry$'));
      expect(find.text('Copied ${discovery ? 'discovery' : 'HTTP'} logs to clipboard'), findsOneWidget);
      await tester.pumpAndSettle();
      fail = true;
      await tester.tap(copy);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Failed to copy logs:'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
    });
  }
}
