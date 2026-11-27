import 'package:fluent_ui/fluent_ui.dart' hide FluentIcons;
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:localsend_app/pages/base/base_normal_page.dart';
import 'package:localsend_app/provider/logging/http_logs_provider.dart';
import 'package:localsend_app/util/ui/snackbar.dart';
import 'package:localsend_app/widget/copyable_text.dart';
import 'package:localsend_app/widget/responsive_list_view.dart';
import 'package:refena_flutter/refena_flutter.dart';

final _dateFormat = DateFormat.Hms();

class HttpLogsPage extends StatelessWidget {
  const HttpLogsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final logs = context.ref.watch(httpLogsProvider);
    return BaseNormalPage(
      windowTitle: 'HTTP Logs',
      headerTitle: 'HTTP Logs',
      headerSuffix: Tooltip(
        message: 'Copy all logs',
        child: IconButton(
          icon: const Icon(FluentIcons.copy_20_regular, size: 20),
          onPressed: logs.isEmpty
              ? null
              : () async {
                  try {
                    await Clipboard.setData(
                      ClipboardData(text: logs.map((log) => '[${_dateFormat.format(log.timestamp)}] ${log.log}').join('\n')),
                    );
                    if (context.mounted) context.showSnackBar('Copied HTTP logs to clipboard');
                  } catch (e) {
                    if (context.mounted) context.showSnackBar('Failed to copy logs: $e');
                  }
                },
        ),
      ),
      body: ResponsiveListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
        children: [
          Row(
            children: [
              FilledButton(
                onPressed: () => context.ref.notifier(httpLogsProvider).clear(),
                child: const Text('Clear'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ...logs.map(
            (log) => CopyableText(
              prefix: TextSpan(
                text: '[${_dateFormat.format(log.timestamp)}] ',
                style: TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
              name: log.log,
              value: log.log,
            ),
          ),
        ],
      ),
    );
  }
}
