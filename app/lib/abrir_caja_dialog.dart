import 'package:flutter/material.dart';
import 'theme.dart';
import 'widgets.dart';

/// Diálogo para abrir la caja: pide el fondo inicial. Devuelve el monto o null.
class AbrirCajaDialogo extends StatefulWidget {
  const AbrirCajaDialogo({super.key});

  @override
  State<AbrirCajaDialogo> createState() => _AbrirCajaDialogoState();
}

class _AbrirCajaDialogoState extends State<AbrirCajaDialogo> {
  final _monto = TextEditingController(text: '0');
  String? _error;

  @override
  void dispose() {
    _monto.dispose();
    super.dispose();
  }

  void _aceptar() {
    final valor = int.tryParse(_monto.text.trim());
    if (valor == null || valor < 0 || valor > 100000) {
      setState(() => _error = 'Escribe un monto entre 0 y 100 000.');
      return;
    }
    Navigator.of(context).pop(valor);
  }

  @override
  Widget build(BuildContext context) {
    return ModalShell(
      title: 'Abrir caja',
      icon: Icons.lock_open_rounded,
      maxWidth: 380,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Efectivo con el que empiezas el turno (fondo para dar cambio).',
            style: TextStyle(color: Brand.textoSuave, fontSize: 13),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _monto,
            autofocus: true,
            keyboardType: TextInputType.number,
            onSubmitted: (_) => _aceptar(),
            decoration: InputDecoration(
              labelText: 'Fondo inicial (Bs)',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _aceptar,
            icon: const Icon(Icons.lock_open_rounded),
            label: const Text('Abrir caja'),
          ),
        ],
      ),
    );
  }
}
