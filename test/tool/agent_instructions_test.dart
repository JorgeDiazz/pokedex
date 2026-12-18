import 'package:flutter_test/flutter_test.dart';

import '../../tool/agent_instructions.dart';

void main() {
  group('problemsOf', () {
    const import = '@AGENTS.md\n';
    String lines(int count) => 'A line of the guide.\n' * count;

    test('G-H1 accepts 80 lines and a file that only imports them', () {
      expect(problemsOf(agents: lines(80), claude: import), isEmpty);
    });

    test('G-H1 rejects 81 lines', () {
      expect(
        problemsOf(agents: lines(81), claude: import),
        equals(['AGENTS.md has 81 lines, the limit is 80']),
      );
    });

    test('G-H1 counts a last line without its line break', () {
      expect(
        problemsOf(agents: '${lines(80)}One more.', claude: import),
        equals(['AGENTS.md has 81 lines, the limit is 80']),
      );
    });

    for (final (claude, what) in [
      ('@AGENTS.md\nUse tabs.\n', 'an instruction after the import'),
      ('See AGENTS.md\n', 'a mention instead of the import'),
      ('@AGENTS.md\n@docs/conventions.md\n', 'a second import'),
      ('', 'nothing'),
    ]) {
      test('AC-H1 rejects a CLAUDE.md with $what', () {
        expect(
          problemsOf(agents: lines(10), claude: claude),
          equals(['CLAUDE.md only imports AGENTS.md: write the rest there']),
        );
      });
    }

    test('AC-H1 accepts the import without a final line break', () {
      expect(problemsOf(agents: lines(10), claude: '@AGENTS.md'), isEmpty);
    });
  });
}
