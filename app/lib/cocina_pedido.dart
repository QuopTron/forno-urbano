import 'package:flutter/material.dart';
import 'app_state.dart';
import 'cocina_acciones.dart';
import 'cocina_item.dart';
import 'cocina_reglas.dart';
import 'models.dart';
import 'theme.dart';
import 'utils.dart';

/// Pedido visto desde la cocina: datos, pizzas e ingredientes y acciones.
class CocinaPedido extends StatelessWidget {
  final Pedido pedido;
  final Future<void> Function(Pedido) onAceptar;
  final Future<void> Function(Pedido, String) onEstado;

  const CocinaPedido({
    super.key,
    required this.pedido,
    required this.onAceptar,
    required this.onEstado,
  });

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = pedido;
    final grupo = grupoCocina(p);
    final moneda = state.menu?.negocio.moneda ?? 'Bs';
    final esEfectivo = p.esEfectivo;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Brand.borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              BrandIcon(
                p.metodo == 'delivery'
                    ? Icons.delivery_dining_rounded
                    : Icons.storefront_rounded,
                color: Brand.texto,
                size: 18,
                padding: 7,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.codigo,
                        style: const TextStyle(
                            fontWeight: FontWeight.w900, letterSpacing: 1)),
                    Text(
                      '${p.metodo == 'delivery' ? 'Delivery' : 'Recojo'} · '
                      '${esEfectivo ? 'Efectivo' : 'QR'} · '
                      '${formatBs(p.total, moneda)}',
                      style: const TextStyle(
                          color: Brand.textoSuave, fontSize: 12),
                    ),
                  ],
                ),
              ),
              StatusBadge(
                label: grupoLabel(grupo),
                color: Brand.texto,
                icon: grupo == 'en_horno'
                    ? Icons.local_fire_department_rounded
                    : Icons.pending_actions_rounded,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text('${p.nombre} · ${p.telefono}',
              style: const TextStyle(
                  color: Brand.texto,
                  fontWeight: FontWeight.w700,
                  fontSize: 13)),
          if (p.direccion != null && p.direccion!.isNotEmpty)
            DatoCocina(texto: 'Dirección: ${p.direccion}'),
          if (p.recojoHora != null && p.recojoHora!.isNotEmpty)
            DatoCocina(texto: 'Recojo para las ${p.recojoHora}'),
          if (p.notas != null && p.notas!.isNotEmpty)
            DatoCocina(texto: 'Nota: ${p.notas}', cursiva: true),
          if (esEfectivo)
            DatoCocina(
              texto: p.pagaCon == null
                  ? 'Efectivo: monto exacto'
                  : 'Efectivo: paga con ${formatBs(p.pagaCon!, moneda)}'
                      '${p.cambio != null ? ' · cambio ${formatBs(p.cambio!, moneda)}' : ''}',
            ),
          for (var i = 0; i < p.items.length; i++)
            CocinaItem(
              pedido: p,
              item: p.items[i],
              linea: i,
              enHorno: grupo == 'en_horno',
            ),
          const SizedBox(height: 10),
          AccionesCocina(
            pedido: p,
            grupo: grupo,
            onAceptar: onAceptar,
            onEstado: onEstado,
          ),
        ],
      ),
    );
  }
}
