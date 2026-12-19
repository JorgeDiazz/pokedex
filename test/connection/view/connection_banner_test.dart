import 'dart:async';

import 'package:app_ui/app_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/connection/cubit/connection_cubit.dart';
import 'package:pokedex/connection/view/connection_banner.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

class _FakeConnectionMonitor implements ConnectionMonitor {
  final statuses = StreamController<ConnectionStatus>.broadcast(sync: true);

  @override
  Stream<ConnectionStatus> watchStatus() => statuses.stream;
}

class _FakePokemonRepository implements PokemonRepository {
  final attempts = StreamController<NetworkAttempt>.broadcast(sync: true);

  @override
  Stream<NetworkAttempt> get networkAttempts => attempts.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group(ConnectionBanner, () {
    late _FakeConnectionMonitor monitor;
    late _FakePokemonRepository repository;
    late List<Object?> announcements;
    final now = DateTime(2026, 12, 19);
    const content = SizedBox.expand(key: ValueKey('content'));

    setUp(() {
      monitor = _FakeConnectionMonitor();
      repository = _FakePokemonRepository();
      announcements = [];
    });

    Future<void> pumpBanner(
      WidgetTester tester, {
      Locale? locale,
      StorageStatus? storage,
    }) async {
      tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler(
        SystemChannels.accessibility,
        (message) async {
          final data = (message! as Map<Object?, Object?>)['data'];
          announcements.add((data! as Map<Object?, Object?>)['message']);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler(SystemChannels.accessibility, null),
      );
      final cubit = ConnectionCubit(
        connectionMonitor: monitor,
        repository: repository,
        now: () => now,
      );
      addTearDown(cubit.close);
      final app = BlocProvider.value(
        value: cubit,
        child: MaterialApp(
          theme: AppTheme.light,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ConnectionBanner(child: content),
        ),
      );
      await tester.pumpWidget(
        storage == null
            ? app
            : RepositoryProvider.value(value: storage, child: app),
      );
    }

    testWidgets('AC-O1 shows nothing over the content while there is a '
        'connection', (tester) async {
      await pumpBanner(tester);

      expect(
        tester.widget<ConnectionNotice>(find.byType(ConnectionNotice)).visible,
        isFalse,
      );
      expect(tester.getTopLeft(find.byKey(const ValueKey('content'))).dy, 0);
    });

    testWidgets('AC-O1 shows the notice of saved data, pushing the content '
        'down, when the system reports no network', (tester) async {
      await pumpBanner(tester);

      monitor.statuses.add(ConnectionStatus.offline);
      await tester.pumpAndSettle();

      final notice = tester.widget<ConnectionNotice>(
        find.byType(ConnectionNotice),
      );
      expect(notice.visible, isTrue);
      expect(
        notice.message,
        equals(lookupAppLocalizations(const Locale('en')).connectionLost),
      );
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('content'))).dy,
        greaterThan(0),
      );
    });

    testWidgets('AC-O1 shows the notice when a request fails for lack of '
        'connection', (tester) async {
      await pumpBanner(tester);

      repository.attempts.add(
        NetworkAttempt(outcome: NetworkOutcome.noConnection, startedAt: now),
      );
      await tester.pumpAndSettle();

      expect(
        tester.widget<ConnectionNotice>(find.byType(ConnectionNotice)).visible,
        isTrue,
      );
    });

    testWidgets('AC-R9 tells screen readers that the connection came back, '
        'only when it comes back, and the notice goes', (tester) async {
      final back = lookupAppLocalizations(const Locale('es')).connectionBack;
      await pumpBanner(tester, locale: const Locale('es'));

      monitor.statuses.add(ConnectionStatus.offline);
      await tester.pumpAndSettle();
      final whenLost = List.of(announcements);
      monitor.statuses.add(ConnectionStatus.online);
      await tester.pumpAndSettle();
      final whenBack = List.of(announcements);
      monitor.statuses.add(ConnectionStatus.offline);
      await tester.pumpAndSettle();

      expect(whenLost, isEmpty);
      expect(whenBack, equals([back]));
      expect(announcements, equals([back]));
      expect(
        tester.widget<ConnectionNotice>(find.byType(ConnectionNotice)).visible,
        isTrue,
      );
    });

    testWidgets('AC-R9 the notice goes when the connection comes back', (
      tester,
    ) async {
      await pumpBanner(tester);
      monitor.statuses.add(ConnectionStatus.offline);
      await tester.pumpAndSettle();

      monitor.statuses.add(ConnectionStatus.online);
      await tester.pumpAndSettle();

      expect(
        tester.widget<ConnectionNotice>(find.byType(ConnectionNotice)).visible,
        isFalse,
      );
      expect(tester.getTopLeft(find.byKey(const ValueKey('content'))).dy, 0);
    });

    testWidgets('AC-R9 the notice is announced to screen readers when it '
        'appears', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpBanner(tester);

      monitor.statuses.add(ConnectionStatus.offline);
      await tester.pumpAndSettle();

      expect(
        tester.getSemantics(
          find.text(lookupAppLocalizations(const Locale('en')).connectionLost),
        ),
        isSemantics(isLiveRegion: true),
      );
      handle.dispose();
    });

    group('while the storage is temporary', () {
      final english = lookupAppLocalizations(const Locale('en'));

      testWidgets('AC-N5 tells over the content that nothing is kept after '
          'the app closes', (tester) async {
        await pumpBanner(tester, storage: StorageStatus.temporary);

        expect(find.text(english.storageTemporary), findsOneWidget);
        expect(
          tester.getTopLeft(find.byKey(const ValueKey('content'))).dy,
          greaterThan(0),
        );
      });

      testWidgets('AC-N5 marks the notice of the storage with the icon of '
          'what is not kept, not with the one of the connection', (
        tester,
      ) async {
        await pumpBanner(tester, storage: StorageStatus.temporary);

        final notice = tester.widget<ConnectionNotice>(
          find.ancestor(
            of: find.text(english.storageTemporary),
            matching: find.byType(ConnectionNotice),
          ),
        );
        expect(notice.icon, equals(AppIcons.unsaved));
      });

      testWidgets('AC-N5 says nothing of the storage while it is '
          'persistent', (tester) async {
        await pumpBanner(tester, storage: StorageStatus.persistent);

        expect(find.text(english.storageTemporary), findsNothing);
      });

      testWidgets('AC-O1 does not promise saved data without connection', (
        tester,
      ) async {
        await pumpBanner(tester, storage: StorageStatus.temporary);

        monitor.statuses.add(ConnectionStatus.offline);
        await tester.pumpAndSettle();

        expect(find.text(english.connectionLostTemporary), findsOneWidget);
        expect(find.text(english.connectionLost), findsNothing);
      });
    });
  });
}
