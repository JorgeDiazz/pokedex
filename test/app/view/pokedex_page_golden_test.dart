import 'dart:async';

import 'package:alchemist/alchemist.dart';
import 'package:app_ui/app_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/previews/pokedex_page_preview.dart';
import 'package:pokedex/app/view/not_found_page.dart';
import 'package:pokedex/connection/cubit/connection_cubit.dart';
import 'package:pokedex/connection/view/connection_banner.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

import '../../helpers/screen_checks.dart';
import '../../helpers/screen_goldens.dart';

void main() => pokedexPageGoldens(GoldenVariant.ci);

/// One sheet of the pages of the app per screen and theme, drawn from the
/// previews of the page: nothing selected, which is the cover next to the
/// list on two panes, a row previewed on the cover, a Pokémon selected, the
/// notice of saved data without connection over the page, as the app puts
/// it over every screen, and an address that is no route.
void pokedexPageGoldens(GoldenVariant variant) => screenGoldens(variant, () {
  for (final (screen, size) in screens) {
    final twoPanes = size.width >= AppBreakpoints.twoPane;
    for (final (theme, data) in goldenThemes) {
      unawaited(
        goldenTest(
          'AC-E4 the pages of the app look as approved on $screen, in the '
          '$theme theme',
          fileName: goldenFile('pokedex_page', size, theme),
          pumpBeforeTest: (tester) async {
            await settleScreens(tester);
            if (!twoPanes) return;
            await _previewRow(tester);
            await settleScreens(tester);
          },
          builder: () => goldenSheet(
            {
              'no_selection': () => pokedexPageScreen(size: size),
              if (twoPanes)
                'row_previewed': () => pokedexPageScreen(size: size),
              'pokemon_selected': () =>
                  pokedexPageScreen(selectedId: 6, size: size),
              'connection_lost': () => BlocProvider<ConnectionCubit>(
                create: (_) => _OfflineCubit(),
                child: ConnectionBanner(child: pokedexPageScreen(size: size)),
              ),
              'not_found': () => const NotFoundPage(asked: 'abc'),
            },
            size: size,
            theme: data,
          ),
        ),
      );
    }
  }
});

/// Puts the pointer over the fourth row, which the cover previews.
///
/// A row only shows that it is under the pointer where the focus is drawn
/// for a keyboard and a mouse, as on a desktop.
Future<void> _previewRow(WidgetTester tester) async {
  FocusManager.instance.highlightStrategy =
      FocusHighlightStrategy.alwaysTraditional;
  addTearDown(
    () => FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.automatic,
  );
  final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await mouse.addPointer(location: Offset.zero);
  addTearDown(mouse.removePointer);
  await mouse.moveTo(
    tester.getCenter(
      find
          .descendant(
            of: goldenScreen('row_previewed'),
            matching: find.byType(EntryRow),
          )
          .at(3),
    ),
  );
  await tester.pump();
}

/// The Cubit of the connection, without connection: what it would listen
/// to says nothing.
// A double of the Cubit, private to this file.
// ignore: prefer_file_naming_conventions
class _OfflineCubit extends ConnectionCubit {
  new()
    : super(
        connectionMonitor: const _SilentMonitor(),
        repository: const _SilentRepository(),
        now: () => DateTime(2026, 12, 19),
      ) {
    emit(ConnectionStatus.offline);
  }
}

class _SilentMonitor implements ConnectionMonitor {
  const new();

  @override
  Stream<ConnectionStatus> watchStatus() => const Stream.empty();
}

class _SilentRepository implements PokemonRepository {
  const new();

  @override
  Stream<NetworkAttempt> get networkAttempts => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
