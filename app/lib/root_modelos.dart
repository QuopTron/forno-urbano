import 'gestion_grupos.dart';

/// Reporte de un error de la app (lo envía un usuario y lo revisa root).
class ReporteError {
  final int id;
  final String autor;
  final String rol;
  final String mensaje;
  final String pantalla;
  final String version;
  final String estado; // nuevo | revisando | resuelto
  final String? nota;
  final String creadoEn;
  final String? resueltoEn;

  const ReporteError({
    required this.id,
    required this.autor,
    required this.rol,
    required this.mensaje,
    required this.pantalla,
    required this.version,
    required this.estado,
    this.nota,
    required this.creadoEn,
    this.resueltoEn,
  });

  factory ReporteError.fromJson(Map<String, dynamic> j) => ReporteError(
        id: aEntero(j['id']),
        autor: '${j['autor'] ?? ''}',
        rol: '${j['rol'] ?? ''}',
        mensaje: '${j['mensaje'] ?? ''}',
        pantalla: '${j['pantalla'] ?? ''}',
        version: '${j['version'] ?? ''}',
        estado: '${j['estado'] ?? 'nuevo'}',
        nota: j['nota'] as String?,
        creadoEn: '${j['creado_en'] ?? ''}',
        resueltoEn: j['resuelto_en'] as String?,
      );
}

/// Cuenta de la plataforma tal como la ve root (sin contraseñas).
class UsuarioRoot {
  final int id;
  final String nombre;
  final String usuario;
  final String rol;
  final bool esRoot;
  final bool activo;
  final String creadoEn;
  final String? telefono;
  final String? email;

  const UsuarioRoot({
    required this.id,
    required this.nombre,
    required this.usuario,
    required this.rol,
    required this.esRoot,
    required this.activo,
    required this.creadoEn,
    this.telefono,
    this.email,
  });

  factory UsuarioRoot.fromJson(Map<String, dynamic> j) => UsuarioRoot(
        id: aEntero(j['id']),
        nombre: '${j['nombre'] ?? ''}',
        usuario: '${j['usuario'] ?? ''}',
        rol: '${j['rol'] ?? ''}',
        esRoot: j['es_root'] == true,
        activo: j['activo'] != false,
        creadoEn: '${j['creado_en'] ?? ''}',
        telefono: j['telefono'] as String?,
        email: j['email'] as String?,
      );
}

/// Pedido con un problema que root debe mirar.
class PedidoProblema {
  final String codigo, nombre, estado, pagoEstado, metodo, motivo, creadoEn;
  const PedidoProblema({
    required this.codigo,
    required this.nombre,
    required this.estado,
    required this.pagoEstado,
    required this.metodo,
    required this.motivo,
    required this.creadoEn,
  });

  factory PedidoProblema.fromJson(Map<String, dynamic> j) => PedidoProblema(
        codigo: '${j['codigo'] ?? ''}',
        nombre: '${j['nombre'] ?? ''}',
        estado: '${j['estado'] ?? ''}',
        pagoEstado: '${j['pago_estado'] ?? ''}',
        metodo: '${j['metodo'] ?? ''}',
        motivo: '${j['motivo'] ?? ''}',
        creadoEn: '${j['creado_en'] ?? ''}',
      );
}

/// Error reciente del Worker.
class ErrorSistema {
  final int id;
  final String ruta, metodo, mensaje, creadoEn;
  const ErrorSistema({
    required this.id,
    required this.ruta,
    required this.metodo,
    required this.mensaje,
    required this.creadoEn,
  });

  factory ErrorSistema.fromJson(Map<String, dynamic> j) => ErrorSistema(
        id: aEntero(j['id']),
        ruta: '${j['ruta'] ?? ''}',
        metodo: '${j['metodo'] ?? ''}',
        mensaje: '${j['mensaje'] ?? ''}',
        creadoEn: '${j['creado_en'] ?? ''}',
      );
}

class FallosRoot {
  final List<PedidoProblema> pedidos;
  final List<ErrorSistema> errores;
  const FallosRoot({required this.pedidos, required this.errores});

  factory FallosRoot.fromJson(Map<String, dynamic> j) => FallosRoot(
        pedidos: ((j['pedidosProblematicos'] as List?) ?? const [])
            .map((e) => PedidoProblema.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
        errores: ((j['errores'] as List?) ?? const [])
            .map((e) => ErrorSistema.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
      );
}

/// Etiqueta corta de un estado de reporte.
String etiquetaReporte(String estado) {
  switch (estado) {
    case 'revisando':
      return 'Revisando';
    case 'resuelto':
      return 'Resuelto';
    default:
      return 'Nuevo';
  }
}
