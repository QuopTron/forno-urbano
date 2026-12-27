import 'package:flutter/material.dart';
import 'cocina_reglas.dart';
import 'models.dart';
import 'theme.dart';
import 'utils.dart';

/// Datos de entrega del pedido que ve el motociclista.
class DetalleMoto extends StatelessWidget {
  final Pedido pedido;
  final String moneda;
  const DetalleMoto({super.key, required this.pedido, required this.moneda});

  @override
  Widget build(BuildContext context) {
    final p = pedido;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('${p.nombre} · ${p.telefono}',
            style: const TextStyle(
                color: Brand.texto, fontWeight: FontWeight.w700)),
        if (p.direccion != null && p.direccion!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.location_on_rounded,
                  size: 17, color: Brand.rojo),
              const SizedBox(width: 4),
              Expanded(
                child: Text(p.direccion!,
                    style: const TextStyle(color: Brand.texto)),
              ),
            ],
          ),
        ],
        const SizedBox(height: 6),
        Text(p.items.map((it) => '${it.cantidad}x ${it.nombre}').join(' · '),
            style: const TextStyle(color: Brand.textoSuave, fontSize: 12.5)),
        const SizedBox(height: 4),
        Text(
          [
            'Total: ${formatBs(p.total, moneda)}',
            p.esEfectivo
                ? (p.pagaCon == null
                    ? 'Efectivo: monto exacto'
                    : 'Cobra ${formatBs(p.pagaCon!, moneda)} · '
                        'cambio ${formatBs(p.cambio ?? 0, moneda)}')
                : 'Pagado con QR',
          ].join(' · '),
          style: const TextStyle(
              color: Brand.texto, fontWeight: FontWeight.w700, fontSize: 12.5),
        ),
        if (p.notas != null && p.notas!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text('Nota: ${p.notas}',
              style: const TextStyle(
                  color: Brand.texto,
                  fontStyle: FontStyle.italic,
                  fontSize: 12.5)),
        ],
        if (p.motoEstado.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text('Tu avance: ${textoMotoEstado(p.motoEstado)}',
              style: const TextStyle(color: Brand.textoSuave, fontSize: 12.5)),
        ],
      ],
    );
  }
}
