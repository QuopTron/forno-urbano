import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'opcion_pildora.dart';
import 'theme.dart';
import 'utils.dart';

/// Método de pago del checkout: QR (sube comprobante) o efectivo (con cuánto
/// paga el cliente). En efectivo, vacío significa que paga el monto exacto.
class SelectorPago extends StatelessWidget {
  final String metodo; // 'qr' | 'efectivo'
  final ValueChanged<String> onMetodo;
  final TextEditingController pagaCon;
  final int total;
  final String moneda;

  const SelectorPago({
    super.key,
    required this.metodo,
    required this.onMetodo,
    required this.pagaCon,
    required this.total,
    required this.moneda,
  });

  @override
  Widget build(BuildContext context) {
    final esEfectivo = metodo == 'efectivo';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('¿Cómo quieres pagar?',
            style: TextStyle(fontWeight: FontWeight.w800, color: Brand.texto)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          OpcionPildora(
            oscuro: false,
            texto: 'QR',
            activa: metodo == 'qr',
            onTap: () => onMetodo('qr'),
          ),
          OpcionPildora(
            oscuro: false,
            texto: 'Efectivo',
            activa: esEfectivo,
            onTap: () => onMetodo('efectivo'),
          ),
        ]),
        if (esEfectivo) ...[
          const SizedBox(height: 10),
          TextFormField(
            controller: pagaCon,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: '¿Con cuánto pagas? (opcional)',
              hintText: 'Vacío = monto exacto',
              prefixIcon: Icon(Icons.payments_rounded, color: Brand.verdeOscuro),
            ),
            validator: (v) {
              final t = (v ?? '').trim();
              if (t.isEmpty) return null;
              final m = int.tryParse(t);
              if (m == null) return 'Escribe solo números.';
              if (m < total) {
                return 'Debe cubrir el total (${formatBs(total, moneda)}).';
              }
              return null;
            },
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: pagaCon,
            builder: (_, value, _) {
              final m = int.tryParse(value.text.trim());
              final cambio = m != null && m >= total ? m - total : null;
              return Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  cambio != null && cambio > 0
                      ? 'Pagas con ${formatBs(m!, moneda)} · Tu cambio: ${formatBs(cambio, moneda)}'
                      : 'Pagas en efectivo al recibir o recoger tu pedido. Vacío = monto exacto.',
                  style: const TextStyle(color: Brand.textoSuave, fontSize: 12.5),
                ),
              );
            },
          ),
        ] else ...[
          const SizedBox(height: 6),
          const Text(
            'Al confirmar el pedido te mostramos el QR y subes la foto de tu comprobante.',
            style: TextStyle(color: Brand.textoSuave, fontSize: 12.5),
          ),
        ],
      ],
    );
  }
}
