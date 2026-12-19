import 'dart:async';

import 'package:app_ui/app_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/l10n/formatting.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/pokemon_detail/cubit/pokemon_detail_cubit.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// The detail of one Pokémon: a poster with its number, its name and its
/// artwork, and under it, or next to it in a pane wider than tall, its
/// types, measures, abilities and stats (AC-D1).
///
/// It creates nothing: it reads from the tree the [PokemonDetailCubit], the
/// [PokemonRepository], whose `loadImage` gives the sprite and the artwork,
/// and the [ConnectionMonitor], to load again an image that failed once the
/// connection comes back. The composition opens the Cubit, and gives it
/// the row the detail was opened from, so that its name and its sprite show
/// from the first instant (AC-D7).
class PokemonDetailView extends StatefulWidget {
  /// Creates the detail.
  const new({
    required this.onBack,
    this.showBack = true,
    this.tapPosition,
    this.radar = false,
    super.key,
  });

  /// Leaves the detail for the list: the back button and the link of a
  /// Pokémon that does not exist (AC-D3).
  final VoidCallback onBack;

  /// Whether the bar shows the back button. Next to the list it does not.
  final bool showBack;

  /// Where the row of the Pokémon was touched, in global coordinates: the
  /// color of its types floods the poster from there (AC-M2). Without it,
  /// from the middle.
  final Offset? tapPosition;

  /// Whether the stats start as a radar instead of as bars, which is the
  /// default (AC-D6).
  final bool radar;

  @override
  State<PokemonDetailView> createState() => _PokemonDetailViewState();
}

/// How the stats show: as bars, the default, or as a radar (AC-D6).
enum _StatsView { bars, radar }

class _PokemonDetailViewState extends State<PokemonDetailView> {
  final _scroll = ScrollController();
  final GlobalKey _poster = GlobalKey();
  late final PokemonRepository _repository = context.read();
  late final StreamSubscription<void> _comebacks;
  late PokemonDetailState _lastBlock = _cubit.state;

  /// How many times the connection came back: an image that failed loads
  /// again when it changes (decision 0005).
  int _reconnections = 0;

  late _StatsView _statsView = widget.radar
      ? _StatsView.radar
      : _StatsView.bars;

  /// Whether a retry from the block is on its way.
  bool _retrying = false;

  /// How many retries failed again: the block shakes at each one.
  int _failedRetries = 0;

  /// Whether the poster was laid out once, so that the point it floods from
  /// is known before its color arrives.
  bool _placed = false;
  Offset? _floodOrigin;

  PokemonDetailCubit get _cubit => context.read<PokemonDetailCubit>();

  @override
  void initState() {
    super.initState();
    _comebacks = context
        .read<ConnectionMonitor>()
        .watchStatus()
        .skip(1)
        .where((status) => status == ConnectionStatus.online)
        .listen((_) => setState(() => _reconnections++));
    WidgetsBinding.instance.addPostFrameCallback((_) => _place());
  }

  @override
  void dispose() {
    unawaited(_comebacks.cancel());
    _scroll.dispose();
    super.dispose();
  }

  /// Finds where the touch is on the poster, once it is laid out.
  void _place() {
    if (!mounted) return;
    final box = _poster.currentContext?.findRenderObject();
    final tap = widget.tapPosition;
    setState(() {
      _placed = true;
      if (tap != null && box is RenderBox && box.hasSize) {
        _floodOrigin = box.globalToLocal(tap);
      }
    });
  }

  void _onState(BuildContext context, PokemonDetailState state) {
    if (_hasBlock(state)) _lastBlock = state;
    if (!_retrying || state is PokemonDetailLoading) return;
    _retrying = false;
    if (_hasBlock(state)) {
      unawaited(HapticFeedback.heavyImpact());
      _failedRetries++;
    }
  }

  static bool _hasBlock(PokemonDetailState state) =>
      state is! PokemonDetailLoading && state is! PokemonDetailLoaded;

  void _retry() {
    _retrying = true;
    unawaited(_cubit.retry());
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.of(context).paper,
    child: SafeArea(
      bottom: false,
      child: BlocConsumer<PokemonDetailCubit, PokemonDetailState>(
        listener: _onState,
        builder: (context, state) => LayoutBuilder(
          builder: (context, constraints) {
            final landscape = constraints.maxWidth > constraints.maxHeight;
            final compact =
                landscape &&
                constraints.maxHeight <= AppBreakpoints.compactPaneHeight;
            final shown = _retrying && state is PokemonDetailLoading
                ? _lastBlock
                : state;
            return AppDensity(
              compact: compact,
              child: _hasBlock(shown)
                  ? _stateLayout(shown, landscape: landscape)
                  : landscape
                  ? _landscape(shown, constraints.biggest, compact: compact)
                  : _portrait(shown, constraints.biggest),
            );
          },
        ),
      ),
    ),
  );

  Widget _bar({required bool collapsed, PokemonDetailState? state}) {
    final l10n = context.l10n;
    final types = _types(state);
    final name = _name(state);
    return PosterBar(
      title: [if (state != null) l10n.number(state.id), ?name].join(' '),
      collapsed: collapsed,
      primary: types.$1,
      secondary: types.$2,
      leading: widget.showBack
          ? AppIconButton(
              icon: AppIcons.back,
              semanticLabel: l10n.backToList,
              color: PosterBar.foregroundOf(context, types.$1),
              onPressed: widget.onBack,
            )
          : const SizedBox(height: AppSizes.touchTarget),
    );
  }

  /// The colors of the types, once the detail and the point it floods
  /// from are known.
  (TypeColors?, TypeColors?) _types(PokemonDetailState? state) {
    if (state is! PokemonDetailLoaded || !_placed) return (null, null);
    final palette = AppTypePalette.of(context);
    final types = [
      for (final type in state.detail.types)
        palette[AppType.values.byName(type.name)],
    ];
    return (types.first, types.length > 1 ? types[1] : null);
  }

  String? _name(PokemonDetailState? state) {
    final name = switch (state) {
      PokemonDetailLoaded(:final detail) => detail.name,
      _ => state?.entry?.name,
    };
    return name == null ? null : context.l10n.readableName(name);
  }

  Widget _posterOf(
    PokemonDetailState state, {
    required bool landscape,
    Offset ghostShift = Offset.zero,
  }) {
    final l10n = context.l10n;
    final detail = state is PokemonDetailLoaded ? state.detail : null;
    final name = _name(state);
    final types = _types(state);
    return ImageLoader(
      source: state.entry?.spriteUrl ?? detail?.spriteUrl,
      load: _repository.loadImage,
      retryToken: _reconnections,
      retryOn: (error) => error is NoConnection,
      builder: (context, sprite) => ImageLoader(
        source: detail?.artworkUrl,
        load: _repository.loadImage,
        retryToken: _reconnections,
        retryOn: (error) => error is NoConnection,
        builder: (context, artwork) => Poster(
          key: _poster,
          number: l10n.number(state.id),
          ghost: l10n.digits(state.id),
          name: name,
          primary: types.$1,
          secondary: types.$2,
          sprite: _image(sprite, pixelated: true),
          artwork: artwork.bytes == null ? null : _image(artwork),
          artworkSemanticLabel: name == null ? null : l10n.artworkLabel(name),
          floodOrigin: _floodOrigin,
          landscape: landscape,
          ghostShift: ghostShift,
        ),
      ),
    );
  }

  Widget? _image(LoadedImage image, {bool pixelated = false}) {
    final placeholder = SpritePlaceholder(glyph: context.l10n.missingImage);
    if (image.failed) return placeholder;
    final bytes = image.bytes;
    if (bytes == null) return null;
    return Image.memory(
      bytes,
      fit: BoxFit.contain,
      filterQuality: pixelated ? FilterQuality.none : FilterQuality.medium,
      gaplessPlayback: true,
      errorBuilder: (context, error, stackTrace) => placeholder,
    );
  }

  /// A pane taller than wide: the poster on top, the data under it, and
  /// the bar over both, which fills with the types once the poster scrolls
  /// under it.
  Widget _portrait(PokemonDetailState state, Size size) {
    final reduced = AppMotion.of(context).reduced;
    return Stack(
      children: [
        SingleChildScrollView(
          controller: _scroll,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: Poster.heightFor(size.height),
                child: ListenableBuilder(
                  listenable: _scroll,
                  builder: (context, _) => _posterOf(
                    state,
                    landscape: false,
                    ghostShift: reduced || !_scroll.hasClients
                        ? Offset.zero
                        : Offset(0, _scroll.offset / 2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.gutter,
                  Poster.overhang + AppSpacing.s28,
                  AppSpacing.gutter,
                  AppSpacing.s48,
                ),
                child: _data(state, chartWidth: null),
              ),
            ],
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: ListenableBuilder(
            listenable: _scroll,
            builder: (context, _) => _bar(
              state: state,
              collapsed: _scroll.hasClients && _scroll.offset > AppSpacing.s24,
            ),
          ),
        ),
      ],
    );
  }

  /// A pane wider than tall: the poster at the side, the data next to it.
  Widget _landscape(
    PokemonDetailState state,
    Size size, {
    required bool compact,
  }) {
    final posterShare = compact ? 42 : 45;
    final padding = compact
        ? const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.s40,
            AppSpacing.s10,
            AppSpacing.s12,
            AppSpacing.s8,
          )
        : EdgeInsetsDirectional.fromSTEB(
            size.width * _Landscape.start,
            size.height * _Landscape.vertical,
            size.width * _Landscape.end,
            size.height * _Landscape.vertical,
          );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: posterShare,
          child: Stack(
            children: [
              Positioned.fill(child: _posterOf(state, landscape: true)),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: _bar(collapsed: false),
              ),
            ],
          ),
        ),
        Expanded(
          flex: 100 - posterShare,
          // With room, the data sits in the middle of its column; with
          // little height, at its top.
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: padding,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - padding.vertical,
                ),
                child: Align(
                  alignment: compact
                      ? AlignmentDirectional.topStart
                      : AlignmentDirectional.centerStart,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: _Landscape.width,
                    ),
                    child: _data(
                      state,
                      chartWidth: size.height * (compact ? 0.45 : 0.27),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _data(PokemonDetailState state, {required double? chartWidth}) {
    if (state is! PokemonDetailLoaded) return const _DataSkeleton();
    final types = _types(state);
    return _Data(
      detail: state.detail,
      primary:
          types.$1 ??
          AppTypePalette.of(context)[AppType.values.byName(
            state.detail.types.first.name,
          )],
      secondary: types.$2,
      statsView: _statsView,
      onStatsView: (view) => setState(() => _statsView = view),
      chartWidth: chartWidth,
    );
  }

  /// A detail without data: not found, without connection or failed, with
  /// its motif, what happened and its action (AC-D2, AC-D3, AC-O3).
  Widget _stateLayout(PokemonDetailState state, {required bool landscape}) {
    final l10n = context.l10n;
    final name = _name(state);
    final retry = AppButton(
      label: l10n.retry,
      busy: _retrying,
      onPressed: _retry,
    );
    final block = switch (state) {
      PokemonDetailNotFound(:final id) => StateBlock(
        motif: StateMotifKind.notFound,
        motifText: l10n.number(id),
        title: l10n.notFoundTitle,
        body: l10n.notFoundBody,
        attempt: _failedRetries,
        padding: _stateBlockPadding,
        action: AppButton(label: l10n.backToList, onPressed: widget.onBack),
      ),
      PokemonDetailOffline() => StateBlock(
        motif: StateMotifKind.offline,
        motifText: l10n.pokemonNumber(''),
        title: l10n.detailOfflineTitle,
        body: name == null
            ? l10n.detailOfflineBodyUnknown
            : l10n.detailOfflineBody(name),
        attempt: _failedRetries,
        padding: _stateBlockPadding,
        backdrop: _silhouette(state.entry?.spriteUrl),
        action: retry,
      ),
      PokemonDetailFailure(:final failure) => StateBlock(
        motif: StateMotifKind.failure,
        motifText: l10n.pokemonNumber(''),
        title: l10n.detailFailureTitle,
        body: l10n.reason(failure),
        attempt: _failedRetries,
        padding: _stateBlockPadding,
        action: retry,
      ),
      PokemonDetailLoading() || PokemonDetailLoaded() => null,
    };
    return Stack(
      children: [
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: block,
              ),
            ),
          ),
        ),
        Positioned(top: 0, left: 0, right: 0, child: _bar(collapsed: false)),
      ],
    );
  }

  static const _stateBlockPadding = EdgeInsets.fromLTRB(
    AppSpacing.s28,
    AppSizes.bar + AppSpacing.s16,
    AppSpacing.s28,
    AppSpacing.s40,
  );

  /// The sprite of a Pokémon that could not be loaded, as a flat shape
  /// behind its state, when the sprite itself is saved.
  Widget? _silhouette(Uri? sprite) => sprite == null
      ? null
      : ImageLoader(
          source: sprite,
          load: _repository.loadImage,
          retryToken: _reconnections,
          retryOn: (error) => error is NoConnection,
          builder: (context, image) => switch (image.bytes) {
            final bytes? => Silhouette(
              child: Image.memory(
                bytes,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.none,
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.shrink(),
              ),
            ),
            null => const SizedBox.shrink(),
          },
        );
}

/// The proportions of the data next to a poster, from the design.
abstract final class _Landscape {
  /// The room at the start, where the artwork hangs over from the poster.
  static const start = 0.1;
  static const end = 0.045;
  static const vertical = 0.04;

  /// The widest the data gets.
  static const width = 600.0;
}

/// Where the data of a detail goes while it comes: only what the app does
/// not hold yet (AC-D2, AC-D7).
class _DataSkeleton extends StatelessWidget {
  const new();

  static const _chip = Size(104, 38);
  static const _metric = Size(110, 50);
  static const double _line = 18;
  static const double _bar = 14;
  static const _bars = 6;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SkeletonPulse(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Skeleton(width: _chip.width, height: _chip.height),
                const SizedBox(width: AppSpacing.s8),
                Skeleton(width: _chip.width, height: _chip.height),
              ],
            ),
            const SizedBox(height: AppSpacing.block),
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Skeleton(
                      width: _metric.width,
                      height: _metric.height,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s16),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Skeleton(
                      width: _metric.width,
                      height: _metric.height,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.block),
            const FractionallySizedBox(
              widthFactor: 0.6,
              child: Skeleton(height: _line),
            ),
            for (var index = 0; index < _bars; index++)
              const Padding(
                padding: EdgeInsets.only(
                  top: AppSpacing.s10,
                  bottom: AppSpacing.s10,
                ),
                child: Skeleton(width: double.infinity, height: _bar),
              ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.s12),
      LoadingLabel(context.l10n.loading),
    ],
  );
}

/// The data of a loaded detail: types, height and weight, abilities and
/// the six stats with their total. The blocks come in one after another.
class _Data extends StatelessWidget {
  const new({
    required this.detail,
    required this.primary,
    required this.secondary,
    required this.statsView,
    required this.onStatsView,
    required this.chartWidth,
  });

  final PokemonDetail detail;
  final TypeColors primary;
  final TypeColors? secondary;
  final _StatsView statsView;
  final ValueChanged<_StatsView> onStatsView;
  final double? chartWidth;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final motion = AppMotion.of(context);
    final compact = AppDensity.isCompact(context);
    final palette = AppTypePalette.of(context);
    final gap = SizedBox(
      height: compact ? AppSpacing.blockCompact : AppSpacing.block,
    );
    final labelGap = SizedBox(height: AppMetrics.of(context).labelGap);
    final chips = Wrap(
      spacing: AppSpacing.s8,
      runSpacing: AppSpacing.s8,
      children: [
        for (final (index, type) in detail.types.indexed)
          Entrance(
            style: EntranceStyle.pop,
            delay: motion.blockStagger * index,
            child: TypeChip(
              label: l10n.typeName(type),
              colors: palette[AppType.values.byName(type.name)],
            ),
          ),
      ],
    );
    final height = Metric(
      label: l10n.heightLabel,
      value: l10n.measure(detail.heightMeters),
      unit: l10n.metersUnit,
    );
    final weight = Metric(
      label: l10n.weightLabel,
      value: l10n.measure(detail.weightKilograms),
      unit: l10n.kilogramsUnit,
    );
    final abilities = [
      for (final ability in detail.abilities)
        Ability(name: l10n.readableName(ability)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (compact)
          Semantics(container: true, label: l10n.typesLabel, child: chips)
        else ...[
          Entrance(
            style: EntranceStyle.fade,
            child: SectionLabel(l10n.typesLabel),
          ),
          labelGap,
          chips,
        ],
        gap,
        Entrance(
          delay: motion.blockStagger,
          child: compact
              ? Wrap(
                  spacing: AppSpacing.s16 + AppSpacing.s2,
                  runSpacing: AppSpacing.s2,
                  children: [height, weight],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: height),
                    const SizedBox(width: AppSpacing.s16),
                    Expanded(child: weight),
                  ],
                ),
        ),
        gap,
        Entrance(
          delay: motion.blockStagger * 2,
          child: compact
              ? Wrap(
                  spacing: AppSpacing.s12 + AppSpacing.s2,
                  runSpacing: AppSpacing.s2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [SectionLabel(l10n.abilitiesLabel), ...abilities],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionLabel(l10n.abilitiesLabel),
                    labelGap,
                    Wrap(
                      spacing: AppSpacing.s20 + AppSpacing.s2,
                      runSpacing: AppSpacing.s6,
                      children: abilities,
                    ),
                  ],
                ),
        ),
        gap,
        Entrance(
          style: EntranceStyle.fade,
          child: _StatsHeader(view: statsView, onView: onStatsView),
        ),
        SizedBox(height: compact ? AppSpacing.s2 : AppSpacing.s10),
        if (statsView == _StatsView.bars)
          _Bars(stats: detail.stats, color: primary.accent)
        else
          _Radar(
            stats: detail.stats,
            primary: primary,
            secondary: secondary,
            chartWidth: chartWidth,
          ),
      ],
    );
  }
}

/// The heading of the stats and the switch between bars and radar. On a
/// phone the switch takes a row of its own and shares its width (G-U10).
class _StatsHeader extends StatelessWidget {
  const new({required this.view, required this.onView});

  final _StatsView view;
  final ValueChanged<_StatsView> onView;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final screen = MediaQuery.sizeOf(context);
    final phone =
        screen.width < AppBreakpoints.twoPane &&
        screen.height > AppBreakpoints.compactHeight;
    final label = SectionLabel(l10n.statsLabel);
    final control = SegmentedSwitch<_StatsView>(
      options: {
        _StatsView.bars: l10n.statsBars,
        _StatsView.radar: l10n.statsRadar,
      },
      selected: view,
      semanticLabel: l10n.statsViewLabel,
      expand: phone,
      onChanged: onView,
    );
    if (phone) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          label,
          const SizedBox(height: AppSpacing.s12),
          control,
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: label),
        const SizedBox(width: AppSpacing.s12),
        Flexible(child: control),
      ],
    );
  }
}

/// The six stats as bars that fill one after another, with their total
/// (AC-D6, AC-M2).
class _Bars extends StatelessWidget {
  const new({required this.stats, required this.color});

  final PokemonStats stats;
  final Color color;

  static const _maximum = 255;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final motion = AppMotion.of(context);
    final named = l10n.namedStats(stats);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, (label, value)) in named.indexed)
          StatBar(
            label: label,
            value: value,
            color: color,
            semanticLabel: l10n.statBarLabel(label, value, _maximum),
            delay: motion.blockStagger + motion.statStagger * index,
          ),
        StatTotal(
          label: l10n.statsTotal,
          value: stats.total,
          semanticLabel: l10n.statsTotalLabel(stats.total),
          delay: motion.blockStagger + motion.statStagger * named.length,
        ),
      ],
    );
  }
}

/// The six stats as a radar, with the info button of its scale and the
/// total (AC-D6, AC-M2).
class _Radar extends StatelessWidget {
  const new({
    required this.stats,
    required this.primary,
    required this.secondary,
    required this.chartWidth,
  });

  final PokemonStats stats;
  final TypeColors primary;
  final TypeColors? secondary;
  final double? chartWidth;

  /// The order of the axes, clockwise from the top: each special stat goes
  /// opposite its physical one.
  static const _order = [0, 1, 2, 5, 4, 3];
  static const _ring = 150;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final motion = AppMotion.of(context);
    final named = l10n.namedStats(stats);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StatRadar(
          axes: [
            for (final index in _order)
              RadarAxis(
                label: named[index].$1,
                value: named[index].$2,
                semanticLabel: named[index].$2 > _ring
                    ? l10n.radarAxisOverLabel(named[index].$1, named[index].$2)
                    : l10n.radarAxisLabel(named[index].$1, named[index].$2),
              ),
          ],
          primary: primary,
          secondary: secondary,
          infoLabel: l10n.radarInfo,
          scaleTitle: l10n.radarScaleTitle,
          ringLabels: [
            l10n.radarInnerRing,
            l10n.radarMiddleRing,
            l10n.radarOuterRing,
          ],
          overScaleNote: l10n.radarOverScale(_ring),
          delay: motion.blockStagger,
          maxChartWidth: chartWidth,
        ),
        StatTotal(
          label: l10n.statsTotal,
          value: stats.total,
          semanticLabel: l10n.statsTotalLabel(stats.total),
          delay: motion.blockStagger + motion.statStagger * named.length,
        ),
      ],
    );
  }
}
