import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/sync/sync_bloc.dart';

/// Indicador pequeño del estado de sincronización.
/// Se coloca en la barra de la app (actions de PageLayout).
/// Verde = sincronizado | Naranja = pendientes | Gris = sin conexión | Azul = sincronizando
class SyncStatusBadge extends StatelessWidget {
  const SyncStatusBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SyncBloc, SyncState>(
      builder: (context, state) {
        final (color, icon, tooltip) = switch (state) {
          SyncIdle()    => (Colors.green, Icons.cloud_done_outlined, 'Sincronizado'),
          SyncSuccess() => (Colors.green, Icons.cloud_done_outlined, 'Sincronizado'),
          SyncSyncing() => (Colors.blue, Icons.sync, 'Sincronizando...'),
          SyncPending() => (Colors.orange, Icons.cloud_upload_outlined,
              '${state.pendientes} pendiente${state.pendientes == 1 ? '' : 's'}'),
          SyncErrorState() => (Colors.red, Icons.cloud_off_outlined,
              'Error: ${state.message}'),
          SyncOffline() => state.pendientes > 0
              ? (Colors.orange, Icons.cloud_upload_outlined,
                  '${state.pendientes} pendiente${state.pendientes == 1 ? '' : 's'} (sin red)')
              : (Colors.grey.shade400, Icons.cloud_off_outlined, 'Sin conexión'),
          _ => (Colors.grey.shade400, Icons.cloud_off_outlined, 'Sin conexión'),
        };

        return Tooltip(
          message: tooltip,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: state is SyncSyncing
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: color,
                    ),
                  )
                : Icon(icon, size: 20, color: color),
          ),
        );
      },
    );
  }
}
