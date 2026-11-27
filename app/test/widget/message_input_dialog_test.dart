import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/widget/dialogs/message_input_dialog.dart';

void main() {
  testWidgets('large text stays editable and submittable with a keyboard and scaled text', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(375, 667);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetViewInsets);
    String? result;
    final text = 'Hello from LocalSend\n' * 5000;
    await tester.pumpWidget(
      FluentApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(3)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Button(
            onPressed: () async {
              result = await showDialog<String>(
                context: context,
                builder: (_) => MessageInputDialog(initialText: text),
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.widget<TextBox>(find.byType(TextBox)).controller!.text, text);
    final confirm = find.widgetWithText(FilledButton, t.general.confirm);
    expect(confirm.hitTestable(), findsOneWidget);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(result, text);
  });
}
