import 'package:fluent_ui/fluent_ui.dart' hide FluentIcons;
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/pages/changelog_page.dart';
import 'package:localsend_app/provider/whats_new_provider.dart';
import 'package:localsend_app/widget/dialogs/whats_new_dialog.dart';
import 'package:refena_flutter/refena_flutter.dart';

/// Announces the release the app was just updated to, without interrupting startup.
class WhatsNewBanner extends StatelessWidget {
  const WhatsNewBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final release = context.watch(whatsNewBannerProvider);
    if (release == null) {
      return const SizedBox.shrink();
    }

    final title = t.whatsNewPage.title(version: release.version);
    return Card(
      padding: const EdgeInsets.all(4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Tooltip(
              message: title,
              child: Button(
                onPressed: () async {
                  final ref = context.ref;
                  final showChangelog = await WhatsNewDialog.open(context, release);
                  if (!context.mounted) {
                    return;
                  }
                  // Capture the navigator before dismissing the banner removes this widget.
                  final navigator = Navigator.of(context, rootNavigator: true);
                  ref.notifier(whatsNewBannerProvider).setState((_) => null);
                  if (showChangelog && navigator.mounted) {
                    await showDialog<void>(
                      context: navigator.context,
                      barrierDismissible: false,
                      builder: (_) => const ChangelogPage(),
                    );
                  }
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(FluentIcons.sparkle_20_regular, size: 18),
                    const SizedBox(width: 8),
                    Flexible(child: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis)),
                  ],
                ),
              ),
            ),
          ),
          Tooltip(
            message: t.general.close,
            child: IconButton(
              onPressed: () => context.ref.notifier(whatsNewBannerProvider).setState((_) => null),
              icon: const Icon(FluentIcons.dismiss_20_regular, size: 18),
            ),
          ),
        ],
      ),
    );
  }
}
