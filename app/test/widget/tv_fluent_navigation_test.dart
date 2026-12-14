import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/provider/tv_provider.dart';
import 'package:localsend_app/widget/tv_side_menu_focus.dart';
import 'package:refena_flutter/refena_flutter.dart';

void main() {
  testWidgets('TV Fluent pane autofocus, boundaries, body return, tab changes and route return', (tester) async {
    final menu = List.generate(4, (i) => FocusNode(debugLabel: 'menu $i'));
    final pages = List.generate(4, (i) => FocusNode(canRequestFocus: false, skipTraversal: true));
    final controls = List.generate(4, (i) => FocusNode(debugLabel: 'control $i'));
    addTearDown(() {
      for (final node in [...menu, ...pages, ...controls]) {
        node.dispose();
      }
    });
    var selected = 0;
    late StateSetter update;
    await tester.pumpWidget(
      RefenaScope(
        overrides: [tvProvider.overrideWithValue(true)],
        child: FluentApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              PaneItem item(int index) => PaneItem(
                icon: const Icon(FluentIcons.home),
                title: Text('Tab $index'),
                focusNode: menu[index],
                autofocus: index == 0,
                body: Focus(
                  focusNode: pages[index],
                  child: ScaffoldPage(
                    content: Align(
                      alignment: Alignment.topLeft,
                      child: Button(
                        focusNode: controls[index],
                        child: Text('Page $index'),
                        onPressed: () => Navigator.of(context).push(
                          FluentPageRoute<void>(
                            builder: (context) => ScaffoldPage(
                              content: Button(autofocus: true, onPressed: () => Navigator.pop(context), child: const Text('Return')),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
              return TvSideMenuFocus.pane(
                selectedIndex: selected,
                menuNodes: menu,
                pageNode: pages[selected],
                pane: NavigationView(
                  pane: NavigationPane(
                    displayMode: PaneDisplayMode.open,
                    selected: selected,
                    onChanged: (index) => setState(() => selected = index),
                    items: [for (var i = 0; i < 3; i++) item(i)],
                    footerItems: [item(3)],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> press(LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key, platform: 'android');
      await tester.pumpAndSettle();
    }

    expect(menu[0].hasPrimaryFocus, isTrue);
    await press(LogicalKeyboardKey.arrowUp);
    expect(menu[0].hasPrimaryFocus, isTrue);
    for (var i = 1; i < 4; i++) {
      await press(LogicalKeyboardKey.arrowDown);
      expect(menu[i].hasPrimaryFocus, isTrue);
    }
    await press(LogicalKeyboardKey.arrowDown);
    expect(menu[3].hasPrimaryFocus, isTrue);
    // OK selects the footer; Right must enter that page, not the old page.
    await press(LogicalKeyboardKey.select);
    expect(selected, 3);
    await press(LogicalKeyboardKey.arrowRight);
    expect(controls[3].hasPrimaryFocus, isTrue);
    await press(LogicalKeyboardKey.arrowLeft);
    expect(menu[3].hasPrimaryFocus, isTrue);
    await press(LogicalKeyboardKey.arrowRight);
    expect(controls[3].hasPrimaryFocus, isTrue);
    await press(LogicalKeyboardKey.select);
    expect(find.text('Return'), findsOneWidget);
    await press(LogicalKeyboardKey.select);
    expect(controls[3].hasPrimaryFocus, isTrue);
    await press(LogicalKeyboardKey.arrowLeft);
    // Simulates changing tabs without rebuilding the helper from scratch.
    update(() => selected = 1);
    await tester.pumpAndSettle();
    menu[1].requestFocus();
    await tester.pumpAndSettle();
    await press(LogicalKeyboardKey.arrowRight);
    expect(controls[1].hasPrimaryFocus, isTrue);
    expect(controls[3].hasPrimaryFocus, isFalse);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
