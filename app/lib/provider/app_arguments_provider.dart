import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:localsend_app/pages/home_page.dart';
import 'package:localsend_app/pages/home_page_controller.dart';
import 'package:localsend_app/provider/selection/selected_sending_files_provider.dart';
import 'package:localsend_app/widget/dialogs/loading_dialog.dart';
import 'package:refena_flutter/addons.dart';
import 'package:refena_flutter/refena_flutter.dart';

/// Contains the arguments with which the app was started.
final appArgumentsProvider = Provider(
  (ref) => <String>[],
  debugLabel: 'appArgumentsProvider',
);

class HandleAppStartArgumentsAction extends AsyncGlobalAction {
  final List<String> args;

  HandleAppStartArgumentsAction({required this.args});

  @override
  Future<void> reduce() async {
    if (args.isEmpty) {
      return;
    }

    // Capture the navigator before awaiting: a handoff can outlive its UI.
    final navigator = ref.read(navigationProvider).key.currentState;
    Route<dynamic>? origin;
    navigator?.popUntil((route) {
      origin = route;
      return true;
    });
    FluentDialogRoute<void>? progress;
    final timer = Timer(const Duration(milliseconds: 300), () {
      if (navigator != null && navigator.mounted && (origin?.isCurrent ?? true)) {
        final route = FluentDialogRoute<void>(
          context: navigator.context,
          builder: (_) => const LoadingDialog(),
          barrierDismissible: false,
          dismissWithEsc: false,
        );
        progress = route;
        unawaited(navigator.push(route));
      }
    });
    try {
      final filesAdded = await ref.redux(selectedSendingFilesProvider).dispatchAsyncTakeResult(LoadSelectionFromArgsAction(args));
      if (filesAdded) {
        ref.redux(homePageControllerProvider).dispatch(ChangeTabAction(HomeTab.send));
      }
    } finally {
      timer.cancel();
      final route = progress;
      // Never pop: another dialog may have been opened on top in the meantime.
      if (navigator != null && navigator.mounted && route != null && route.isActive) {
        navigator.removeRoute(route);
      }
    }
  }
}
