import 'package:flutter/material.dart';
import 'theme.dart';

/// Barra flotante tipo burbuja con las acciones del cliente.
/// Menú (vista actual), carrito con contador, pedidos y cuenta.
class BarraBurbuja extends StatelessWidget {
  final int carritoCount;
  final bool tienePedido;
  final VoidCallback onMenu;
  final VoidCallback onCarrito;
  final VoidCallback onPedidos;
  final VoidCallback onCuenta;

  const BarraBurbuja({
    super.key,
    required this.carritoCount,
    required this.tienePedido,
    required this.onMenu,
    required this.onCarrito,
    required this.onPedidos,
    required this.onCuenta,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 12,
      shadowColor: Colors.black87,
      shape: const StadiumBorder(side: BorderSide(color: Brand.borde)),
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Burbuja(
              icono: Icons.restaurant_menu_rounded,
              etiqueta: 'Menú',
              seleccionada: true,
              onTap: onMenu,
            ),
            _Burbuja(
              icono: Icons.shopping_bag_rounded,
              etiqueta: 'Carrito',
              contador: carritoCount,
              onTap: onCarrito,
            ),
            _Burbuja(
              icono: Icons.receipt_long_rounded,
              etiqueta: 'Pedidos',
              punto: tienePedido,
              onTap: onPedidos,
            ),
            _Burbuja(
              icono: Icons.person_rounded,
              etiqueta: 'Cuenta',
              onTap: onCuenta,
            ),
          ],
        ),
      ),
    );
  }
}

/// Una acción dentro de la burbuja: icono, etiqueta y aviso opcional.
class _Burbuja extends StatelessWidget {
  final IconData icono;
  final String etiqueta;
  final bool seleccionada;
  final int contador;
  final bool punto;
  final VoidCallback onTap;

  const _Burbuja({
    required this.icono,
    required this.etiqueta,
    this.seleccionada = false,
    this.contador = 0,
    this.punto = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = seleccionada ? Colors.white : Brand.texto;
    return InkWell(
      onTap: onTap,
      customBorder: const StadiumBorder(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: seleccionada ? Brand.carbon : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(icono, size: 18, color: color),
                if (contador > 0)
                  Positioned(
                    right: -8,
                    top: -6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: Brand.carbon,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: Text(
                        '$contador',
                        style: const TextStyle(
                            fontSize: 9.5, fontWeight: FontWeight.w900, color: Colors.white),
                      ),
                    ),
                  )
                else if (punto)
                  Positioned(
                    right: -2,
                    top: -1,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: Brand.azul,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(width: contador > 0 ? 11 : 5),
            Text(
              etiqueta,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: color),
            ),
          ],
        ),
      ),
    );
  }
}
