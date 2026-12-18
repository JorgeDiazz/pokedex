import 'package:pokedex_domain/pokedex_domain.dart';
import 'package:test/test.dart';

void main() {
  group(NetworkAttempt, () {
    final noon = DateTime.utc(2026, 12, 18, 12);

    NetworkAttempt createSubject({
      NetworkOutcome outcome = NetworkOutcome.noConnection,
      DateTime? startedAt,
    }) => NetworkAttempt(outcome: outcome, startedAt: startedAt ?? noon);

    test('AC-O10 says when its request began', () {
      expect(createSubject().startedAt, equals(noon));
    });

    test('AC-O10 two attempts with the same outcome and start are equal', () {
      expect(createSubject(), equals(createSubject()));
    });

    test('AC-O10 an attempt that began later is another attempt', () {
      final later = noon.add(const Duration(seconds: 1));

      expect(createSubject(startedAt: later), isNot(equals(createSubject())));
    });

    test('AC-O10 an attempt that reached is not one that failed', () {
      expect(
        createSubject(outcome: NetworkOutcome.reached),
        isNot(equals(createSubject())),
      );
    });

    test('AC-O10 props are the outcome and the start', () {
      expect(
        createSubject().props,
        equals(<Object?>[NetworkOutcome.noConnection, noon]),
      );
    });
  });
}
