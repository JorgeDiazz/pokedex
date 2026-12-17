import 'package:pokedex_domain/pokedex_domain.dart';
import 'package:test/test.dart';

class _RecordingErrorReporter implements ErrorReporter {
  final sources = <String>[];

  @override
  void report(Object error, StackTrace stackTrace, {required String source}) {
    sources.add(source);
  }
}

void main() {
  group(ErrorReporter, () {
    test('AC-N5 can be replaced by a hand-written double', () {
      final reporter = _RecordingErrorReporter();

      (reporter as ErrorReporter).report(
        StateError('boom'),
        StackTrace.empty,
        source: 'test',
      );

      expect(reporter.sources, equals(['test']));
    });
  });
}
