import 'package:flutter/material.dart';
import 'app_state.dart';
import 'models.dart';
import 'plato_cliente.dart';

/// Lista de platos del cliente. En celular es una lista compacta de una sola
/// columna; en pantallas anchas se expande a dos columnas con modelos grandes.
class MenuCliente extends StatelessWidget {
  const MenuCliente({super.key});

  @override
  Widget build(BuildContext context) {
    final estado = AppScope.of(context);
    final productos = estado.menu?.productos ?? const <Producto>[];
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 900) {
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
            itemCount: productos.length,
            separatorBuilder: (_, _) => Container(height: 1, color: Colors.white12),
            itemBuilder: (_, i) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: PlatoCliente(producto: productos[i]),
            ),
          );
        }
        // Dos columnas: cada plato ocupa la mitad del ancho disponible.
        final anchoColumna = ((c.maxWidth - 96 - 32) / 2).clamp(300.0, 540.0);
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(48, 28, 48, 120),
          child: Center(
            child: Wrap(
              spacing: 32,
              runSpacing: 28,
              children: [
                for (final producto in productos)
                  SizedBox(
                    width: anchoColumna,
                    child: PlatoCliente(producto: producto, compacto: false),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
