import 'package:flutter/material.dart';
import 'app_state.dart';
import 'models.dart';
import 'plato_cliente.dart';

/// Lista de platos del cliente. En celular es una lista de una columna; en
/// pantallas anchas es una carta de filas anchas con la pizza más grande.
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
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 110),
            itemCount: productos.length,
            separatorBuilder: (_, _) =>
                Container(height: 1, color: Colors.white12),
            itemBuilder: (_, i) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: PlatoCliente(producto: productos[i], indice: i),
            ),
          );
        }
        // Una carta ancha: cada plato ocupa la fila entera y la pizza cambia
        // de lado, como una revista.
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(32, 26, 32, 120),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                children: [
                  for (var i = 0; i < productos.length; i++) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: PlatoCliente(
                        producto: productos[i],
                        compacto: false,
                        indice: i,
                      ),
                    ),
                    Container(height: 1, color: Colors.white12),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
