import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pokedex/pokemon_detail/cubit/pokemon_detail_cubit.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// Gives [child] the Cubit of the detail of the Pokémon [id].
///
/// There is one Cubit for each detail that is open (decision 0005). A new
/// [id] makes a new Cubit, and the one that is left closes, which abandons
/// its request (AC-N1).
class PokemonDetailScope extends StatelessWidget {
  /// Creates the scope of the detail of the Pokémon [id].
  ///
  /// [entry] is the row of the listing that the detail was opened from, if
  /// any: its name and its sprite show from the first instant (AC-D7).
  const new({required this.id, required this.child, this.entry, super.key});

  /// The id of the Pokémon.
  final int id;

  /// The row of the listing that the detail was opened from.
  final PokedexEntry? entry;

  /// What reads the Cubit.
  final Widget child;

  @override
  Widget build(BuildContext context) => BlocProvider(
    key: ValueKey(id),
    create: (context) {
      final cubit = PokemonDetailCubit(
        id: id,
        entry: entry,
        repository: context.read<PokemonRepository>(),
        connectionMonitor: context.read<ConnectionMonitor>(),
      );
      unawaited(cubit.open());
      return cubit;
    },
    child: child,
  );
}
