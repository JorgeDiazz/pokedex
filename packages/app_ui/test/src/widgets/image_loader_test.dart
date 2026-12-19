import 'dart:async';
import 'dart:typed_data';

import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

/// A loader whose loads the test ends by hand.
class _FakeLoads {
  final requests = <Uri>[];
  final _pending = <Completer<Uint8List>>[];

  Future<Uint8List> load(Uri source) {
    requests.add(source);
    final completer = Completer<Uint8List>();
    _pending.add(completer);
    return completer.future;
  }

  void arrive(Uint8List bytes) => _pending.removeAt(0).complete(bytes);

  /// Ends the load that started last, before the ones that started earlier.
  void arriveLast(Uint8List bytes) => _pending.removeLast().complete(bytes);

  void fail([Object error = const _Failure()]) =>
      _pending.removeAt(0).completeError(error);
}

class _Failure implements Exception {
  const new();
}

void main() {
  group(ImageLoader, () {
    final sprite = Uri.parse('https://images.test/25.png');
    final other = Uri.parse('https://images.test/26.png');
    final bytes = Uint8List.fromList([1, 2, 3]);
    late _FakeLoads loads;
    late List<LoadedImage> built;

    setUp(() {
      loads = _FakeLoads();
      built = [];
    });

    Widget subject({Uri? source, Object? retryToken}) => ImageLoader(
      source: source,
      load: loads.load,
      retryToken: retryToken,
      retryOn: (error) => error is _Failure,
      builder: (context, image) {
        built.add(image);
        return const SizedBox.square(dimension: 40);
      },
    );

    testWidgets('AC-L13 builds with nothing while the bytes come, and with '
        'them once they arrive', (tester) async {
      await tester.pumpApp(subject(source: sprite));
      final whileLoading = built.last;

      loads.arrive(bytes);
      await tester.pump(Duration.zero);

      expect(loads.requests, equals([sprite]));
      expect(whileLoading.bytes, isNull);
      expect(whileLoading.failed, isFalse);
      expect(built.last.bytes, same(bytes));
      expect(built.last.failed, isFalse);
    });

    testWidgets('AC-L13 builds as failed when the load fails', (tester) async {
      await tester.pumpApp(subject(source: sprite));

      loads.fail();
      await tester.pump(Duration.zero);

      expect(built.last.failed, isTrue);
      expect(built.last.bytes, isNull);
    });

    testWidgets('AC-N5 reports an error that is not an exception, and still '
        'builds as failed', (tester) async {
      await tester.pumpApp(subject(source: sprite));

      loads.fail(StateError('a bug'));
      await tester.pump(Duration.zero);

      expect(tester.takeException(), isA<StateError>());
      expect(built.last.failed, isTrue);
    });

    testWidgets('loads nothing while there is no source', (tester) async {
      await tester.pumpApp(subject());

      expect(loads.requests, isEmpty);
      expect(built.last.bytes, isNull);
      expect(built.last.failed, isFalse);
    });

    testWidgets('AC-O10 loads a failed image again when the retry token '
        'changes', (tester) async {
      await tester.pumpApp(subject(source: sprite, retryToken: 0));
      loads.fail();
      await tester.pump(Duration.zero);

      await tester.pumpApp(subject(source: sprite, retryToken: 1));
      loads.arrive(bytes);
      await tester.pump(Duration.zero);

      expect(loads.requests, equals([sprite, sprite]));
      expect(built.last.bytes, same(bytes));
    });

    testWidgets('AC-O10 does not load again, when the retry token changes, '
        'an image that failed in a way that a retry does not mend', (
      tester,
    ) async {
      await tester.pumpApp(subject(source: sprite, retryToken: 0));
      loads.fail(const FormatException());
      await tester.pump(Duration.zero);

      await tester.pumpApp(subject(source: sprite, retryToken: 1));

      expect(loads.requests, equals([sprite]));
      expect(built.last.failed, isTrue);
    });

    testWidgets('AC-O10 does not load again an image that arrived when the '
        'retry token changes', (tester) async {
      await tester.pumpApp(subject(source: sprite, retryToken: 0));
      loads.arrive(bytes);
      await tester.pump(Duration.zero);

      await tester.pumpApp(subject(source: sprite, retryToken: 1));

      expect(loads.requests, equals([sprite]));
      expect(built.last.bytes, same(bytes));
    });

    testWidgets('loads the new source when it changes and forgets the old '
        'one', (tester) async {
      await tester.pumpApp(subject(source: sprite));

      await tester.pumpApp(subject(source: other));
      final afterTheChange = built.last;
      loads
        ..arrive(Uint8List.fromList([9]))
        ..arrive(bytes);
      await tester.pump(Duration.zero);

      expect(loads.requests, equals([sprite, other]));
      expect(afterTheChange.bytes, isNull);
      expect(built.last.bytes, same(bytes));
    });

    testWidgets('tells that the bytes arrived late only after the hold of a '
        'placeholder', (tester) async {
      await tester.pumpApp(
        Column(
          children: [
            subject(source: sprite),
            subject(source: other),
          ],
        ),
      );

      loads.arrive(bytes);
      await tester.pump(AppMotion.hold);
      loads.arrive(bytes);
      await tester.pump(Duration.zero);

      expect(
        built.reversed.take(2).map((image) => image.late),
        unorderedEquals([false, true]),
      );
    });

    testWidgets('ignores the bytes of an old source that arrive after the ones '
        'of the new source', (tester) async {
      await tester.pumpApp(subject(source: sprite));
      await tester.pumpApp(subject(source: other));

      loads.arriveLast(bytes);
      await tester.pump(Duration.zero);
      loads.arrive(Uint8List.fromList([9]));
      await tester.pump(Duration.zero);

      expect(built.last.bytes, same(bytes));
    });

    testWidgets('cancels its wait when it goes away before the bytes arrive', (
      tester,
    ) async {
      await tester.pumpApp(subject(source: sprite));

      await tester.pumpApp(const SizedBox.shrink());

      expect(find.byType(ImageLoader), findsNothing);
    });
  });
}
