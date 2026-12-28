import 'package:flutter/material.dart';
import 'api.dart';
import 'app_state.dart';
import 'caja_modelos.dart';
import 'ingreso_dialog.dart';
import 'fila_ingreso.dart';
import 'piezas_gestion.dart';
import 'theme.dart';
import 'utils.dart';
import 'widgets.dart';

/// Lista de ingresos manuales del período, con botón nuevo.
class IngresosGestion extends StatefulWidget {
  final String token, desde, hasta;
  final Future<void> Function() alCambiar;
  const IngresosGestion({
    super.key,
    required this.token,
    required this.desde,
    required this.hasta,
    required this.alCambiar,
  });

  @override
  State<IngresosGestion> createState() => _IngresosGestionState();
}

class _IngresosGestionState extends State<IngresosGestion> {
  List<Ingreso>? _lista;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void didUpdateWidget(covariant IngresosGestion old) {
    super.didUpdateWidget(old);
    if (old.desde != widget.desde || old.hasta != widget.hasta) _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _error = null);
    try {
      final lista = await Api.adminIngresos(widget.token,
          desde: widget.desde, hasta: widget.hasta);
      if (mounted) setState(() => _lista = lista);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _nuevo() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => IngresoDialogo(fechaInicial: widget.hasta),
    );
    if (ok != true) return;
    await _cargar();
    await widget.alCambiar();
    if (mounted) showToast(context, 'Ingreso guardado.');
  }

  Future<void> _editar(Ingreso e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => IngresoDialogo(fechaInicial: widget.hasta, ingreso: e),
    );
    if (ok != true) return;
    await _cargar();
    await widget.alCambiar();
    if (mounted) showToast(context, 'Ingreso corregido.');
  }

  Future<void> _borrar(Ingreso e) async {
    final ok = await confirmDialog(
      context,
      title: '¿Borrar ingreso?',
      message: '${e.descripcion} · ${formatBs(e.monto)} del ${fechaCorta(e.fecha)}.',
      confirmLabel: 'Borrar',
      danger: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!ok) return;
    try {
      await Api.adminBorrarIngreso(widget.token, e.id);
      await _cargar();
      await widget.alCambiar();
      if (mounted) showToast(context, 'Ingreso borrado.');
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) return ErrorBox(message: _error!, onRetry: _cargar);
    final lista = _lista;
    if (lista == null) return const LoadingBox(label: 'Cargando ingresos...');
    final total = lista.fold<int>(0, (s, e) => s + e.monto);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Total del período: ${formatBs(total)}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, color: Brand.texto)),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: Brand.verdeOscuro),
              onPressed: _nuevo,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nuevo ingreso'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (lista.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('Sin ingresos manuales en este período.',
                style: TextStyle(color: Brand.textoSuave, fontSize: 13)),
          )
        else
          ...lista.map((e) => FilaIngreso(
                e,
                onEditar: () => _editar(e),
                onBorrar: () => _borrar(e),
              )),
      ],
    );
  }
}
