import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/provider/tv_provider.dart';
import 'package:localsend_app/widget/dialogs/text_field_tv.dart';
import 'package:localsend_app/widget/tv_text_field_shortcuts.dart';
import 'package:refena_flutter/refena_flutter.dart';

void main() {
  final above = FocusNode(debugLabel: 'above');
  final field = FocusNode(debugLabel: 'field');
  final below = FocusNode(debugLabel: 'below');
  tearDownAll(() {
    above.dispose();
    field.dispose();
    below.dispose();
  });

  /// Pumps a text field between two buttons, like a dialog with actions above and below its field, and focuses the field.
  Future<TextEditingController> pumpField(WidgetTester tester, {required bool isTv}) async {
    final controller = TextEditingController(text: 'Solid Raspberry');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      RefenaScope(
        overrides: [tvProvider.overrideWithValue(isTv)],
        child: FluentApp(
          builder: (context, child) => TvTextFieldShortcuts(child: child!),
          home: ScaffoldPage(
            content: Column(
              children: [
                Button(focusNode: above, onPressed: () {}, child: const Text('above')),
                TextBox(focusNode: field, controller: controller, autofocus: true),
                Button(focusNode: below, onPressed: () {}, child: const Text('below')),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(field.hasPrimaryFocus, isTrue);
    controller.selection = const TextSelection.collapsed(offset: 5);
    return controller;
  }

  testWidgets('TV: Up and Down leave the text field, Left and Right move the cursor', (tester) async {
    final controller = await pumpField(tester, isTv: true);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(field.hasPrimaryFocus, isTrue);
    expect(controller.selection.baseOffset, 6);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(field.hasPrimaryFocus, isTrue);
    expect(controller.selection.baseOffset, 5);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(below.hasPrimaryFocus, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(field.hasPrimaryFocus, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(above.hasPrimaryFocus, isTrue);
  });

  testWidgets('TV TextFieldTv dialog can leave its autofocused field and confirm using the remote', (tester) async {
    final controller = TextEditingController(text: 'Alias');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      RefenaScope(
        overrides: [tvProvider.overrideWithValue(true)],
        child: FluentApp(
          builder: (context, child) => TvTextFieldShortcuts(child: child!),
          home: ScaffoldPage(
            content: TextFieldTv(name: 'Alias field', controller: controller),
          ),
        ),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.select, platform: 'android');
    await tester.pumpAndSettle();
    expect(find.byType(ContentDialog), findsOneWidget);
    expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasPrimaryFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown, platform: 'android');
    await tester.pumpAndSettle();
    expect(Focus.of(tester.element(find.text(t.general.confirm))).hasPrimaryFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.select, platform: 'android');
    await tester.pumpAndSettle();
    expect(find.byType(ContentDialog), findsNothing);
    expect(controller.text, 'Alias');
  });

  testWidgets('Non-TV: Up and Down stay in the text field', (tester) async {
    final controller = await pumpField(tester, isTv: false);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(field.hasPrimaryFocus, isTrue);
    expect(controller.selection.baseOffset, controller.text.length);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(field.hasPrimaryFocus, isTrue);
    expect(controller.selection.baseOffset, 0);
  });
}
