import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_thermal_printer/utils/printer.dart';

import '../../core/config/index.dart';
import '../../core/services/index.dart';

/// Diálogo para buscar y conectar impresoras térmicas (BLE / USB).
///
/// Devuelve `true` si el usuario conectó una impresora exitosamente,
/// `false` / `null` si cerró el diálogo sin conectar.
class BuscarImpresorasDialog extends StatefulWidget {
  final ImpresoraService impresoraService;

  const BuscarImpresorasDialog({super.key, required this.impresoraService});

  @override
  State<BuscarImpresorasDialog> createState() => _BuscarImpresorasDialogState();
}

class _BuscarImpresorasDialogState extends State<BuscarImpresorasDialog> {
  Printer? _conectando;
  int _lastPrintersCount = -1;

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final viewInsets = MediaQuery.of(context).viewInsets;
    final maxWidth = (screenSize.width - 32).clamp(280.0, 420.0);
    final maxHeight = (screenSize.height - viewInsets.bottom - 32).clamp(260.0, 560.0);
    final bottomPadding = viewInsets.bottom > 0 ? viewInsets.bottom + 8 : 16.0;

    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.print, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          const Text('Buscar impresora'),
        ],
      ),
      contentPadding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: bottomPadding,
      ),
      content: SizedBox(
        width: maxWidth,
        height: maxHeight,
        child: StreamBuilder<List<Printer>>(
          stream: widget.impresoraService.devicesStream,
          builder: (context, snapshot) {
            final impresoras = snapshot.data ?? const <Printer>[];
            if (impresoras.length != _lastPrintersCount) {
              _lastPrintersCount = impresoras.length;
              log('BuscarImpresorasDialog - disponibles: ${impresoras.length}');
            }
            if (impresoras.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(strokeWidth: 2),
                    SizedBox(height: 12),
                    Text(
                      'Buscando impresoras…',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              );
            }
            return ListView.separated(
              itemCount: impresoras.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final p = impresoras[i];
                final conectando = _conectando == p;
                return ListTile(
                  dense: true,
                  leading: Icon(
                    p.connectionType == ConnectionType.BLE
                        ? Icons.bluetooth
                        : Icons.usb,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: Text(
                    p.name ?? 'Sin nombre',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    p.connectionTypeString,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: FilledButton.tonal(
                    onPressed: conectando
                        ? null
                        : () async {
                            setState(() => _conectando = p);
                            try {
                              log('BuscarImpresorasDialog - connect(): '
                                  '${p.name ?? "Sin nombre"} '
                                  '(address=${p.address}, type=${p.connectionType?.name})');
                              final ok =
                                  await widget.impresoraService.connect(p);
                              if (!context.mounted) return;
                              if (!ok) {
                                log('BuscarImpresorasDialog - connect() retorno=false',
                                    level: 1000);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('No se pudo conectar'),
                                    backgroundColor: AppColors.error,
                                  ),
                                );
                                setState(() => _conectando = null);
                                return;
                              }
                              await widget.impresoraService.savePrinter(p);
                              if (!context.mounted) return;
                              Navigator.of(context).pop(true);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Impresora "${p.name ?? "Impresora"}" conectada',
                                  ),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            } catch (e) {
                              if (!context.mounted) return;
                              log('BuscarImpresorasDialog - error en connect(): $e',
                                  level: 1000);
                              setState(() => _conectando = null);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Error: $e'),
                                  backgroundColor: AppColors.error,
                                ),
                              );
                            }
                          },
                    child: conectando
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Conectar'),
                  ),
                );
              },
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
      ],
    );
  }
}
