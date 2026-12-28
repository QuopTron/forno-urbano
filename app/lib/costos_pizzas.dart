import 'package:flutter/material.dart';
import 'piezas_gestion.dart';
import 'theme.dart';
import 'utils.dart';

/// Receta costeada: precio de venta y costo de ingredientes de una pizza.
typedef Receta = ({String nombre, double venta, double costo});

/// Las 7 pizzas familiares. El costo incluye masa, queso, salsa, caja,
/// papel y etiqueta, más los ingredientes propios de cada una.
const _recetas = <Receta>[
  (nombre: 'Coqueta de Jamón', venta: 70, costo: 31.08),
  (nombre: 'Hawaiana', venta: 75, costo: 33.08),
  (nombre: 'Margarita', venta: 75, costo: 34.69),
  (nombre: 'Atrevida de Pepperoni', venta: 80, costo: 30.78),
  (nombre: 'Deliciosa con Tocino', venta: 80, costo: 30.16),
  (nombre: 'Súper Carnívora', venta: 85, costo: 44.98),
  (nombre: 'Criolla Chuquisaqueña', venta: 85, costo: 43.95),
];

/// Muestra cuánto entra, cuánto sale y cuánto queda por cada pizza.
class CostosPizzas extends StatelessWidget {
  const CostosPizzas({super.key});

  @override
  Widget build(BuildContext context) {
    final venta = _recetas.fold<double>(0, (a, r) => a + r.venta);
    final costo = _recetas.fold<double>(0, (a, r) => a + r.costo);
    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        const TituloGestion(
          'Ganancia bruta por pizza',
          ayuda: 'Una unidad de cada pizza. Es ganancia bruta: todavía no '
              'descuenta gas, luz ni mano de obra.',
        ),
        FilaMetrica('Ventas', formatBs(venta)),
        FilaMetrica('Ingredientes', formatBs(costo)),
        const Divider(height: 1),
        FilaMetrica('Ganancia bruta', formatBs(venta - costo), fuerte: true),
        FilaMetrica('Promedio por pizza', formatBs((venta - costo) / 7)),
        const TituloGestion('Detalle'),
        for (final r in _recetas) _FilaReceta(receta: r),
        const Padding(
          padding: EdgeInsets.only(top: 10),
          child: Text(
            'La Criolla todavía no incluye el tomate en rodajas: falta el '
            'precio del kilo. La albahaca de la Margarita está estimada.',
            style: TextStyle(color: Brand.textoSuave, fontSize: 12.5),
          ),
        ),
      ],
    );
  }
}

/// Una pizza: nombre, margen, ganancia y el desglose de venta y costo.
class _FilaReceta extends StatelessWidget {
  final Receta receta;
  const _FilaReceta({required this.receta});

  @override
  Widget build(BuildContext context) {
    final r = receta;
    final ganancia = r.venta - r.costo;
    final margen = r.venta <= 0 ? 0 : (ganancia / r.venta * 100).round();
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilaMetrica('${r.nombre} · $margen %', formatBs(ganancia)),
          Text(
            'Venta ${formatBs(r.venta)} · Costo ${formatBs(r.costo)}',
            style: const TextStyle(color: Brand.textoSuave, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
