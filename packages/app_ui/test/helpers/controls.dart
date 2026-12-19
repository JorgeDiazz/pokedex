import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// One line per control on screen that is drawn smaller than [minimum] on
/// either side (G-U10).
///
/// Every control of the package is a [Pressable], and the box of a
/// [Pressable] is the one it draws on.
List<String> undersizedControls(
  WidgetTester tester, {
  double minimum = AppSizes.touchTarget,
}) => [
  for (final element in find.byType(Pressable).evaluate())
    if (tester.getSize(find.byWidget(element.widget)) case final size
        when size.width < minimum || size.height < minimum)
      '${(element.widget as Pressable).semanticLabel}: $size',
];
