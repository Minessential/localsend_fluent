import 'package:fluent_ui/fluent_ui.dart';

class CustomProgressBar extends StatelessWidget {
  /// Progress from 0 to 1, or null for an indeterminate progress bar.
  final double? progress;
  final double borderRadius;
  final Color? color;

  const CustomProgressBar({required this.progress, this.borderRadius = 10, this.color});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: ProgressBar(value: progress == null ? null : progress! * 100),
    );
  }
}
