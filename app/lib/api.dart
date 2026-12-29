import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'caja_modelos.dart';
import 'gestion_modelos.dart';
import 'models.dart';
import 'root_modelos.dart';
import 'root_resumen_modelos.dart';
import 'sede.dart';
import 'ubicacion.dart';

/// URL del Worker Rust. Se puede cambiar al compilar con:
/// flutter build ... --dart-define=API_BASE=https://otra-url
const String kApiBase = String.fromEnvironment(
  'API_BASE',
  defaultValue: 'https://forno-urbano-api.guttural-engineer.workers.dev',
);

class ApiException implements Exception {
  final String message;
  final int status;
  ApiException(this.message, [this.status = 0]);
  @override
  String toString() => message;
}

class Api {
  static Uri _uri(String path) => Uri.parse('$kApiBase$path');

  static Map<String, String> _headers({String? token, bool json = false}) => {
        if (json) 'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  static Map<String, dynamic> _decode(http.Response res) {
    Map<String, dynamic> data = {};
    if (res.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) data = decoded;
      } catch (_) {}
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        data['error'] as String? ?? 'Error del servidor (${res.statusCode}).',
        res.statusCode,
      );
    }
    return data;
  }

  static Future<Map<String, dynamic>> _get(String path, {String? token}) async {
    try {
      final res = await http
          .get(_uri(path), headers: _headers(token: token))
          .timeout(const Duration(seconds: 20));
      return _decode(res);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('No hay conexión con el servidor. Revisa tu internet.');
    }
  }

  static Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    try {
      final headers = _headers(token: token, json: body != null);
      final uri = _uri(path);
      final encoded = body != null ? jsonEncode(body) : null;
      late http.Response res;
      switch (method) {
        case 'POST':
          res = await http
              .post(uri, headers: headers, body: encoded)
              .timeout(const Duration(seconds: 30));
          break;
        case 'PUT':
          res = await http
              .put(uri, headers: headers, body: encoded)
              .timeout(const Duration(seconds: 30));
          break;
        case 'PATCH':
          res = await http
              .patch(uri, headers: headers, body: encoded)
              .timeout(const Duration(seconds: 30));
          break;
        case 'DELETE':
          res = await http
              .delete(uri, headers: headers)
              .timeout(const Duration(seconds: 20));
          break;
        default:
          res = await http.get(uri, headers: headers);
      }
      return _decode(res);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('No hay conexión con el servidor. Revisa tu internet.');
    }
  }

  static Future<Uint8List> _getBytes(String path, {String? token}) async {
    try {
      final res = await http
          .get(_uri(path), headers: _headers(token: token))
          .timeout(const Duration(seconds: 20));
      if (res.statusCode < 200 || res.statusCode >= 300) {
        String msg = 'No se pudo cargar la imagen.';
        try {
          final d = jsonDecode(res.body);
          if (d is Map && d['error'] is String) msg = d['error'];
        } catch (_) {}
        throw ApiException(msg, res.statusCode);
      }
      return res.bodyBytes;
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('No hay conexión con el servidor. Revisa tu internet.');
    }
  }

  // ---------- Público ----------
  static Future<MenuData> getMenu() async =>
      MenuData.fromJson(await _get('/api/menu'));

  static Future<ConfigData> getConfig() async =>
      ConfigData.fromJson(await _get('/api/config'));

  static Future<Uint8List> getQr() =>
      _getBytes('/api/qr?t=${DateTime.now().millisecondsSinceEpoch}');

  static Future<Pedido> createOrder({
    required String token,
    required List<Map<String, dynamic>> items,
    required String nombre,
    required String telefono,
    required String metodo,
    String? direccion,
    String? notas,
    String pagoMetodo = 'qr',
    int? pagaCon,
    double? lat,
    double? lng,
    String? recojoHora,
  }) async {
    final data = await _send('POST', '/api/orders', token: token, body: {
      'items': items,
      'nombre': nombre,
      'telefono': telefono,
      'metodo': metodo,
      if (direccion != null && direccion.trim().isNotEmpty)
        'direccion': direccion.trim(),
      if (notas != null && notas.trim().isNotEmpty) 'notas': notas.trim(),
      if (pagoMetodo == 'efectivo') 'pago_metodo': 'efectivo',
      if (pagaCon != null && pagaCon > 0) 'paga_con': pagaCon,
      if (lat != null && lng != null) 'lat': lat,
      if (lat != null && lng != null) 'lng': lng,
      if (recojoHora != null && recojoHora.trim().isNotEmpty)
        'recojo_hora': recojoHora.trim(),
    });
    return Pedido.fromJson(
        (data['pedido'] as Map).cast<String, dynamic>());
  }

  /// Venta rápida en el local: queda como recojo cobrado y entregado.
  static Future<Pedido> adminVentaRapida(
    String token, {
    required List<Map<String, dynamic>> items,
    String pagoMetodo = 'efectivo',
    String? nombre,
    int? pagaCon,
  }) async {
    final data = await _send('POST', '/api/admin/venta-rapida',
        token: token,
        body: {
          'items': items,
          'pago_metodo': pagoMetodo,
          if (nombre != null && nombre.trim().isNotEmpty)
            'nombre': nombre.trim(),
          if (pagaCon != null && pagaCon > 0) 'paga_con': pagaCon,
        });
    return Pedido.fromJson(
        (data['pedido'] as Map).cast<String, dynamic>());
  }

  static Future<Pedido> getOrder(String codigo, String token) async {
    final data = await _get('/api/orders/${Uri.encodeComponent(codigo)}',
        token: token);
    return Pedido.fromJson(
        (data['pedido'] as Map).cast<String, dynamic>());
  }

  static Future<List<Pedido>> myOrders(String token) async {
    final data = await _get('/api/mis-pedidos', token: token);
    return ((data['pedidos'] as List?) ?? const [])
        .map((e) => Pedido.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  static Future<Pedido> uploadProof(
      String codigo, String dataUrl, String token) async {
    final data = await _send(
      'POST',
      '/api/orders/${Uri.encodeComponent(codigo)}/comprobante',
      token: token,
      body: {'imagen': dataUrl},
    );
    return Pedido.fromJson(
        (data['pedido'] as Map).cast<String, dynamic>());
  }

  // ---------- Auth ----------
  static Future<({String token, Usuario usuario})> login(
      String usuario, String password) async {
    final data = await _send('POST', '/api/auth/login',
        body: {'usuario': usuario, 'password': password});
    return (
      token: data['token'] as String? ?? '',
      usuario:
          Usuario.fromJson((data['usuario'] as Map).cast<String, dynamic>()),
    );
  }

  /// Crea la cuenta de un cliente: el correo sirve para iniciar sesión.
  static Future<({String token, Usuario usuario})> register({
    required String nombre,
    required String email,
    required String telefono,
    required String password,
  }) async {
    final data = await _send('POST', '/api/auth/register', body: {
      'nombre': nombre,
      'email': email.trim(),
      'telefono': telefono.trim(),
      'password': password,
    });
    return (
      token: data['token'] as String? ?? '',
      usuario:
          Usuario.fromJson((data['usuario'] as Map).cast<String, dynamic>()),
    );
  }

  static Future<Usuario> updateProfile(
    String token, {
    String? nombre,
    String? email,
    String? telefono,
    String? password,
  }) async {
    final data = await _send('PATCH', '/api/auth/me', token: token, body: {
      if (nombre != null) 'nombre': nombre,
      if (email != null && email.isNotEmpty) 'email': email,
      if (telefono != null) 'telefono': telefono,
      if (password != null && password.isNotEmpty) 'password': password,
    });
    return Usuario.fromJson(
        (data['usuario'] as Map).cast<String, dynamic>());
  }

  static Future<({Usuario usuario, List<Accion> acciones})> me(
      String token) async {
    final data = await _get('/api/auth/me', token: token);
    return (
      usuario:
          Usuario.fromJson((data['usuario'] as Map).cast<String, dynamic>()),
      acciones: ((data['acciones'] as List?) ?? const [])
          .map((e) => Accion.fromJson((e as Map).cast<String, dynamic>()))
          .toList(),
    );
  }

  // ---------- Admin ----------
  static Future<List<Pedido>> adminOrders(String token) async {
    final data = await _get('/api/admin/orders', token: token);
    return ((data['pedidos'] as List?) ?? const [])
        .map((e) => Pedido.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  static Future<Pedido> patchOrder(String token, String codigo,
      {String? estado,
      String? pagoEstado,
      String? nombre,
      String? telefono,
      String? direccion,
      String? notas,
      int? motoId,
      bool quitarMoto = false}) async {
    final data = await _send('PATCH',
        '/api/admin/orders/${Uri.encodeComponent(codigo)}', token: token, body: {
      if (estado != null) 'estado': estado,
      if (pagoEstado != null) 'pago_estado': pagoEstado,
      if (nombre != null) 'nombre': nombre,
      if (telefono != null) 'telefono': telefono,
      if (direccion != null) 'direccion': direccion,
      if (notas != null) 'notas': notas,
      if (quitarMoto) 'quitar_moto': true,
      if (!quitarMoto && motoId != null) 'moto_id': motoId,
    });
    return Pedido.fromJson(
        (data['pedido'] as Map).cast<String, dynamic>());
  }

  static Future<void> adminDeleteOrder(String token, String codigo) async {
    await _send('DELETE',
        '/api/admin/orders/${Uri.encodeComponent(codigo)}', token: token);
  }

  static Future<Uint8List> adminProof(String token, String codigo) =>
      _getBytes('/api/admin/orders/${Uri.encodeComponent(codigo)}/comprobante',
          token: token);

  static Future<void> adminUploadQr(String token, String dataUrl) async {
    await _send('POST', '/api/admin/qr',
        token: token, body: {'imagen': dataUrl});
  }

  static Future<void> adminDeleteQr(String token) async {
    await _send('DELETE', '/api/admin/qr', token: token);
  }

  // ---------- Admin: productos ----------
  static Future<Producto> adminCreateProduct(
    String token, {
    required String nombre,
    required String categoria,
    required List<String> ingredientes,
    required int precio,
    required bool destacado,
    String? imagen,
  }) async {
    final data =
        await _send('POST', '/api/admin/products', token: token, body: {
      'nombre': nombre,
      'categoria': categoria,
      'ingredientes': ingredientes,
      'precio': precio,
      'destacado': destacado,
      if (imagen != null && imagen.trim().isNotEmpty) 'imagen': imagen.trim(),
    });
    return Producto.fromJson(
        (data['producto'] as Map).cast<String, dynamic>());
  }

  static Future<Producto> adminUpdateProduct(
    String token,
    String id, {
    String? nombre,
    String? categoria,
    List<String>? ingredientes,
    int? precio,
    bool? destacado,
    String? imagen,
  }) async {
    final data = await _send(
        'PATCH', '/api/admin/products/${Uri.encodeComponent(id)}',
        token: token,
        body: {
          if (nombre != null) 'nombre': nombre,
          if (categoria != null) 'categoria': categoria,
          if (ingredientes != null) 'ingredientes': ingredientes,
          if (precio != null) 'precio': precio,
          if (destacado != null) 'destacado': destacado,
          if (imagen != null && imagen.trim().isNotEmpty) 'imagen': imagen.trim(),
        });
    return Producto.fromJson(
        (data['producto'] as Map).cast<String, dynamic>());
  }

  static Future<void> adminDeleteProduct(String token, String id) async {
    await _send('DELETE', '/api/admin/products/${Uri.encodeComponent(id)}',
        token: token);
  }

  /// Guarda los datos públicos del negocio (solo el dueño).
  static Future<Negocio> adminSaveNegocio(
      String token, Map<String, dynamic> datos) async {
    final data =
        await _send('PUT', '/api/admin/negocio', token: token, body: datos);
    return Negocio.fromJson(
        (data['negocio'] as Map).cast<String, dynamic>());
  }

  static Future<String> adminSaveSettings(String token, String pagoNota) async {
    final data = await _send('PUT', '/api/admin/settings',
        token: token, body: {'pago_nota': pagoNota});
    return data['pago_nota'] as String? ?? pagoNota;
  }

  static Future<({List<Usuario> usuarios, List<Accion> acciones})>
      adminUsers(String token) async {
    final data = await _get('/api/admin/users', token: token);
    return (
      usuarios: ((data['usuarios'] as List?) ?? const [])
          .map((e) => Usuario.fromJson((e as Map).cast<String, dynamic>()))
          .toList(),
      acciones: ((data['acciones'] as List?) ?? const [])
          .map((e) => Accion.fromJson((e as Map).cast<String, dynamic>()))
          .toList(),
    );
  }

  static Future<Usuario> adminCreateUser(
    String token, {
    required String nombre,
    required String usuario,
    required String password,
    required List<String> permisos,
    String rol = 'empleado',
    String? telefono,
    String ci = '',
    String? carnet,
  }) async {
    final data = await _send('POST', '/api/admin/users', token: token, body: {
      'nombre': nombre,
      'usuario': usuario,
      'password': password,
      'permisos': permisos,
      'rol': rol,
      if (telefono != null && telefono.trim().isNotEmpty)
        'telefono': telefono.trim(),
      if (ci.trim().isNotEmpty) 'ci': ci.trim(),
      if (carnet != null && carnet.isNotEmpty) 'carnet': carnet,
    });
    return Usuario.fromJson(
        (data['usuario'] as Map).cast<String, dynamic>());
  }

  static Future<Usuario> adminUpdateUser(
    String token,
    int id, {
    String? nombre,
    String? password,
    List<String>? permisos,
    bool? activo,
    String? telefono,
    String? ci,
    String? carnet,
  }) async {
    final data = await _send('PATCH', '/api/admin/users/$id',
        token: token,
        body: {
          if (nombre != null) 'nombre': nombre,
          if (password != null && password.isNotEmpty) 'password': password,
          if (permisos != null) 'permisos': permisos,
          if (activo != null) 'activo': activo,
          if (telefono != null) 'telefono': telefono,
          if (ci != null) 'ci': ci,
          if (carnet != null && carnet.isNotEmpty) 'carnet': carnet,
        });
    return Usuario.fromJson(
        (data['usuario'] as Map).cast<String, dynamic>());
  }

  static Future<void> adminDeleteUser(String token, int id) async {
    await _send('DELETE', '/api/admin/users/$id', token: token);
  }

  /// Foto del carnet del motociclista que subió el dueño.
  static Future<Uint8List> adminCarnet(String token, int id) async {
    final data = await _get('/api/admin/users/$id/carnet', token: token);
    final texto = data['imagen'] as String? ?? '';
    final coma = texto.indexOf(',');
    if (coma < 0) throw ApiException('No se pudo leer el carnet.');
    return base64Decode(texto.substring(coma + 1));
  }

  // ---------- Ubicaciones del cliente (1 a 3) ----------
  static Future<List<Ubicacion>> getUbicaciones(String token) async {
    final data = await _get('/api/ubicaciones', token: token);
    return ((data['ubicaciones'] as List?) ?? const [])
        .map((e) => Ubicacion.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  static Future<Ubicacion> crearUbicacion(
    String token, {
    required String etiqueta,
    required String nombre,
    required String direccion,
    required double lat,
    required double lng,
  }) async {
    final data = await _send('POST', '/api/ubicaciones', token: token, body: {
      'etiqueta': etiqueta,
      'nombre': nombre,
      'direccion': direccion,
      'lat': lat,
      'lng': lng,
    });
    return Ubicacion.fromJson(
        (data['ubicacion'] as Map).cast<String, dynamic>());
  }

  static Future<Ubicacion> actualizarUbicacion(
    String token,
    int id, {
    required String etiqueta,
    required String nombre,
    required String direccion,
    required double lat,
    required double lng,
  }) async {
    final data =
        await _send('PATCH', '/api/ubicaciones/$id', token: token, body: {
      'etiqueta': etiqueta,
      'nombre': nombre,
      'direccion': direccion,
      'lat': lat,
      'lng': lng,
    });
    return Ubicacion.fromJson(
        (data['ubicacion'] as Map).cast<String, dynamic>());
  }

  static Future<void> borrarUbicacion(String token, int id) async {
    await _send('DELETE', '/api/ubicaciones/$id', token: token);
  }

  // ---------- Cocina y motociclista (Fase 5) ----------
  /// Motociclistas activos para asignar pedidos de delivery.
  static Future<List<({int id, String nombre, String telefono})>> adminMotos(
      String token) async {
    final data = await _get('/api/admin/motos', token: token);
    return ((data['motos'] as List?) ?? const [])
        .map((e) => (e as Map).cast<String, dynamic>())
        .map((m) => (
              id: (m['id'] as num?)?.toInt() ?? 0,
              nombre: m['nombre'] as String? ?? '',
              telefono: m['telefono'] as String? ?? '',
            ))
        .toList();
  }

  /// Pedidos de delivery asignados al motociclista con sesión.
  static Future<List<Pedido>> motoPedidos(String token) async {
    final data = await _get('/api/moto/pedidos', token: token);
    return ((data['pedidos'] as List?) ?? const [])
        .map((e) => Pedido.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  /// Avance del motociclista (salir, llegar, entregar) o su precio de envío.
  static Future<Pedido> motoAccion(String token, String codigo,
      {String? accion, int? precio}) async {
    final data = await _send(
        'PATCH', '/api/moto/pedidos/${Uri.encodeComponent(codigo)}',
        token: token,
        body: {
          if (accion != null) 'accion': accion,
          if (precio != null) 'precio': precio,
        });
    return Pedido.fromJson(
        (data['pedido'] as Map).cast<String, dynamic>());
  }

  // ---------- Gestión y caja (Fase 6) ----------
  /// Resumen del negocio: ganancias, pedidos, egresos, días y puntos rojos.
  static Future<ResumenGestion> adminGestion(String token,
      {required String desde, required String hasta}) async {
    final data = await _get('/api/admin/gestion?desde=$desde&hasta=$hasta',
        token: token);
    return ResumenGestion.fromJson(data);
  }

  /// Egresos del dueño, opcionalmente filtrados por fecha.
  static Future<List<Egreso>> adminEgresos(String token,
      {String? desde, String? hasta}) async {
    final q = <String>[];
    if (desde != null) q.add('desde=$desde');
    if (hasta != null) q.add('hasta=$hasta');
    final ruta = '/api/admin/egresos${q.isEmpty ? '' : '?${q.join('&')}'}';
    final data = await _get(ruta, token: token);
    return ((data['egresos'] as List?) ?? const [])
        .map((e) => Egreso.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  /// Guarda un egreso del dueño en un grupo (insumos, personal, etc.).
  static Future<Egreso> adminCrearEgreso(String token,
      {required String grupo,
      required String descripcion,
      required int monto,
      required String fecha}) async {
    final data = await _send('POST', '/api/admin/egresos', token: token, body: {
      'grupo': grupo,
      'descripcion': descripcion,
      'monto': monto,
      'fecha': fecha,
    });
    return Egreso.fromJson((data['egreso'] as Map).cast<String, dynamic>());
  }

  /// Corrige un egreso ya anotado (mismo formato que al crearlo).
  static Future<Egreso> adminActualizarEgreso(String token, int id,
      {required String grupo,
      required String descripcion,
      required int monto,
      required String fecha}) async {
    final data =
        await _send('PUT', '/api/admin/egresos/$id', token: token, body: {
      'grupo': grupo,
      'descripcion': descripcion,
      'monto': monto,
      'fecha': fecha,
    });
    return Egreso.fromJson((data['egreso'] as Map).cast<String, dynamic>());
  }

  static Future<void> adminBorrarEgreso(String token, int id) async {
    await _send('DELETE', '/api/admin/egresos/$id', token: token);
  }

  /// Sedes del local: públicas (activas) y CRUD del dueño.
  static Future<List<Sede>> sedes({String? token}) async {
    final data = await _get('/api/sedes', token: token);
    return ((data['sedes'] as List?) ?? const [])
        .map((e) => Sede.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  static Future<List<Sede>> adminSedes(String token) async {
    final data = await _get('/api/admin/sedes', token: token);
    return ((data['sedes'] as List?) ?? const [])
        .map((e) => Sede.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  static Future<Sede> adminCrearSede(String token,
      {required String nombre,
      required String direccion,
      required String horario,
      double? lat,
      double? lng,
      bool activo = true}) async {
    final data = await _send('POST', '/api/admin/sedes', token: token, body: {
      'nombre': nombre,
      'direccion': direccion,
      'horario': horario,
      'lat': lat,
      'lng': lng,
      'activo': activo,
    });
    return Sede.fromJson((data['sede'] as Map).cast<String, dynamic>());
  }

  static Future<Sede> adminActualizarSede(String token, int id,
      {required String nombre,
      required String direccion,
      required String horario,
      double? lat,
      double? lng,
      bool activo = true}) async {
    final data = await _send('PUT', '/api/admin/sedes/$id', token: token, body: {
      'nombre': nombre,
      'direccion': direccion,
      'horario': horario,
      'lat': lat,
      'lng': lng,
      'activo': activo,
    });
    return Sede.fromJson((data['sede'] as Map).cast<String, dynamic>());
  }

  static Future<void> adminBorrarSede(String token, int id) async {
    await _send('DELETE', '/api/admin/sedes/$id', token: token);
  }

  /// Ingresos manuales del dueño (no pedidos).
  static Future<List<Ingreso>> adminIngresos(String token,
      {String? desde, String? hasta}) async {
    final q = <String>[];
    if (desde != null) q.add('desde=$desde');
    if (hasta != null) q.add('hasta=$hasta');
    final ruta = '/api/admin/ingresos${q.isEmpty ? '' : '?${q.join('&')}'}';
    final data = await _get(ruta, token: token);
    return ((data['ingresos'] as List?) ?? const [])
        .map((e) => Ingreso.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  static Future<Ingreso> adminCrearIngreso(String token,
      {required String descripcion,
      required int monto,
      required String fecha}) async {
    final data = await _send('POST', '/api/admin/ingresos', token: token, body: {
      'descripcion': descripcion,
      'monto': monto,
      'fecha': fecha,
    });
    return Ingreso.fromJson(
        (data['ingreso'] as Map).cast<String, dynamic>());
  }

  static Future<Ingreso> adminActualizarIngreso(String token, int id,
      {required String descripcion,
      required int monto,
      required String fecha}) async {
    final data = await _send('PUT', '/api/admin/ingresos/$id',
        token: token,
        body: {
          'descripcion': descripcion,
          'monto': monto,
          'fecha': fecha,
        });
    return Ingreso.fromJson(
        (data['ingreso'] as Map).cast<String, dynamic>());
  }

  static Future<void> adminBorrarIngreso(String token, int id) async {
    await _send('DELETE', '/api/admin/ingresos/$id', token: token);
  }

  /// Estado de la caja: sesión abierta, efectivo de la sesión y arqueos.
  static Future<EstadoCaja> adminCaja(String token) async {
    final data = await _get('/api/admin/caja', token: token);
    return EstadoCaja.fromJson(data);
  }

  /// Abre la caja con su fondo inicial.
  static Future<SesionCaja> adminAbrirCaja(String token, int montoInicial) async {
    final data = await _send('POST', '/api/admin/caja/abrir',
        token: token, body: {'monto_inicial': montoInicial});
    return SesionCaja.fromJson((data['sesion'] as Map).cast<String, dynamic>());
  }

  /// Cierra la caja con el efectivo contado y una nota para el arqueo.
  static Future<SesionCaja> adminCerrarCaja(
      String token, int montoContado, String nota) async {
    final data = await _send('POST', '/api/admin/caja/cerrar',
        token: token,
        body: {'monto_contado': montoContado, 'nota': nota});
    return SesionCaja.fromJson((data['sesion'] as Map).cast<String, dynamic>());
  }

  // ---------- Root y reportes (Fase 7) ----------
  /// Cualquier usuario con sesión reporta un error de la app.
  static Future<ReporteError> enviarReporte(String token,
      {required String mensaje, String pantalla = '', String version = ''}) async {
    final data = await _send('POST', '/api/reportes', token: token, body: {
      'mensaje': mensaje,
      'pantalla': pantalla,
      'version': version,
    });
    return ReporteError.fromJson(
        (data['reporte'] as Map).cast<String, dynamic>());
  }

  /// Los reportes del propio usuario, con la nota que dejó root.
  static Future<List<ReporteError>> misReportes(String token) async {
    final data = await _get('/api/reportes/mios', token: token);
    return ((data['reportes'] as List?) ?? const [])
        .map((e) => ReporteError.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  /// Reportes de errores para root, con filtro opcional por estado.
  static Future<List<ReporteError>> rootReportes(String token,
      {String? estado}) async {
    final ruta = estado == null || estado.isEmpty
        ? '/api/root/reportes'
        : '/api/root/reportes?estado=$estado';
    final data = await _get(ruta, token: token);
    return ((data['reportes'] as List?) ?? const [])
        .map((e) => ReporteError.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  /// Root cambia el estado y la nota de un reporte.
  static Future<ReporteError> rootActualizarReporte(String token, int id,
      {required String estado, String nota = ''}) async {
    final data = await _send('PATCH', '/api/root/reportes/$id',
        token: token, body: {'estado': estado, 'nota': nota});
    return ReporteError.fromJson(
        (data['reporte'] as Map).cast<String, dynamic>());
  }

  /// Resumen de la plataforma para root.
  static Future<ResumenRoot> rootResumen(String token) async {
    final data = await _get('/api/root/resumen', token: token);
    return ResumenRoot.fromJson(data);
  }

  /// Todas las cuentas de la plataforma para root.
  static Future<FallosRoot> rootFallos(String token) async {
    final data = await _get('/api/root/fallos', token: token);
    return FallosRoot.fromJson(data);
  }

  static Future<List<UsuarioRoot>> rootUsuarios(String token) async {
    final data = await _get('/api/root/usuarios', token: token);
    return ((data['usuarios'] as List?) ?? const [])
        .map((e) => UsuarioRoot.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  /// Root activa o desactiva una cuenta del negocio.
  static Future<UsuarioRoot> rootCambiarUsuario(
      String token, int id, bool activo) async {
    final data = await _send('PATCH', '/api/root/usuarios/$id',
        token: token, body: {'activo': activo});
    return UsuarioRoot.fromJson(
        (data['usuario'] as Map).cast<String, dynamic>());
  }
}
