import 'package:pokedex_domain/pokedex_domain.dart';
import 'package:test/test.dart';

void main() {
  group(CancellationSignal, () {
    late CancellationSignal signal;

    setUp(() => signal = CancellationSignal());

    test('AC-N1 a new signal is not cancelled', () {
      expect(signal.isCancelled, isFalse);
    });

    group('cancel', () {
      test('AC-N1 marks the signal as cancelled', () {
        signal.cancel();

        expect(signal.isCancelled, isTrue);
      });

      test('AC-N1 does nothing the second time', () {
        signal.cancel();

        expect(signal.cancel, returnsNormally);
        expect(signal.isCancelled, isTrue);
      });
    });

    group('whenCancelled', () {
      test('AC-N1 does not complete while the signal is not cancelled', () {
        expect(signal.whenCancelled, doesNotComplete);
      });

      test('AC-N1 completes when the signal is cancelled', () {
        final whenCancelled = signal.whenCancelled;

        signal.cancel();

        expect(whenCancelled, completes);
      });

      test('AC-N1 completes for whoever asks after the cancellation', () {
        signal.cancel();

        expect(signal.whenCancelled, completes);
      });
    });
  });
}
