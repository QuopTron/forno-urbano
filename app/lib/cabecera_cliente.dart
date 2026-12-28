import 'package:flutter/material.dart';
import 'horno_view.dart';
import 'models.dart';
import 'theme.dart';
import 'utils.dart';
import 'widgets.dart';

/// Cabecera del cliente: el horno de fondo (o la foto), logo, saludo, estado
/// del local y el título del menú.
class CabeceraCliente extends StatelessWidget {
  final Negocio? negocio;
  final String nombre;
  const CabeceraCliente({super.key, required this.negocio, required this.nombre});

  @override
  Widget build(BuildContext context) {
    final grande = MediaQuery.sizeOf(context).width >= 700;
    final abierto = isOpenNow();
    final partes = nombre.trim().split(' ');
    final saludo =
        nombre.trim().isEmpty ? 'Hola' : 'Hola, ${partes.first}';
    return SizedBox(
      height: grande ? 268 : 190,
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            horno3dDisponible
                ? construirHorno()
                : Image.asset(
                    'assets/horno.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const ColoredBox(color: Brand.horno),
                  ),
            // Oscurece un poco para que el texto se lea sobre el horno.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x99000000), Color(0x33000000), Brand.horno],
                  stops: [0.0, 0.5, 1.0],
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const BrandLogo(size: 40),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                negocio?.nombre ?? 'Forno Urbano',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Brand.titulo(20, alto: 1.0, espaciado: -0.2),
                              ),
                              Text(
                                saludo,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white70, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          abierto ? Icons.storefront_rounded : Icons.nights_stay_rounded,
                          size: 14,
                          color: Colors.white70,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          abierto ? 'Abierto ahora' : 'Cerrado ahora',
                          style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const Spacer(),
                    // En PC el título va centrado, como la portada de una
                    // carta impresa; en celular queda a la izquierda.
                    Align(
                      alignment:
                          grande ? Alignment.center : Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: grande
                            ? CrossAxisAlignment.center
                            : CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 28,
                            height: 1,
                            color: Colors.white38,
                            margin: const EdgeInsets.only(bottom: 10),
                          ),
                          const Text(
                            'LA CARTA',
                            style: TextStyle(
                                color: Colors.white60,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 2.0),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Nuestras pizzas',
                            textAlign:
                                grande ? TextAlign.center : TextAlign.left,
                            style: Brand.titulo(
                              grande ? 46 : 29,
                              alto: 1.05,
                              espaciado: -0.8,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Toca una pizza para verla en 3D. Agrega lo que quieras al carrito.',
                            textAlign:
                                grande ? TextAlign.center : TextAlign.left,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white60, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
