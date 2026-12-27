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
