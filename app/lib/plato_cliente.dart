import 'package:flutter/material.dart';
import 'app_state.dart';
import 'boton_carrito.dart';
import 'models.dart';
import 'pizza3d_dialog.dart';
import 'pizza3d_view.dart';
import 'theme.dart';
import 'utils.dart';
import 'widgets.dart';

/// Plato del menú del cliente: pizza 3D entera (o foto), nombre, ingredientes,
/// precio y botón de carrito. El lado de la pizza cambia en cada plato para
/// que la carta no se vea repetida. En modo [compacto] se usa en celulares.
class PlatoCliente extends StatelessWidget {
  final Producto producto;
  final bool compacto;
  final int indice;
  const PlatoCliente({
    super.key,
    required this.producto,
    this.compacto = true,
    this.indice = 0,
  });

  @override
  Widget build(BuildContext context) {
    final estado = AppScope.of(context);
    final cantidad = estado.qtyOf(producto.id);
    final moneda = estado.menu?.negocio.moneda ?? 'Bs';
    final tiene3d = tieneModelo3d(producto.id) && visor3dDisponible;
    final lado = compacto ? 124.0 : 210.0;
    final invertir = indice.isOdd;
    final alinear =
        invertir ? CrossAxisAlignment.end : CrossAxisAlignment.start;

    // Modelo 3D quieto (pizza entera) o la foto si no hay visor. Sin recuadro:
    // el visor es transparente y la pizza flota sin recortes.
    final Widget contenido = tiene3d
        ? Stack(
            fit: StackFit.expand,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [Color(0x18FFFFFF), Color(0x00FFFFFF)],
                  ),
                ),
              ),
              IgnorePointer(
                child: construirVisorPizza3d(producto.id, tarjeta: true),
              ),
            ],
          )
        : ClipRRect(
            borderRadius: BorderRadius.circular(compacto ? 14 : 22),
            child: ProductImage(producto.imagen),
          );

    final modelo = GestureDetector(
      onTap: tiene3d ? () => abrirPizza3dZoom(context, producto) : null,
      child: MouseRegion(
        cursor: tiene3d ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: SizedBox(width: lado, height: lado, child: contenido),
      ),
    );

    final Text precio = Text(
      formatBs(producto.precio, moneda),
      style: Brand.titulo(compacto ? 20 : 26, alto: 1.0, espaciado: -0.3),
    );

    final info = Expanded(
      child: Column(
        crossAxisAlignment: alinear,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            producto.nombre,
            textAlign: invertir ? TextAlign.right : TextAlign.left,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Brand.titulo(
              compacto ? 21 : 28,
              alto: 1.1,
              espaciado: -0.4,
            ),
          ),
          SizedBox(height: compacto ? 7 : 10),
          Text(
            producto.ingredientes.join(' · '),
            textAlign: invertir ? TextAlign.right : TextAlign.left,
            maxLines: compacto ? 3 : 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white54,
              fontSize: compacto ? 12 : 13.5,
              height: compacto ? 1.55 : 1.5,
            ),
          ),
          SizedBox(height: compacto ? 13 : 18),
          // Precio y botón juntos, del lado donde empieza el texto.
          Align(
            alignment: invertir ? Alignment.centerRight : Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: invertir
                  ? [
                      BotonCarrito(
                        producto: producto,
                        cantidad: cantidad,
                        compacto: compacto,
                      ),
                      const SizedBox(width: 18),
                      precio,
                    ]
                  : [
                      precio,
                      const SizedBox(width: 18),
                      BotonCarrito(
                        producto: producto,
                        cantidad: cantidad,
                        compacto: compacto,
                      ),
                    ],
            ),
          ),
        ],
      ),
    );

    final gap = SizedBox(width: compacto ? 15 : 30);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: invertir ? [info, gap, modelo] : [modelo, gap, info],
    );
  }
}
