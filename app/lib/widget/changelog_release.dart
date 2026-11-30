import 'package:fluent_ui/fluent_ui.dart' hide FluentIcons;
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/foundation.dart';
import 'package:localsend_app/model/changelog.dart';
import 'package:localsend_app/util/system_date_time_formatter.dart';
import 'package:localsend_app/widget/device_bage.dart';

class ChangelogReleaseCard extends StatelessWidget {
  final EdgeInsets margin;
  final Widget child;

  const ChangelogReleaseCard({this.margin = EdgeInsets.zero, required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: Card(
        padding: EdgeInsets.zero,
        backgroundColor: FluentTheme.of(context).cardColor,
        borderRadius: BorderRadius.circular(10),
        child: ClipRRect(borderRadius: BorderRadius.circular(10), child: child),
      ),
    );
  }
}

class ChangelogReleaseTitle extends StatelessWidget {
  final ChangelogRelease release;
  final String title;

  const ChangelogReleaseTitle({required this.release, required this.title, super.key});

  @override
  Widget build(BuildContext context) {
    final typography = FluentTheme.of(context).typography;
    final date = release.date;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: typography.bodyStrong),
        if (date != null) Text(SystemDateTimeFormatter.date(context, date), style: typography.body),
      ],
    );
  }
}

const _scopeLabels = {
  'android': 'Android',
  'ios': 'iOS',
  'macos': 'macOS',
  'mac': 'macOS',
  'windows': 'Windows',
  'linux': 'Linux',
  'cli': 'CLI',
  'desktop': 'Desktop',
  'mobile': 'Mobile',
  'i18n': 'Translation',
};

class ChangelogReleaseBody extends StatelessWidget {
  final ChangelogRelease release;

  const ChangelogReleaseBody({required this.release, super.key});

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final resources = theme.resources;
    final codeStyle = TextStyle(
      fontFamily: switch (defaultTargetPlatform) {
        TargetPlatform.iOS || TargetPlatform.macOS => 'Menlo',
        TargetPlatform.windows => 'Consolas',
        _ => 'monospace',
      },
    );
    // The changelog is English in every locale.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (release.notes.isNotEmpty) Text(release.notes),
          for (final (category, icon, label) in [
            (ChangelogCategory.feature, FluentIcons.sparkle_20_regular, 'New features'),
            (ChangelogCategory.security, FluentIcons.shield_20_regular, 'Security'),
            (ChangelogCategory.performance, FluentIcons.top_speed_20_regular, 'Performance'),
            (ChangelogCategory.fix, FluentIcons.bug_20_regular, 'Bug fixes'),
            (ChangelogCategory.other, FluentIcons.more_horizontal_20_regular, 'Other'),
          ])
            if (release.entries.any((entry) => entry.category == category)) ...[
              Padding(
                padding: const EdgeInsets.only(top: 14, bottom: 2),
                child: Row(
                  children: [
                    Icon(icon, size: 18, color: theme.accentColor),
                    const SizedBox(width: 8),
                    Text(label, style: theme.typography.bodyStrong?.copyWith(color: theme.accentColor)),
                  ],
                ),
              ),
              for (final entry in release.entries)
                if (entry.category == category)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('•'),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                for (final scope in entry.scopes)
                                  _badge(
                                    _scopeLabels[scope.toLowerCase()] ?? scope,
                                    resources.controlFillColorSecondary,
                                    resources.textFillColorPrimary,
                                  ),
                                if (entry.breaking)
                                  _badge('Breaking change', resources.systemFillColorCautionBackground, resources.systemFillColorCaution),
                                ..._spansWithInlineCode(entry.text, codeStyle),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
            ],
        ],
      ),
    );
  }
}

InlineSpan _badge(String label, Color backgroundColor, Color foregroundColor) {
  return WidgetSpan(
    alignment: PlaceholderAlignment.middle,
    child: Padding(
      padding: const EdgeInsets.only(right: 6),
      child: DeviceBadge(backgroundColor: backgroundColor, foregroundColor: foregroundColor, label: label),
    ),
  );
}

List<InlineSpan> _spansWithInlineCode(String text, TextStyle codeStyle) {
  return [
    for (final (index, segment) in text.split('`').indexed) TextSpan(text: segment, style: index.isOdd ? codeStyle : null),
  ];
}
