import 'package:flutter/widgets.dart';

/// One line of text that shrinks to the width it gets instead of wrapping,
/// overflowing or being cut.
///
/// Display names use it: a long name, a narrow pane or the text of the
/// system at 200 % make it smaller, never unreadable by truncation (AC-R8).
class FitText extends StatelessWidget {
  /// Shows [text] in [style], on one line that fits the width.
  const new(
    this.text, {
    required this.style,
    this.alignment = AlignmentDirectional.centerStart,
    this.textScaler,
    super.key,
  });

  /// The text to show.
  final String text;

  /// The style of the text at its full size.
  final TextStyle style;

  /// Where the text sits when it is narrower than the width.
  final AlignmentGeometry alignment;

  /// The scaler of the text. Defaults to the one of the system.
  final TextScaler? textScaler;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: alignment,
    child: Text(
      text,
      style: style,
      maxLines: 1,
      softWrap: false,
      textScaler: textScaler,
    ),
  );
}
