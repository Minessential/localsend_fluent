import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/widget/dialogs/text_field_with_actions_dialog.dart';
import 'package:localsend_app/widget/fluent/custom_text_box.dart';

void main() {
  late TextEditingController controller;
  String? result;

  setUp(() {
    controller = TextEditingController(text: 'Original name');
    result = null;
  });
  tearDown(() => controller.dispose());

  Future<void> openDialog(WidgetTester tester, {ValueChanged<String>? onChanged}) async {
    await tester.pumpWidget(
      FluentApp(
        home: Builder(
          builder: (context) => Button(
            onPressed: () async {
              result = await showDialog<String>(
                context: context,
                builder: (_) => TextFieldWithActionsDialog(
                  name: 'Device name',
                  controller: controller,
                  allowEmpty: false,
                  onChanged: onChanged,
                  actions: [
                    Button(
                      onPressed: () => controller.text = 'Generated name',
                      child: const Text('Generate'),
                    ),
                  ],
                ),
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets('confirm returns the edited text, without requiring an onChanged callback', (tester) async {
    await openDialog(tester);
    await tester.enterText(find.byType(TextBox), '  Confirmed name  ');
    await tester.tap(find.text(t.general.confirm));
    await tester.pumpAndSettle();
    expect(result, '  Confirmed name  ');
  });

  testWidgets('blank text cannot confirm via button or submission', (tester) async {
    await openDialog(tester);
    await tester.enterText(find.byType(TextBox), '   ');
    await tester.pump();
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    tester.widget<CustomTextBox>(find.byType(CustomTextBox)).onSubmitted!('   ');
    await tester.pumpAndSettle();
    expect(find.byType(TextFieldWithActionsDialog), findsOneWidget);
    expect(result, isNull);
  });

  testWidgets('controller-only actions enable confirm and submission returns their text', (tester) async {
    await openDialog(tester);
    controller.text = '';
    await tester.pump();
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    await tester.tap(find.text('Generate'));
    await tester.pump();
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNotNull);
    tester.widget<CustomTextBox>(find.byType(CustomTextBox)).onSubmitted!(controller.text);
    await tester.pumpAndSettle();
    expect(result, 'Generated name');
  });

  testWidgets('Cancel returns null after edits', (tester) async {
    await openDialog(tester);
    await tester.enterText(find.byType(TextBox), 'Unconfirmed name');
    await tester.tap(find.text(t.general.cancel));
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(find.byType(TextFieldWithActionsDialog), findsNothing);
  });

  testWidgets('dismiss returns null after a controller action', (tester) async {
    await openDialog(tester);
    await tester.tap(find.text('Generate'));
    Navigator.of(tester.element(find.byType(TextFieldWithActionsDialog))).pop();
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(find.byType(TextFieldWithActionsDialog), findsNothing);
  });

  testWidgets('optional onChanged still receives typing', (tester) async {
    final changes = <String>[];
    await openDialog(tester, onChanged: changes.add);
    await tester.enterText(find.byType(TextBox), 'Typed name');
    expect(changes, ['Typed name']);
    await tester.tap(find.text(t.general.cancel));
    await tester.pumpAndSettle();
  });
}
