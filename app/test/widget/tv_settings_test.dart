import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/model/persistence/color_mode.dart';
import 'package:localsend_app/pages/tabs/settings_tab.dart';
import 'package:localsend_app/pages/tabs/settings_tab_controller.dart';
import 'package:localsend_app/pages/tabs/settings_tab_vm.dart';
import 'package:localsend_app/provider/local_ip_provider.dart';
import 'package:localsend_app/provider/network/server/server_provider.dart';
import 'package:localsend_app/provider/settings_provider.dart';
import 'package:localsend_app/provider/tv_provider.dart';
import 'package:localsend_app/widget/fluent/universal_list_item.dart';
import 'package:localsend_isolates/isolate.dart';
import 'package:localsend_isolates/model/device.dart';
import 'package:localsend_isolates/model/device_info_result.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:refena_flutter/refena_flutter.dart';

import '../mocks.mocks.dart';

class _Server extends Fake implements ServerService {}

class _Isolates extends Fake implements IsolateController {}

class _Ips extends Fake implements LocalIpService {}

final _device = DeviceInfoResult(deviceType: DeviceType.desktop, deviceModel: 'Test TV', androidSdkInt: 33);

class _Settings extends SettingsService {
  _Settings(super.persistence);
  int changes = 0;
  @override
  Future<void> setEnableAnimations(bool value) async {
    changes++;
  }
}

class _Controller extends SettingsTabController {
  final SettingsTabVm vm;
  _Controller(this.vm, SettingsService settings)
    : super(
        settingsService: settings,
        serverNotifier: _Server(),
        isolateController: _Isolates(),
        localIpService: _Ips(),
        initialDeviceInfo: _device,
        supportsDynamicColors: false,
      );
  @override
  SettingsTabVm init() => vm;
  @override
  get initialAction => null;
}

void main() {
  for (final isTv in [true, false]) {
    testWidgets('${isTv ? 'TV' : 'Non-TV'} settings toggle and language picker remain remote-accessible', (tester) async {
      PackageInfo.setMockInitialValues(appName: 'LocalSend', packageName: 'test', version: '1', buildNumber: '1', buildSignature: '');
      final settings = _Settings(MockPersistenceService());
      final controllers = List.generate(5, (_) => TextEditingController());
      AppLocale? language;
      var languageChanged = false;
      final vm = SettingsTabVm(
        advanced: false,
        aliasController: controllers[0],
        deviceModelController: controllers[1],
        portController: controllers[2],
        timeoutController: controllers[3],
        multicastController: controllers[4],
        settings: settings.init().copyWith(colorMode: ColorMode.localsend),
        serverState: null,
        deviceInfo: _device,
        colorModes: [ColorMode.localsend],
        autoStart: false,
        autoStartLaunchHidden: false,
        showInContextMenu: false,
        softwareRendering: false,
        onChangeTheme: (_, _) {},
        onChangeColorMode: (_, _) {},
        onChangeLanguage: (locale) {
          language = locale;
          languageChanged = true;
        },
        onToggleAutoStart: (_) {},
        onToggleAutoStartLaunchHidden: (_) {},
        onToggleShowInContextMenu: (_) {},
        onToggleSoftwareRendering: (_) {},
        onTapRestartServer: (_) {},
        onTapStartServer: (_) {},
        onTapStopServer: () {},
        onTapAdvanced: (_) {},
      );
      await tester.pumpWidget(
        RefenaScope(
          overrides: [
            tvProvider.overrideWithValue(isTv),
            settingsProvider.overrideWithNotifier((_) => settings),
            settingsTabControllerProvider.overrideWithNotifier((_) => _Controller(vm, settings)),
          ],
          child: const FluentApp(home: ScaffoldPage(content: SettingsTab())),
        ),
      );
      await tester.pumpAndSettle();
      final row = find.ancestor(of: find.text(t.settingsTab.general.animations), matching: find.byType(UniversalListItem));
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      final toggle = find.descendant(of: row, matching: find.byType(ToggleSwitch));
      if (isTv) {
        expect(tester.widget<UniversalListItem>(row).onPressed, isNotNull);
        final hover = find.descendant(of: row, matching: find.byType(HoverButton)).first;
        final node = tester.widget<HoverButton>(hover).focusNode;
        // UniversalListItem owns its focus node inside HoverButton.
        final rowFocus = node ?? Focus.of(tester.element(find.descendant(of: row, matching: find.byType(FocusBorder)).first));
        rowFocus.requestFocus();
      } else {
        expect(tester.widget<UniversalListItem>(row).onPressed, isNull);
        Focus.of(tester.element(find.descendant(of: toggle, matching: find.byType(FocusBorder)).first)).requestFocus();
      }
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.select, platform: 'android');
      await tester.pumpAndSettle();
      expect(settings.changes, 1);
      final picker = find.byType(ComboBox<AppLocale>);
      await tester.ensureVisible(picker);
      await tester.pumpAndSettle();
      // Reach the existing Fluent picker without a separate Material language page.
      Focus.of(tester.element(find.descendant(of: picker, matching: find.byType(FocusBorder)).first)).requestFocus();
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.select, platform: 'android');
      await tester.pumpAndSettle();
      for (var i = 0; i < 2; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown, platform: 'android');
        await tester.pumpAndSettle();
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.select, platform: 'android');
      await tester.pumpAndSettle();
      expect(languageChanged, isTrue);
      expect(language, isNotNull);
    });
  }
}
