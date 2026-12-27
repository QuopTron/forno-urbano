import 'package:flutter/material.dart';
import 'app_state.dart';
import 'fila_carrito.dart';
import 'models.dart';
import 'order_dialogs.dart';
import 'theme.dart';
import 'utils.dart';

/// Vista propia del carrito del cliente: cada línea con sus porciones y
/// aditamentos, la cantidad y el total. Al continuar abre el checkout.
class VistaCarrito extends StatelessWidget {
  const VistaCarrito({super.key});

  Future<void> _continuar(BuildContext context) async {
    final pedido = await showDialog<Pedido>(
      context: context,
      builder: (_) => const CartDialog(),
    );
    if (pedido != null && context.mounted) Navigator.of(context).pop(pedido);
  }

  @override
  Widget build(BuildContext context) {
    final estado = AppScope.of(context);
    final moneda = estado.menu?.negocio.moneda ?? 'Bs';
    final catalogo = estado.menu?.negocio.aditamentos ?? const [];
    final lineas = estado.carrito;
    return Scaffold(
      backgroundColor: Brand.horno,
      body: SafeArea(
        child: Column(
          children: [
            // Cabecera: volver al menú, título y cantidad de ítems.
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 8, 18, 8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Volver al menú',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                  ),
                  const Expanded(
                    child: Text('Tu carrito',
                        style: TextStyle(
                            color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                  ),
                  Text('${estado.cartCount} ${estado.cartCount == 1 ? "ítem" : "ítems"}',
                      style: const TextStyle(color: Colors.white60, fontSize: 12.5)),
                ],
              ),
            ),
            Container(height: 1, color: Colors.white12),
            Expanded(
              child: lineas.isEmpty
                  ? const _Vacio()
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                      itemCount: lineas.length,
                      separatorBuilder: (_, _) => Container(height: 1, color: Colors.white12),
                      itemBuilder: (_, i) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: FilaCarrito(
                            linea: lineas[i], catalogo: catalogo, moneda: moneda),
                      ),
                    ),
            ),
            // Pie con el total y el botón para seguir al checkout.
            if (lineas.isNotEmpty)
              Container(
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: Colors.white12)),
                ),
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                child: Row(
                  children: [
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Total',
                          style: TextStyle(color: Colors.white60, fontSize: 12)),
                      Text(formatBs(estado.cartTotal, moneda),
                          style: const TextStyle(
                              color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
                    ]),
                    const Spacer(),
                    FilledButton.icon(
                      onPressed: () => _continuar(context),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Brand.carbon,
                        minimumSize: const Size(0, 48),
                        shape: const StadiumBorder(),
                        textStyle: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: const Text('Continuar'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Mensaje cuando todavía no hay nada en el carrito.
class _Vacio extends StatelessWidget {
  const _Vacio();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.shopping_bag_outlined, color: Colors.white38, size: 40),
          const SizedBox(height: 10),
          const Text('Tu carrito está vacío.',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text('Agrega una pizza desde el menú.',
              style: TextStyle(color: Colors.white60, fontSize: 12.5)),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white38),
            ),
            icon: const Icon(Icons.local_pizza_rounded, size: 18),
            label: const Text('Ver el menú'),
          ),
        ],
      ),
    );
  }
}
