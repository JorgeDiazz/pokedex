import 'package:material_ui/material_ui.dart';
import 'package:pokedex/l10n/l10n.dart';

/// The page behind every route: the list and the selected Pokémon.
///
/// For now it is a placeholder with the title of the app.
class PokedexPage extends StatelessWidget {
  /// Creates the page with the Pokémon [selectedId] selected, if any.
  const new({this.selectedId, super.key});

  /// The id of the selected Pokémon, or `null` when there is no selection.
  final int? selectedId;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.appTitle)),
    body: Center(child: Text(context.l10n.underConstruction)),
  );
}
