import 'package:flutter/material.dart';
import 'models.dart';
import 'pizza3d_dialog.dart';
import 'pizza3d_view.dart';
import 'widgets.dart';

/// Modelo 3D de la pizza durante la personalización (o su foto si el equipo
/// no tiene visor). Muestra la pizza entera o cortada y los aditamentos.
class VisorPizza extends StatelessWidget {
  final Producto producto;
  final int porciones;
  final List<String> aditamentos;
  const VisorPizza({
    super.key,
    required this.producto,
    this.porciones = 0,
    this.aditamentos = const [],
  });

  @override
  Widget build(BuildContext context) {
    if (tieneModelo3d(producto.id) && visor3dDisponible) {
      return construirVisorPizza3d(
        producto.id,
        porciones: porciones,
        aditamentos: aditamentos,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: ProductImage(producto.imagen, fit: BoxFit.contain),
    );
  }
}
