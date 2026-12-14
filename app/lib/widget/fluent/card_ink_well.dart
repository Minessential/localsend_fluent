import 'package:fluent_ui/fluent_ui.dart';

class CardInkWell extends StatefulWidget {
  final void Function()? onPressed;
  final Widget child;
  final EdgeInsetsGeometry? padding;
  const CardInkWell({super.key, required this.child, this.onPressed, this.padding});

  @override
  State<CardInkWell> createState() => _CardInkWellState();
}

class _CardInkWellState extends State<CardInkWell> {
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 2),
      padding: EdgeInsets.zero,
      borderColor: theme.resources.controlStrokeColorDefault,
      child: widget.onPressed != null
          ? ListenableBuilder(
              listenable: _focusNode,
              builder: (context, _) => FocusTheme(
                // A nested history/menu button owns its own border. Fluent's
                // HoverButton otherwise highlights both it and this outer card.
                data: _focusNode.hasFocus && !_focusNode.hasPrimaryFocus
                    ? const FocusThemeData(primaryBorder: BorderSide.none, secondaryBorder: BorderSide.none, glowFactor: 0)
                    : const FocusThemeData(),
                child: IconButton(
                  focusNode: _focusNode,
                  style: ButtonStyle(padding: WidgetStateProperty.all(widget.padding ?? EdgeInsets.zero)),
                  onPressed: widget.onPressed,
                  // Restore the inherited focus theme for controls inside the card.
                  icon: FocusTheme(data: FocusTheme.of(context), child: widget.child),
                ),
              ),
            )
          : Container(padding: widget.padding, child: widget.child),
    );
  }
}
