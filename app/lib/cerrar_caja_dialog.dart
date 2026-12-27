import 'package:flutter/material.dart';
import 'piezas_gestion.dart';
import 'theme.dart';
import 'utils.dart';
import 'widgets.dart';

/// Diálogo para cerrar la caja: cuenta el efectivo y anota una nota.
/// Devuelve (contado, nota) o null si cancela.
class CerrarCajaDialogo extends StatefulWidget {
  final int esperado;
  const CerrarCajaDialogo({super.key, required this.esperado});

  @override
  State<CerrarCajaDialogo> createState() => _CerrarCajaDialogoState();
}

class _CerrarCajaDialogoState extends State<CerrarCajaDialogo> {
  late final _contado =
      TextEditingController(text: widget.esperado.toString());
  final _nota = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _contado.dispose();
    _nota.dispose();
    super.dispose();
  }

  void _aceptar() {
    final valor = int.tryParse(_contado.text.trim());
    if (valor == null || valor < 0 || valor > 1000000) {
      setState(() => _error = 'Escribe el efectivo contado (0 a 1 000 000).');
      return;
    }
    Navigator.of(context).pop((contado: valor, nota: _nota.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final valor = int.tryParse(_contado.text.trim());
    final dif = valor == null ? null : valor - widget.esperado;
    return ModalShell(
      title: 'Cerrar caja',
      icon: Icons.lock_rounded,
      maxWidth: 400,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Efectivo esperado: ${formatBs(widget.esperado)} '
            '(fondo inicial + efectivo cobrado en la sesión).',
            style: const TextStyle(color: Brand.textoSuave, fontSize: 13),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _contado,
            autofocus: true,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Efectivo contado en caja (Bs)',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            dif == null ? 'Diferencia: —' : 'Diferencia: ${textoDiferencia(dif)}',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _nota,
            textCapitalization: TextCapitalization.sentences,
            maxLength: 200,
            decoration: const InputDecoration(
              labelText: 'Nota del arqueo (opcional)',
            ),
          ),
          const SizedBox(height: 6),
          FilledButton.icon(
            onPressed: _aceptar,
            icon: const Icon(Icons.lock_rounded),
            label: const Text('Cerrar caja'),
          ),
        ],
      ),
    );
  }
}
