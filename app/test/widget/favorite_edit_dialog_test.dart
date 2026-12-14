import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/model/persistence/favorite_device.dart';
import 'package:localsend_app/model/state/settings_state.dart';
import 'package:localsend_app/provider/device_info_provider.dart';
import 'package:localsend_app/provider/http_provider.dart';
import 'package:localsend_app/provider/persistence_provider.dart';
import 'package:localsend_app/provider/settings_provider.dart';
import 'package:localsend_app/widget/dialogs/favorite_edit_dialog.dart';
import 'package:localsend_app/widget/fluent/custom_text_box.dart';
import 'package:localsend_isolates/model/device.dart';
import 'package:localsend_isolates/rust/api/http.dart';
import 'package:localsend_isolates/rust/api/model.dart' as rust;
import 'package:mockito/mockito.dart';
import 'package:refena_flutter/refena_flutter.dart';

import '../mocks.mocks.dart';

class _Settings extends Fake implements SettingsState {
  @override
  int get port => 53317;

  @override
  bool get https => false;
}

class _TestSettingsService extends SettingsService {
  _TestSettingsService(super.persistence);

  @override
  SettingsState init() => _Settings();
}

class _AnsweringClient extends Mock implements RsHttpClient {
  _AnsweringClient({required this.certFingerprint, required this.claimedFingerprint});

  final String? certFingerprint;
  final String claimedFingerprint;

  @override
  Future<ResultWithPublicKeyRegisterResponseDto> register({
    required rust.ProtocolType protocol,
    required String ip,
    required int port,
    required rust.RegisterDto payload,
  }) async {
    return ResultWithPublicKeyRegisterResponseDto(
      certFingerprint: certFingerprint,
      body: rust.RegisterResponseDto(alias: 'Answering device', version: '2.1', token: claimedFingerprint, hasWebInterface: false),
    );
  }
}

class _Http extends HttpClientCollection {
  _Http(RsHttpClient client) : super(privateKey: '', certificate: '', discovery: client);

  final pins = <String>[];

  @override
  RsHttpClient pinnedTo(String fingerprint) {
    pins.add(fingerprint);
    return discovery;
  }
}

Device _device(String fingerprint) {
  return Device(
    signalingId: null,
    ip: '192.168.1.2',
    version: '2.1',
    port: 53317,
    alias: 'Nearby device',
    https: false,
    fingerprint: fingerprint,
    deviceModel: null,
    deviceType: DeviceType.desktop,
    download: false,
    channels: const [],
  );
}

FavoriteDevice _createFavorite() {
  return FavoriteDevice(
    id: 'device-id',
    fingerprint: 'fingerprint',
    ip: '192.168.1.2',
    port: 53317,
    alias: 'Nearby device',
  );
}

Future<void> _pumpDialog(WidgetTester tester, MockPersistenceService persistence, FavoriteDevice favorite) async {
  when(persistence.getFavorites()).thenReturn([favorite]);
  when(persistence.setFavorites(any)).thenAnswer((_) async {});

  await tester.pumpWidget(
    RefenaScope(
      overrides: [
        persistenceProvider.overrideWithValue(persistence),
        settingsProvider.overrideWithNotifier((ref) => _TestSettingsService(persistence)),
      ],
      child: FluentApp(
        home: ScaffoldPage(
          content: Center(child: FavoriteEditDialog(favorite: favorite)),
        ),
      ),
    ),
  );
}

void main() {
  group('adding a favorite', () {
    Future<void> addFavorite(WidgetTester tester, MockPersistenceService persistence, _Http http, {Device? prefilledDevice}) async {
      when(persistence.getFavorites()).thenReturn([]);
      when(persistence.setFavorites(any)).thenAnswer((_) async {});
      await tester.pumpWidget(
        RefenaScope(
          overrides: [
            persistenceProvider.overrideWithValue(persistence),
            settingsProvider.overrideWithNotifier((ref) => _TestSettingsService(persistence)),
            deviceFullInfoProvider.overrideWithBuilder((ref) => _device('TEST')),
            httpProvider.overrideWithBuilder((ref) => http),
          ],
          child: FluentApp(
            home: ScaffoldPage(
              content: Builder(
                builder: (context) => Button(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => FavoriteEditDialog(prefilledDevice: prefilledDevice),
                  ),
                  child: const Text('Edit favorite'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Edit favorite'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(CustomTextBox).at(1), '192.168.1.2');
      await tester.tap(find.text(t.general.confirm));
      await tester.pumpAndSettle();
    }

    testWidgets('a typed address saves the fingerprint of the certificate, not the claimed one', (tester) async {
      final persistence = MockPersistenceService();
      final http = _Http(_AnsweringClient(certFingerprint: 'CERT', claimedFingerprint: 'CLAIMED'));

      await addFavorite(tester, persistence, http);

      expect(http.pins, isEmpty);
      verify(persistence.setFavorites(argThat(predicate<List<FavoriteDevice>>((devices) => devices.single.fingerprint == 'CERT')))).called(1);
    });

    testWidgets('a picked device is contacted with a client pinned to its fingerprint', (tester) async {
      final persistence = MockPersistenceService();
      final http = _Http(_AnsweringClient(certFingerprint: 'KNOWN', claimedFingerprint: 'KNOWN'));

      await addFavorite(tester, persistence, http, prefilledDevice: _device('KNOWN'));

      expect(http.pins, ['KNOWN']);
      verify(persistence.setFavorites(argThat(predicate<List<FavoriteDevice>>((devices) => devices.single.fingerprint == 'KNOWN')))).called(1);
    });

    testWidgets('a picked device is not saved when another device answers on its address', (tester) async {
      final persistence = MockPersistenceService();
      final http = _Http(_AnsweringClient(certFingerprint: null, claimedFingerprint: 'ATTACKER'));

      await addFavorite(tester, persistence, http, prefilledDevice: _device('KNOWN'));

      expect(http.pins, ['KNOWN']);
      verifyNever(persistence.setFavorites(any));
      expect(find.byType(FavoriteEditDialog), findsOneWidget);
      expect(find.text(t.general.error), findsOneWidget);
    });
  });

  testWidgets('rejects invalid ports and saves a corrected port', (tester) async {
    final persistence = MockPersistenceService();
    final favorite = _createFavorite();
    await _pumpDialog(tester, persistence, favorite);

    final portField = find.byType(CustomTextBox).at(2);
    final confirm = find.widgetWithText(FilledButton, t.general.confirm);
    final error = find.text(t.dialogs.favoriteEditDialog.invalidPort);

    for (final port in ['abc', '0', '65536', '']) {
      await tester.enterText(portField, port);
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(error, findsOneWidget);
      verifyNever(persistence.setFavorites(any));
    }

    await tester.enterText(portField, '65535');
    await tester.pump();
    expect(error, findsNothing);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(error, findsNothing);
    verify(persistence.setFavorites([favorite.copyWith(port: 65535)])).called(1);
  });

  testWidgets('accepts the lower valid port bound', (tester) async {
    final persistence = MockPersistenceService();
    final favorite = _createFavorite();
    await _pumpDialog(tester, persistence, favorite);

    final portField = find.byType(CustomTextBox).at(2);
    final confirm = find.widgetWithText(FilledButton, t.general.confirm);
    final error = find.text(t.dialogs.favoriteEditDialog.invalidPort);

    await tester.enterText(portField, '1');
    await tester.pump();
    expect(error, findsNothing);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(error, findsNothing);
    verify(persistence.setFavorites([favorite.copyWith(port: 1)])).called(1);
  });
}
