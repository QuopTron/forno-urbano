import 'package:flutter/material.dart';
import 'gestion_grupos.dart';
import 'gestion_modelos.dart';
import 'piezas_gestion.dart';
import 'theme.dart';
import 'utils.dart';

/// Texto corto cuando una lista del resumen no tiene datos.
class _Vacio extends StatelessWidget {
  final String texto;
  const _Vacio(this.texto);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(texto,
            style: const TextStyle(color: Brand.textoSuave, fontSize: 13)),
      );
}

/// Avisos de puntos rojos: dónde está fallando el negocio.
class PuntosRojosLista extends StatelessWidget {
  final List<PuntoRojo> puntos;
  const PuntosRojosLista(this.puntos, {super.key});

  @override
  Widget build(BuildContext context) {
    if (puntos.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(Icons.check_circle_outline_rounded,
                size: 18, color: Brand.verdeOscuro),
            SizedBox(width: 8),
            Expanded(
              child: Text('Sin puntos rojos en este período.',
                  style: TextStyle(color: Brand.textoSuave, fontSize: 13)),
            ),
          ],
        ),
      );
    }
    return Column(
      children: [
        for (final p in puntos)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  p.alto
                      ? Icons.error_outline_rounded
                      : Icons.warning_amber_rounded,
                  size: 18,
                  color: p.alto ? Brand.rojo : Brand.amarillo,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${p.titulo} · ${p.alto ? 'Alto' : 'Medio'}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 13.5)),
                      const SizedBox(height: 2),
                      Text(p.detalle,
                          style: const TextStyle(
                              color: Brand.textoSuave, fontSize: 12.5)),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Totales de egresos por grupo.
class ListaPorGrupo extends StatelessWidget {
  final List<GrupoEgreso> grupos;
  const ListaPorGrupo(this.grupos, {super.key});

  @override
  Widget build(BuildContext context) {
    if (grupos.isEmpty) return const _Vacio('Sin egresos anotados.');
    return Column(
      children: [
        for (final g in grupos)
          FilaMetrica(
            '${etiquetaGrupo(g.grupo)} · ${g.cantidad} gasto(s)',
            formatBs(g.total),
          ),
      ],
    );
  }
}

/// Ventas cobradas por cada cuenta del local.
class ListaPorEmpleado extends StatelessWidget {
  final List<VentasEmpleado> ventas;
  const ListaPorEmpleado(this.ventas, {super.key});

  @override
  Widget build(BuildContext context) {
    if (ventas.isEmpty) return const _Vacio('Sin ventas del local en este período.');
    return Column(
      children: [
        for (final v in ventas)
          FilaMetrica('${v.nombre} · ${v.pedidos} venta(s)', formatBs(v.total)),
      ],
    );
  }
}

/// Platos más vendidos: nombre, unidades y total.
class ListaMasVendidos extends StatelessWidget {
  final List<PlatoVendido> platos;
  const ListaMasVendidos(this.platos, {super.key});

  @override
  Widget build(BuildContext context) {
    if (platos.isEmpty) return const _Vacio('Sin ventas en este período.');
    return Column(
      children: [
        for (var i = 0; i < platos.length; i++)
          FilaMetrica(
            '${i + 1}. ${platos[i].nombre} · ${platos[i].cantidad} uds',
            formatBs(platos[i].total),
          ),
      ],
    );
  }
}
