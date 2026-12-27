import 'package:flutter/material.dart';
import 'theme.dart';
import 'ubicacion.dart';

/// Fila de una ubicación guardada: icono según el tipo, nombre, etiqueta,
/// dirección y botones para editar o borrar.
class FilaUbicacion extends StatelessWidget {
  final Ubicacion ubicacion;
  final VoidCallback onEditar;
  final VoidCallback onBorrar;
  const FilaUbicacion({
    super.key,
    required this.ubicacion,
    required this.onEditar,
    required this.onBorrar,
  });

  @override
  Widget build(BuildContext context) {
    final u = ubicacion;
    final icono = switch (u.etiqueta) {
      'casa' => Icons.home_rounded,
      'oficina' => Icons.business_rounded,
      _ => Icons.place_rounded,
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Brand.borde),
      ),
      child: Row(
        children: [
          Icon(icono, color: Brand.verdeOscuro, size: 20),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        u.nombre,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, color: Brand.texto),
                      ),
                    ),
                    const SizedBox(width: 6),
                    StatusBadge(label: u.etiquetaVisible, color: Brand.verdeOscuro),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  u.direccion.isEmpty ? 'Punto marcado en el mapa' : u.direccion,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Brand.textoSuave, fontSize: 12.5),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Editar',
            onPressed: onEditar,
            icon: const Icon(Icons.edit_location_alt_rounded, color: Brand.azul),
          ),
          IconButton(
            tooltip: 'Borrar',
            onPressed: onBorrar,
            icon: const Icon(Icons.delete_outline_rounded, color: Brand.rojo),
          ),
        ],
      ),
    );
  }
}
