import 'gestion_grupos.dart';

/// Conteo de usuarios por rol.
class UsuariosRoot {
  final int total;
  final int clientes;
  final int duenos;
  final int empleados;
  final int motociclistas;
  final int roots;

  const UsuariosRoot({
    required this.total,
    required this.clientes,
    required this.duenos,
    required this.empleados,
    required this.motociclistas,
    required this.roots,
  });

  factory UsuariosRoot.fromJson(Map<String, dynamic> j) => UsuariosRoot(
        total: aEntero(j['total']),
        clientes: aEntero(j['cliente']),
        duenos: aEntero(j['dueno']),
        empleados: aEntero(j['empleado']),
        motociclistas: aEntero(j['motociclista']),
        roots: aEntero(j['root']),
      );
}

/// Resumen de la plataforma para root.
class ResumenRoot {
  final UsuariosRoot usuarios;
  final int pedidosTotal;
  final int ventas;
  final int reportesTotal;
  final int reportesNuevos;
  final int reportesRevisando;
  final int reportesResueltos;
  final String negocio;

  const ResumenRoot({
    required this.usuarios,
    required this.pedidosTotal,
    required this.ventas,
    required this.reportesTotal,
    required this.reportesNuevos,
    required this.reportesRevisando,
    required this.reportesResueltos,
    required this.negocio,
  });

  factory ResumenRoot.fromJson(Map<String, dynamic> j) {
    final usuarios = aMapa(j['usuarios']);
    final pedidos = aMapa(j['pedidos']);
    final reportes = aMapa(j['reportes']);
    return ResumenRoot(
      usuarios: UsuariosRoot.fromJson(usuarios),
      pedidosTotal: aEntero(pedidos['total']),
      ventas: aEntero(pedidos['ventas']),
      reportesTotal: aEntero(reportes['total']),
      reportesNuevos: aEntero(reportes['nuevo']),
      reportesRevisando: aEntero(reportes['revisando']),
      reportesResueltos: aEntero(reportes['resuelto']),
      negocio: '${aMapa(j['negocio'])['nombre'] ?? 'Forno Urbano'}',
    );
  }
}
