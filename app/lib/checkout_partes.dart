import 'package:flutter/material.dart';
import 'theme.dart';
import 'utils.dart';

/// Resumen de costos del checkout: productos, envío y total.
class ResumenCostos extends StatelessWidget {
  final int subtotal;
  final int envio;
  final String moneda;

  const ResumenCostos({
    super.key,
    required this.subtotal,
    required this.envio,
    required this.moneda,
  });

  @override
  Widget build(BuildContext context) {
    Widget fila(String etiqueta, int valor, {bool fuerte = false}) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          Expanded(
            child: Text(etiqueta,
                style: TextStyle(
                    color: fuerte ? Brand.texto : Brand.textoSuave,
                    fontWeight: fuerte ? FontWeight.w800 : FontWeight.w600)),
          ),
          Text(formatBs(valor, moneda),
              style: TextStyle(
                  color: fuerte ? Brand.rojo : Brand.texto,
                  fontWeight: fuerte ? FontWeight.w900 : FontWeight.w600,
                  fontSize: fuerte ? 16 : 14)),
        ]),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Brand.crema,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Brand.borde),
      ),
      child: Column(children: [
        fila('Productos', subtotal),
        if (envio > 0) fila('Envío', envio),
        const Divider(height: 12),
        fila('Total', subtotal + envio, fuerte: true),
      ]),
    );
  }
}
