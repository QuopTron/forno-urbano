import 'package:flutter/material.dart';
import 'app_state.dart';
import 'models.dart';
import 'pizza3d_dialog.dart';
import 'pizza3d_view.dart';
import 'theme.dart';
import 'utils.dart';
import 'widgets.dart';

/// Diapositiva 2 de la portada: una pizza del día en 3D, grande y sin recortes.
class PanelPizza extends StatelessWidget {
  final VoidCallback onVerMenu;
  const PanelPizza({super.key, required this.onVerMenu});

  @override
  Widget build(BuildContext context) {
    final estado = AppScope.of(context);
    final pizzas = estado.pizzas;
    if (pizzas.isEmpty) return const SizedBox.shrink();
    Producto pizza = pizzas.first;
    for (final p in pizzas) {
      if (p.destacado) {
        pizza = p;
        break;
      }
    }
    final wide = MediaQuery.sizeOf(context).width >= 800;
    final lado = wide ? 300.0 : 210.0;
    final moneda = estado.menu?.negocio.moneda ?? 'Bs';
    final tiene3d = tieneModelo3d(pizza.id) && visor3dDisponible;
    final Widget modelo = tiene3d
        ? SizedBox(
            width: lado,
            height: lado,
            child: construirVisorPizza3d(pizza.id, tarjeta: true),
          )
        : ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: ProductImage(pizza.imagen, width: lado, height: lado),
          );
    return Column(
      children: [
        const Spacer(),
        const Text(
          'HOY DEL HORNO',
          style: TextStyle(
            color: Colors.white60,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 2.6,
          ),
        ),
        const SizedBox(height: 6),
        modelo,
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            pizza.nombre,
            style: Brand.titulo(wide ? 44 : 30, alto: 1.05, espaciado: -0.8),
          ),
        ),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Text(
            'Masa hecha a mano y horneada al momento. '
            'Así se ve antes de llegar a tu mesa.',
            textAlign: TextAlign.center,
            style: Brand.titulo(
              wide ? 16 : 14,
              peso: FontWeight.w400,
              estilo: FontStyle.italic,
              alto: 1.5,
              color: Colors.white70,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Brand.carbon,
              ),
              onPressed: onVerMenu,
              icon: const Icon(Icons.restaurant_menu_rounded),
              label: const Text('Ver la carta'),
            ),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white54, width: 1.4),
              ),
              onPressed: onVerMenu,
              child: Text(formatBs(pizza.precio, moneda)),
            ),
          ],
        ),
        const Spacer(),
      ],
    );
  }
}
