import 'dart:async';

import 'package:alchemist/alchemist.dart';
import 'package:flutter_test/flutter_test.dart';

/// Configures the golden tests of the package.
///
/// The CI variant, with text drawn as blocks, is the one that is versioned
/// and compared. The platform variant, with real text, is only written when
/// updating goldens, to review it by eye; it is not versioned, so a clean
/// clone has nothing to compare it against (G-T3).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  await AlchemistConfig.runWithConfig(
    config: AlchemistConfig(
      platformGoldensConfig: PlatformGoldensConfig(
        enabled: autoUpdateGoldenFiles,
      ),
    ),
    run: testMain,
  );
}
