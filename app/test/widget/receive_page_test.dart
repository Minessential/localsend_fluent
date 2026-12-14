import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/pages/receive_page.dart';
import 'package:localsend_app/provider/persistence_provider.dart';
import 'package:localsend_app/provider/selection/selected_receiving_files_provider.dart';
import 'package:localsend_app/widget/watcher/shortcut_watcher.dart';
import 'package:localsend_isolates/model/device.dart';
import 'package:localsend_isolates/model/dto/file_dto.dart';
import 'package:localsend_isolates/model/file_type.dart';
import 'package:localsend_isolates/model/session_status.dart';
import 'package:refena_flutter/addons.dart';
import 'package:refena_flutter/refena_flutter.dart';
import 'package:routerino/routerino.dart';

import '../mocks.mocks.dart';

const _file = FileDto(id: 'file', fileName: 'test.txt', size: 1000, fileType: FileType.text, hash: null, preview: null, metadata: null);

void main() {
  Future<({RefenaContainer container, List<String> events})> pumpReceive(WidgetTester tester, {bool selected = true, String? message}) async {
    final events = <String>[];
    final container = RefenaContainer(overrides: [persistenceProvider.overrideWithValue(MockPersistenceService())]);
    addTearDown(container.disposeContainer);
    container.notifier(selectedReceivingFilesProvider).setFiles(selected ? [_file] : []);
    final vm = ViewProvider(
      (ref) => ReceivePageVm(
        status: SessionStatus.waiting,
        sender: Device.empty.copyWith(alias: 'Sender'),
        showSenderInfo: false,
        files: [_file],
        message: message,
        onAccept: () => events.add('accept'),
        onDecline: () => events.add('decline'),
        onClose: () => events.add('close'),
      ),
    );
    final navigation = container.read(navigationProvider);
    navigation.defaultTransition = NavigationTransition.none;
    Routerino.navigatorKey = navigation.key;
    await tester.pumpWidget(
      RefenaScope.withContainer(
        container: container,
        child: FluentApp(
          navigatorKey: navigation.key,
          builder: (context, child) => ShortcutWatcher(child: child!),
          home: const ScaffoldPage(content: Text('Root')),
        ),
      ),
    );
    unawaited(navigation.push<void>(ReceivePage(vm)));
    await tester.pumpAndSettle();
    return (container: container, events: events);
  }

  for (final key in [LogicalKeyboardKey.enter, LogicalKeyboardKey.numpadEnter, LogicalKeyboardKey.select]) {
    testWidgets('plain ${key.keyLabel} accepts selected files with page focus', (tester) async {
      final result = await pumpReceive(tester);
      await tester.sendKeyEvent(key);
      await tester.pump();
      expect(result.events, ['accept']);
    });
  }

  testWidgets('Enter does not accept an empty selection', (tester) async {
    final result = await pumpReceive(tester, selected: false);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.numpadEnter);
    await tester.sendKeyEvent(LogicalKeyboardKey.select, platform: 'android');
    expect(result.events, isEmpty);
  });

  testWidgets('modified keys and repeated Enter are ignored', (tester) async {
    final result = await pumpReceive(tester);
    for (final modifier in [LogicalKeyboardKey.controlLeft, LogicalKeyboardKey.shiftLeft, LogicalKeyboardKey.altLeft, LogicalKeyboardKey.metaLeft]) {
      await tester.sendKeyDownEvent(modifier);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.sendKeyUpEvent(modifier);
    }
    expect(result.events, isEmpty);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
    expect(result.events, ['accept']);
  });

  testWidgets('Enter activates the focused decline button, not accept', (tester) async {
    final result = await pumpReceive(tester);
    final buttonContext = tester.element(find.text(t.general.decline));
    Focus.of(buttonContext).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(result.events, ['decline']);
    expect(find.text('Root'), findsOneWidget);
  });

  testWidgets('Enter activates the focused accept button exactly once', (tester) async {
    final result = await pumpReceive(tester);
    Focus.of(tester.element(find.text(t.general.accept))).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(result.events, ['accept']);
  });

  testWidgets('Escape from a focused button declines once', (tester) async {
    final result = await pumpReceive(tester);
    Focus.of(tester.element(find.text(t.general.decline))).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(result.events, ['decline']);
    expect(find.text('Root'), findsOneWidget);
  });

  testWidgets('clicking decline shares the same single-decline path', (tester) async {
    final result = await pumpReceive(tester);
    await tester.tap(find.text(t.general.decline));
    await tester.pumpAndSettle();
    expect(result.events, ['decline']);
    expect(find.text('Root'), findsOneWidget);
  });

  testWidgets('Escape declines once and does not bubble to the global ShortcutWatcher', (tester) async {
    final result = await pumpReceive(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(result.events, ['decline']);
    expect(find.byType(ReceivePage), findsNothing);
    expect(find.text('Root'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('D-pad reaches both Fluent receive buttons and OK activates Accept', (tester) async {
    final result = await pumpReceive(tester);
    FocusNode focus(String label) => Focus.of(tester.element(find.text(label)));
    expect(focus(t.general.accept).hasPrimaryFocus, isFalse);
    expect(focus(t.general.decline).hasPrimaryFocus, isFalse);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight, platform: 'android');
    await tester.pumpAndSettle();
    // Preserve the fork's Accept-then-Decline visual order.
    expect(focus(t.general.accept).hasPrimaryFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight, platform: 'android');
    await tester.pumpAndSettle();
    expect(focus(t.general.decline).hasPrimaryFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft, platform: 'android');
    await tester.pumpAndSettle();
    expect(focus(t.general.accept).hasPrimaryFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.select, platform: 'android');
    await tester.pumpAndSettle();
    expect(result.events, ['accept']);
  });

  testWidgets('D-pad OK on Decline declines once rather than accepting', (tester) async {
    final result = await pumpReceive(tester);
    for (var i = 0; i < 2; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight, platform: 'android');
      await tester.pumpAndSettle();
    }
    expect(Focus.of(tester.element(find.text(t.general.decline))).hasPrimaryFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.select, platform: 'android');
    await tester.pumpAndSettle();
    expect(result.events, ['decline']);
    expect(find.text('Root'), findsOneWidget);
  });

  testWidgets('global Escape still dismisses a received message once', (tester) async {
    final result = await pumpReceive(tester, message: 'hello');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(result.events, ['decline']);
    expect(find.byType(ReceivePage), findsNothing);
  });

  testWidgets('a ContentDialog handles Escape without declining the underlying request', (tester) async {
    final result = await pumpReceive(tester);
    final context = tester.element(find.byType(ReceivePage));
    unawaited(
      showDialog<void>(
        context: context,
        builder: (_) => const ContentDialog(content: Text('Dialog')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(result.events, isEmpty);
    expect(find.byType(ReceivePage), findsOneWidget);
    expect(find.byType(ContentDialog), findsNothing);
  });
}
