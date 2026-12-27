import 'package:flutter/material.dart';
import 'aditamento.dart';
import 'app_state.dart';
import 'carrito.dart';
import 'utils.dart';
import 'widgets.dart';

/// Una línea del carrito en la vista propia: foto, nombre, personalización,
/// precio unitario, contador de cantidad y botón para quitarla.
class FilaCarrito extends StatelessWidget {
  final LineaCarrito linea;
  final List<Aditamento> catalogo;
  final String moneda;
  const FilaCarrito({
    super.key,
    required this.linea,
    required this.catalogo,
    required this.moneda,
  });

  @override
  Widget build(BuildContext context) {
    final estado = AppScope.of(context);
    final p = estado.productById(linea.productoId);
    if (p == null) return const SizedBox.shrink();
    final unitario = estado.precioLinea(linea);
    final detalle = resumenLinea(linea, catalogo, slice: p.categoria == 'slice');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: ProductImage(p.imagen, width: 64, height: 64),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(p.nombre,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14.5)),
                  ),
                  // Quita la línea completa del carrito.
                  IconButton(
                    tooltip: 'Quitar',
                    onPressed: () => estado.quitarLinea(linea.clave),
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: const Icon(Icons.delete_outline_rounded,
                        color: Colors.white54, size: 19),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(detalle, style: const TextStyle(color: Colors.white60, fontSize: 12)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text('${formatBs(unitario, moneda)} c/u',
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 12.5, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  _Paso(
                    icono: Icons.remove_rounded,
                    onTap: () =>
                        estado.cambiarCantidadLinea(linea.clave, linea.cantidad - 1),
                  ),
                  SizedBox(
                    width: 26,
                    child: Text('${linea.cantidad}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13.5)),
                  ),
                  _Paso(
                    icono: Icons.add_rounded,
                    onTap: () =>
                        estado.cambiarCantidadLinea(linea.clave, linea.cantidad + 1),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Botón redondo de menos/más para la cantidad de una línea.
class _Paso extends StatelessWidget {
  final IconData icono;
  final VoidCallback onTap;
  const _Paso({required this.icono, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white38),
        ),
        child: Icon(icono, size: 15, color: Colors.white),
      ),
    );
  }
}
