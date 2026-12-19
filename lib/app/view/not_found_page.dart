import 'package:app_ui/app_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/routes.dart';
import 'package:pokedex/l10n/l10n.dart';

/// What an address that is no route of the app shows, like `/pokemon/abc`:
/// the state of a number that no Pokémon has, with what was [asked] struck
/// through and the way back to the list (AC-D3, decision 0006).
class NotFoundPage extends StatelessWidget {
  /// Creates the page of the address that ends in [asked].
  const new({required this.asked, super.key});

  /// The last part of the address, as it was written: `abc` in
  /// `/pokemon/abc`.
  final String asked;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Title(
      title: l10n.appTitle,
      color: AppColors.of(context).ink,
      child: ColoredBox(
        color: AppColors.of(context).paper,
        // On a phone on its side the state takes its compact sizes, as in
        // the list and the detail, so that the way back stays in sight.
        child: AppDensity(
          compact:
              MediaQuery.sizeOf(context).height <= AppBreakpoints.compactHeight,
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                child: StateBlock(
                  motif: StateMotifKind.notFound,
                  motifText: l10n.pokemonNumber(asked),
                  title: l10n.notFoundTitle,
                  body: l10n.notFoundBody,
                  action: AppButton(
                    label: l10n.backToList,
                    onPressed: () => const PokedexRoute().go(context),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
