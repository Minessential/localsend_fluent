import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:localsend_app/gen/assets.gen.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/pages/base/base_dialog_page.dart';
import 'package:localsend_app/util/changelog.dart';
import 'package:localsend_app/widget/changelog_release.dart';
import 'package:localsend_app/widget/responsive_list_view.dart';

class ChangelogPage extends StatelessWidget {
  const ChangelogPage();

  @override
  Widget build(BuildContext context) {
    return BaseDialogPage(
      title: t.changelogPage.title,
      body: FutureBuilder<String>(
        future: rootBundle.loadString(Assets.changelog), // ignore: discarded_futures
        builder: (context, data) {
          if (!data.hasData) {
            return Container();
          }
          final releases = parseChangelog(data.data!);
          return Directionality(
            textDirection: TextDirection.ltr,
            child: ResponsiveListView.builder(
              padding: const EdgeInsets.all(15),
              tabletPadding: const EdgeInsets.all(15),
              itemCount: releases.length,
              itemBuilder: (context, index) {
                final release = releases[index];
                return ChangelogReleaseCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Expander(
                    key: PageStorageKey(release.version),
                    initiallyExpanded: index == 0,
                    header: ChangelogReleaseTitle(release: release, title: release.version),
                    contentPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    content: ChangelogReleaseBody(release: release),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
