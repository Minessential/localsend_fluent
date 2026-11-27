import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/widget/list_tile/device_list_tile.dart';
import 'package:localsend_isolates/model/device.dart';

void main() {
  testWidgets('transport badges distinguish encrypted HTTP, plaintext HTTP and WebRTC', (tester) async {
    for (final https in [true, false]) {
      await tester.pumpWidget(
        FluentApp(
          home: ScaffoldPage(
            content: DeviceListTile(
              device: Device.empty.copyWith(ip: '192.168.1.2', https: https),
            ),
          ),
        ),
      );
      expect(find.text(https ? 'HTTPS' : 'HTTP'), findsOneWidget);
      expect(find.text(https ? 'HTTP' : 'HTTPS'), findsNothing);
    }
    await tester.pumpWidget(
      const FluentApp(
        home: ScaffoldPage(content: DeviceListTile(device: Device.empty)),
      ),
    );
    expect(find.text('WebRTC'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
