import 'package:fluent_ui/fluent_ui.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/model/changelog.dart';
import 'package:localsend_app/widget/changelog_release.dart';

class WhatsNewDialog extends StatelessWidget {
  final ChangelogRelease release;

  const WhatsNewDialog({required this.release, super.key});

  /// Returns whether the user asked to see the full changelog.
  static Future<bool> open(BuildContext context, ChangelogRelease release) async {
    final showChangelog = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      dismissWithEsc: true,
      builder: (_) => WhatsNewDialog(release: release),
    );
    return showChangelog ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: MediaQuery.viewInsetsOf(context),
      child: ContentDialog(
        constraints: const BoxConstraints(maxWidth: 500),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ChangelogReleaseTitle(
                release: release,
                title: t.whatsNewPage.title(version: release.version),
              ),
              const SizedBox(height: 12),
              ChangelogReleaseBody(release: release),
            ],
          ),
        ),
        actions: [
          Button(
            onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
            child: Text(t.changelogPage.title),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
            child: Text(t.general.close),
          ),
        ],
      ),
    );
  }
}
