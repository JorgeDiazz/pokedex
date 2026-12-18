// The tests compare instances that must not be the same constant, and name
// every argument, also the ones that repeat a default.
// ignore_for_file: prefer_const_constructors, avoid_redundant_argument_values

import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/pokedex/cubit/pokedex_cubit.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

void main() {
  group(PokedexState, () {
    PokedexEntry entry(int id) => PokedexEntry(
      id: id,
      name: 'pokemon-$id',
      spriteUrl: Uri.parse('https://sprites.test/pokemon/$id.png'),
      primaryType: null,
    );

    PokedexState createSubject({
      PokedexStatus status = PokedexStatus.success,
      List<PokedexEntry>? entries,
      int pageCount = 1,
      bool isLoadingPage = false,
      bool hasReachedEnd = false,
      PokedexFailure? pageFailure,
      bool isRefreshing = false,
      PokedexFailure? refreshFailure,
      int? totalCount = 1351,
      int openedCount = 3,
    }) => PokedexState(
      status: status,
      entries: entries ?? [entry(1), entry(2)],
      pageCount: pageCount,
      isLoadingPage: isLoadingPage,
      hasReachedEnd: hasReachedEnd,
      pageFailure: pageFailure,
      isRefreshing: isRefreshing,
      refreshFailure: refreshFailure,
      totalCount: totalCount,
      openedCount: openedCount,
    );

    test('AC-S1 a new state is loading, with nothing asked for or shown', () {
      expect(
        PokedexState(),
        equals(
          PokedexState(
            status: PokedexStatus.loading,
            entries: const [],
            pageCount: 0,
            isLoadingPage: false,
            hasReachedEnd: false,
            pageFailure: null,
            isRefreshing: false,
            refreshFailure: null,
            totalCount: null,
            openedCount: 0,
          ),
        ),
      );
    });

    test('AC-S1 two states with the same values are equal', () {
      expect(createSubject(), equals(createSubject()));
    });

    test('AC-S1 a change in any field makes a different state', () {
      final others = [
        createSubject(status: PokedexStatus.empty),
        createSubject(entries: [entry(1)]),
        createSubject(pageCount: 2),
        createSubject(isLoadingPage: true),
        createSubject(hasReachedEnd: true),
        createSubject(pageFailure: ServerError()),
        createSubject(isRefreshing: true),
        createSubject(refreshFailure: ServerError()),
        createSubject(totalCount: null),
        createSubject(openedCount: 4),
      ];

      expect(others, everyElement(isNot(equals(createSubject()))));
    });

    test('AC-S1 props are every field of the state', () {
      final state = createSubject(
        pageFailure: NoConnection(),
        refreshFailure: RequestTimeout(),
      );

      expect(
        state.props,
        equals(<Object?>[
          PokedexStatus.success,
          [entry(1), entry(2)],
          1,
          false,
          false,
          NoConnection(),
          false,
          RequestTimeout(),
          1351,
          3,
        ]),
      );
    });

    group('copyWith', () {
      test('AC-S1 returns an equal state when no argument is given', () {
        expect(createSubject().copyWith(), equals(createSubject()));
      });

      test('AC-S1 keeps the old value of every argument that is null', () {
        final state = createSubject(
          pageFailure: NoConnection(),
          refreshFailure: RequestTimeout(),
        );

        expect(
          state.copyWith(
            status: null,
            entries: null,
            pageCount: null,
            isLoadingPage: null,
            hasReachedEnd: null,
            pageFailure: null,
            isRefreshing: null,
            refreshFailure: null,
            totalCount: null,
            openedCount: null,
          ),
          equals(state),
        );
      });

      test('AC-S1 replaces every argument that is given', () {
        expect(
          createSubject().copyWith(
            status: PokedexStatus.failure,
            entries: [entry(3)],
            pageCount: 4,
            isLoadingPage: true,
            hasReachedEnd: true,
            pageFailure: ServerError.new,
            isRefreshing: true,
            refreshFailure: RequestTimeout.new,
            totalCount: () => 9,
            openedCount: 5,
          ),
          equals(
            createSubject(
              status: PokedexStatus.failure,
              entries: [entry(3)],
              pageCount: 4,
              isLoadingPage: true,
              hasReachedEnd: true,
              pageFailure: ServerError(),
              isRefreshing: true,
              refreshFailure: RequestTimeout(),
              totalCount: 9,
              openedCount: 5,
            ),
          ),
        );
      });

      test('AC-L10 clears a failure or the total with a function that '
          'returns null', () {
        final state = createSubject(
          pageFailure: NoConnection(),
          refreshFailure: RequestTimeout(),
        );

        expect(
          state.copyWith(
            pageFailure: () => null,
            refreshFailure: () => null,
            totalCount: () => null,
          ),
          equals(createSubject(totalCount: null)),
        );
      });
    });
  });
}
