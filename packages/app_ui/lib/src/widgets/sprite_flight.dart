import 'package:flutter/widgets.dart';

/// The sprite of a Pokémon, which flies from its row to the place of its
/// artwork when its detail opens, and back when it closes (AC-M1).
///
/// The row and the poster mark their image with it, under the number that
/// both show, so they find each other without knowing one another. Across a
/// navigator it flies as a [Hero], carrying the image of the row. Where no
/// navigator moves, as next to the list, a [SpriteLanding] keeps the place
/// of the artwork empty while a copy of [imageIn] the row crosses to it
/// (decision 0010).
class SpriteFlight extends StatefulWidget {
  /// Marks [child] as the sprite of the Pokémon numbered [number].
  const new({required this.number, required this.child, super.key});

  /// The number of the Pokémon as it is shown, like `#0025`.
  final String number;

  /// The image, or what stands for it.
  final Widget child;

  /// The tag that the row and the poster of [number] share.
  static Object tagOf(String number) => (SpriteFlight, number);

  /// The image under [context], to fly a copy of it, or `null` while there
  /// is none.
  ///
  /// Its bytes are already decoded, so the copy shows from its first frame.
  static Image? imageIn(BuildContext context) {
    Image? found;
    void visit(Element element) {
      if (found != null) return;
      if (element.widget case final Image image) {
        found = image;
      } else {
        element.visitChildren(visit);
      }
    }

    if (context case final Element element) element.visitChildren(visit);
    return found;
  }

  /// The flight carries the sprite of the row both ways: the one it leaves
  /// on the way in, and the one it lands on on the way back. The place of
  /// the artwork may hold nothing yet.
  static Widget _shuttle(
    BuildContext flight,
    Animation<double> animation,
    HeroFlightDirection direction,
    BuildContext from,
    BuildContext to,
  ) {
    final row = direction == HeroFlightDirection.push ? from : to;
    return imageIn(row) ??
        row.findAncestorWidgetOfExactType<SpriteFlight>()?.child ??
        const SizedBox.shrink();
  }

  @override
  State<SpriteFlight> createState() => _SpriteFlightState();
}

class _SpriteFlightState extends State<SpriteFlight> {
  /// The image stays in the tree, hidden, while a copy of it flies: the
  /// place it lands on would otherwise load it again and blink.
  final GlobalKey _image = GlobalKey();

  @override
  Widget build(BuildContext context) => Hero(
    tag: SpriteFlight.tagOf(widget.number),
    flightShuttleBuilder: SpriteFlight._shuttle,
    placeholderBuilder: (context, size, child) => SizedBox.fromSize(
      size: size,
      child: Offstage(child: child),
    ),
    transitionOnUserGestures: true,
    child: KeyedSubtree(
      key: _image,
      child: Visibility.maintain(
        visible: SpriteLanding.numberOf(context) != widget.number,
        child: widget.child,
      ),
    ),
  );
}

/// Keeps empty the place of the sprite numbered [number] under it, while a
/// copy of the sprite lands there.
class SpriteLanding extends InheritedWidget {
  /// Keeps empty the place of [number] under [child], or none when it is
  /// `null`.
  const new({required this.number, required super.child, super.key});

  /// The number of the sprite that is landing, or `null`.
  final String? number;

  /// The number of the sprite that is landing over [context], if any.
  static String? numberOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SpriteLanding>()?.number;

  @override
  bool updateShouldNotify(SpriteLanding oldWidget) =>
      number != oldWidget.number;
}
