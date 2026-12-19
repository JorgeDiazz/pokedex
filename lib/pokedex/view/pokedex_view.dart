import 'dart:async';
import 'dart:math' as math;

import 'package:app_ui/app_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/l10n/formatting.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/pokedex/cubit/pokedex_cubit.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// What a [PokedexView] tells when a row is pressed: its entry and where it
/// was touched, in global coordinates, or `null` from the keyboard.
typedef EntrySelected = void Function(PokedexEntry entry, Offset? position);

/// The list of the Pokédex, with every state of its first page and of the
/// pages after it (decision 0005).
///
/// It creates nothing: it reads from the tree the [PokedexCubit], the
/// [PokemonRepository], whose `loadImage` gives the sprites, and the
/// [ConnectionMonitor], to load again a sprite that failed once the
/// connection comes back. The composition opens the Cubit.
///
/// It asks for the next page when it nears its end and while it does not
/// fill the screen (AC-L8, AC-L12): the Cubit ignores what does not apply.
class PokedexView extends StatefulWidget {
  /// Creates the list.
  const new({
    required this.onEntrySelected,
    this.selectedId,
    this.onEntryHighlighted,
    super.key,
  });

  /// Called when a row is pressed. The features do not navigate: the
  /// composition does (G-A7).
  final EntrySelected onEntrySelected;

  /// The id of the Pokémon whose detail is open next to the list, if any.
  final int? selectedId;

  /// Called with the entry of the row under the pointer or with the focus
  /// of the keyboard, and with `null` when it leaves, for the composition to
  /// preview it.
  final ValueChanged<PokedexEntry?>? onEntryHighlighted;

  @override
  State<PokedexView> createState() => _PokedexViewState();
}

/// What the user asked to try again, to tell when it fails again (AC-M7).
enum _Retry { block, page, refresh }

class _PokedexViewState extends State<PokedexView> {
  final _scroll = ScrollController();
  late final PokemonRepository _repository = context.read();
  late final StreamSubscription<void> _comebacks;
  late PokedexState _last = _cubit.state;

  /// The last state that showed a block: it stays while its retry runs.
  late PokedexState _lastBlock = _last;

  /// How many times the connection came back: a sprite that failed loads
  /// again when it changes (decision 0005).
  int _reconnections = 0;

  /// What the user asked to try again, until it ends.
  _Retry? _retry;

  /// How many retries of the block failed again: it shakes at each one.
  int _failedRetries = 0;

  /// The first row that enters in the next frame, or `null`. Only rows born
  /// on screen enter: the ones that scrolling builds later do not (AC-M3).
  int? _entering;
  bool _started = false;
  bool _loadMoreScheduled = false;

  PokedexCubit get _cubit => context.read<PokedexCubit>();

  @override
  void initState() {
    super.initState();
    _comebacks = context
        .read<ConnectionMonitor>()
        .watchStatus()
        .skip(1)
        .where((status) => status == ConnectionStatus.online)
        .listen((_) => setState(() => _reconnections++));
    _scheduleLoadMore();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (_last.status == PokedexStatus.success) _enter(0);
  }

  @override
  void dispose() {
    unawaited(_comebacks.cancel());
    _scroll.dispose();
    super.dispose();
  }

  void _onState(BuildContext context, PokedexState state) {
    final last = _last;
    _last = state;
    if (_hasBlock(state)) _lastBlock = state;
    if (state.status == PokedexStatus.success) {
      if (last.status != PokedexStatus.success) {
        _enter(0);
      } else if (state.entries.length > last.entries.length && _nearEnd) {
        _enter(last.entries.length);
      }
    }
    _checkRetry(state);
    if (last.isRefreshing &&
        !state.isRefreshing &&
        state.refreshFailure == null) {
      _backToStart();
    }
    _scheduleLoadMore();
  }

  static bool _hasBlock(PokedexState state) =>
      state.status == PokedexStatus.failure ||
      state.status == PokedexStatus.empty;

  /// Tells, once what the user retried ends, whether it failed again.
  void _checkRetry(PokedexState state) {
    final failedAgain = switch (_retry) {
      _Retry.block when state.status != PokedexStatus.loading => _hasBlock(
        state,
      ),
      _Retry.page when !state.isLoadingPage => state.pageFailure != null,
      _Retry.refresh when !state.isRefreshing => state.refreshFailure != null,
      _ => null,
    };
    if (failedAgain == null) return;
    if (failedAgain) {
      unawaited(HapticFeedback.heavyImpact());
      if (_retry == _Retry.block) _failedRetries++;
    }
    _retry = null;
  }

  /// Makes a few rows from [from] on enter in the next frame.
  void _enter(int from) {
    if (AppMotion.of(context).reduced) return;
    _entering = from;
    WidgetsBinding.instance.addPostFrameCallback((_) => _entering = null);
  }

  /// Whether the end of the list is less than a screen away, which is also
  /// the case of a list that does not fill the screen.
  bool get _nearEnd {
    if (!_scroll.hasClients) return true;
    final position = _scroll.position;
    return position.extentAfter < position.viewportDimension;
  }

  /// Asks for the next page after the frame, if the end is near.
  void _scheduleLoadMore() {
    if (_loadMoreScheduled) return;
    _loadMoreScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadMoreScheduled = false;
      if (!mounted || !_nearEnd) return;
      final state = _cubit.state;
      if (state.status == PokedexStatus.success &&
          !state.isLoadingPage &&
          state.pageFailure == null &&
          !state.hasReachedEnd) {
        unawaited(_cubit.loadNextPage());
      }
    });
  }

  /// Takes the list back to its first row after a refresh (AC-L14).
  void _backToStart() {
    if (!_scroll.hasClients) return;
    final motion = AppMotion.of(context);
    if (motion.reduced) {
      _scroll.jumpTo(0);
    } else {
      _scroll.animateTo(0, duration: motion.emphasis, curve: AppCurves.move);
    }
  }

  void _retryWith(_Retry retry, Future<void> Function() action) {
    _retry = retry;
    unawaited(action());
  }

  void _onPull(RefreshIndicatorStatus? status) {
    if (status == RefreshIndicatorStatus.armed) {
      unawaited(HapticFeedback.mediumImpact());
    }
  }

  bool _onScroll(Notification notification) {
    if (notification is ScrollUpdateNotification ||
        notification is ScrollMetricsNotification) {
      _scheduleLoadMore();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => AppDensity(
      compact: constraints.maxHeight <= AppBreakpoints.compactHeight,
      child: ColoredBox(
        color: AppColors.of(context).paper,
        child: SafeArea(
          bottom: false,
          child: BlocConsumer<PokedexCubit, PokedexState>(
            listener: _onState,
            builder: (context, state) => RefreshIndicator.noSpinner(
              onRefresh: _cubit.refresh,
              onStatusChange: _onPull,
              child: NotificationListener<Notification>(
                onNotification: _onScroll,
                child: CustomScrollView(
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: _Header(state: state, onRefresh: _cubit.refresh),
                    ),
                    if (state.refreshFailure case final failure?)
                      SliverToBoxAdapter(
                        child: _Note(
                          message: context.l10n.refreshFailed(
                            context.l10n.reason(failure),
                          ),
                          onRetry: () =>
                              _retryWith(_Retry.refresh, _cubit.refresh),
                        ),
                      ),
                    ..._body(state),
                    const SliverToBoxAdapter(
                      child: SizedBox(height: AppSpacing.s28),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  List<Widget> _body(PokedexState state) {
    final retrying =
        _retry == _Retry.block && state.status == PokedexStatus.loading;
    final shown = retrying ? _lastBlock : state;
    return switch (shown.status) {
      PokedexStatus.loading => const [SliverToBoxAdapter(child: _Skeleton())],
      PokedexStatus.failure || PokedexStatus.empty => [
        // The block takes the rest of the screen and sits in its middle,
        // and grows past it when it does not fit, as with large text.
        SliverLayoutBuilder(
          builder: (context, constraints) => SliverToBoxAdapter(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(
                  0,
                  constraints.viewportMainAxisExtent -
                      constraints.precedingScrollExtent -
                      AppSpacing.s28,
                ),
              ),
              child: _Block(
                state: shown,
                attempt: _failedRetries,
                busy: retrying,
                onRetry: () => _retryWith(_Retry.block, _cubit.retry),
              ),
            ),
          ),
        ),
      ],
      PokedexStatus.success => [
        SliverList.builder(
          itemCount: state.entries.length,
          itemBuilder: (context, index) => _Entry(
            key: ValueKey(state.entries[index].id),
            entry: state.entries[index],
            selected: state.entries[index].id == widget.selectedId,
            reconnections: _reconnections,
            loadImage: _repository.loadImage,
            delay: _delayOf(index),
            onPressed: (position) =>
                widget.onEntrySelected(state.entries[index], position),
            onHighlighted: (highlighted) => widget.onEntryHighlighted?.call(
              highlighted ? state.entries[index] : null,
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: _Footer(
            state: state,
            onRetry: () => _retryWith(_Retry.page, _cubit.retry),
          ),
        ),
      ],
    };
  }

  /// How long the row at [index] waits to enter, or `null` when it does not
  /// enter: the first rows of a screenful go one after another (AC-M3).
  Duration? _delayOf(int index) {
    final entering = _entering;
    if (entering == null) return null;
    final order = index - entering;
    if (order < 0 || order >= AppMotion.rowStaggerCap) return null;
    final motion = AppMotion.of(context);
    final wait = entering == 0 ? motion.fast : Duration.zero;
    return wait + motion.rowStagger * order;
  }
}

/// The title, the counter of opened Pokémon and the refresh button.
class _Header extends StatelessWidget {
  const new({required this.state, required this.onRefresh});

  final PokedexState state;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final total = state.totalCount;
    return Masthead(
      title: l10n.appTitle,
      counter: total == null
          ? l10n.pokedexCounterUnknown
          : l10n.pokedexCounter(total, state.openedCount),
      busy: state.isRefreshing,
      action: AppIconButton(
        icon: AppIcons.refresh,
        semanticLabel: l10n.refreshList,
        busy: state.isRefreshing,
        onPressed: onRefresh,
      ),
    );
  }
}

/// A message with a retry button, at the foot or under the header.
class _Note extends StatelessWidget {
  const new({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => FooterNote(
    message: message,
    action: AppButton(
      label: context.l10n.retry,
      variant: AppButtonVariant.outlined,
      onPressed: onRetry,
    ),
  );
}

/// The list while its first page comes: rows with its shape (AC-L5).
class _Skeleton extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    // As many rows as fill the screen.
    final rows =
        MediaQuery.sizeOf(context).height / AppMetrics.of(context).rowHeight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SkeletonPulse(
          child: Column(
            children: [
              for (var index = 0; index < rows; index++)
                SkeletonRow(index: index),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.gutter,
            vertical: AppSpacing.s12,
          ),
          child: LoadingLabel(context.l10n.loading),
        ),
      ],
    );
  }
}

/// The state of a first page that failed, or of a list with nothing to
/// show, each with its motif and its retry (AC-L6, AC-L7, AC-U3).
class _Block extends StatelessWidget {
  const new({
    required this.state,
    required this.attempt,
    required this.busy,
    required this.onRetry,
  });

  final PokedexState state;
  final int attempt;
  final bool busy;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final empty = state.status == PokedexStatus.empty;
    return StateBlock(
      motif: empty ? StateMotifKind.empty : StateMotifKind.failure,
      motifText: l10n.pokemonNumber(empty ? l10n.digits(0) : ''),
      title: empty ? l10n.listEmptyTitle : l10n.listFailureTitle,
      body: switch (state.pageFailure) {
        NoConnection()
            when context.read<StorageStatus?>() == StorageStatus.temporary =>
          l10n.listEmptyOfflineTemporary,
        NoConnection() => l10n.listEmptyOffline,
        final failure? => l10n.listFailureBody(l10n.reason(failure)),
        null => l10n.listEmptyNoResults,
      },
      attempt: attempt,
      action: AppButton(label: l10n.retry, busy: busy, onPressed: onRetry),
    );
  }
}

/// The foot of the list: the next page on its way, its failure, the need
/// of a connection or the end of the list (AC-L8, AC-L10, AC-L11, AC-O8).
class _Footer extends StatelessWidget {
  const new({required this.state, required this.onRetry});

  final PokedexState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final PokedexState(:entries, :pageFailure) = state;
    if (state.isLoadingPage) {
      final to = state.pageCount * pokedexPageSize;
      final total = state.totalCount ?? to;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ProgressRule(busy: true, faint: true),
          const SkeletonPulse(
            child: Column(children: [SkeletonRow(), SkeletonRow(index: 1)]),
          ),
          FooterNote(
            message: l10n.loadingPage(
              to - pokedexPageSize + 1,
              math.min(to, total),
              total,
            ),
          ),
        ],
      );
    }
    return switch (pageFailure) {
      NoConnection() => _Note(
        message: l10n.nextPageNeedsConnection,
        onRetry: onRetry,
      ),
      final failure? => _Note(
        message: l10n.nextPageFailed(l10n.reason(failure)),
        onRetry: onRetry,
      ),
      null when state.hasReachedEnd => ListEnd(
        label: l10n.listEnd,
        count: '${entries.length}',
      ),
      null => const SizedBox.shrink(),
    };
  }
}

/// One row of the list, which enters when it is born on screen.
class _Entry extends StatefulWidget {
  const new({
    required this.entry,
    required this.selected,
    required this.reconnections,
    required this.loadImage,
    required this.delay,
    required this.onPressed,
    required this.onHighlighted,
    super.key,
  });

  final PokedexEntry entry;
  final bool selected;
  final int reconnections;
  final Future<Uint8List> Function(Uri url) loadImage;

  /// How long the row waits to enter, or `null` when it is just there.
  final Duration? delay;

  final ValueChanged<Offset?> onPressed;
  final ValueChanged<bool> onHighlighted;

  @override
  State<_Entry> createState() => _EntryState();
}

class _EntryState extends State<_Entry> {
  /// Whether the row enters, decided once: a row that scrolling builds
  /// again does not enter again (AC-M3).
  late final Duration? _delay = widget.delay;

  /// Where the row was last touched, which is where the color of its detail
  /// floods from (AC-M2).
  Offset? _touch;

  void _press() {
    unawaited(HapticFeedback.selectionClick());
    widget.onPressed(_touch);
    _touch = null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final PokedexEntry(:id, :name, :types) = widget.entry;
    final readable = l10n.readableName(name);
    final palette = AppTypePalette.of(context);
    final colors = [
      for (final type in types) palette[AppType.values.byName(type.name)],
    ];
    final row = Listener(
      onPointerDown: (event) => _touch = event.position,
      child: EntryRow(
        number: l10n.number(id),
        name: readable,
        semanticLabel: types.isEmpty
            ? l10n.entryLabel(readable, id)
            : l10n.entryLabelSaved(readable, id),
        mark: colors.firstOrNull,
        secondMark: colors.elementAtOrNull(1),
        selected: widget.selected,
        onPressed: _press,
        onHighlightChanged: widget.onHighlighted,
        sprite: ImageLoader(
          source: widget.entry.spriteUrl,
          load: widget.loadImage,
          retryToken: widget.reconnections,
          retryOn: (error) => error is NoConnection,
          builder: (context, image) => _Sprite(image),
        ),
      ),
    );
    final delay = _delay;
    return delay == null
        ? row
        : Entrance(style: EntranceStyle.slide, delay: delay, child: row);
  }
}

/// The sprite of a row: crisp pixels, a placeholder when it does not exist
/// or failed (AC-L13), and a small pop when it arrives in front of the
/// user. It never animates its opacity (G-U6).
class _Sprite extends StatelessWidget {
  const new(this.image);

  final LoadedImage image;

  @override
  Widget build(BuildContext context) {
    final placeholder = SpritePlaceholder(glyph: context.l10n.missingImage);
    if (image.failed) return placeholder;
    final bytes = image.bytes;
    if (bytes == null) return const SizedBox.shrink();
    final picture = Image.memory(
      bytes,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.none,
      gaplessPlayback: true,
      errorBuilder: (context, error, stackTrace) => placeholder,
    );
    final motion = AppMotion.of(context);
    if (!image.late || motion.reduced) return picture;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: AppMotion.arrival, end: 1),
      duration: motion.base,
      curve: AppCurves.pop,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: picture,
    );
  }
}
