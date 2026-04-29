import 'package:flutter/material.dart';

import '../../core/config/app_sizes.dart';

/// Diálogo para crear una nueva tienda/oficina.
/// Solo debe usarse cuando el dispositivo está configurado como Almacén.
class TiendaFormDialog extends StatefulWidget {
  const TiendaFormDialog({super.key});

  @override
  State<TiendaFormDialog> createState() => _TiendaFormDialogState();
}

class _TiendaFormDialogState extends State<TiendaFormDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final viewInsets = media.viewInsets;
    final bottomPadding = viewInsets.bottom > 0 ? viewInsets.bottom + 8 : 16.0;
    final maxDialogHeight = media.size.height - viewInsets.bottom - 48;

    return AlertDialog(
      title: const Text('Nueva tienda / oficina'),
      insetPadding: EdgeInsets.symmetric(
        horizontal: AppSizes.responsivePadding(context),
        vertical: AppSizes.gapSmall(context),
      ),
      contentPadding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: bottomPadding,
      ),
      content: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxDialogHeight),
        child: SingleChildScrollView(
          child: TextField(
            controller: _controller,
            decoration: const InputDecoration(
              labelText: 'Nombre de la tienda',
              border: OutlineInputBorder(),
            ),
            autofocus: true,
            onSubmitted: (_) => _guardar(),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _guardar,
          child: const Text('Guardar'),
        ),
      ],
    );
  }

  void _guardar() {
    final nombre = _controller.text.trim();
    if (nombre.isEmpty) return;
    Navigator.pop(context, nombre);
  }
}
