import 'package:app_ui/app_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/routes.dart';
import 'package:pokedex/l10n/formatting.dart';
import 'package:pokedex/l10n/l10n.dart';

/// What an address that is no route of the app shows, like `/pokemon/abc`:
/// the state of a number that no Pokémon has, with the way back to the list
/// (AC-D3, decision 0006).
class NotFoundPage extends StatelessWidget {
  /// Creates the page.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Title(
      title: l10n.appTitle,
      color: AppColors.of(context).ink,
      child: ColoredBox(
        color: AppColors.of(context).paper,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              child: StateBlock(
                motif: StateMotifKind.notFound,
                motifText: l10n.number(0),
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
    );
  }
}
