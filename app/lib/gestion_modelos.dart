import 'gestion_grupos.dart';

/// Modelos del resumen de gestión (ganancias, pedidos, días y puntos rojos).

class GananciasGestion {
  final int ventas, cobrado, porCobrar, ingresos, egresos, neto;
  const GananciasGestion({
    required this.ventas,
    required this.cobrado,
    required this.porCobrar,
    this.ingresos = 0,
    required this.egresos,
    required this.neto,
  });
  factory GananciasGestion.fromJson(Map<String, dynamic> j) => GananciasGestion(
        ventas: aEntero(j['ventas']),
        cobrado: aEntero(j['cobrado']),
        porCobrar: aEntero(j['por_cobrar']),
        ingresos: aEntero(j['ingresos']),
        egresos: aEntero(j['egresos']),
        neto: aEntero(j['neto']),
      );
}

class PedidosGestion {
  final int total, entregados, cancelados, delivery, recojo, ticketPromedio;
  const PedidosGestion({
    required this.total,
    required this.entregados,
    required this.cancelados,
    required this.delivery,
    required this.recojo,
    required this.ticketPromedio,
  });
  factory PedidosGestion.fromJson(Map<String, dynamic> j) => PedidosGestion(
        total: aEntero(j['total']),
        entregados: aEntero(j['entregados']),
        cancelados: aEntero(j['cancelados']),
        delivery: aEntero(j['delivery']),
        recojo: aEntero(j['recojo']),
        ticketPromedio: aEntero(j['ticket_promedio']),
      );
}

class GrupoEgreso {
  final String grupo;
  final int total, cantidad;
  const GrupoEgreso({
    required this.grupo,
    required this.total,
    required this.cantidad,
  });
  factory GrupoEgreso.fromJson(Map<String, dynamic> j) => GrupoEgreso(
        grupo: j['grupo'] as String? ?? '',
        total: aEntero(j['total']),
        cantidad: aEntero(j['cantidad']),
      );
}

class PlatoVendido {
  final String nombre;
  final int cantidad, total;
  const PlatoVendido({
    required this.nombre,
    required this.cantidad,
    required this.total,
  });
  factory PlatoVendido.fromJson(Map<String, dynamic> j) => PlatoVendido(
        nombre: j['nombre'] as String? ?? '',
        cantidad: aEntero(j['cantidad']),
        total: aEntero(j['total']),
      );
}

class DiaGestion {
  final String fecha;
  final int ventas, egresos;
  const DiaGestion({
    required this.fecha,
    required this.ventas,
    required this.egresos,
  });
  factory DiaGestion.fromJson(Map<String, dynamic> j) => DiaGestion(
        fecha: j['fecha'] as String? ?? '',
        ventas: aEntero(j['ventas']),
        egresos: aEntero(j['egresos']),
      );
}

class PuntoRojo {
  final String nivel, titulo, detalle;
  const PuntoRojo({
    required this.nivel,
    required this.titulo,
    required this.detalle,
  });
  /// True si el aviso es grave (nivel alto).
  bool get alto => nivel == 'alto';
  factory PuntoRojo.fromJson(Map<String, dynamic> j) => PuntoRojo(
        nivel: j['nivel'] as String? ?? 'medio',
        titulo: j['titulo'] as String? ?? '',
        detalle: j['detalle'] as String? ?? '',
      );
}

/// Ventas cobradas por una cuenta del local (dueño o empleado).
class VentasEmpleado {
  final String nombre;
  final int pedidos, total;
  const VentasEmpleado({
    required this.nombre,
    required this.pedidos,
    required this.total,
  });
  factory VentasEmpleado.fromJson(Map<String, dynamic> j) => VentasEmpleado(
        nombre: j['nombre'] as String? ?? '',
        pedidos: aEntero(j['pedidos']),
        total: aEntero(j['total']),
      );
}

class ResumenGestion {
  final String desde, hasta;
  final GananciasGestion ganancias;
  final PedidosGestion pedidos;
  final List<GrupoEgreso> porGrupo;
  final List<PlatoVendido> masVendidos;
  final List<DiaGestion> porDia;
  final List<VentasEmpleado> porEmpleado;
  final List<PuntoRojo> puntosRojos;
  const ResumenGestion({
    required this.desde,
    required this.hasta,
    required this.ganancias,
    required this.pedidos,
    required this.porGrupo,
    required this.masVendidos,
    required this.porDia,
    this.porEmpleado = const [],
    required this.puntosRojos,
  });
  factory ResumenGestion.fromJson(Map<String, dynamic> j) => ResumenGestion(
        desde: j['desde'] as String? ?? '',
        hasta: j['hasta'] as String? ?? '',
        ganancias: GananciasGestion.fromJson(aMapa(j['ganancias'])),
        pedidos: PedidosGestion.fromJson(aMapa(j['pedidos'])),
        porGrupo: aListaMapa(j['por_grupo']).map(GrupoEgreso.fromJson).toList(),
        masVendidos:
            aListaMapa(j['mas_vendidos']).map(PlatoVendido.fromJson).toList(),
        porDia: aListaMapa(j['por_dia']).map(DiaGestion.fromJson).toList(),
        porEmpleado: aListaMapa(j['por_empleado'])
            .map(VentasEmpleado.fromJson)
            .toList(),
        puntosRojos:
            aListaMapa(j['puntos_rojos']).map(PuntoRojo.fromJson).toList(),
      );
}
