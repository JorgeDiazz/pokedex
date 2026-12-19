import 'dart:async';

import 'package:app_ui/app_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/pokemon_detail_scope.dart';
import 'package:pokedex/app/routes.dart';
import 'package:pokedex/app/view/list_anchor.dart';
import 'package:pokedex/l10n/formatting.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/pokedex/cubit/pokedex_cubit.dart';
import 'package:pokedex/pokedex/view/pokedex_view.dart';
import 'package:pokedex/pokemon_detail/cubit/pokemon_detail_cubit.dart';
import 'package:pokedex/pokemon_detail/view/pokemon_detail_view.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// The page behind both routes: the list, and the selected Pokémon next to
/// it on a wide window or over it on a narrow one (decision 0006).
///
/// Both routes build it with the same key, so a new selection updates it in
/// place and the list keeps its state. The selection is only the
/// [selectedId] of the URL (AC-S1). What the page keeps is how the user got
/// there: the row, where it was touched and whether it was the keyboard.
class PokedexPage extends StatefulWidget {
  /// Creates the page with the Pokémon [selectedId] selected, if any.
  const new({this.selectedId, super.key});

  /// The id of the selected Pokémon, or `null` when there is no selection.
  final int? selectedId;

  @override
  State<PokedexPage> createState() => _PokedexPageState();
}

/// The row that a selection came from, and where it was touched, or `null`
/// from the keyboard.
typedef _Origin = ({PokedexEntry entry, Offset? tap});

/// A copy of the sprite of a row that crosses to the poster next to the
/// list: its number, where it leaves from and what it shows.
typedef _Takeoff = ({int id, String number, Rect from, Widget image});

class _PokedexPageState extends State<PokedexPage> {
  /// The list moves between the two layouts without losing its state or
  /// its scroll (AC-R4).
  final GlobalKey _list = GlobalKey();
  final HeroController _heroes = MaterialApp.createMaterialHeroController();

  /// The name of the selected Pokémon, once its detail tells it (AC-R7).
  final _name = ValueNotifier<String?>(null);

  /// The row under the pointer or with the focus, which the cover previews.
  final _highlighted = ValueNotifier<PokedexEntry?>(null);

  /// The detail moves between the layouts too. A new selection is a new
  /// detail.
  GlobalKey<_DetailState> _detail = GlobalKey();

  _Origin? _origin;
  PokedexEntry? _entry;
  _Takeoff? _takeoff;

  /// The row that had the focus when the keyboard opened the detail.
  FocusNode? _returnFocus;

  /// Whether the focus waits to enter the detail (AC-R5).
  bool _focusPending = false;

  bool _wide = false;
  bool _reduced = false;

  int? get _selected => widget.selectedId;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addLateKeyEventHandler(_onKey);
    _entry = _entryFor(_selected);
  }

  @override
  void didUpdateWidget(PokedexPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedId == _selected) return;
    _detail = GlobalKey();
    _name.value = null;
    if (_origin?.entry.id != _selected) _origin = null;
    if (_takeoff?.id != _selected) _takeoff = null;
    _entry = _entryFor(_selected);
    if (_selected == null) {
      _focusPending = false;
      final row = _returnFocus;
      _returnFocus = null;
      if (row != null) _afterFrame(() => _focusRow(row));
    } else if (_focusPending) {
      _afterFrame(_focusDetail);
    }
  }

  @override
  void dispose() {
    FocusManager.instance.removeLateKeyEventHandler(_onKey);
    _heroes.dispose();
    _name.dispose();
    _highlighted.dispose();
    super.dispose();
  }

  /// The row of [id] that the selection came from or, after a deep link or
  /// the history of the browser, the one in the list, so that its name and
  /// its sprite show from the first instant (AC-D7, decision 0005).
  PokedexEntry? _entryFor(int? id) {
    if (id == null) return null;
    if (_origin case (:final entry, tap: _) when entry.id == id) return entry;
    for (final entry in context.read<PokedexCubit>().state.entries) {
      if (entry.id == id) return entry;
    }
    return null;
  }

  void _select(PokedexEntry entry, Offset? position) {
    if (entry.id == _selected) return;
    final keyboard = position == null;
    _origin = (entry: entry, tap: position);
    _returnFocus = keyboard ? FocusManager.instance.primaryFocus : null;
    _focusPending = keyboard;
    _takeoff = _wide && !_reduced ? _takeoffOf(entry) : null;
    if (_wide && !keyboard) _announce(entry);
    PokemonRoute(id: entry.id).go(context);
  }

  /// Tells a screen reader, politely and once, which detail opened next to
  /// the list: nothing moves on screen and the focus stays on the row
  /// (AC-R10). From the keyboard the focus goes to its name, which says it.
  void _announce(PokedexEntry entry) {
    final l10n = context.l10n;
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        l10n.entryLabel(l10n.readableName(entry.name), entry.id),
        Directionality.of(context),
      ),
    );
  }

  /// Goes back to the list: the back button, Escape, the back of the system
  /// and the gesture all land here (AC-D5).
  void _close() {
    if (_selected == null) return;
    const PokedexRoute().go(context);
  }

  KeyEventResult _onKey(KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape ||
        _selected == null) {
      return KeyEventResult.ignored;
    }
    _close();
    return KeyEventResult.handled;
  }

  void _onDetail(PokemonDetailState state) {
    if (state.id != _selected) return;
    _name.value = switch (state) {
      PokemonDetailLoaded(:final detail) => detail.name,
      _ => state.entry?.name,
    };
    if (_focusPending) {
      _afterFrame(_focusDetail);
    } else if (_detail.currentState?.hasFocus ?? false) {
      // A state takes the place of the poster, or the poster the place of
      // a state, and the focus would leave with it (decision 0006).
      _afterFrame(_keepFocus);
    }
  }

  /// Moves the focus to the name of the detail, once it shows one.
  void _focusDetail() {
    if (!_focusPending) return;
    if (_detail.currentState?.focusName() ?? false) {
      _focusPending = false;
    }
  }

  /// Puts the focus back in the detail, when what it was on is gone.
  void _keepFocus() {
    final detail = _detail.currentState;
    if (detail != null && !detail.hasFocus) detail.focusName();
  }

  void _focusRow(FocusNode row) {
    if (row.context?.mounted ?? false) row.requestFocus();
  }

  void _afterFrame(VoidCallback callback) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) callback();
      });

  /// The copy of the sprite of [entry] that crosses to the poster next to
  /// the list, or `null` while its row shows no image (decision 0010).
  _Takeoff? _takeoffOf(PokedexEntry entry) {
    final number = context.l10n.number(entry.id);
    final row = _spriteUnder(_list.currentContext, number);
    final image = row == null ? null : SpriteFlight.imageIn(row);
    final from = row == null ? null : _rectOf(row);
    if (image == null || from == null) return null;
    return (id: entry.id, number: number, from: from, image: image);
  }

  String _title(AppLocalizations l10n, String? name) => switch (_selected) {
    null => l10n.appTitle,
    _ => switch (name ?? _entry?.name) {
      final name? => l10n.readableName(name),
      null => l10n.appTitle,
    },
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    _reduced = AppMotion.of(context).reduced;
    _wide =
        MediaQuery.sizeOf(context).width >= AppBreakpoints.twoPane &&
        MediaQuery.textScalerOf(context).scale(1) < AppBreakpoints.largeText;
    // A flight belongs to the panes it started in: one column ends it, and
    // the panes that come back do not fly it again.
    if (!_wide) _takeoff = null;
    final list = KeyedSubtree(
      key: _list,
      child: ListAnchor(
        child: Shortcuts(
          shortcuts: _arrows,
          child: ScrollConfiguration(
            behavior: const _ListScrollBehavior(),
            child: PokedexView(
              onEntrySelected: _select,
              selectedId: _wide ? _selected : null,
              onEntryHighlighted: (entry) => _highlighted.value = entry,
            ),
          ),
        ),
      ),
    );
    final detail = switch (_selected) {
      null => null,
      final id => _Detail(
        key: _detail,
        id: id,
        entry: _entry,
        tap: _origin?.tap,
        showBack: !_wide,
        onBack: _close,
        onState: _onDetail,
      ),
    };
    return PopScope(
      canPop: _selected == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: ValueListenableBuilder(
        valueListenable: _name,
        builder: (context, name, child) => Title(
          title: _title(l10n, name),
          color: AppColors.of(context).ink,
          child: child ?? const SizedBox.shrink(),
        ),
        child: _wide
            ? _WideLayout(
                list: list,
                detail: detail,
                highlighted: _highlighted,
                takeoff: _takeoff,
                landing: _detail,
                onLanded: () => setState(() => _takeoff = null),
              )
            : _NarrowLayout(
                list: list,
                detail: detail,
                selectedId: _selected,
                heroes: _heroes,
                onPopped: _close,
              ),
      ),
    );
  }

  /// The arrows move the focus along the rows, also on the web, where they
  /// scroll by default (AC-R5).
  static const _arrows = <ShortcutActivator, Intent>{
    SingleActivator(LogicalKeyboardKey.arrowDown): DirectionalFocusIntent(
      TraversalDirection.down,
    ),
    SingleActivator(LogicalKeyboardKey.arrowUp): DirectionalFocusIntent(
      TraversalDirection.up,
    ),
  };
}

/// The scrollbar of the list where there is a pointer: always in sight,
/// in a room of its own at the side, so that it never covers a row or the
/// refresh button (AC-R6).
class _ListScrollBehavior extends MaterialScrollBehavior {
  const new();

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    final pointer = switch (getPlatform(context)) {
      TargetPlatform.linux ||
      TargetPlatform.macOS ||
      TargetPlatform.windows => true,
      TargetPlatform.android ||
      TargetPlatform.fuchsia ||
      TargetPlatform.iOS => false,
    };
    if (!pointer || axisDirectionToAxis(details.direction) != Axis.vertical) {
      return super.buildScrollbar(context, child, details);
    }
    return Scrollbar(
      controller: details.controller,
      thumbVisibility: true,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          end: AppSizes.scrollbarGutter,
        ),
        child: child,
      ),
    );
  }
}

/// The sprite numbered [number] under [root], if it is there.
Element? _spriteUnder(BuildContext? root, String number) {
  final tag = SpriteFlight.tagOf(number);
  Element? found;
  void visit(Element element) {
    if (found != null) return;
    if (element.widget case Hero(tag: final candidate) when candidate == tag) {
      found = element;
    } else {
      element.visitChildren(visit);
    }
  }

  if (root case final Element element) element.visitChildren(visit);
  return found;
}

/// Where [element] is drawn on the screen, or `null` before its layout.
Rect? _rectOf(Element element) {
  final box = element.findRenderObject();
  if (box is! RenderBox || !box.hasSize || !box.attached) return null;
  return MatrixUtils.transformRect(
    box.getTransformTo(null),
    Offset.zero & box.size,
  );
}

/// The detail of the selected Pokémon, in either layout.
class _Detail extends StatefulWidget {
  const new({
    required this.id,
    required this.entry,
    required this.tap,
    required this.showBack,
    required this.onBack,
    required this.onState,
    super.key,
  });

  final int id;
  final PokedexEntry? entry;
  final Offset? tap;
  final bool showBack;
  final VoidCallback onBack;
  final ValueChanged<PokemonDetailState> onState;

  @override
  State<_Detail> createState() => _DetailState();
}

class _DetailState extends State<_Detail> {
  final _focus = FocusNode(skipTraversal: true);

  /// Whether the focus is in the detail.
  bool get hasFocus => _focus.hasFocus;

  /// Moves the focus to the name of the Pokémon, which a screen reader
  /// reads as the heading of the detail, or, in a detail that shows a state
  /// instead of its poster, to its first control. Tells whether there was
  /// either (AC-R5, decision 0006).
  bool focusName() {
    final name = _nameFocus();
    if (name != null) {
      name.requestFocus();
      return true;
    }
    final controls = _focus.traversalDescendants.toList()
      ..sort((a, b) {
        final byTop = a.rect.top.compareTo(b.rect.top);
        return byTop != 0 ? byTop : a.rect.left.compareTo(b.rect.left);
      });
    if (controls.isEmpty) return false;
    controls.first.requestFocus();
    return true;
  }

  /// The focus of the name on the poster: the only one in it that can take
  /// the focus.
  FocusNode? _nameFocus() {
    Element? poster;
    void findPoster(Element element) {
      if (poster != null) return;
      if (element.widget is Poster) {
        poster = element;
      } else {
        element.visitChildren(findPoster);
      }
    }

    FocusNode? name;
    void findName(Element element) {
      if (name != null) return;
      if (element.widget is Focus) {
        element.visitChildren((child) {
          final node = Focus.maybeOf(child, createDependency: false);
          if (node != null && node.canRequestFocus && !node.skipTraversal) {
            name ??= node;
          }
        });
      }
      element.visitChildren(findName);
    }

    context.visitChildElements(findPoster);
    poster?.visitChildren(findName);
    return name;
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PokemonDetailScope(
    id: widget.id,
    entry: widget.entry,
    child: BlocListener<PokemonDetailCubit, PokemonDetailState>(
      listener: (context, state) => widget.onState(state),
      child: Focus(
        focusNode: _focus,
        child: PokemonDetailView(
          onBack: widget.onBack,
          showBack: widget.showBack,
          tapPosition: widget.tap,
        ),
      ),
    ),
  );
}

/// The list at the left and, at the right, the detail or the cover
/// (AC-R3).
class _WideLayout extends StatelessWidget {
  const new({
    required this.list,
    required this.detail,
    required this.highlighted,
    required this.takeoff,
    required this.landing,
    required this.onLanded,
  });

  final Widget list;
  final Widget? detail;
  final ValueListenable<PokedexEntry?> highlighted;
  final _Takeoff? takeoff;
  final GlobalKey landing;
  final VoidCallback onLanded;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final motion = AppMotion.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final takeoff = this.takeoff;
    return Stack(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: (width * AppLayout.listShare).clamp(
                AppSizes.listPaneMin,
                AppSizes.listPaneMax,
              ),
              // Each pane keeps its own order for Tab: in the order of the
              // whole screen, the rows and the detail would take turns
              // (AC-R5).
              child: FocusTraversalGroup(child: list),
            ),
            SizedBox(
              width: AppSizes.hairline,
              child: ColoredBox(color: colors.rule),
            ),
            Expanded(
              child: FocusTraversalGroup(
                child: ColoredBox(
                  color: colors.paper,
                  child: SpriteLanding(
                    number: takeoff?.number,
                    // The pane fades: the cover or the detail that leaves
                    // goes, and the one that comes appears (decision 0010).
                    child: AnimatedSwitcher(
                      duration: motion.base,
                      reverseDuration: motion.reduced
                          ? motion.quick
                          : motion.fast,
                      switchInCurve: AppCurves.enter,
                      switchOutCurve: AppCurves.exit,
                      layoutBuilder: (current, previous) => Stack(
                        fit: StackFit.expand,
                        children: [...previous, ?current],
                      ),
                      child:
                          detail ??
                          KeyedSubtree(
                            key: const ValueKey(_Cover),
                            child: _Cover(highlighted: highlighted),
                          ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (takeoff != null)
          Positioned.fill(
            child: IgnorePointer(
              child: _Flight(
                key: ValueKey(takeoff),
                takeoff: takeoff,
                landing: landing,
                onLanded: onLanded,
              ),
            ),
          ),
      ],
    );
  }
}

/// The right pane while nothing is selected: the range of numbers, the
/// invitation and the keyboard shortcuts, or the row under the pointer or
/// with the focus, previewed (AC-R3, decision 0009).
class _Cover extends StatelessWidget {
  const new({required this.highlighted});

  final ValueListenable<PokedexEntry?> highlighted;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final total = context.select<PokedexCubit, int?>(
      (cubit) => cubit.state.totalCount,
    );
    return AppDensity(
      compact:
          MediaQuery.sizeOf(context).height <= AppBreakpoints.compactHeight,
      child: SafeArea(
        left: false,
        child: ValueListenableBuilder(
          valueListenable: highlighted,
          builder: (context, entry, _) => Cover(
            kicker: entry == null ? l10n.coverKicker : l10n.coverPreview,
            first: l10n.digits(entry?.id ?? 1),
            last: total == null ? l10n.coverTotalUnknown : l10n.digits(total),
            title: entry == null
                ? l10n.coverTitle
                : l10n.readableName(entry.name),
            sprite: entry == null ? null : _PreviewSprite(entry.spriteUrl),
            hints: [
              (
                keys: [l10n.keyTab, l10n.keyUp, l10n.keyDown],
                action: l10n.coverBrowse,
              ),
              (keys: [l10n.keyEnter], action: l10n.coverOpen),
              (keys: [l10n.keyEscape], action: l10n.coverClose),
            ],
          ),
        ),
      ),
    );
  }
}

/// The sprite of the row that the cover previews, with its pixels crisp.
class _PreviewSprite extends StatelessWidget {
  const new(this.source);

  final Uri source;

  @override
  Widget build(BuildContext context) => ImageLoader(
    source: source,
    load: context.read<PokemonRepository>().loadImage,
    builder: (context, image) => switch (image) {
      (bytes: final bytes?, failed: false, late: _) => Image.memory(
        bytes,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.none,
        gaplessPlayback: true,
      ),
      (failed: true, bytes: _, late: _) => SpritePlaceholder(
        glyph: context.l10n.missingImage,
      ),
      _ => const SizedBox.shrink(),
    },
  );
}

/// A copy of the sprite of a row that crosses to the place of the artwork
/// of the poster next to the list, where no navigator flies it
/// (decision 0010).
class _Flight extends StatefulWidget {
  const new({
    required this.takeoff,
    required this.landing,
    required this.onLanded,
    super.key,
  });

  final _Takeoff takeoff;

  /// The detail where the poster is.
  final GlobalKey landing;

  final VoidCallback onLanded;

  @override
  State<_Flight> createState() => _FlightState();
}

class _FlightState extends State<_Flight> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: AppCurves.enter,
  );
  bool _started = false;
  Element? _poster;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _controller.duration = AppMotion.of(context).emphasis;
    unawaited(_controller.forward().then((_) => widget.onLanded()));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Where the place of the artwork is now: it moves while the pane comes
  /// in.
  Rect? _target() {
    final poster = _poster;
    if (poster == null || !poster.mounted) {
      _poster = _spriteUnder(
        widget.landing.currentContext,
        widget.takeoff.number,
      );
    }
    final found = _poster;
    return found == null ? null : _rectOf(found);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _progress,
    builder: (context, child) {
      final to = _target();
      final box = context.findRenderObject();
      if (to == null || box is! RenderBox || !box.hasSize) {
        return const SizedBox.expand();
      }
      final rect = Rect.lerp(widget.takeoff.from, to, _progress.value);
      return Stack(
        children: [
          if (rect != null)
            Positioned.fromRect(
              rect: rect.shift(-box.localToGlobal(Offset.zero)),
              child: widget.takeoff.image,
            ),
        ],
      );
    },
  );
}

/// The list and, over it, the detail of the selected Pokémon, in a
/// navigator of their own: the detail keeps the transition of the platform
/// and its gesture back, and the sprite flies between them (AC-R2,
/// AC-M1).
class _NarrowLayout extends StatelessWidget {
  const new({
    required this.list,
    required this.detail,
    required this.selectedId,
    required this.heroes,
    required this.onPopped,
  });

  final Widget list;
  final Widget? detail;
  final int? selectedId;
  final HeroController heroes;
  final VoidCallback onPopped;

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.of(context).reduced;
    final navigator = Navigator(
      pages: [
        _Page(key: const ValueKey(PokedexView), reduced: reduced, child: list),
        if ((selectedId, detail) case (final id?, final detail?))
          _Page(key: ValueKey(id), reduced: reduced, child: detail),
      ],
      // A detail that leaves on its own, by the gesture back, takes the URL
      // with it.
      onDidRemovePage: (page) {
        if (selectedId case final id? when page.key == ValueKey(id)) {
          onPopped();
        }
      },
    );
    // Under reduced motion nothing flies (AC-M5).
    return reduced
        ? HeroControllerScope.none(child: navigator)
        : HeroControllerScope(controller: heroes, child: navigator);
  }
}

/// A page of the narrow layout, with the transition of the platform or,
/// under reduced motion, a fade (AC-M5).
class _Page extends Page<void> {
  const new({required this.child, required this.reduced, super.key});

  final Widget child;
  final bool reduced;

  @override
  Route<void> createRoute(BuildContext context) => _PageRoute(this);
}

class _PageRoute extends PageRoute<void>
    with MaterialRouteTransitionMixin<void> {
  new(_Page page) : super(settings: page);

  _Page get _page => settings as _Page;

  @override
  Widget buildContent(BuildContext context) => _page.child;

  @override
  bool get maintainState => true;

  @override
  bool get fullscreenDialog => false;

  @override
  Duration get transitionDuration =>
      _page.reduced ? AppMotion.lessMotion.quick : super.transitionDuration;

  @override
  Duration get reverseTransitionDuration => _page.reduced
      ? AppMotion.lessMotion.quick
      : super.reverseTransitionDuration;

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      _page.reduced ? null : super.delegatedTransition;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _page.reduced
      ? FadeTransition(opacity: animation, child: child)
      : super.buildTransitions(context, animation, secondaryAnimation, child);
}
