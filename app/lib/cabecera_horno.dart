import 'package:flutter/material.dart';
import 'horno_view.dart';
import 'theme.dart';

/// Banda con el horno de fondo para las cabeceras internas
/// (panel del local y entregas del motociclista).
class CabeceraHorno extends StatelessWidget {
  final Widget child;
  final double alto;
  final EdgeInsets margen;

  const CabeceraHorno({
    super.key,
    required this.child,
    this.alto = 120,
    this.margen = const EdgeInsets.fromLTRB(14, 10, 8, 10),
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: alto,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          fit: StackFit.expand,
          children: [
            horno3dDisponible
                ? construirHorno()
                : Image.asset(
                    'assets/horno.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const ColoredBox(color: Brand.horno),
                  ),
            // Oscurece el horno para que el texto blanco se lea bien.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x88000000), Color(0x22000000), Brand.horno],
                  stops: [0.0, 0.5, 1.0],
                ),
              ),
            ),
            Padding(padding: margen, child: child),
          ],
        ),
      ),
    );
  }
}
