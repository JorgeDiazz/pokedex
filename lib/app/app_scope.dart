import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pokedex/app/dependencies.dart';
import 'package:pokedex/connection/cubit/connection_cubit.dart';
import 'package:pokedex/pokedex/cubit/pokedex_cubit.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// Gives [child] what the app is built on, and the Cubits that live as long
/// as the app does.
///
/// The screens read from it the contracts of the domain, never the data
/// package: the repository, the connection monitor and the status of the
/// storage (decision 0001).
class AppScope extends StatelessWidget {
  /// Creates the scope over [dependencies].
  const new({required this.dependencies, required this.child, super.key});

  /// What the app is built on.
  final Dependencies dependencies;

  /// What reads it.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final Dependencies(:repository, :connectionMonitor, :now, :storage) =
        dependencies;
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<PokemonRepository>.value(value: repository),
        RepositoryProvider<ConnectionMonitor>.value(value: connectionMonitor),
        RepositoryProvider<StorageStatus>.value(value: storage),
      ],
      child: MultiBlocProvider(
        providers: [
          // Created at once, before any other Cubit can ask the network:
          // the results of the requests are not replayed (decision 0005).
          BlocProvider(
            lazy: false,
            create: (_) => ConnectionCubit(
              connectionMonitor: connectionMonitor,
              repository: repository,
              now: now,
            ),
          ),
          BlocProvider(
            create: (_) {
              final cubit = PokedexCubit(
                repository: repository,
                connectionMonitor: connectionMonitor,
              );
              unawaited(cubit.open());
              return cubit;
            },
          ),
        ],
        child: child,
      ),
    );
  }
}
