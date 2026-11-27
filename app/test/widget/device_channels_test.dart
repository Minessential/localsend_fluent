import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/widget/device_channels.dart';
import 'package:localsend_isolates/model/device.dart';

void main() {
  final timestamp = DateTime(2026, 11, 26);
  final failed = HttpChannel(host: 'fe80::1%3', port: 53317, https: true, outbound: ChannelOutbound.failed, inbound: timestamp);
  const working = HttpChannel(host: '192.168.1.2', port: 53317, https: false, outbound: ChannelOutbound.reachable);
  const unknown = HttpChannel(host: '192.168.1.3', port: 53317, https: true);

  testWidgets('channel list shows independent directions, address, TLS, and latest failure reason', (tester) async {
    final device = Device.empty.copyWith(
      alias: 'Peer',
      channels: [
        failed,
        working,
        unknown,
        const SignalingChannel(signalingServer: 'wss://example.org'),
      ],
    );
    await tester.pumpWidget(
      FluentApp(
        home: ScaffoldPage(
          content: DeviceChannels(
            device: device,
            logs: [
              DeviceLog(
                timestamp: timestamp,
                event: DeviceLogOutboundFailed(channel: failed, error: 'Connection refused'),
              ),
              DeviceLog(
                timestamp: timestamp.subtract(const Duration(minutes: 1)),
                event: DeviceLogOutboundFailed(channel: failed, error: 'Old error'),
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('WebRTC'), findsOneWidget);
    expect(find.text('wss://example.org'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics && widget.properties.label == '${t.deviceDetailsPage.channels.outgoing}: ${t.deviceDetailsPage.channels.works}',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('device_details.http_channels')));
    await tester.pumpAndSettle();
    expect(find.text('HTTPS [fe80::1%3]:53317'), findsOneWidget);
    expect(find.text('Connection refused'), findsOneWidget);
    expect(find.text('Old error'), findsNothing);
    expect(find.text(t.deviceDetailsPage.channels.failed), findsNWidgets(2));
    expect(find.text(t.deviceDetailsPage.channels.works), findsNWidgets(2));
    await tester.scrollUntilVisible(find.text(t.deviceDetailsPage.channels.notTested), 100, scrollable: find.byType(Scrollable).last);
    expect(find.text(t.deviceDetailsPage.channels.notTested), findsOneWidget);
    expect(find.text(t.deviceDetailsPage.channels.notSeen), findsNWidgets(2));
    expect(tester.takeException(), isNull);
    await tester.tap(find.text(t.general.close));
    await tester.pumpAndSettle();
    expect(find.byType(ContentDialog), findsNothing);
  });

  testWidgets('unknown directions and RTL arrows remain labelled accessibly', (tester) async {
    await tester.pumpWidget(
      FluentApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: ScaffoldPage(
            content: DeviceChannels(
              device: Device.empty.copyWith(alias: 'Peer', channels: [unknown]),
              logs: const [],
            ),
          ),
        ),
      ),
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics && widget.properties.label == '${t.deviceDetailsPage.channels.outgoing}: ${t.deviceDetailsPage.channels.notTested}',
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics && widget.properties.label == '${t.deviceDetailsPage.channels.incoming}: ${t.deviceDetailsPage.channels.notSeen}',
      ),
      findsOneWidget,
    );
    final painters = tester
        .widgetList<CustomPaint>(find.descendant(of: find.byKey(const ValueKey('device_details.http_channels')), matching: find.byType(CustomPaint)))
        .toList();
    // Both custom arrows are retained; their canvas direction is mirrored for RTL.
    expect(painters, hasLength(2));
    expect((painters.first.painter as dynamic).rightwards, false);
    expect((painters.last.painter as dynamic).rightwards, true);
    expect(tester.takeException(), isNull);
  });
}
