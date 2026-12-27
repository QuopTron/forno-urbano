import 'package:flutter/material.dart';
import 'detalle_moto.dart';
import 'models.dart';
import 'precio_moto_dialog.dart';
import 'theme.dart';
import 'utils.dart';

/// Pedido visto por el motociclista: datos de entrega y botones de avance.
class PedidoMoto extends StatelessWidget {
  final Pedido pedido;
  final String moneda;
  final bool precioActivo;
  final Future<void> Function(Pedido, String) onAccion;
  final Future<void> Function(Pedido, int) onPrecio;

  const PedidoMoto({
    super.key,
    required this.pedido,
    required this.moneda,
    required this.precioActivo,
    required this.onAccion,
    required this.onPrecio,
  });

  Future<void> _ponerPrecio(BuildContext context) async {
    final valor = await showDialog<int>(
      context: context,
      builder: (_) =>
          PrecioMotoDialog(inicial: pedido.motoPrecio, moneda: moneda),
    );
    if (valor != null) await onPrecio(pedido, valor);
  }

  @override
  Widget build(BuildContext context) {
    final p = pedido;
    final enCamino = p.estado == 'en_camino';
    final puedeSalir = p.estado == 'confirmado' || p.estado == 'en_preparacion';
    final puedeLlegar = enCamino && p.motoEstado == 'salio';
    final puedeEntregar = enCamino && p.motoEstado == 'llego';
    final espera = !puedeSalir &&
        !puedeLlegar &&
        !puedeEntregar &&
        p.estado != 'entregado';
    final estilo = FilledButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
    );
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
              Expanded(
                child: Text(p.codigo,
                    style: const TextStyle(
                        fontWeight: FontWeight.w900, letterSpacing: 1)),
              ),
              StatusBadge(
                label: estadoLabels[p.estado] ?? p.estado,
                color: estadoColor(p.estado),
                icon: estadoIcon(p.estado),
              ),
            ],
          ),
          const SizedBox(height: 8),
          DetalleMoto(pedido: p, moneda: moneda),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.payments_rounded,
                  size: 16, color: Brand.textoSuave),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  p.motoPrecio == null
                      ? 'Precio de delivery: sin definir'
                      : 'Tu precio de delivery: ${formatBs(p.motoPrecio!, moneda)}',
                  style: const TextStyle(color: Brand.texto, fontSize: 12.5),
                ),
              ),
              if (precioActivo && p.estado != 'entregado')
                TextButton(
                  onPressed: () => _ponerPrecio(context),
                  child: const Text('Poner precio',
                      style: TextStyle(fontSize: 12.5)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (puedeSalir)
            FilledButton.icon(
              onPressed: () => onAccion(p, 'salir'),
              icon: const Icon(Icons.delivery_dining_rounded, size: 18),
              label: const Text('Salí a entregar'),
              style: estilo,
            )
          else if (puedeLlegar)
            FilledButton.icon(
              onPressed: () => onAccion(p, 'llegar'),
              icon: const Icon(Icons.place_rounded, size: 18),
              label: const Text('Llegué'),
              style: estilo,
            )
          else if (puedeEntregar)
            FilledButton.icon(
              onPressed: () => onAccion(p, 'entregar'),
              icon: const Icon(Icons.check_circle_rounded, size: 18),
              label: const Text('Entregado'),
              style: estilo,
            )
          else if (espera)
            const Text('Esperando que el local confirme el pedido.',
                style: TextStyle(color: Brand.textoSuave, fontSize: 12.5))
          else
            const Text('Pedido entregado.',
                style: TextStyle(
                    color: Brand.verdeOscuro, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
