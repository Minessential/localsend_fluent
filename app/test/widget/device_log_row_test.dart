import 'package:fluent_ui/fluent_ui.dart' hide FluentIcons;
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/pages/device_details_page.dart';
import 'package:localsend_isolates/model/device.dart';
import 'package:system_date_time_format/system_date_time_format.dart';

void main() {
  setUpAll(initializeDateFormatting);

  testWidgets('each retained event displays its direction, protocol, host and failure reason', (tester) async {
    const channel = HttpChannel(host: 'fe80::1%3', port: 53317, https: true);
    final events = <DeviceLogEvent>[
      const DeviceLogOutbound(channel: channel),
      const DeviceLogInbound(channel: channel),
      const DeviceLogOutboundFailed(channel: channel, error: 'Connection refused'),
      const DeviceLogMulticastInbound(host: '192.168.1.2'),
    ];
    await tester.pumpWidget(
      SDTFScope(
        child: FluentApp(
          home: ScaffoldPage(
            content: Column(
              children: [
                for (final event in events)
                  DeviceLogRow(
                    log: DeviceLog(timestamp: DateTime(2026, 11, 26, 15, 54), event: event),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(t.deviceDetailsPage.logs.outbound(protocol: 'HTTPS', host: channel.host)), findsOneWidget);
    expect(find.text(t.deviceDetailsPage.logs.inbound(protocol: 'HTTPS', host: channel.host)), findsOneWidget);
    expect(find.text(t.deviceDetailsPage.logs.outboundFailed(protocol: 'HTTPS', host: channel.host, error: 'Connection refused')), findsOneWidget);
    expect(find.text(t.deviceDetailsPage.logs.multicastInbound(host: '192.168.1.2')), findsOneWidget);
    expect(find.byIcon(FluentIcons.arrow_upload_16_regular), findsOneWidget);
    expect(find.byIcon(FluentIcons.arrow_download_16_regular), findsOneWidget);
    expect(find.byIcon(FluentIcons.error_circle_16_regular), findsOneWidget);
    expect(find.byIcon(FluentIcons.wifi_1_20_regular), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
