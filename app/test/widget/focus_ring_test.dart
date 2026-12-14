import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/config/theme.dart';
import 'package:localsend_app/model/persistence/color_mode.dart';
import 'package:localsend_app/widget/custom_dropdown_button.dart';
import 'package:localsend_app/widget/list_tile/custom_list_tile.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child, {bool isTv = true, ColorMode mode = ColorMode.localsend}) async {
    await tester.pumpWidget(
      FluentApp(
        theme: getTheme(mode, Colors.teal, Brightness.light, false, null, isTv: isTv),
        home: ScaffoldPage(content: child),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
  }

  List<FocusBorder> focused(WidgetTester tester) => find
      .byType(FocusBorder)
      .evaluate()
      .where((element) {
        final ring = element.widget as FocusBorder;
        final style = FocusTheme.of(element).merge(ring.style);
        return ring.focused && style.primaryBorder != BorderSide.none;
      })
      .map((element) => element.widget as FocusBorder)
      .toList();
  Future<void> next(WidgetTester tester) async {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
  }

  for (final mode in [ColorMode.localsend, ColorMode.system]) {
    testWidgets('TV Fluent buttons have one existing focus ring, not duplicate rings ($mode)', (tester) async {
      await pump(
        tester,
        Column(
          children: [
            Button(onPressed: () {}, child: const Text('button')),
            HyperlinkButton(onPressed: () {}, child: const Text('link')),
            FilledButton(onPressed: () {}, child: const Text('filled')),
            IconButton(onPressed: () {}, icon: const Icon(FluentIcons.add)),
          ],
        ),
        mode: mode,
      );
      for (var i = 0; i < 4; i++) {
        expect(focused(tester), hasLength(1));
        final context = tester.element(find.byType(ScaffoldPage));
        final theme = FocusTheme.of(context);
        expect(theme.primaryBorder!.width, 2);
        expect(theme.primaryBorder!.color, Colors.black);
        expect(theme.renderOutside, isTrue);
        await next(tester);
      }
    });
  }

  testWidgets('Non-TV keeps the Fluent focus theme defaults', (tester) async {
    final theme = getTheme(ColorMode.localsend, Colors.teal, Brightness.light, false, null);
    expect(theme.focusTheme.primaryBorder, isNull);
    expect(theme.focusTheme.renderOutside, isNull);
    await pump(tester, Button(onPressed: () {}, child: const Text('desktop')), isTv: false);
    // Fluent already has accessible keyboard focus off TV; do not remove it.
    expect(focused(tester), hasLength(1));
  });

  testWidgets('TV Fluent tiles transfer the ring to a nested button', (tester) async {
    await pump(
      tester,
      Column(
        children: [
          CustomListTile(
            title: const Text('first'),
            subTitle: const Text(''),
            onTap: () {},
            trailing: IconButton(onPressed: () {}, icon: const Icon(FluentIcons.info)),
          ),
          CustomListTile(title: const Text('second'), subTitle: const Text(''), onTap: () {}),
        ],
      ),
    );
    final tile = find.ancestor(of: find.text('first'), matching: find.byType(CustomListTile));
    final outer = tester.widget<FocusBorder>(find.descendant(of: tile, matching: find.byType(FocusBorder)).first);
    expect(outer.focused, isTrue);
    expect(focused(tester), hasLength(1));
    await next(tester);
    final outerContext = tester.element(find.descendant(of: tile, matching: find.byType(FocusBorder)).first);
    expect(FocusTheme.of(outerContext).primaryBorder, BorderSide.none);
    expect(focused(tester), hasLength(1));
    await next(tester);
    expect(Focus.of(tester.element(find.text('second'))).hasPrimaryFocus, isTrue);
    expect(focused(tester), hasLength(1));
  });

  testWidgets('TV Fluent dropdowns show only the focused control ring', (tester) async {
    await pump(
      tester,
      Column(
        children: [
          for (final label in ['first', 'second'])
            CustomDropdownButton<String>(
              value: label,
              items: [ComboBoxItem(value: label, child: Text(label))],
              onChanged: (_) {},
            ),
        ],
      ),
    );
    expect(focused(tester), hasLength(1));
    final dropdowns = find.byType(CustomDropdownButton<String>);
    expect(tester.widget<FocusBorder>(find.descendant(of: dropdowns.first, matching: find.byType(FocusBorder)).first).focused, isTrue);
    await next(tester);
    expect(focused(tester), hasLength(1));
    expect(tester.widget<FocusBorder>(find.descendant(of: dropdowns.last, matching: find.byType(FocusBorder)).first).focused, isTrue);
  });

  testWidgets('TV Fluent checkboxes show only the focused control ring and OK toggles', (tester) async {
    var changed = false;
    await pump(
      tester,
      Column(
        children: [
          Checkbox(checked: true, onChanged: (_) => changed = true),
          Checkbox(checked: false, onChanged: (_) {}),
        ],
      ),
    );
    expect(focused(tester), hasLength(1));
    await tester.sendKeyEvent(LogicalKeyboardKey.select, platform: 'android');
    expect(changed, isTrue);
    await next(tester);
    expect(focused(tester), hasLength(1));
  });
}
