import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/model/persistence/favorite_device.dart';
import 'package:localsend_app/model/state/settings_state.dart';
import 'package:localsend_app/provider/persistence_provider.dart';
import 'package:localsend_app/provider/settings_provider.dart';
import 'package:localsend_app/widget/dialogs/favorite_edit_dialog.dart';
import 'package:localsend_app/widget/fluent/custom_text_box.dart';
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
