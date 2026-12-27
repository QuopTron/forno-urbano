import 'package:flutter/material.dart';
import 'api.dart';
import 'caja_modelos.dart';
import 'egreso_dialog.dart';
import 'fila_egreso.dart';
import 'gestion_grupos.dart';
import 'piezas_gestion.dart';
import 'theme.dart';
import 'utils.dart';
import 'widgets.dart';

/// Lista de egresos del período, con subtotales por grupo y botón nuevo.
class EgresosGestion extends StatefulWidget {
  final String token, desde, hasta;
  final Future<void> Function() alCambiar;
  const EgresosGestion({
    super.key,
    required this.token,
    required this.desde,
    required this.hasta,
    required this.alCambiar,
  });

  @override
  State<EgresosGestion> createState() => _EgresosGestionState();
}

class _EgresosGestionState extends State<EgresosGestion> {
  List<Egreso>? _lista;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void didUpdateWidget(covariant EgresosGestion old) {
    super.didUpdateWidget(old);
    if (old.desde != widget.desde || old.hasta != widget.hasta) _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _error = null);
    try {
      final lista = await Api.adminEgresos(widget.token,
          desde: widget.desde, hasta: widget.hasta);
      if (mounted) setState(() => _lista = lista);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _nuevo() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => EgresoDialogo(fechaInicial: widget.hasta),
    );
    if (ok != true) return;
    await _cargar();
    await widget.alCambiar();
    if (mounted) showToast(context, 'Egreso guardado.');
  }

  Future<void> _editar(Egreso e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => EgresoDialogo(fechaInicial: widget.hasta, egreso: e),
    );
    if (ok != true) return;
    await _cargar();
    await widget.alCambiar();
    if (mounted) showToast(context, 'Egreso corregido.');
  }

  Future<void> _borrar(Egreso e) async {
    final ok = await confirmDialog(
      context,
      title: '¿Borrar egreso?',
      message: '${e.descripcion} · ${formatBs(e.monto)} del ${fechaCorta(e.fecha)}.',
      confirmLabel: 'Borrar',
      danger: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!ok) return;
    try {
      await Api.adminBorrarEgreso(widget.token, e.id);
      await _cargar();
      await widget.alCambiar();
      if (mounted) showToast(context, 'Egreso borrado.');
    } on ApiException catch (err) {
      if (mounted) showToast(context, err.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) return ErrorBox(message: _error!);
    final lista = _lista;
    if (lista == null) return const LoadingBox();
    final total = lista.fold<int>(0, (s, e) => s + e.monto);
    final porGrupo = <String, int>{};
    for (final e in lista) {
      porGrupo[e.grupo] = (porGrupo[e.grupo] ?? 0) + e.monto;
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: _nuevo,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Nuevo egreso'),
          ),
        ),
        TituloGestion(
          'Egresos del período',
          ayuda: 'Del ${fechaCorta(widget.desde)} al ${fechaCorta(widget.hasta)}. '
              'Total: ${formatBs(total)}.',
        ),
        if (lista.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Text(
              'Sin egresos en este período. Anota tus gastos para ver las ganancias reales.',
              style: TextStyle(color: Brand.textoSuave, fontSize: 13),
            ),
          )
        else ...[
          for (final g in porGrupo.entries)
            FilaMetrica(etiquetaGrupo(g.key), formatBs(g.value)),
          const SizedBox(height: 6),
          const Divider(height: 1),
          for (final e in lista)
            FilaEgreso(e, onEditar: () => _editar(e), onBorrar: () => _borrar(e)),
        ],
      ],
    );
  }
}
