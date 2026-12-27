import 'package:flutter/material.dart';
import 'app_state.dart';
import 'boton_carrito.dart';
import 'models.dart';
import 'pizza3d_dialog.dart';
import 'pizza3d_view.dart';
import 'utils.dart';
import 'widgets.dart';

/// Plato del menú del cliente: pizza 3D entera (o foto), nombre, ingredientes,
/// precio y botón de carrito. En modo [compacto] se usa en celulares.
class PlatoCliente extends StatelessWidget {
  final Producto producto;
  final bool compacto;
  const PlatoCliente({super.key, required this.producto, this.compacto = true});

  @override
  Widget build(BuildContext context) {
    final estado = AppScope.of(context);
    final cantidad = estado.qtyOf(producto.id);
    final moneda = estado.menu?.negocio.moneda ?? 'Bs';
    final tiene3d = tieneModelo3d(producto.id) && visor3dDisponible;
    final lado = compacto ? 104.0 : 176.0;

    // Modelo 3D quieto (pizza entera) o la foto si no hay visor.
    Widget contenido = ProductImage(producto.imagen);
    if (tiene3d) {
      contenido = Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Color(0xFF1C1C1C)),
          IgnorePointer(child: construirVisorPizza3d(producto.id, tarjeta: true)),
        ],
      );
    }
    final modelo = GestureDetector(
      onTap: tiene3d ? () => abrirPizza3dZoom(context, producto) : null,
      child: MouseRegion(
        cursor: tiene3d ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(compacto ? 14 : 22),
          child: SizedBox(width: lado, height: lado, child: contenido),
        ),
      ),
    );

    return Row(
      children: [
        modelo,
        SizedBox(width: compacto ? 12 : 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                producto.nombre,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: compacto ? 15.5 : 18,
                  fontWeight: FontWeight.w900,
                  height: 1.15,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                producto.ingredientes.join(' · '),
                maxLines: compacto ? 2 : 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: compacto ? 11.5 : 12.5,
                  height: 1.32,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    formatBs(producto.precio, moneda),
                    style: TextStyle(
                      fontSize: compacto ? 16 : 18,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  const Spacer(),
                  BotonCarrito(
                    producto: producto,
                    cantidad: cantidad,
                    compacto: compacto,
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
