import 'package:flutter/material.dart';
import 'api.dart';
import 'app_state.dart';
import 'caja_gestion.dart';
import 'caja_modelos.dart';
import 'costos_pizzas.dart';
import 'egresos_gestion.dart';
import 'ingresos_gestion.dart';
import 'gestion_modelos.dart';
import 'pronostico_gestion.dart';
import 'resumen_gestion.dart';
import 'widgets.dart';

/// Pestaña del panel del dueño: resumen, egresos y caja del negocio.
class GestionTab extends StatefulWidget {
  const GestionTab({super.key});

  @override
  State<GestionTab> createState() => _GestionTabState();
}

class _GestionTabState extends State<GestionTab> {
  int _seccion = 0; // 0 = resumen, 1 = egresos, 2 = caja
  int _periodo = 0; // 0 = hoy, 1 = últimos 7 días, 2 = este mes
  ResumenGestion? _resumen;
  EstadoCaja? _caja;
  String? _error;
  bool _cargando = true;

  static const _secciones = ['Resumen', 'Egresos', 'Ingresos', 'Caja', 'Costos', 'Pronóstico'];
  static const _periodos = ['Hoy', '7 días', 'Mes'];

  static String _dos(int n) => n.toString().padLeft(2, '0');

  /// Rango de fechas local (AAAA-MM-DD) según el período elegido.
  ({String desde, String hasta}) _rango() {
    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final desde = switch (_periodo) {
      1 => hoy.subtract(const Duration(days: 6)),
      2 => DateTime(hoy.year, hoy.month, 1),
      _ => hoy,
    };
    String f(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-${_dos(d.month)}-${_dos(d.day)}';
    return (desde: f(desde), hasta: f(hoy));
  }

  @override
  void initState() {
    super.initState();
    _recargar();
  }

  Future<void> _recargar() async {
    final token = AppScope.read(context).token;
    if (token == null) return;
    final r = _rango();
    setState(() => _error = null);
    try {
      final res = await Future.wait([
        Api.adminGestion(token, desde: r.desde, hasta: r.hasta),
        Api.adminCaja(token),
      ]);
      if (!mounted) return;
      setState(() {
        _resumen = res[0] as ResumenGestion;
        _caja = res[1] as EstadoCaja;
        _cargando = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _error = e.message;
      });
    }
  }

  void _cambiarPeriodo(int i) {
    setState(() => _periodo = i);
    _recargar();
  }

  Widget _chip(String label, bool sel, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 8, bottom: 4),
        child: ChoiceChip(
          label: Text(label),
          selected: sel,
          onSelected: (_) => onTap(),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(children: [
          for (var i = 0; i < _secciones.length; i++)
            _chip(_secciones[i], _seccion == i,
                () => setState(() => _seccion = i)),
        ]),
        if (_seccion == 0)
          Wrap(children: [
            for (var i = 0; i < _periodos.length; i++)
              _chip(_periodos[i], _periodo == i, () => _cambiarPeriodo(i)),
          ]),
        const SizedBox(height: 4),
        Expanded(child: _contenido()),
      ],
    );
  }

  Widget _contenido() {
    if (_cargando) return const LoadingBox();
    if (_error != null) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ErrorBox(message: _error!),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () {
              setState(() => _cargando = true);
              _recargar();
            },
            child: const Text('Reintentar'),
          ),
        ],
      );
    }
    final token = AppScope.read(context).token;
    if (token == null) return const SizedBox.shrink();
    final r = _rango();
    return switch (_seccion) {
      1 => EgresosGestion(
          token: token,
          desde: r.desde,
          hasta: r.hasta,
          alCambiar: _recargar,
        ),
      2 => IngresosGestion(
          token: token,
          desde: r.desde,
          hasta: r.hasta,
          alCambiar: _recargar,
        ),
      3 => CajaGestionVista(
          token: token,
          estado: _caja!,
          alCambiar: _recargar,
        ),
      4 => const CostosPizzas(),
      5 => const PronosticoGestion(),
      _ => _resumen == null
          ? const SizedBox.shrink()
          : ResumenGestionVista(resumen: _resumen!),
    };
  }
}
