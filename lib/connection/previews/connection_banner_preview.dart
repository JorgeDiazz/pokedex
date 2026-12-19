import 'package:app_ui/app_ui.dart';
import 'package:app_ui/previews.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/connection/cubit/connection_cubit.dart';
import 'package:pokedex/connection/view/connection_banner.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/l10n/preview_localizations.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// Every preview of the notice, by name: the Widget Previewer finds them by
/// their annotation, and the tests draw each one in both themes (AC-E7).
const Map<String, Widget Function()> connectionBannerPreviews = {
  'connection_lost': connectionLostPreview,
  'storage_temporary': storageTemporaryPreview,
};

/// The notice of saved data over the header of the list, without
/// connection.
@ThemedPreview(
  name: 'Without connection',
  group: 'Connection',
  localizations: previewLocalizations,
)
Widget connectionLostPreview() =>
    connectionBannerScreen(ConnectionStatus.offline, height: 240);

/// The notice in [status] over the header of the list, on a screen of
/// [width] by [height], as the previews draw it (AC-E7, AC-R8).
Widget connectionBannerScreen(
  ConnectionStatus status, {
  double width = 390,
  double height = 844,
}) => PreviewFrame(
  width: width,
  height: height,
  builder: (context, palette) => BlocProvider<ConnectionCubit>(
    create: (_) => _SeededConnectionCubit(status),
    child: ConnectionBanner(
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: Masthead(
          title: context.l10n.appTitle,
          counter: context.l10n.pokedexCounter(1351, 3),
          entrance: false,
        ),
      ),
    ),
  ),
);

/// The notices over the header of the list while the device cannot keep
/// data and there is no connection either.
@ThemedPreview(
  name: 'Temporary storage, without connection',
  group: 'Connection',
  localizations: previewLocalizations,
)
Widget storageTemporaryPreview() => PreviewFrame(
  height: 340,
  builder: (context, palette) => RepositoryProvider.value(
    value: StorageStatus.temporary,
    child: BlocProvider<ConnectionCubit>(
      create: (_) => _SeededConnectionCubit(ConnectionStatus.offline),
      child: ConnectionBanner(
        child: Align(
          alignment: AlignmentDirectional.topStart,
          child: Masthead(
            title: context.l10n.appTitle,
            counter: context.l10n.pokedexCounter(1351, 3),
            entrance: false,
          ),
        ),
      ),
    ),
  ),
);

/// The Cubit of the connection, fixed in one state.
// A double of the Cubit, private to this file.
// ignore: prefer_file_naming_conventions
class _SeededConnectionCubit extends ConnectionCubit {
  new(ConnectionStatus status)
    : super(
        connectionMonitor: const _PreviewMonitor(),
        repository: const _PreviewRepository(),
        now: DateTime.now,
      ) {
    emit(status);
  }
}

class _PreviewMonitor implements ConnectionMonitor {
  const new();

  @override
  Stream<ConnectionStatus> watchStatus() => const Stream.empty();
}

class _PreviewRepository implements PokemonRepository {
  const new();

  @override
  Stream<NetworkAttempt> get networkAttempts => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
