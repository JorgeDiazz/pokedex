import 'dart:async';

import 'package:app_ui/app_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/connection/cubit/connection_cubit.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex_domain/pokedex_domain.dart';

/// The notice of saved data over [child], which it pushes down while there
/// is no connection (AC-O1).
///
/// It reads the [ConnectionCubit] from the tree. When the connection comes
/// back the notice goes and screen readers hear that it came back (AC-R9).
///
/// While the [StorageStatus] in the tree is temporary, a second notice
/// stays over the first: the device cannot keep data, so nothing outlives
/// the app, and the notice without connection promises no saved data
/// (decision 0003). Without a status in the tree, the storage persists.
///
/// It goes over everything that the notice concerns, both panes included,
/// so it takes the top of the safe area itself.
class ConnectionBanner extends StatelessWidget {
  /// Puts the notice over [child].
  const new({required this.child, super.key});

  /// What the notice pushes down.
  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.of(context).paper,
    child: SafeArea(
      bottom: false,
      child: BlocConsumer<ConnectionCubit, ConnectionStatus>(
        listenWhen: (previous, current) =>
            previous == ConnectionStatus.offline &&
            current == ConnectionStatus.online,
        listener: (context, _) => unawaited(
          SemanticsService.sendAnnouncement(
            View.of(context),
            context.l10n.connectionBack,
            Directionality.of(context),
          ),
        ),
        builder: (context, status) => Column(
          children: [
            if (_isTemporary(context))
              ConnectionNotice(
                visible: true,
                icon: AppIcons.unsaved,
                message: context.l10n.storageTemporary,
              ),
            ConnectionNotice(
              visible: status == ConnectionStatus.offline,
              message: switch (status) {
                ConnectionStatus.online => context.l10n.connectionBack,
                ConnectionStatus.offline when _isTemporary(context) =>
                  context.l10n.connectionLostTemporary,
                ConnectionStatus.offline => context.l10n.connectionLost,
              },
            ),
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: child,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

bool _isTemporary(BuildContext context) =>
    context.read<StorageStatus?>() == StorageStatus.temporary;
