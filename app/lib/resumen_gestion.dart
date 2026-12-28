import 'package:flutter/material.dart';
import 'barras_por_dia.dart';
import 'gestion_modelos.dart';
import 'piezas_gestion.dart';
import 'resumen_listas.dart';
import 'utils.dart';

/// Resumen de gestión: ganancias, pedidos, puntos rojos, días y más vendidos.
class ResumenGestionVista extends StatelessWidget {
  final ResumenGestion resumen;
  const ResumenGestionVista({super.key, required this.resumen});

  @override
  Widget build(BuildContext context) {
    final g = resumen.ganancias;
    final p = resumen.pedidos;
    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        TituloGestion(
          'Ganancias',
          ayuda: 'Del ${fechaCorta(resumen.desde)} al ${fechaCorta(resumen.hasta)}. '
              'Se cuentan los pedidos no cancelados ni con pago rechazado.',
        ),
        FilaMetrica('Ventas', formatBs(g.ventas)),
        FilaMetrica('Cobrado (pago confirmado)', formatBs(g.cobrado)),
        FilaMetrica('Por cobrar', formatBs(g.porCobrar), suave: true),
        FilaMetrica('Ingresos manuales', formatBs(g.ingresos), suave: true),
        FilaMetrica('Egresos', formatBs(g.egresos)),
        const Divider(height: 1),
        FilaMetrica('Ganancia neta (cobrado − egresos)', formatBs(g.neto),
            fuerte: true),
        const TituloGestion('Pedidos'),
        FilaMetrica('Total de pedidos', '${p.total}'),
        FilaMetrica('Entregados', '${p.entregados}'),
        FilaMetrica('Cancelados', '${p.cancelados}', suave: true),
        FilaMetrica('Delivery', '${p.delivery}'),
        FilaMetrica('Recojo', '${p.recojo}'),
        FilaMetrica('Ticket promedio', formatBs(p.ticketPromedio)),
        const TituloGestion('Puntos rojos',
            ayuda: 'Dónde está fallando el negocio en este período.'),
        PuntosRojosLista(resumen.puntosRojos),
        const TituloGestion('Ventas por día',
            ayuda: 'Barra oscura: ventas. Barra gris: egresos.'),
        BarrasPorDia(resumen.porDia),
        const TituloGestion('Ventas por empleado',
            ayuda: 'Cobros de la venta rápida, por cuenta del local.'),
        ListaPorEmpleado(resumen.porEmpleado),
        const TituloGestion('Egresos por grupo'),
        ListaPorGrupo(resumen.porGrupo),
        const TituloGestion('Más vendidos',
            ayuda: 'Los 5 platos con más unidades vendidas.'),
        ListaMasVendidos(resumen.masVendidos),
      ],
    );
  }
}
