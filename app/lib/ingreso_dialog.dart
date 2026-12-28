import 'package:flutter/material.dart';
import 'api.dart';
import 'app_state.dart';
import 'caja_modelos.dart';
import 'theme.dart';
import 'utils.dart';
import 'widgets.dart';

/// Diálogo para anotar o corregir un ingreso manual (no pedido).
/// Sin `ingreso` crea uno nuevo; con `ingreso` lo edita. Devuelve true si se guardó.
class IngresoDialogo extends StatefulWidget {
  final String fechaInicial;
  final Ingreso? ingreso;
  const IngresoDialogo({super.key, required this.fechaInicial, this.ingreso});

  @override
  State<IngresoDialogo> createState() => _IngresoDialogoState();
}

class _IngresoDialogoState extends State<IngresoDialogo> {
  late final _descripcion =
      TextEditingController(text: widget.ingreso?.descripcion ?? '');
  late final _monto =
      TextEditingController(text: widget.ingreso?.monto.toString() ?? '');
  late final _fecha = TextEditingController(
      text: widget.ingreso?.fecha ?? widget.fechaInicial);
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    _descripcion.dispose();
    _monto.dispose();
    _fecha.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final token = AppScope.read(context).token;
    if (token == null) return;
    final descripcion = _descripcion.text.trim();
    final monto = int.tryParse(_monto.text.trim());
    final fecha = _fecha.text.trim();
    if (descripcion.length < 2) {
      setState(() => _error = 'Escribe en qué fue el ingreso.');
      return;
    }
    if (monto == null || monto < 1) {
      setState(() => _error = 'Escribe un monto mayor a 0.');
      return;
    }
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(fecha)) {
      setState(() => _error = 'Escribe la fecha como AAAA-MM-DD.');
      return;
    }
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      final actual = widget.ingreso;
      if (actual == null) {
        await Api.adminCrearIngreso(token,
            descripcion: descripcion, monto: monto, fecha: fecha);
      } else {
        await Api.adminActualizarIngreso(token, actual.id,
            descripcion: descripcion, monto: monto, fecha: fecha);
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _guardando = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final editando = widget.ingreso != null;
    return ModalShell(
      title: editando ? 'Corregir ingreso' : 'Nuevo ingreso',
      icon: Icons.trending_up_rounded,
      iconColor: Brand.verdeOscuro,
      maxWidth: 420,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            editando
                ? 'Cambia los datos del ingreso. Se vuelve a calcular en las ganancias.'
                : 'Anota un ingreso del negocio que no es un pedido. Se suma a las ganancias.',
            style: const TextStyle(color: Brand.textoSuave, fontSize: 13),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descripcion,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: '¿De qué fue el ingreso?',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _monto,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Monto (Bs)',
              prefixIcon: Icon(Icons.payments_rounded,
                  color: Brand.verdeOscuro),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _fecha,
            keyboardType: TextInputType.datetime,
            decoration: const InputDecoration(
              labelText: 'Fecha (AAAA-MM-DD)',
              prefixIcon: Icon(Icons.event_rounded, color: Brand.azul),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            ErrorBox(message: _error!),
          ],
          const SizedBox(height: 14),
          FilledButton.icon(
            style: FilledButton.styleFrom(
                backgroundColor: Brand.verdeOscuro),
            onPressed: _guardando ? null : _guardar,
            icon: const Icon(Icons.save_rounded),
            label: Text(_guardando
                ? 'Guardando...'
                : (editando ? 'Guardar cambios' : 'Guardar ingreso')),
          ),
        ],
      ),
    );
  }
}
