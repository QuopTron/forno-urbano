import 'package:flutter/material.dart';
import 'gestion_modelos.dart';
import 'piezas_gestion.dart';
import 'theme.dart';
import 'utils.dart';

/// Barras horizontales de ventas (oscura) y egresos (gris) por día.
class BarrasPorDia extends StatelessWidget {
  final List<DiaGestion> dias;
  const BarrasPorDia(this.dias, {super.key});

  @override
  Widget build(BuildContext context) {
    if (dias.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text('Aún no hay movimientos en este período.',
            style: TextStyle(color: Brand.textoSuave, fontSize: 13)),
      );
    }
    var maximo = 1;
    for (final d in dias) {
      if (d.ventas > maximo) maximo = d.ventas;
      if (d.egresos > maximo) maximo = d.egresos;
    }
    final mostrar = dias.length > 14 ? dias.sublist(dias.length - 14) : dias;
    return Column(
      children: [
        for (final d in mostrar)
          Padding(
            padding: const EdgeInsets.only(top: 9),
            child: Row(
              children: [
                SizedBox(
                  width: 46,
                  child: Text(fechaCorta(d.fecha).substring(0, 5),
                      style: const TextStyle(
                          color: Brand.textoSuave, fontSize: 12)),
                ),
                Expanded(
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: d.ventas / maximo,
                          minHeight: 8,
                          color: Brand.rojo,
                          backgroundColor: Brand.crema2,
                        ),
                      ),
                      if (d.egresos > 0) ...[
                        const SizedBox(height: 3),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: d.egresos / maximo,
                            minHeight: 4,
                            color: Brand.mostaza,
                            backgroundColor: Brand.crema2,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 82,
                  child: Text(formatBs(d.ventas),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 12.5)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
