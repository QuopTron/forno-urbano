import 'package:flutter/material.dart';
import 'piezas_gestion.dart';
import 'root_resumen_modelos.dart';
import 'utils.dart';

/// Resumen de la plataforma para root: usuarios, pedidos y reportes.
class RootResumen extends StatelessWidget {
  final ResumenRoot resumen;
  const RootResumen({super.key, required this.resumen});

  @override
  Widget build(BuildContext context) {
    final u = resumen.usuarios;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TituloGestion('Usuarios',
            ayuda: 'Cuentas de la plataforma, contadas por rol.'),
        FilaMetrica('Clientes', '${u.clientes}'),
        FilaMetrica('Dueño', '${u.duenos}'),
        FilaMetrica('Empleados', '${u.empleados}'),
        FilaMetrica('Motociclistas', '${u.motociclistas}'),
        FilaMetrica('Root', '${u.roots}'),
        FilaMetrica('Total', '${u.total}', fuerte: true),
        TituloGestion('Pedidos', ayuda: 'Todos los pedidos de los negocios.'),
        FilaMetrica('Pedidos', '${resumen.pedidosTotal}'),
        FilaMetrica('Ventas', formatBs(resumen.ventas)),
        TituloGestion('Reportes de errores',
            ayuda: 'Lo que envían los usuarios desde la app.'),
        FilaMetrica('Nuevos', '${resumen.reportesNuevos}'),
        FilaMetrica('Revisando', '${resumen.reportesRevisando}'),
        FilaMetrica('Resueltos', '${resumen.reportesResueltos}'),
        FilaMetrica('Total', '${resumen.reportesTotal}', fuerte: true),
      ],
    );
  }
}
