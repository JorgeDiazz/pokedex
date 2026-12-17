import 'dart:async';

import 'package:alchemist/alchemist.dart';
import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group(AppTheme, () {
    unawaited(
      goldenTest(
        'AC-E3 renders the same button in CI and on a developer machine',
        fileName: 'app_theme',
        builder: () => GoldenTestGroup(
          children: [
            GoldenTestScenario(
              name: 'light',
              child: Theme(data: AppTheme.light, child: const _Sample()),
            ),
            GoldenTestScenario(
              name: 'dark',
              child: Theme(data: AppTheme.dark, child: const _Sample()),
            ),
          ],
        ),
      ),
    );
  });
}

class _Sample extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) =>
      FilledButton(onPressed: () {}, child: const Text('Pokédex'));
}
