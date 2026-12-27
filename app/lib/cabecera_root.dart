import 'package:flutter/material.dart';
import 'app_state.dart';
import 'theme.dart';

/// Encabezado de la vista de root: plataforma, actualizar y salir.
class CabeceraRoot extends StatelessWidget {
  final VoidCallback onActualizar;
  final VoidCallback? onSalir;
  const CabeceraRoot({super.key, required this.onActualizar, this.onSalir});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 10),
      child: Row(
        children: [
          const BrandIcon(Icons.shield_rounded, color: Colors.white, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Plataforma',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w900)),
                Text(
                  '${state.user?.nombre ?? ''} · Administrador',
                  style: const TextStyle(color: Colors.white60, fontSize: 12.5),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Actualizar',
            onPressed: onActualizar,
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: onSalir ?? () => state.logout(),
            icon: const Icon(Icons.logout_rounded, color: Colors.white70),
          ),
        ],
      ),
    );
  }
}
