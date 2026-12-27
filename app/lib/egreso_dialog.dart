import 'package:flutter/material.dart';
import 'api.dart';
import 'app_state.dart';
import 'caja_modelos.dart';
import 'gestion_grupos.dart';
import 'theme.dart';
import 'widgets.dart';

/// Diálogo para anotar o corregir un egreso: grupo, descripción, monto y fecha.
/// Sin `egreso` crea uno nuevo; con `egreso` lo edita. Devuelve true si se guardó.
class EgresoDialogo extends StatefulWidget {
  final String fechaInicial;
  final Egreso? egreso;
  const EgresoDialogo({super.key, required this.fechaInicial, this.egreso});

  @override
  State<EgresoDialogo> createState() => _EgresoDialogoState();
}

class _EgresoDialogoState extends State<EgresoDialogo> {
  late String _grupo = widget.egreso?.grupo ?? gruposEgreso.first;
  late final _descripcion =
      TextEditingController(text: widget.egreso?.descripcion ?? '');
  late final _monto =
      TextEditingController(text: widget.egreso?.monto.toString() ?? '');
  late final _fecha = TextEditingController(
      text: widget.egreso?.fecha ?? widget.fechaInicial);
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
      setState(() => _error = 'Escribe en qué gastaste.');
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
      final actual = widget.egreso;
      if (actual == null) {
        await Api.adminCrearEgreso(token,
            grupo: _grupo, descripcion: descripcion, monto: monto, fecha: fecha);
      } else {
        await Api.adminActualizarEgreso(token, actual.id,
            grupo: _grupo, descripcion: descripcion, monto: monto, fecha: fecha);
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
    final editando = widget.egreso != null;
    return ModalShell(
      title: editando ? 'Corregir egreso' : 'Nuevo egreso',
      icon: Icons.trending_down_rounded,
      maxWidth: 420,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            editando
                ? 'Cambia los datos del egreso. Se vuelve a calcular en las ganancias y en su grupo.'
                : 'Anota un gasto del negocio. Se descuenta de las ganancias y se suma en su grupo.',
            style: const TextStyle(color: Brand.textoSuave, fontSize: 13),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final g in gruposEgreso)
                ChoiceChip(
                  label: Text(etiquetaGrupo(g)),
                  selected: _grupo == g,
                  onSelected: (_) => setState(() => _grupo = g),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descripcion,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: '¿En qué gastaste? (ej. Harina y queso)',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _monto,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Monto (Bs)',
              prefixIcon: Icon(Icons.payments_rounded, color: Brand.rojo),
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
            onPressed: _guardando ? null : _guardar,
            icon: const Icon(Icons.save_rounded),
            label: Text(_guardando
                ? 'Guardando...'
                : (editando ? 'Guardar cambios' : 'Guardar egreso')),
          ),
        ],
      ),
    );
  }
}
