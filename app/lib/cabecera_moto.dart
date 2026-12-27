import 'package:flutter/material.dart';
import 'app_state.dart';
import 'cabecera_horno.dart';
import 'reportar_error_dialog.dart';
import 'theme.dart';

/// Encabezado de la vista del motociclista (nombre, actualizar y salir).
class CabeceraMoto extends StatelessWidget {
  final VoidCallback onActualizar;
  const CabeceraMoto({super.key, required this.onActualizar});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return CabeceraHorno(
      alto: 132,
      child: Row(
        children: [
          const BrandIcon(Icons.delivery_dining_rounded,
              color: Colors.white, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Mis entregas',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w900)),
                Text(
                  '${state.user?.nombre ?? ''} · Motociclista',
                  style:
                      const TextStyle(color: Colors.white60, fontSize: 12.5),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Reportar un error',
            onPressed: () => abrirReportarError(context, 'Mis entregas'),
            icon: const Icon(Icons.bug_report_outlined, color: Colors.white70),
          ),
          IconButton(
            tooltip: 'Actualizar',
            onPressed: onActualizar,
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: () => state.logout(),
            icon: const Icon(Icons.logout_rounded, color: Colors.white70),
          ),
        ],
      ),
    );
  }
}
