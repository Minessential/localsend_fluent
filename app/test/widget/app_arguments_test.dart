import 'dart:async';
import 'dart:io';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/pages/home_page.dart';
import 'package:localsend_app/pages/home_page_controller.dart';
import 'package:localsend_app/provider/app_arguments_provider.dart';
import 'package:localsend_app/widget/dialogs/loading_dialog.dart';
import 'package:refena_flutter/addons.dart';
import 'package:refena_flutter/refena_flutter.dart';

class _SlowDirectory extends Fake implements Directory {
  final entries = StreamController<FileSystemEntity>();

  @override
  bool existsSync() => true;

  @override
  Stream<FileSystemEntity> list({bool recursive = false, bool followLinks = true}) => entries.stream;
}

void main() {
  late RefenaContainer ref;

  Future<void> mount(WidgetTester tester) async {
    ref = RefenaContainer();
    addTearDown(ref.disposeContainer);
    await tester.pumpWidget(
      FluentApp(
        navigatorKey: ref.read(navigationProvider).key,
        home: const ScaffoldPage(content: Text('Home')),
      ),
    );
  }

  Future<void> importDirectory(_SlowDirectory directory) {
    return IOOverrides.runZoned(
      () => ref.global.dispatchAsync(HandleAppStartArgumentsAction(args: ['slow-directory'])),
      createDirectory: (_) => directory,
    );
  }

  testWidgets('shows progress for a slow file handoff, then selects the Send tab', (tester) async {
    await mount(tester);
    final directory = _SlowDirectory();
    final loading = importDirectory(directory);
    await tester.pump(const Duration(milliseconds: 299));
    expect(find.byType(LoadingDialog), findsNothing);
    await tester.pump(const Duration(milliseconds: 2));
    await tester.pump();

    expect(find.byType(LoadingDialog), findsOneWidget);
    await directory.entries.close();
    await loading;
    await tester.pumpAndSettle();
    expect(find.byType(LoadingDialog), findsNothing);
    expect(ref.read(homePageControllerProvider).currentTab, HomeTab.send);
  });

  testWidgets('a failed handoff removes its progress without dismissing another dialog', (tester) async {
    await mount(tester);
    final directory = _SlowDirectory();
    final result = expectLater(importDirectory(directory), throwsA(isA<FileSystemException>()));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.byType(LoadingDialog), findsOneWidget);

    final navigator = ref.read(navigationProvider).key.currentState!;
    unawaited(
      showDialog<void>(
        context: navigator.context,
        builder: (_) => const ContentDialog(title: Text('Another dialog')),
      ),
    );
    await tester.pump();
    directory.entries.addError(const FileSystemException('Directory unavailable'));
    await directory.entries.close();
    await result;
    await tester.pumpAndSettle();

    expect(find.text('Another dialog'), findsOneWidget);
    expect(find.byType(LoadingDialog, skipOffstage: false), findsNothing);
    expect(ref.read(homePageControllerProvider).currentTab, HomeTab.receive);
  });

  testWidgets('a fast import selects Send without ever showing progress', (tester) async {
    await mount(tester);
    final directory = _SlowDirectory();
    final loading = importDirectory(directory);
    await directory.entries.close();
    await loading;
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(LoadingDialog), findsNothing);
    expect(ref.read(homePageControllerProvider).currentTab, HomeTab.send);
  });

  testWidgets('a launch without a selection leaves the current tab visible', (tester) async {
    await mount(tester);
    for (final args in [
      <String>[],
      ['--hidden'],
    ]) {
      await ref.global.dispatchAsync(HandleAppStartArgumentsAction(args: args));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(LoadingDialog), findsNothing);
      expect(ref.read(homePageControllerProvider).currentTab, HomeTab.receive);
    }
  });

  testWidgets('a fast failure cancels the pending progress timer', (tester) async {
    await mount(tester);
    final directory = _SlowDirectory();
    final result = expectLater(importDirectory(directory), throwsA(isA<FileSystemException>()));
    directory.entries.addError(const FileSystemException('Directory unavailable'));
    await directory.entries.close();
    await result;
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(LoadingDialog), findsNothing);
  });

  testWidgets('completion after its progress route was removed does not close another dialog', (tester) async {
    await mount(tester);
    final directory = _SlowDirectory();
    final loading = importDirectory(directory);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    final progressContext = tester.element(find.byType(LoadingDialog));
    final route = ModalRoute.of(progressContext)!;
    final navigator = route.navigator!;
    navigator.removeRoute(route);
    unawaited(
      showDialog<void>(
        context: navigator.context,
        builder: (_) => const ContentDialog(title: Text('Replacement')),
      ),
    );
    await tester.pump();
    await directory.entries.close();
    await loading;
    await tester.pumpAndSettle();
    expect(find.text('Replacement'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('closing the originating route before the delay does not show progress on another page', (tester) async {
    await mount(tester);
    final navigator = ref.read(navigationProvider).key.currentState!;
    unawaited(
      showDialog<void>(
        context: navigator.context,
        builder: (_) => const ContentDialog(title: Text('Import source')),
      ),
    );
    await tester.pumpAndSettle();
    final directory = _SlowDirectory();
    final loading = importDirectory(directory);
    await tester.pump();
    navigator.pop();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.byType(LoadingDialog), findsNothing);
    await directory.entries.close();
    await loading;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('launch text arguments retain their Send tab behavior', (tester) async {
    await mount(tester);
    await ref.global.dispatchAsync(HandleAppStartArgumentsAction(args: ['--text', 'hello']));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(LoadingDialog), findsNothing);
    expect(ref.read(homePageControllerProvider).currentTab, HomeTab.send);
  });

  for (final showProgress in [false, true]) {
    testWidgets('navigator disposal ${showProgress ? 'after' : 'before'} progress is safe', (tester) async {
      await mount(tester);
      final directory = _SlowDirectory();
      final loading = importDirectory(directory);
      if (showProgress) {
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        expect(find.byType(LoadingDialog), findsOneWidget);
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      await directory.entries.close();
      await loading;
      await tester.pumpAndSettle();
      expect(find.byType(LoadingDialog), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
