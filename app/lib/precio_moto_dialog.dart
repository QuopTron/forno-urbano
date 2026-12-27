import 'package:flutter/material.dart';
import 'theme.dart';
import 'widgets.dart';

/// Diálogo para que el motociclista ponga su precio de delivery.
/// Devuelve el monto (0 a 200) o null si cancela.
class PrecioMotoDialog extends StatefulWidget {
  final int? inicial;
  final String moneda;
  const PrecioMotoDialog({super.key, this.inicial, this.moneda = 'Bs'});

  @override
  State<PrecioMotoDialog> createState() => _PrecioMotoDialogState();
}

class _PrecioMotoDialogState extends State<PrecioMotoDialog> {
  late final TextEditingController _precio =
      TextEditingController(text: widget.inicial?.toString() ?? '');
  String? _error;

  @override
  void dispose() {
    _precio.dispose();
    super.dispose();
  }

  void _guardar() {
    final valor = int.tryParse(_precio.text.trim());
    if (valor == null || valor < 0 || valor > 200) {
      setState(() => _error = 'Escribe un precio entre 0 y 200.');
      return;
    }
    Navigator.of(context).pop(valor);
  }

  @override
  Widget build(BuildContext context) {
    return ModalShell(
      title: 'Precio de delivery',
      icon: Icons.payments_rounded,
      maxWidth: 380,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Precio que cobras por llevar este pedido (${widget.moneda}).',
            style: const TextStyle(color: Brand.textoSuave, fontSize: 13),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _precio,
            autofocus: true,
            keyboardType: TextInputType.number,
            onSubmitted: (_) => _guardar(),
            decoration: InputDecoration(
              labelText: 'Precio (${widget.moneda})',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _guardar,
            icon: const Icon(Icons.save_rounded),
            label: const Text('Guardar precio'),
          ),
        ],
      ),
    );
  }
}
