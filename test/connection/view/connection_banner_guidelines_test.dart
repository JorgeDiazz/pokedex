import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/connection/previews/connection_banner_preview.dart';
import 'package:pokedex/connection/view/connection_banner.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

import '../../helpers/screen_checks.dart';

void main() {
  setUpAll(loadAppFonts);

  group(ConnectionBanner, () {
    for (final (screen, size) in screens) {
      for (final textScale in [1.0, 2.0]) {
        testWidgets('AC-R8 G-U10 the notice of saved data, on $screen, with '
            'the text at ${(textScale * 100).round()} %, does not overflow '
            'and draws no text under its least size, in both themes', (
          tester,
        ) async {
          await checkScreen(
            tester,
            () => connectionBannerScreen(
              ConnectionStatus.offline,
              width: size.width,
              height: size.height,
            ),
            size,
            textScale: textScale,
          );
        });
      }
    }
  });
}
