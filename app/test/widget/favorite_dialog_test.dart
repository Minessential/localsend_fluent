import 'package:fluent_ui/fluent_ui.dart' hide FluentIcons;
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/model/persistence/favorite_device.dart';
import 'package:localsend_app/model/state/settings_state.dart';
import 'package:localsend_app/provider/device_info_provider.dart';
import 'package:localsend_app/provider/http_provider.dart';
import 'package:localsend_app/provider/persistence_provider.dart';
import 'package:localsend_app/provider/settings_provider.dart';
import 'package:localsend_app/widget/dialogs/favorite_dialog.dart';
import 'package:localsend_isolates/model/device.dart';
import 'package:localsend_isolates/rust/api/http.dart';
import 'package:localsend_isolates/rust/api/model.dart' as rust;
import 'package:mockito/mockito.dart';
import 'package:refena_flutter/refena_flutter.dart';

import '../mocks.mocks.dart';

class _Settings extends Fake implements SettingsState {
  @override
  bool get https => false;
}

class _TestSettingsService extends SettingsService {
  _TestSettingsService(super.persistence);

  @override
  SettingsState init() => _Settings();
}

class _UnavailableClient extends Mock implements RsHttpClient {
  bool registerCalled = false;

  @override
  Future<ResultWithPublicKeyRegisterResponseDto> register({
    required rust.ProtocolType protocol,
    required String ip,
    required int port,
    required rust.RegisterDto payload,
  }) async {
    registerCalled = true;
    throw StateError('device unavailable');
  }
}

void main() {
  testWidgets('connection error remains scrollable in a short dialog with large text', (tester) async {
    tester.view.physicalSize = const Size(640, 280);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final favorites = List.generate(
      8,
      (index) => FavoriteDevice(
        id: '$index',
        fingerprint: '$index',
        ip: '192.168.1.${index + 1}',
        port: 53317,
        alias: 'Device $index',
      ),
    );
    final persistence = MockPersistenceService();
    when(persistence.getFavorites()).thenReturn(favorites);
    final client = _UnavailableClient();

    await tester.pumpWidget(
      RefenaScope(
        overrides: [
          persistenceProvider.overrideWithValue(persistence),
          settingsProvider.overrideWithNotifier((ref) => _TestSettingsService(persistence)),
          deviceFullInfoProvider.overrideWithBuilder(
            (ref) => const Device(
              signalingId: null,
              ip: '192.168.1.100',
              version: '2.0',
              port: 53317,
              https: false,
              fingerprint: 'TEST',
              alias: 'This device',
              deviceModel: null,
              deviceType: DeviceType.desktop,
              download: false,
              channels: [],
            ),
          ),
          httpProvider.overrideWithBuilder(
            (ref) => HttpClientCollection(privateKey: '', certificate: '', discovery: client),
          ),
        ],
        child: FluentApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2.5)),
            child: child!,
          ),
          home: ScaffoldPage(
            content: Builder(
              builder: (context) => Button(
                onPressed: () => showDialog<void>(context: context, builder: (_) => const FavoritesDialog()),
                child: const Text('Open favorites'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open favorites'));
    await tester.pumpAndSettle();

    final favoriteText = find.text('Device 0\n(192.168.1.1)');
    expect(favoriteText, findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(favoriteText);
    await tester.pumpAndSettle();
    expect(favoriteText.hitTestable(), findsOneWidget);
    await tester.tap(favoriteText);
    await tester.pumpAndSettle();

    expect(client.registerCalled, isTrue);
    expect(find.text(t.general.error), findsOneWidget);
    expect(tester.takeException(), isNull);

    // The info affordance must stay reachable while the dialog is this small.
    final info = find.byIcon(FluentIcons.info_20_regular);
    await tester.ensureVisible(info);
    await tester.pumpAndSettle();
    expect(info.hitTestable(), findsOneWidget);

    // ErrorDialog itself is out of scope here; open it at a normal window size.
    tester.view.physicalSize = const Size(640, 800);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(FluentIcons.info_20_regular));
    await tester.pumpAndSettle();
    expect(find.textContaining('device unavailable'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
