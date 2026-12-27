import 'package:flutter/material.dart';
import 'app_state.dart';
import 'models.dart';
import 'personalizar_dialog.dart';
import 'theme.dart';

/// Botón de carrito de un plato: "Agregar" cuando no está en el carrito, o un
/// contador con menos/más cuando ya se agregó. Las pizzas abren el paso de
/// personalización (porciones y aditamentos); los slices se agregan directo.
/// Trabaja sobre fondo oscuro.
class BotonCarrito extends StatelessWidget {
  final Producto producto;
  final int cantidad;
  final bool compacto;
  const BotonCarrito({
    super.key,
    required this.producto,
    required this.cantidad,
    this.compacto = true,
  });

  @override
  Widget build(BuildContext context) {
    final estado = AppScope.read(context);
    if (cantidad > 0) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white38),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Paso(
              icono: Icons.remove_rounded,
              onTap: () => estado.setQty(producto.id, cantidad - 1),
            ),
            SizedBox(
              width: 22,
              child: Text(
                '$cantidad',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13),
              ),
            ),
            _Paso(
              icono: Icons.add_rounded,
              onTap: () => estado.setQty(producto.id, cantidad + 1),
            ),
          ],
        ),
      );
    }
    final esSlice = producto.categoria == 'slice';
    return FilledButton.icon(
      onPressed: () => esSlice
          ? estado.addToCart(producto.id)
          : abrirPersonalizar(context, producto),
      style: FilledButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: Brand.carbon,
        padding: EdgeInsets.symmetric(horizontal: compacto ? 11 : 16),
        minimumSize: const Size(0, 36),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: const StadiumBorder(),
        textStyle: TextStyle(
            fontSize: compacto ? 12.5 : 13.5, fontWeight: FontWeight.w800),
      ),
      icon: const Icon(Icons.add_shopping_cart_rounded, size: 16),
      label: const Text('Agregar'),
    );
  }
}

/// Botón pequeño de menos/más para el contador del carrito.
class _Paso extends StatelessWidget {
  final IconData icono;
  final VoidCallback onTap;
  const _Paso({required this.icono, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icono, size: 17, color: Colors.white),
      ),
    );
  }
}
