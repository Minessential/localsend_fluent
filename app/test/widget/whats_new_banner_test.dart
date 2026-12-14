import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/model/changelog.dart';
import 'package:localsend_app/pages/changelog_page.dart';
import 'package:localsend_app/provider/whats_new_provider.dart';
import 'package:localsend_app/widget/dialogs/whats_new_dialog.dart';
import 'package:localsend_app/widget/whats_new_banner.dart';
import 'package:refena_flutter/refena_flutter.dart';
import 'package:system_date_time_format/system_date_time_format.dart';

const _release = ChangelogRelease(version: '1.19.0', date: null, notes: 'Release notes', entries: []);

void main() {
  setUpAll(initializeDateFormatting);

  Finder closeButton() => find.byWidgetPredicate((widget) => widget is Tooltip && widget.message == t.general.close);
  Future<RefenaContainer> mount(WidgetTester tester, {bool hasRelease = true, double scale = 1}) async {
    final ref = RefenaContainer();
    addTearDown(ref.disposeContainer);
    if (hasRelease) {
      ref.notifier(whatsNewBannerProvider).setState((_) => _release);
    }
    await tester.pumpWidget(
      RefenaScope.withContainer(
        key: UniqueKey(),
        container: ref,
        child: FluentApp(
          builder: (context, child) => SDTFScope(
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
          ),
          home: const ScaffoldPage(
            content: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Row(
                  children: [
                    Flexible(child: WhatsNewBanner()),
                    SizedBox(width: 8),
                    Icon(FluentIcons.info),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ref;
  }

  testWidgets('is absent without a release and announces the current release when present', (tester) async {
    await mount(tester, hasRelease: false);
    expect(find.text(t.whatsNewPage.title(version: _release.version)), findsNothing);
    await mount(tester);
    expect(find.text(t.whatsNewPage.title(version: _release.version)), findsOneWidget);
    expect(find.byType(WhatsNewDialog), findsNothing);
  });

  testWidgets('dismiss clears the banner without opening release notes', (tester) async {
    final ref = await mount(tester);
    await tester.tap(closeButton());
    await tester.pumpAndSettle();
    expect(ref.read(whatsNewBannerProvider), isNull);
    expect(find.byType(WhatsNewDialog), findsNothing);
    expect(find.text(t.whatsNewPage.title(version: _release.version)), findsNothing);
  });

  testWidgets('click opens existing release dialog and closing it clears the banner', (tester) async {
    final ref = await mount(tester);
    await tester.tap(find.text(t.whatsNewPage.title(version: _release.version)));
    await tester.pumpAndSettle();
    expect(find.byType(WhatsNewDialog), findsOneWidget);
    expect(find.text('Release notes'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, t.general.close));
    await tester.pumpAndSettle();
    expect(ref.read(whatsNewBannerProvider), isNull);
    expect(find.byType(WhatsNewDialog), findsNothing);
  });

  testWidgets('changelog choice opens the Fluent changelog page and clears the banner', (tester) async {
    final ref = await mount(tester);
    await tester.tap(find.text(t.whatsNewPage.title(version: _release.version)));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(Button, t.changelogPage.title));
    await tester.pumpAndSettle();
    expect(ref.read(whatsNewBannerProvider), isNull);
    expect(find.byType(ChangelogPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('narrow layout with large text keeps both banner actions reachable and labeled', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics = tester.ensureSemantics();
    await mount(tester, scale: 2.5);
    expect(tester.takeException(), isNull);
    expect(closeButton().hitTestable(), findsOneWidget);
    expect(find.text(t.whatsNewPage.title(version: _release.version)).hitTestable(), findsOneWidget);
    expect(
      find.byWidgetPredicate((widget) => widget is Tooltip && widget.message == t.whatsNewPage.title(version: _release.version)),
      findsOneWidget,
    );
    await tester.tap(closeButton());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
