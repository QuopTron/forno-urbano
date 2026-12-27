import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'models.dart';
import 'pizza3d_view.dart';
import 'theme.dart';
import 'widgets.dart';

/// Pizzas que ya tienen su modelo 3D en assets/pizzas3d/ con el nombre de su id.
/// Los datos se generan con: python scripts/make-pizzas-3d.py
const modelos3dDisponibles = <String>{
  'atrevida',
  'carnivora',
  'coqueta',
  'criolla',
  'deliciosa',
  'hawaiana',
  'margarita',
};

bool tieneModelo3d(String id) => modelos3dDisponibles.contains(id);

/// El visor 3D funciona en la web y en el celular (Android e iOS).
bool get visor3dDisponible =>
    kIsWeb ||
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;

/// Abre la pizza en grande con un zoom, sin tarjeta ni ventana:
/// solo la pizza flotando sobre el fondo oscurecido de la app.
Future<void> abrirPizza3dZoom(BuildContext context, Producto pizza) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Cerrar',
    barrierColor: Brand.carbon.withValues(alpha: 0.62),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (_, _, _) => Pizza3dDialog(pizza: pizza),
    transitionBuilder: (_, anim, _, child) {
      final curva = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: anim,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.55, end: 1).animate(curva),
          child: child,
        ),
      );
    },
  );
}

/// Pizza en grande para girar en 3D y ver sus bordes, porciones y base.
class Pizza3dDialog extends StatelessWidget {
  final Producto pizza;
  const Pizza3dDialog({super.key, required this.pizza});

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final lado = math.min(
      math.min(screen.width - 24, screen.height * 0.88),
      640.0,
    );
    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.zero,
      child: SizedBox(
        width: lado,
        height: lado,
        child: Stack(
          children: [
            Positioned.fill(
              child: visor3dDisponible
                  ? construirVisorPizza3d(pizza.id)
                  : ProductImage(pizza.imagen),
            ),
            Positioned(
              top: 0,
              right: 0,
              child: IconButton(
                tooltip: 'Cerrar',
                onPressed: () => Navigator.of(context).pop(),
                style: IconButton.styleFrom(
                  backgroundColor: Brand.carbon.withValues(alpha: 0.55),
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
